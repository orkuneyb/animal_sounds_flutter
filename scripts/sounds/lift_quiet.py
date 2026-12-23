"""Tidies app sounds: silence, rumble, and sounds a phone speaker nearly loses.

Usage (from the project root):
    python scripts/sounds/lift_quiet.py                  list loudness, quietest first
    python scripts/sounds/lift_quiet.py lion:cut=110 toucan:start=0.3,length=3 stork

A phone speaker gives almost nothing under 300 Hz. Rumble down there makes a
sound measure loud while the animal itself can hardly be heard, so loudness is
measured twice: as it is, and with everything under 300 Hz taken away.

"cut=110" takes away what is under 110 Hz, "start" and "length" (seconds) keep
only that part, "squeeze" is how many dB the highest peaks may lose (6). Every
file named is set to the common loudness. The recording itself stays the same
one. Files are changed in place: the version before is in git.
"""
import concurrent.futures
import pathlib
import sys
import tempfile

from install_generated import SOUNDS, SQUEEZE, finish, measure

PHONE = "highpass=f=300,highpass=f=300"


def line(path: pathlib.Path) -> tuple:
    return measure(path, PHONE)[0], measure(path)[0], path.stem


def lift(job: str) -> str:
    animal, _, rest = job.partition(":")
    options = {key: float(value) for key, value in (part.split("=") for part in rest.split(",") if part)}
    segment = [options.get("start", 0), options["length"]] if "length" in options else None
    path = SOUNDS / f"{animal}.mp3"
    before = line(path)
    with tempfile.TemporaryDirectory() as folder:
        done = pathlib.Path(folder) / "done.mp3"
        finish(path, done, segment, highpass=int(options.get("cut", 30)), squeeze=options.get("squeeze", SQUEEZE))
        path.write_bytes(done.read_bytes())
    after = line(path)
    return f"{animal:20} phone {before[0]:6.1f} -> {after[0]:6.1f} LUFS   all {before[1]:6.1f} -> {after[1]:6.1f}"


def main() -> int:
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        if len(sys.argv) > 1:
            print("\n".join(pool.map(lift, sys.argv[1:])))
        else:
            for phone, loud, name in sorted(pool.map(line, sorted(SOUNDS.glob("*.mp3")))):
                print(f"{name:20} phone {phone:6.1f}   all {loud:6.1f} LUFS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
