"""Serves the listening page for the sounds that are in the app now.

Usage (from the project root):
    python scripts/sounds/listen_server.py          then open http://127.0.0.1:8766

The page (animal-sound-research/review/listen.html) lists all animals with
the exact mp3 of the app, says whether it is a recording or AI-made, and
plays the old recording beside it where one was replaced. For the animals of
generated/options.json it offers several new sounds to choose from; run
install_generated.py --options first. A decision made on the page (good /
change, the chosen sound, an optional note) is saved in
animal-sound-research/listening.json; nothing else is written. The server
listens on 127.0.0.1 only.

review_server.py is the older page for choosing recordings from the research.
"""
import datetime
import functools
import http.server
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = ROOT / "animal-sound-research"
SAVED = BASE / "listening.json"
OPTIONS = BASE / "generated" / "options.json"
READY = ROOT / "build" / "generated_ready" / "options"
PORT = 8766
STATUSES = {"good", "change", "none"}
BEFORE = "470f52e"  # the last commit with the old recordings

# What is heard for the animals that hardly have a voice.
QUIET = {
    "ant": "Kuru yaprakta yürüyen karıncalar, çok büyütülmüş çıtırtı",
    "centipede": "Kuru yaprakta koşan onlarca ayak",
    "salamander": "Islak yaprakta sürünme ve su damlaları",
    "tortoise": "Marul yeme ve kısa bir tıslama",
    "sea_turtle": "Su yüzünde nefes alıp verme",
    "shark": "Yanından geçerken suyun sesi ve kabarcıklar",
    "starfish": "Hayvanın sesi yok; yaşadığı kıyının dalga sesi",
    "ladybug": "Uçarken kanat vızıltısı",
    "stag_beetle": "Uçarken kanat vızıltısı",
    "butterfly": "Kanat çırpma",
    "dragonfly": "Kanat sesi",
    "badger": "Fıstık yeme",
    "beaver": "Kütük kemirme",
    "clownfish": "Su altında çıkardığı takırtı",
    "seahorse": "Su altında çıkardığı tıkırtı",
    "chameleon": "Tıslama",
    "iguana": "Burnundan püskürtme ve tıslama",
    "bearded_dragon": "Tıslama",
    "tarantula": "Bacak kıllarını birbirine sürtme",
    "praying_mantis": "Kanatlarını açıp sürtme",
    "rhinoceros_beetle": "Kabuğunu sürterek gıcırdama",
}
# Named by the sound check as the ones to hear first.
FIRST = ["llama", "emu", "reindeer", "ladybug", "otter", "sea_turtle"]


def load(path: pathlib.Path):
    return json.loads(path.read_text(encoding="utf-8"))


def saved() -> dict:
    return load(SAVED) if SAVED.exists() else {}


@functools.lru_cache(maxsize=1)
def animals() -> list:
    generated = load(BASE / "generated" / "generated_sounds.json")
    ranks = {r["animal"]: r for r in load(BASE / "reports" / "accuracy_app_after.json")}
    turkish = load(ROOT / "assets" / "translations" / "tr-TR.json")["animal_names"]
    credits = {r["animal"]: r for r in load(ROOT / "docs" / "credits" / "credits.json") if r["kind"] == "sound"}
    traits = (ROOT / "lib" / "services" / "sound_traits.dart").read_text(encoding="utf-8")
    labelled = set(re.findall(r"'(\w+)'", re.search(r"movementSounds = \{(.*?)\};", traits, re.S)[1]))
    options = load(OPTIONS) if OPTIONS.exists() else {}
    rows = []
    for name, rank in ranks.items():
        best = min(r for r in (rank["ref_rank"], rank["text_rank"], rank["clap_rank"]) if r)
        credit = credits.get(name)
        rows.append({
            "id": name, "name": turkish[name],
            "made": name in generated,
            "replaced": bool(generated.get(name, {}).get("replaces")),
            "quiet": QUIET.get(name), "labelled": name in labelled,
            "weak": best > 10, "first": name in FIRST,
            "author": credit["author"] if credit and name not in generated else None,
            "unknown_source": credit is None,
            "options": [o["candidate"] for o in options.get(name, [])],
        })
    return sorted(rows, key=lambda r: (not r["first"], not r["weak"], not r["quiet"], not r["made"], r["name"]))


@functools.lru_cache(maxsize=None)
def old_sound(name: str) -> bytes:
    return subprocess.run(["git", "show", f"{BEFORE}:assets/animal_sounds/{name}.mp3"],
                          cwd=ROOT, capture_output=True, check=True).stdout


class Handler(http.server.BaseHTTPRequestHandler):
    def send(self, code: int, body: bytes, kind: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        path = self.path.split("?")[0]
        if path == "/":
            return self.send(200, (BASE / "review" / "listen.html").read_bytes(), "text/html; charset=utf-8")
        if path == "/data":
            body = {"animals": animals(), "saved": saved()}
            return self.send(200, json.dumps(body, ensure_ascii=False).encode("utf-8"), "application/json")
        asked = re.fullmatch(r"/(image|sound|old)/([a-z_]+)", path)
        row = next((r for r in animals() if asked and r["id"] == asked[2]), None)
        if row and asked[1] == "image":
            return self.send(200, (ROOT / "assets" / "animal_images" / f"{row['id']}.png").read_bytes(), "image/png")
        if row and asked[1] == "sound":
            return self.send(200, (ROOT / "assets" / "animal_sounds" / f"{row['id']}.mp3").read_bytes(), "audio/mpeg")
        if row and asked[1] == "old" and row["replaced"]:
            return self.send(200, old_sound(row["id"]), "audio/mpeg")
        candidate = path.removeprefix("/option/")
        if any(candidate in r["options"] for r in animals()):
            return self.send(200, (READY / candidate).read_bytes(), "audio/mpeg")
        self.send(404, b"not found", "text/plain")

    def do_POST(self) -> None:
        if self.path != "/decide" or self.headers.get("Origin") not in (
                f"http://127.0.0.1:{PORT}", f"http://localhost:{PORT}"):
            return self.send(403, b"refused", "text/plain")
        try:
            length = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(min(length, 4000)).decode("utf-8"))
            animal, status, note = body["id"], body["status"], str(body.get("note", ""))[:500]
            pick = body.get("pick")
        except (ValueError, KeyError, TypeError):
            return self.send(400, b"bad request", "text/plain")
        if status not in STATUSES or animal not in {r["id"] for r in animals()} or (
                pick is not None and pick not in next(r["options"] for r in animals() if r["id"] == animal)):
            return self.send(400, b"unknown animal or status", "text/plain")
        decisions = saved()
        if status == "none" and not note:
            decisions.pop(animal, None)
        else:
            decisions[animal] = {"status": status, "note": note, **({"pick": pick} if pick else {}),
                                 "decided": datetime.datetime.now().isoformat(timespec="seconds")}
        SAVED.write_text(json.dumps(decisions, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
        self.send(200, b'{"ok":true}', "application/json")

    def log_message(self, *args) -> None:
        pass


def main() -> int:
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    print(f"Ses dinleme sayfası: http://127.0.0.1:{PORT}  (durdurmak için Ctrl+C)", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
