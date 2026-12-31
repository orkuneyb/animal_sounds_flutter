"""Puts the chosen generated sounds into the app.

Usage (from the project root):
    python scripts/sounds/install_generated.py            make the files and install them
    python scripts/sounds/install_generated.py --dry      make them in build/generated_ready/ only
    python scripts/sounds/install_generated.py --options  make the sounds the owner can choose from

Reads animal-sound-research/generated/choices.json:
{animal id: {"candidate": "tapir/02.mp3", "segment": [start, length], "kind": "voice" or "movement",
"highpass": Hz below which everything is taken away (for sounds a phone speaker would lose, optional),
"squeeze": dB the highest peaks may lose (default 6, optional),
"fade_in": seconds, for a sound that starts in the middle (default 0.02, optional),
"replaces": why an existing sound is replaced (left out for a new one), "check": how it was judged}}.
--options reads options.json beside it, {animal id: [choice, ...]} with the one
in the app first, and writes build/generated_ready/options/<candidate> for the
page of listen_server.py.

The candidates and the texts they were made from are in build/gen/ with
candidates.json. For every choice the untouched candidate is kept in
animal-sound-research/generated/<id>.mp3, the app file is written to
assets/animal_sounds/<id>.mp3, and the credit says plainly that the sound
was generated and is not a recording.

Sounds with "parts" in generated_sounds.json (since 31 December 2026) were put
together elsewhere and are not in choices.json; this script leaves them alone.

An existing app sound is only replaced when the choice says why; the old
file is kept in animal-sound-research/rejected/<id>/.

The sound itself is only cut, faded at both ends, set to the loudness of the
other sounds (about -16.5 LUFS) and saved as one-channel 128 kbit/s MP3.
Sounds made of short clicks may lose up to 6 dB of their highest peaks to
get near that loudness.
"""
import concurrent.futures
import json
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = ROOT / "animal-sound-research"
GEN = ROOT / "build" / "gen"
SOUNDS = ROOT / "assets" / "animal_sounds"
MASTER = ROOT / "docs" / "credits" / "credits.json"
IN_APP = ROOT / "assets" / "credits.json"
AUTHOR = "OpenSpeaker (ElevenLabs sound effects)"
TARGET, CEILING, SQUEEZE = -16.5, -1.0, 6.0


def ffmpeg(*args: str) -> str:
    run = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-y", *args], capture_output=True, text=True,
                         encoding="utf-8", errors="replace")
    if run.returncode:
        raise SystemExit(run.stderr[-800:])
    return run.stderr


def measure(source: pathlib.Path, chain: str = "anull") -> tuple:
    log = ffmpeg("-i", str(source), "-af", chain + ",ebur128=peak=true", "-f", "null", "-")
    tail = log[log.rfind("Summary:"):]
    return (float(re.search(r"I:\s+(-?[\d.]+|-inf|nan)", tail).group(1)),
            float(re.search(r"Peak:\s+(-?[\d.]+|-inf)", tail).group(1)))


def finish(source: pathlib.Path, target: pathlib.Path, segment: list | None = None, fade_out: float = 0.2,
           highpass: int = 30, squeeze: float = SQUEEZE, fade_in: float = 0.02) -> dict:
    probe = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
                            str(source)], capture_output=True, text=True)
    start, length = segment or [0, float(probe.stdout)]
    length = min(length, float(probe.stdout) - start)
    chain = (f"aformat=channel_layouts=mono,aresample=44100,atrim={start}:{start + length},asetpts=PTS-STARTPTS,"
             f"highpass=f={highpass},afade=t=in:d={fade_in},afade=t=out:st={max(0, length - fade_out):.3f}:d={fade_out}")
    loud, peak = measure(source, chain)
    # What the loudness asks for, but never more than squeeze dB over the peak ceiling.
    gain = min(TARGET - loud, CEILING - peak + squeeze)
    chain += f",volume={gain:.2f}dB"
    if peak + gain > CEILING:
        chain += f",alimiter=limit={10 ** (CEILING / 20):.4f}:attack=1:release=40:level=0"
    target.parent.mkdir(parents=True, exist_ok=True)
    over = 0.0
    for _ in range(3):
        ffmpeg("-i", str(source), "-af", f"{chain},volume={-over:.2f}dB", "-ac", "1", "-ar", "44100",
               "-c:a", "libmp3lame", "-b:a", "128k", "-map_metadata", "-1", str(target))
        out_loud, out_peak = measure(target)
        if out_peak <= CEILING + 0.5:
            break
        over += out_peak - CEILING  # MP3 makes sharp clicks a little higher than they were
    return {"seconds": round(length, 2), "gain_db": round(gain, 1), "lufs": out_loud, "peak_db": out_peak}


