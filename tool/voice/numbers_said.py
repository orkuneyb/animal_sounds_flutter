"""What to say for a text with numbers.

measures/<language>.json knows which mark stands before a fraction and which one
only parts the thousands: that comes from the language, never from the text. It
also holds the sentence for every kind of line, with # for each number. {0} is
the first number alone, {1:cm} the second one together with its unit. Arabic is
written with two sets of digits, so it has two marks for each purpose.
"""
import json
import pathlib
import re

import number_words

HERE = pathlib.Path(__file__).parent
_rules = {}


def rules(language):
    if language not in _rules:
        file = HERE / f'measures/{language}.json'
        _rules[language] = json.loads(file.read_text(encoding='utf-8'))
    return _rules[language]


def number(language):
    """How a number looks in this language, thousands and fraction included."""
    rule = rules(language)
    group = r'\d{2,3}' if language == 'hi' else r'\d{3}'
    whole = rf"\d{{1,3}}(?:[{re.escape(rule['thousands'])}]{group})+(?!\d)|\d+"
    return rf"(?:{whole})(?:[{re.escape(rule['decimal'])}]\d+)?"


def parted(language, shown):
    """('1200', '5') of '1.200,5' where the comma stands before the fraction."""
    rule = rules(language)
    whole, rest = (re.split(f"[{re.escape(rule['decimal'])}]", shown) + [''])[:2]
    for mark in rule['thousands']:
        whole = whole.replace(mark, '')
    if not whole.isdigit() or rest and not rest.isdigit():
        raise ValueError(f'{language}: not a number: {shown!r}')
    # Digits of any script.
    return str(int(whole)), ''.join(str(int(d)) for d in rest)


def value(language, shown):
    whole, rest = parted(language, shown)
    return float(f'{whole}.{rest or 0}')


def say(language, shown, form=''):
    whole, rest = parted(language, shown)
    return number_words.LANGUAGES[language](int(whole), rest, form)


class _Number:
    def __init__(self, language, shown):
        self.how = (language, shown)

    def __format__(self, form):
        return say(*self.how, form)


def kind_of(language, line):
    """The line with # for its numbers, its dashes written in one way."""
    line = re.sub(r'\s*[–-]\s*(?=\d)', '-', line.strip())
    return re.sub(number(language), '#', line)


def sentence(language, shown):
    """What to say, line by line, or None if one of the lines is of a kind that
    has no sentence in this language."""
    said = []
    for line in shown.split('\n'):
        template = rules(language)['lines'].get(kind_of(language, line))
        if template is None:
            return None
        found = re.findall(number(language), line)
        text = template.format(*[_Number(language, x) for x in found])
        first = 'İ' if language == 'tr' and text[0] == 'i' else text[0].upper()
        said.append(first + text[1:])
    return ' '.join(said)
