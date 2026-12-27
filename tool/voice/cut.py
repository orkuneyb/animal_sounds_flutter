"""Cuts the long readings of a language into its lines: cut.py <language> [batch ...]

Every pause of a reading is a possible cut. The words heard in it say about
where a line ends; of the ordered sets of pauses the one is taken that is near
those places, prefers long pauses and gives each line a length that fits its
letters. Each clip is cut to the voice, faded at both ends and written to
<raw>/<language>/clips/<id>.wav, all at one level.
"""
import difflib
import json
import sys

import numpy as np

import lines as script
from audio import RATE, RAW, Ears, envelope, letters, load, rests, save

# As a share of the loud parts. The breath of an f or an s lies 30 dB below the
# voice, a rest 60: what is trimmed off must be a rest.
SILENT = .004
BEFORE, AFTER = .04, .08
LEVEL = -15.0


def cuts_of(sound, said, words):
    """len(said) + 1 times in seconds, and what was found of each line."""
    want = [(c, k) for k, text in enumerate(said) for c in letters(text)]
    have = [(c, j) for j, word in enumerate(words) for c in letters(word[0])]
    match = difflib.SequenceMatcher(None, [c for c, _ in want], [c for c, _ in have], autojunk=False)
    hits = [[] for _ in said]
    for m in match.get_matching_blocks():
        for q in range(m.size):
            hits[want[m.a + q][1]].append(have[m.b + q][1])
    sizes = [max(1, len(letters(text))) for text in said]
    first = [words[min(h)][1] if h else None for h in hits]
    last = [words[max(h)][2] if h else None for h in hits]

    share = [len(h) / n for h, n in zip(hits, sizes)]

    level = envelope(sound)
    gaps = rests(sound)
    # Two lines with hardly a breath between them: the quietest moment there.
    for a, b in zip(last, first[1:]):
        if a is None or b is None or b < a - .1 or b - a > 1:
            continue
        low, high = int((a - .12) * 200), int((b + .12) * 200)
        if not any(x < b + .5 and y > a - .5 for x, y in gaps):
            soft = np.convolve(level[low:high], np.ones(8) / 8, 'same')[4:-4]
            at = (low + 4 + int(np.argmin(soft))) / 200
            gaps.append((at - .01, at + .01))
    gaps.sort()
    end = len(level) / 200
    if gaps[0][0] > 0:
        gaps.insert(0, (0.0, 0.0))
    if gaps[-1][1] < end - .02:
        gaps.append((end, end))

    known = [(b - a, n) for a, b, n in zip(first, last, sizes) if a is not None and b > a and n > 12]
    rate = float(np.median([d / n for d, n in known]))
    count, places = len(said), len(gaps)
    best = np.full((count + 1, places), 1e9)
    back = np.zeros((count + 1, places), int)
    best[0, 0] = 0
    for k in range(count):
        length = .22 + rate * sizes[k]
        near = None
        if k < count - 1 and last[k] is not None and first[k + 1] is not None:
            near = (last[k] + first[k + 1]) / 2
            # Where both lines were heard well and there is a rest between them,
            # the words say it for certain. In one breath they only guess.
            sure = min(share[k], share[k + 1]) > .7 and first[k + 1] - last[k] > .15
            weight = 3 if sure else .8
        for j in range(k + 1, places):
            if k == count - 1 and j != places - 1:
                continue
            cost = 0.0 if k == count - 1 else -1.6 * min(gaps[j][1] - gaps[j][0], .7)
            if near is not None:
                cost += min(1.9 * weight, weight * max(0, gaps[j][0] - near, near - gaps[j][1]))
            for i in range(max(k, j - 18), j):
                if best[k, i] >= 1e9:
                    continue
                took = gaps[j][0] - gaps[i][1]
                value = best[k, i] + cost + 1.1 * abs(np.log(max(took, .05) / length))
                if value < best[k + 1, j]:
                    best[k + 1, j] = value
                    back[k + 1, j] = i
    cuts, j = [0.0] * (count + 1), places - 1
    for k in range(count, -1, -1):
        cuts[k] = sum(gaps[j]) / 2
        j = back[k, j]
    cuts[0], cuts[-1] = 0.0, len(sound) / RATE
    return cuts, share


