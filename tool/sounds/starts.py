"""Looks after the start of the animal sounds: a tap must be heard at once.

    python tool/sounds/starts.py measure        # writes starts.json, read by test/sound_starts_test.dart
    python tool/sounds/starts.py cut dog cow    # cuts the wait in front of these sounds, then measures
    python tool/sounds/starts.py cut panda@0.4  # the sound begins after 0.4 s; what is before it is a click

Needs numpy and ffmpeg. A cut decodes and encodes the file again, so never
cut one twice: take the earlier file from git and cut that. After a cut the
animals must learn how their sounds move them: python scripts/art/stage_facts.py
"""

import json
import subprocess
import sys
import zlib
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SOUNDS = ROOT / 'assets/animal_sounds'
STARTS = Path(__file__).with_name('starts.json')
RATE = 44100
STEP = 441  # 10 ms

SILENCE = -45  # dB below full scale
QUIET = 30  # dB below the loud part of the same sound
LEAD = 0.010  # seconds kept in front of the sound, at least
GRID = 576  # samples; a cut between two blocks of the MP3 loses the least when encoded again
FADE = 0.010

# The files have 128 kbit/s. Encoded again at that rate the squirrel lost 16 dB
# below its own level, at 192 kbit/s 29. The encoder also turns the volume down
# on its own (LAME, 0.97 at this rate); that is taken back.
BIT_RATE = '192k'
GAIN = 1 / 0.97


def decode(path, channels=1):
    out = subprocess.run(
        ['ffmpeg', '-nostdin', '-v', 'error', '-i', str(path), '-map', '0:a:0', '-ac', str(channels), '-ar', str(RATE), '-f', 'f32le', '-'],
        capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32)


def levels(x):
    """The level of every 10 ms, in dB."""
    n = len(x) // STEP
    rms = np.sqrt(np.mean(x[:n * STEP].reshape(n, STEP) ** 2, axis=1))
    return 20 * np.log10(np.maximum(rms, 1e-6))


def loud(level):
    return np.percentile(level, 95)


def measure(path):
    """Seconds until the file is not silent, and until its sound is heard over its background."""
    x = decode(path)
    level = levels(x)
    return {
        'silent': round(float(np.argmax(np.abs(x) > 10 ** (SILENCE / 20))) / RATE, 3),
        'heard': round(float(np.argmax(level > loud(level) - QUIET)) * STEP / RATE, 2),
        'crc': zlib.crc32(path.read_bytes()),
    }


def begins(level, after=0.0):
    """Where the sound rises out of what is before it, in seconds."""
    i = first = int(after * RATE / STEP) + int(np.argmax(level[int(after * RATE / STEP):] > loud(level) - QUIET))
    before = level[max(0, first - 40):max(1, first - 4)]
    floor = max(np.median(before[before > -100]) + 6 if (before > -100).any() else -100, loud(level) - 40)
    while i > 0 and level[i - 1] > floor:
        i -= 1
    return i * STEP / RATE


def cut(name, after=0.0):
    path = SOUNDS / f'{name}.mp3'
    x = decode(path)
    start = max(0, int((begins(levels(x), after) - LEAD) * RATE) // GRID * GRID)
    new = path.with_suffix('.new.mp3')
    subprocess.run(
        ['ffmpeg', '-nostdin', '-v', 'error', '-y', '-i', str(path), '-map', '0:a:0',
         '-af', f'atrim=start_sample={start},asetpts=PTS-STARTPTS,afade=t=in:d={FADE},volume={GAIN:.5f}:precision=float',
         '-c:a', 'libmp3lame', '-b:a', BIT_RATE, str(new)], check=True)
    new.replace(path)
    return start / RATE


def main():
    if sys.argv[1:2] == ['cut']:
        for word in sys.argv[2:]:
            name, _, after = word.partition('@')
            print(f'{name}: {cut(name, float(after or 0)):.4f} s cut')
    elif sys.argv[1:] != ['measure']:
        sys.exit(__doc__)
    rows = {path.stem: measure(path) for path in sorted(SOUNDS.glob('*.mp3'))}
    STARTS.write_text('{\n' + ',\n'.join(f' "{k}": {json.dumps(v)}' for k, v in rows.items()) + '\n}\n', encoding='utf-8', newline='\n')
    late = {k: v for k, v in rows.items() if max(v['silent'], v['heard']) > 0.1}
    print(len(rows), 'sounds; later than 0.1 s:', late or 'none')


if __name__ == '__main__':
    main()
