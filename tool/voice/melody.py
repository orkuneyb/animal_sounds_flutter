"""The tone of short clips: how high, how wide, how loud at its end.

A name should be called, not read from a list. What can be measured of that is
whether the tone moves and whether one name is much higher than the others.
Whether it sounds alive only a person can say. melody.py <language> [folder]
"""
import json
import sys

import numpy as np

import lines as script
from audio import RAW, load


def tone(sound):
    """(middle in Hz, range in semitones, voiced seconds) of 16000 a second."""
    import librosa
    sound = np.pad(sound, 3200)
    f, _, sure = librosa.pyin(sound, fmin=140, fmax=700, sr=16000, frame_length=1024,
                              hop_length=80, resolution=.2, switch_prob=.05)
    level = librosa.feature.rms(y=sound, frame_length=1024, hop_length=80)[0][:len(f)]
    on = (level > level.max() * .15) & np.isfinite(f)
    if on.sum() < 12:
        # Whispered or creaky: the strongest repeat of each loud part.
        f = librosa.yin(sound, fmin=140, fmax=700, sr=16000, frame_length=1024, hop_length=80)[:len(level)]
        on = level[:len(f)] > level.max() * .35
    steps = 12 * np.log2(f[on] / 100)
    return (round(float(np.median(f[on]))),
            round(float(np.percentile(steps, 92) - np.percentile(steps, 8)), 1),
            round(float(on.sum() / 200), 2))


def main(language, folder='clips'):
    found = {}
    for line in script.lines(language):
        file = RAW / language / folder / f'{line[0]}.wav'
        if line[4] == 'name' and file.exists():
            sound = load(file, 16000)
            found[line[0]] = (*tone(sound), round(len(sound) / 16000, 2), line[2])
    middle = [v[0] for v in found.values()]
    print('middle, Hz', np.percentile(middle, [5, 25, 50, 75, 95]).round(),
          'range, semitones', np.percentile([v[1] for v in found.values()], [5, 25, 50, 75, 95]))
    usual = np.median(middle)
    for name, (hz, wide, _, seconds, said) in sorted(found.items(), key=lambda x: x[1][0]):
        if wide < 2.5 or abs(12 * np.log2(hz / usual)) > 6:
            print(f'  {name} {hz} Hz, {wide} semitones, {seconds} s | {said}')
    (RAW / language / 'melody.json').write_text(json.dumps(found, ensure_ascii=False), encoding='utf-8')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main(*sys.argv[1:])