def trimmed(sound, loud):
    """Only the voice, with a breath of silence and without a click."""
    level = envelope(sound)
    on = np.nonzero(level > loud * SILENT)[0]
    hop = RATE // 200
    a = max(0, on[0] * hop - int(BEFORE * RATE))
    b = min(len(sound), (on[-1] + 1) * hop + int(AFTER * RATE))
    clip = sound[a:b].copy()
    clip -= clip.mean()
    fade_in, fade_out = int(.008 * RATE), int(.05 * RATE)
    clip[:fade_in] *= np.linspace(0, 1, fade_in)
    clip[-fade_out:] *= np.linspace(1, 0, fade_out) ** 2
    return clip


def called(clip):
    """A name without the breath before it: it is to be heard at the tap.

    The breath is a soft sound of less than half a second, then a rest."""
    level = envelope(clip)
    quiet = level < np.percentile(level, 95) * .03
    voice = np.nonzero(~quiet)[0]
    start = voice[0]
    while start < voice[-1] and not quiet[start:start + 18].all():
        start += 1
    if start == voice[-1] or start - voice[0] > 90:
        return clip
    hop = RATE // 200
    after = start + int(np.argmin(quiet[start:]))
    before = np.sqrt((clip[:start * hop] ** 2).mean())
    if before * 6 > np.sqrt((clip[after * hop:] ** 2).mean()):
        return clip
    clip = clip[max(0, after * hop - int(BEFORE * RATE)):].copy()
    fade = int(.008 * RATE)
    clip[:fade] *= np.linspace(0, 1, fade)
    return clip


def levelled(clip):
    """The voiced part at [LEVEL] dB, no peak above -1.5 dB."""
    rms = np.sqrt((clip ** 2).mean())
    voiced = clip[np.abs(clip) > rms * .3]
    gain = 10 ** (LEVEL / 20) / np.sqrt((voiced ** 2).mean())
    clip = clip * gain
    top = 10 ** (-1.5 / 20)
    # A soft knee only for what stands out.
    over = np.abs(clip) > top * .8
    clip[over] = np.sign(clip[over]) * (
        top * .8 + top * .2 * np.tanh((np.abs(clip[over]) - top * .8) / (top * .2)))
    return clip


def main(language, wanted):
    folder = RAW / language
    line = {x[0]: x for x in script.lines(language)}
    ears = Ears()
    for file in sorted(folder.glob('batch-*.json')):
        reading = file.with_suffix('.mp3')
        if not reading.exists() or wanted and file.stem.split('-')[1] not in wanted:
            continue
        ids = json.loads(file.read_text(encoding='utf-8'))
        said = file.with_suffix('.txt').read_text(encoding='utf-8').split('\n\n')
        assert len(ids) == len(said)
        words = ears.words(reading, language)
        file.with_suffix('.words').write_text(
            json.dumps(words, ensure_ascii=False), encoding='utf-8')
        sound = load(reading)
        loud = np.percentile(envelope(sound), 95)
        cuts, share = cuts_of(sound, said, words)
        odd = []
        for k, (name, text) in enumerate(zip(ids, said)):
            clip = trimmed(sound[int(cuts[k] * RATE):int(cuts[k + 1] * RATE)], loud)
            clip = levelled(called(clip) if line[name][4] == 'name' else clip)
            save(clip, folder / f'clips/{name}.wav')
            took, size = len(clip) / RATE, max(1, len(letters(text)))
            if share[k] < .72 or took < .3 or size > 5 and not .035 < took / size < .16 or size <= 5 and took > 1.4:
                odd.append(f'{name} {took:.2f} s, {share[k]:.0%} found: {text}')
        print(file.stem, len(ids), 'clips,', len(odd), 'to look at', *odd, sep='\n   ')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main(sys.argv[1], sys.argv[2:])
