"""Fetches real recordings of every animal, to measure the app's sounds against.

Usage (from the project root):
    python scripts/sounds/fetch_references.py            every animal
    python scripts/sounds/fetch_references.py tapir emu  just these

Source: iNaturalist observations with a sound whose species was confirmed by
the community ("research grade"). The recordings carry many licences, so they
are used ONLY for comparison on this computer: they stay in
build/sound_references/<animal>/ (outside git) and never go into the app.
reports/reference_taxa.json maps each animal to the species searched for.
"""
import concurrent.futures
import json
import pathlib
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
TAXA = ROOT / "animal-sound-research" / "reports" / "reference_taxa.json"
OUT = ROOT / "build" / "sound_references"
API = "https://api.inaturalist.org/v1/observations"
AGENT = {"User-Agent": "animal-sound-research/1.0"}
WANTED, LIMIT = 6, 2 * 1024 * 1024  # wav and mp3 play fine when cut off at the limit


def get(url: str, limit: int = 0) -> bytes:
    for wait in (0, 5, 20, 60):
        time.sleep(wait)
        try:
            headers = {**AGENT, "Range": f"bytes=0-{limit}"} if limit else AGENT
            with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=30) as answer:
                return answer.read(limit + 1) if limit else answer.read()
        except urllib.error.HTTPError as error:
            if error.code not in (429, 500, 502, 503):
                raise
        except (TimeoutError, urllib.error.URLError):
            continue
    raise RuntimeError("no answer from " + url)


def taxon_id(name: str) -> int | None:
    """The id of exactly this taxon. Searching observations by name is not
    safe: "Gazella" also finds the fur seal Arctocephalus gazella."""
    query = urllib.parse.urlencode({"q": name, "is_active": "true", "per_page": "30"})
    found = [t for t in json.loads(get(f"https://api.inaturalist.org/v1/taxa?{query}"))["results"]
             if t["name"].lower() == name.lower() and t.get("iconic_taxon_name") not in ("Plantae", "Fungi")]
    return max(found, key=lambda t: t["observations_count"])["id"] if found else None


def search(taxon: str) -> list:
    number = taxon_id(taxon)
    if number is None:
        print("  no such taxon:", taxon, flush=True)
        return []
    query = urllib.parse.urlencode({"taxon_id": number, "sounds": "true", "quality_grade": "research",
                                    "per_page": "30", "order_by": "votes"})
    found, observers = [], {}
    for observation in json.loads(get(f"{API}?{query}"))["results"]:
        person = observation["user"]["id"]
        for sound in observation.get("sounds", [])[:1]:
            # At most two from one person, so one microphone does not decide.
            if sound.get("file_url") and observers.get(person, 0) < 2:
                observers[person] = observers.get(person, 0) + 1
                found.append({"observation": observation["uri"], "species": observation["taxon"]["name"],
                              "url": sound["file_url"], "license": sound.get("license_code")})
    return found


def save(animal: str, number: int, item: dict) -> dict | None:
    target = OUT / animal / f"{number:02d}.wav"
    try:
        data = get(item["url"], LIMIT)
        if len(data) > LIMIT and not item["url"].split("?")[0].lower().endswith((".wav", ".mp3", ".mpga")):
            return None
        raw = target.with_suffix(".src")
        raw.write_bytes(data)
        # Only the first 30 seconds, one channel, 48 kHz.
        run = subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(raw), "-t", "30",
                              "-ac", "1", "-ar", "48000", str(target)], capture_output=True)
        raw.unlink()
        good = target.exists() and target.stat().st_size > 48000
        return {**item, "file": target.name} if good else None
    except Exception:  # one missing reference must not stop the rest
        return None


def main() -> int:
    taxa = json.loads(TAXA.read_text(encoding="utf-8"))
    # "--part 2/4" does every fourth animal, so parts can run side by side.
    part = sys.argv[sys.argv.index("--part") + 1].split("/") if "--part" in sys.argv else None
    given = [a for a in sys.argv[1:] if a in taxa]
    names = given or list(taxa)[(int(part[0]) - 1 if part else 0)::(int(part[1]) if part else 1)]
    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        for animal in names:
            index = OUT / animal / "index.json"
            if index.exists() and not given:
                continue
            (OUT / animal).mkdir(parents=True, exist_ok=True)
            for old in (OUT / animal).glob("*"):
                old.unlink()
            found = []
            for taxon in taxa[animal]:
                if len(found) < WANTED:
                    found += search(taxon)
                    time.sleep(1.0 if not part else 0.9 * int(part[1]))
            jobs = [pool.submit(save, animal, n, item) for n, item in enumerate(found[:WANTED])]
            kept = [job.result() for job in jobs if job.result()]
            index.write_text(json.dumps(kept, indent=1), encoding="utf-8")
            print(animal, len(kept), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