def load(path: pathlib.Path, default):
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else default


def save(path: pathlib.Path, data) -> None:
    path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")


def make_options() -> int:
    """Finishes every sound of options.json exactly as it would be in the app."""
    ready = ROOT / "build" / "generated_ready" / "options"
    options = [o for choices in load(BASE / "generated" / "options.json", {}).values() for o in choices]
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        results = pool.map(lambda o: finish(GEN / o["candidate"], ready / o["candidate"], o.get("segment"), 0.2,
                                            o.get("highpass", 30), o.get("squeeze", SQUEEZE),
                                            o.get("fade_in", 0.02)), options)
        for option, result in zip(options, results):
            print(f"{option['candidate']:28} {result['seconds']:4.1f}s {result['lufs']:6.1f} LUFS "
                  f"peak {result['peak_db']:5.1f}")
    return 0


def main() -> int:
    if "--options" in sys.argv:
        return make_options()
    dry = "--dry" in sys.argv
    choices = load(BASE / "generated" / "choices.json", {})
    made = {c["candidate"]: c for c in load(GEN / "candidates.json", [])}
    master, in_app = load(MASTER, []), load(IN_APP, [])
    records = load(BASE / "generated" / "generated_sounds.json", {})
    jobs = {}
    for animal, choice in choices.items():
        kept = BASE / "generated" / f"{animal}.mp3"
        source = GEN / choice["candidate"]
        if not source.exists():
            source = kept
        target = ROOT / "build" / "generated_ready" / f"{animal}.mp3" if dry else SOUNDS / f"{animal}.mp3"
        old = SOUNDS / f"{animal}.mp3"
        if not dry and old.exists() and animal not in records:
            if not choice.get("replaces"):
                sys.exit(f"{animal}: has a sound already and the choice does not say why it is replaced")
            backup = BASE / "rejected" / animal / f"{animal}_before_generated.mp3"
            backup.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(old, backup)
        jobs[animal] = (source, target, choice.get("segment"), 0.2, choice.get("highpass", 30),
                        choice.get("squeeze", SQUEEZE), choice.get("fade_in", 0.02))
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        results = dict(zip(jobs, pool.map(lambda job: finish(*job), jobs.values())))
    for animal, choice in choices.items():
        info = made.get(choice["candidate"]) or records.get(animal)
        source, result, kept = jobs[animal][0], results[animal], BASE / "generated" / f"{animal}.mp3"
        print(f"{animal:20} {choice['candidate']:24} {result['seconds']:4.1f}s {result['lufs']:6.1f} LUFS "
              f"peak {result['peak_db']:5.1f}")
        if dry:
            continue
        if source != kept:
            shutil.copyfile(source, kept)
        records[animal] = {"kind": choice["kind"], "prompt": info["prompt"], "model": info["model"],
                           "task": info["task"], "segment": choice.get("segment"),
                           "highpass": choice.get("highpass", 30), "replaces": choice.get("replaces"),
                           "check": choice.get("check", ""), **result}
        credit = {"animal": animal, "kind": "sound", "author": AUTHOR, "license": "AI-generated", "license_url": ""}
        note = "generated sound, not a recording"
        if choice["kind"] == "movement":
            note += "; movement or surroundings, not a call"
        full = {**credit, "source_page": "animal-sound-research/generated/generated_sounds.json", "file_url": "",
                "changes": "trimmed, volume adjusted, converted to MP3", "note": note}
        for rows, row in ((master, full), (in_app, credit)):
            rows[:] = [r for r in rows if not (r["animal"] == animal and r["kind"] == "sound")] + [row]
    if not dry:
        key = lambda r: (r["animal"], r["kind"])  # noqa: E731
        save(MASTER, sorted(master, key=key))
        save(IN_APP, sorted(in_app, key=key))
        save(BASE / "generated" / "generated_sounds.json", dict(sorted(records.items())))
    return 0


if __name__ == "__main__":
    sys.exit(main())
