"""Measures what the stage needs to know about every animal.

Usage (from the project root, needs ffmpeg):
    python scripts/art/stage_facts.py

Reads assets/animal_images/<name>.webp and assets/animal_sounds/<name>.mp3 and
writes lib/stage/stage_facts.g.dart: the part of the picture the animal fills,
and how loud its sound is, 30 times a second. Run it again after a picture or
a sound was replaced; test/stage_facts_test.dart notices when it was not.
"""
import array
import pathlib
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "lib" / "stage" / "stage_facts.g.dart"
RATE, PER_SECOND = 24000, 30
DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"


def names() -> list[str]:
    text = (ROOT / "lib/repositories/animal_repository.dart").read_text(encoding="utf-8")
    return re.findall(r"\('(\w+)', AnimalGroup\.", text)


def box(name: str) -> list[float]:
    picture = Image.open(ROOT / f"assets/animal_images/{name}.webp").convert("RGBA")
    found = picture.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    return [v / picture.width for v in found]


def call(name: str) -> str:
    """One digit (base 36) per thirtieth of a second, z for the loudest."""
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(ROOT / f"assets/animal_sounds/{name}.mp3"),
         "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"],
        capture_output=True, check=True).stdout
    samples = array.array("h", raw[: len(raw) // 2 * 2])
    step = RATE // PER_SECOND
    loud = [(sum(v * v for v in samples[i:i + step]) / step) ** 0.5
            for i in range(0, max(1, len(samples) - step), step)]
    # A single click must not make the rest of the call look quiet.
    top = sorted(loud)[int(len(loud) * 0.97)] or 1
    return "".join(DIGITS[round(35 * min(1, v / top) ** 0.8)] for v in loud)


def main() -> None:
    animals = names()
    with ThreadPoolExecutor(4) as pool:
        boxes, calls = list(pool.map(box, animals)), list(pool.map(call, animals))
    lines = ["// Made by scripts/art/stage_facts.py. Do not edit.", "part of 'stage_facts.dart';", "",
             "/// The part of its picture that every animal fills.",
             "const Map<String, StageBox> stageBoxes = {"]
    lines += [f"  '{n}': StageBox({', '.join(f'{v:.3f}' for v in b)})," for n, b in zip(animals, boxes)]
    lines += ["};", "", "/// How loud every call is, 30 digits a second from 0 to z.",
              "const Map<String, String> stageCalls = {"]
    for name, levels in zip(animals, calls):
        size = (ROOT / f"assets/animal_sounds/{name}.mp3").stat().st_size
        lines.append(f"  '{name}': '{levels}', // {size} bytes")
    lines += ["};", ""]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(len(animals), "animals,", round(OUT.stat().st_size / 1024), "KB")


if __name__ == "__main__":
    main()
