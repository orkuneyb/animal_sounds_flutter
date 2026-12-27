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
from unicodedata import normalize

import numpy as np

import check_said
import lines as script
import number_words
import numbers_said
from audio import RATE, RAW, Ears, envelope, letters, load
from cut import LEVEL

# Whisper writes numbers and units in the short way; said is the long one.
# Said between the parts of a number, and in every other sentence.
SMALL_WORDS = {'en': ['and'], 'es': ['y'], 'pt': ['e'], 'de': ['und']}
# How Whisper spells Hindi number words by ear. None of these is another number.
HEARD_AS = {'hi': {
    'डेढ़': 'डेड़ डेड', 'ढाई': 'धाई', 'साढ़े': 'साड़े', 'दशमलव': 'दश्मलव', 'पाँच': 'पांच',
    'छह': 'छे च्छे चह छा', 'सात': 'साथ', 'ग्यारह': 'ग्यारा', 'बारह': 'बारा',
    'पंद्रह': 'पंद्र पंदरा', 'पच्चीस': 'पचीस', 'साठ': 'साट', 'छिहत्तर': 'चिहत्तर',
    'अस्सी': 'असी', 'हज़ार': 'हजार', 'लाख': 'लाक'}}
PERCENT = {'en': 'percent', 'de': 'Prozent', 'es': 'por ciento', 'pt': 'por cento',
           'ru': 'процентов', 'ar': 'بالمئة', 'hi': 'प्रतिशत'}
UNITS = {
    'en': {'kg': 'kilos', 'cm': 'centimeters', 'm': 'meters', 'g': 'grams', 'km': 'kilometers'},
    'de': {'kg': 'Kilo', 'cm': 'Zentimeter', 'm': 'Meter', 'g': 'Gramm', 'km': 'Kilometer'},
    'es': {'kg': 'kilos', 'cm': 'centímetros', 'm': 'metros', 'g': 'gramos', 'km': 'kilómetros'},
    'pt': {'kg': 'quilos', 'cm': 'centímetros', 'm': 'metros', 'g': 'gramas', 'km': 'quilômetros'},
    'ru': {'кг': 'килограммов', 'см': 'сантиметров', 'м': 'метров', 'г': 'граммов', 'км': 'километров'},
    'ar': {'كم': 'كيلومتراً', 'سم': 'سنتيمتراً', 'كغ': 'كيلوغراماً', 'كجم': 'كيلوغراماً'},
    'hi': {'किमी': 'किलोमीटर', 'सेमी': 'सेंटीमीटर', 'किग्रा': 'किलो'},
    'tr': {'km': 'kilometre', 'cm': 'santimetre', 'm': 'metre', 'kg': 'kilo', 'gr': 'gram', 'g': 'gram'},
}


def in_words(language, heard):
    """What was heard, its numbers and units in words."""
    heard = re.sub(r'(\d+) ?(?:1[⁄/]2|½)', lambda m: m[1] + numbers_said.rules(language)['decimal'][0] + '5', heard)
    if not re.search(r'\d', heard):
        return heard
    # "%85" is said the other way round in no language but Turkish.
    heard = re.sub(r'%\s*(?=\d)', 'yüzde ' if language == 'tr' else '', heard)
    heard = re.sub(r'(?<=\d)\s*%', ' ' + PERCENT.get(language, ''), heard)
    for short, full in UNITS.get(language, {}).items():
        heard = re.sub(rf"(?<=\d)\s*{short}(?!\w)", f' {full}', heard)
    return re.sub(numbers_said.number(language),
                  lambda m: numbers_said.say(language, m[0]), heard)


def _atoms(language, known={}):
    """{word: number} for every number that is one word, in every form it takes,
    and the words between a number and its fraction for themselves."""
    if language not in known:
        words = {}
        say = number_words.LANGUAGES[language]
        for form in ('', 'f', 'm', 'n', 'nom'):
            for n in [*range(1001), *range(2000, 10 ** 4, 1000), 10 ** 4, 10 ** 5, 10 ** 6]:
                try:
                    said = say(n, '', form).lower().split()
                except (KeyError, IndexError):
                    continue
                if len(said) == 1:
                    words.setdefault(said[0], n)
                elif n >= 1000 and n % 1000 == 0:
                    words.setdefault(said[-1], 10 ** 6 if n == 10 ** 6 else 1000)
            for rest in ('5', '7'):
                for n in (0, 1, 2, 7):
                    try:
                        said = say(n, rest, form).lower().split()
                    except (KeyError, IndexError):
                        continue
                    for word in said:
                        if len(word) > 1:
                            words.setdefault(word, word)
        for word in SMALL_WORDS.get(language, ()):
            words.pop(word, None)
        for word, spellings in HEARD_AS.get(language, {}).items():
            for spelling in spellings.split():
                words.setdefault(spelling, words[word])
        known[language] = {normalize('NFC', w): n for w, n in words.items()}
    return known[language]


def numbers(language, text):
    """The numbers in the words of [text], one after the other."""
    words = _atoms(language)
    if language == 'hi':
        # A hundred with and without its one; Whisper also parts centimetres.
        text = re.sub('(?:एक )?सौ ?', 'सौ ', text).replace('ी मीटर', 'ीमीटर').replace('ो मीटर', 'ोमीटर')
        words = {**words, 'सौ': 100}
    return [words[w] for w in re.findall(r'[^\W\d_]+(?:[-\u0300-\u036f\u0900-\u0963\u0966-\u097f]*[^\W\d_]*)*',
                                         normalize('NFC', text.lower().replace('-', ' '))) if w in words]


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
        words = in_words(language, h)
        found = max(alike(words, said), alike(h, shown))
        level = envelope(x)
        top = np.percentile(level, 95)
        rms = np.sqrt((x ** 2).mean())
        voiced = 20 * np.log10(np.sqrt((x[np.abs(x) > rms * .3] ** 2).mean()))
        why = []
        if found < (.85 if size > 12 else .75):
            why.append('words')
        # The numbers, read back from what was heard, must be the ones to say.
        read = check_said.VALUES.get(language, lambda text: numbers(language, text))
        if re.search(r'\d', shown) and read(words) != read(said):
            why.append('numbers')
        if level[:3].max() > top * .06 or level[-6:].max() > top * .06:
            why.append('edge')
        # Below .72 the voice had left out a sentence.
        if size > 12 and not .72 < took / size / usual < 1.75 or size <= 12 and not .35 < took < .5 + size * .13:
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
