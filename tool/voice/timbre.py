"""Whether names that were read again stand out among the others.

timbre.py <language>
Every name gets a place by the colour of the voice (mean shape of its spectrum),
its height and its speed. The names of the long readings say how far apart names
usually are: words differ, too. A name read again that lies further out than 95
of 100 of those is named here. It is a measure: whether it bothers anybody only
an ear can tell.
"""
import json
import sys

import numpy as np

import lines as script
from audio import RAW, letters, load
from melody import tone


def place(sound, said):
    import librosa
    level = librosa.feature.rms(y=sound, frame_length=512, hop_length=160)[0]
    shape = librosa.feature.mfcc(y=sound, sr=16000, n_mfcc=9, n_fft=512, hop_length=160)[1:]
    on = level[:shape.shape[1]] > level.max() * .2
    speed = len(letters(said)) / (len(sound) / 16000)
    return [*shape[:, on].mean(1), 12 * np.log2(tone(sound)[0] / 350), 12 * np.log2(speed / 10)]


def usual(language, but=()):
    """(how far out a sound stands, the limit 95 of 100 stay within), learned from
    the names of the long readings; [but] these were read again."""
    folder = RAW / language
    names = [x for x in script.lines(language) if x[4] == 'name' and x[0] not in but
             and (folder / f'clips/{x[0]}.wav').exists()]
    at = np.array([place(load(folder / f'clips/{x[0]}.wav', 16000), x[2]) for x in names])
    middle = np.median(at, 0)
    # Shrunk a little: there are only a hundred names to learn the spread from.
    cov = np.cov((at - middle).T)
    inverse = np.linalg.inv(.9 * cov + .1 * np.diag(np.diag(cov)))

    def out(sound, said):
        v = np.array(place(sound, said)) - middle
        return float(np.sqrt(v @ inverse @ v))

    return out, float(np.percentile([out_of(v, middle, inverse) for v in at], 95))


def out_of(v, middle, inverse):
    return float(np.sqrt((v - middle) @ inverse @ (v - middle)))


def main(language):
    folder = RAW / language
    line = {x[0]: x for x in script.lines(language) if x[4] == 'name'}
    takes = json.loads((folder / 'takes.json').read_text(encoding='utf-8'))
    again = {n for n, t in takes.items() if n in line and t['file'] != n}
    out, limit = usual(language, again)
    far = {n: out(load(folder / f'clips/{n}.wav', 16000), line[n][2]) for n in again}
    print(f'95 of 100 names of the long readings within {limit:.2f}; {len(again)} read again:',
          f'middle {np.median(list(far.values())):.2f},',
          f'{sum(x > limit for x in far.values())} outside')
    for name, x in sorted(far.items(), key=lambda i: -i[1])[:14]:
        print(f"{'!' if x > limit else ' '} {name} {x:.2f} | {line[name][2]} <- {takes[name]['file']}")


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main(sys.argv[1])
