"""Listens to every clip on its own and says which ones a person should hear.

check.py <language> [id ...]

What it can tell: whether the words are there (Whisper writes down what it
hears, compared with the text on the screen and the words to say), whether the
clip begins and ends in silence, its length for its letters, and its level.
What it cannot tell: whether a word is said the way people say it, and whether
the voice sounds lively. Nobody has heard a clip that stands here as good.

Writes <raw>/<language>/check.json.
"""
import difflib
import json
import re
import sys

import numpy as np

import check_said
import lines as script
import numbers_said
from audio import RATE, RAW, Ears, envelope, letters, load
from cut import LEVEL

# Whisper writes numbers and units in the short way; said is the long one.
UNITS = {
    'tr': {'km': 'kilometre', 'cm': 'santimetre', 'm': 'metre', 'kg': 'kilo', 'gr': 'gram', 'g': 'gram'},
}


def in_words(language, heard):
    """What was heard, its numbers and units in words."""
    if not re.search(r'\d', heard):
        return heard
    # "%85" is said the other way round in no language but Turkish.
    heard = re.sub(r'%\s*(?=\d)', 'yüzde ' if language == 'tr' else '', heard)
    for short, full in UNITS.get(language, {}).items():
        heard = re.sub(rf"(?<=\d)\s*{short}(?!\w)", f' {full}', heard)
    return re.sub(numbers_said.number(language),
                  lambda m: numbers_said.say(language, m[0]), heard)


def alike(a, b):
    return difflib.SequenceMatcher(None, letters(a), letters(b), autojunk=False).ratio()


def main(language, wanted):
    folder = RAW / language
    every = [x for x in script.lines(language)
             if (folder / f'clips/{x[0]}.wav').exists() and (not wanted or x[0] in wanted)]
    sounds = [load(folder / f'clips/{x[0]}.wav') for x in every]
    ears = Ears()
    # Silence around it: Whisper mishears a word that begins at once, and one
    # that is said three times over even more.
    rest = np.zeros(8000, '<f4')
    heard = ears.texts(
        [np.concatenate([rest, load(folder / f'clips/{x[0]}.wav', 16000), rest]) for x in every],
        language)
    rates = [len(x) / RATE / max(1, len(letters(line[2]))) for x, line in zip(sounds, every)
             if len(letters(line[2])) > 12]
    usual = float(np.median(rates))
    result = {}
    for line, x, h in zip(every, sounds, heard):
        name, shown, said, _, kind = line
        size, took = len(letters(said)), len(x) / RATE
        words = in_words(language, h) if language in UNITS else h
        found = max(alike(words, said), alike(h, shown))
        level = envelope(x)
        top = np.percentile(level, 95)
        rms = np.sqrt((x ** 2).mean())
        voiced = 20 * np.log10(np.sqrt((x[np.abs(x) > rms * .3] ** 2).mean()))
        why = []
        if found < (.85 if size > 12 else .75):
            why.append('words')
        # The numbers, read back from what was heard, must be the ones to say.
        read = check_said.VALUES.get(language)
        if read and re.search(r'\d', shown) and read(words) != read(said):
            why.append('numbers')
        if level[:3].max() > top * .06 or level[-6:].max() > top * .06:
            why.append('edge')
        if size > 12 and not .6 < took / size / usual < 1.75 or size <= 12 and not .35 < took < .5 + size * .13:
            why.append('length')
        if abs(voiced - LEVEL) > 1.5:
            why.append('level')
        result[name] = {'heard': h, 'found': round(found, 2), 'seconds': round(took, 2),
                        'level': round(float(voiced), 1), 'why': why, 'said': said, 'kind': kind}
    file = folder / 'check.json'
    before = json.loads(file.read_text(encoding='utf-8')) if file.exists() else {}
    before.update(result)
    file.write_text(json.dumps(before, ensure_ascii=False, indent=1), encoding='utf-8')
    bad = {k: v for k, v in result.items() if v['why']}
    print(language, len(result), 'clips,', len(bad), 'to look at; usual',
          round(1 / usual, 1), 'letters a second; level',
          np.round(np.percentile([v['level'] for v in result.values()], [0, 5, 50, 95, 100]), 1))
    for k, v in bad.items():
        print(f"  {k} {v['why']} {v['found']} {v['seconds']} s | {v['said']} | {v['heard']}")


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main(sys.argv[1], sys.argv[2:])
