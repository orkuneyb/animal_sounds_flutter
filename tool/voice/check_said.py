"""Checks the words to say against the text on the screen: check_said.py <language ...>

Written apart from numbers_said.py on purpose: this one reads the words back
into numbers. For every text with a digit each of these must hold on its own:

digits     no digit of any script is left
dash       no dash is left between two numbers, and each range says "to"
fraction   the values are the same, so a mark was not taken for thousands
thousands  the same the other way round
units      every unit is said in full, in the same order, no short form is left
lines      every line of the screen has its own sentence, no line break is left
"""
import re
import sys

import lines as script
import numbers_said

# The short form on the screen and how the word begins in full.
UNITS = {
    'tr': [('cm', 'santimetre'), ('kg', 'kilo'), ('km', 'kilometre'), ('metre|m', 'metre'),
           ('gram|g', 'gram'), (r'yıl\w*', 'yıl'), ('hafta', 'hafta'), ('litre', 'litre')],
    'en': [('cm', 'centimeter'), ('kg', 'kilo'), ('meters?|m', 'meter'), ('grams?|g', 'gram'),
           ('years?', 'year'), ('weeks?', 'week'), ('liters?', 'liter')],
    'de': [('cm', 'Zentimeter'), ('kg', 'Kilo'), ('Meter|m', 'Meter'), ('Gramm|g', 'Gramm'),
           ('Jahre?', 'Jahr'), ('Wochen', 'Wochen'), ('Liter', 'Liter')],
    'es': [('cm', 'centímetro'), ('kg', 'kilo'), ('metros?|m', 'metro'), ('gramos?|g', 'gramo'),
           ('años?', 'año'), ('semanas', 'semana'), ('litros', 'litro')],
    'pt': [('cm', 'centímetro'), ('kg', 'quilo'), ('metros?|m', 'metro'), ('gramas?|g', 'grama'),
           ('anos?', 'ano'), ('semanas', 'semana'), ('litros', 'litro')],
    'ru': [('см', 'сантиметр'), ('кг', 'килограмм'), (r'метр\w*|м', 'метр'), (r'грамма|г', 'грамм'),
           (r'лет|года?', '(?:лет|год)'), ('недель', 'недель'), ('литров', 'литр')],
    'ar': [('سم', 'سنتيمتر'), ('كغ', 'كيلوغرام'), ('أمتار|متراً|متر', '(?:أمتار|متر)'),
           ('غرام', 'غرام'), ('سنوات|سنة', '(?:سنوات|سن)'), ('أسابيع', 'أسابيع'), ('لتراً', 'لتر')],
    'hi': [('सेमी', 'सेंटीमीटर'), ('किलो', 'किलो'), ('मीटर', 'मीटर'), ('ग्राम', 'ग्राम'),
           ('साल', 'साल'), ('हफ़्ते', 'हफ़्ते'), ('लीटर', 'लीटर')],
}
# What stands for the dash of a range, and the word for a million on the screen.
BETWEEN = {'tr': r'\b(?:ile|ila|ya da|üç dört)\b', 'en': r'\b(?:to|or|and)\b', 'de': r'\b(?:bis|oder)\b',
           'es': r'\b(?:a|o|y)\b', 'pt': r'\b(?:a|ou|e)\b', 'ru': r'\b(?:до|или)\b',
           'ar': r'(?<!\w)(?:إلى|أو|و\w+)(?!\w)', 'hi': r'(?<!\w)(?:से|या)(?!\w)'}
MILLION = {'tr': 'milyon', 'en': 'million', 'de': 'Millionen', 'es': 'millones', 'pt': 'milhões',
           'ru': 'миллион', 'ar': 'مليون', 'hi': 'करोड़'}


def _turkish_values(said):
    """Every number in the words, in order."""
    small = dict(zip('sıfır bir iki üç dört beş altı yedi sekiz dokuz on yirmi otuz kırk elli '
                     'altmış yetmiş seksen doksan'.split(),
                     [*range(10), *range(10, 100, 10)]))
    found, words = [], re.findall(r'\w+|[^\w\s]', said.replace('İ', 'i').replace('I', 'ı').lower())
    i = 0
    while i < len(words):
        total = part = 0
        start, last = i, None
        while i < len(words):
            stem = re.sub(r'(?<=...)(?:[dt][ae]n|[ıiuü]n[ıiuü])$', '', words[i])
            if stem not in small and stem not in ('yüz', 'bin', 'milyon'):
                break
            if stem == 'yüz':
                part = (part or 1) * 100
            elif stem == 'bin':
                total += (part or 1) * 1000
                part = 0
            elif stem == 'milyon':
                total += part * 10 ** 6
                part = 0
            else:
                # "dört beş" are two numbers, "yirmi beş" is one.
                if last in small and not (small[last] >= 10 > small[stem] > 0):
                    break
                part += small[stem]
            last = stem
            i += 1
            if stem != words[i - 1]:
                break
        if i == start:
            if words[i] == 'yarım':
                found.append(.5)
            i += 1
            continue
        whole = total + part
        if i < len(words) and words[i] == 'buçuk':
            whole += .5
            i += 1
        elif i < len(words) and words[i] == 'virgül':
            digits, i = '', i + 1
            while i < len(words) and words[i] == 'sıfır':
                digits, i = digits + '0', i + 1
            rest = 0
            while i < len(words) and words[i] in small and (rest == 0 or rest % 10 == 0):
                rest, i = rest + small[words[i]], i + 1
            whole += float(f'0.{digits}{rest}')
        found.append(float(whole))
    return found


# Turkish is read back into numbers. For the others the words of each number are
# looked for in order; the words themselves are compared with those of Windows in
# test_numbers.py.
VALUES = {'tr': _turkish_values}
FORMS = ['', 'f', 'nom', 'nom f', *(f'{case}{unit}' for case in ('', 'nom ')
                    for unit in ('cm', 'm', 'kg', 'g', 'year', 'week', 'litre')),
         *(f'~{unit}' for unit in ('cm', 'm', 'kg', 'g', 'year', 'week'))]


# Sentences that bend a number in a way number_words.py does not know. Their
# numbers were compared with the screen by hand; a new one must be, too.
BY_HAND = {
    'de': ['quiz_description', 'result_correct_answers-1'],
    'es': ['quiz_description'],
    'tr': ['result_correct_answers-0', 'result_correct_answers-2', 'result_correct_answers-3',
           'result_correct_answers-4'],
    'ar': ['result_correct_answers-1', 'result_correct_answers-2',
           'result_success_rate-20', 'result_success_rate-40', 'result_success_rate-60',
           'result_success_rate-80', 'lion_fun_fact_2', 'elephant_fun_fact_2', 'elephant_fun_fact_3', 'cat_fun_fact_3',
           'giraffe_fun_fact_1', 'bee_fun_fact_1', 'bee_fun_fact_3', 'koala_fun_fact_3',
           'animal_facts-bee_fact2', 'ladybug_weight'],
    'hi': ['camel_fun_fact_2', 'nightingale_fun_fact_2', 'result_success_rate-100'],
}


def _spelled(language, shown, said):
    """Whether every number stands in the words, in the order of the screen."""
    at, said = 0, said.lower()
    for found in re.findall(numbers_said.number(language), shown):
        ways = set()
        for form in FORMS:
            try:
                ways.add(numbers_said.say(language, found, form).lower())
            except KeyError:
                pass
        places = [(m.end(), -m.start()) for way in ways
                  for m in re.finditer(rf'(?<!\w){re.escape(way)}(?!(?!mal|fach)\w)', said[at:])]
        if not places:
            return False
        # The first place, and there the longest way to say it.
        first = max(start for _, start in places)
        at += max(end for end, start in places if start == first)
    return True


def _within(wanted, found):
    """Whether [wanted] stands in [found] in this order."""
    rest = iter(found)
    return all(any(abs(x - y) < 1e-9 for y in rest) for x in wanted)


def faults(language, shown, said):
    number = numbers_said.number(language)
    values = [numbers_said.value(language, m[1]) * (10 ** 6 if m[2] else 1)
              for m in re.finditer(rf'({number})(\s*{MILLION[language]})?', shown)]
    wrong = []
    if re.search(r'\d', said):
        wrong.append('digits')
    ranges = re.findall(rf'{number}\s*(?:\w+\s*)?[-–—]\s*(?={number})', shown)
    # Russian writes a long dash between subject and noun.
    if re.search(r'\w\s*–\s*\w|\s-\s' + ('' if language == 'ru' else r'|\w\s*—\s*\w'), said) or \
            len(re.findall(BETWEEN[language], said)) < len(ranges):
        wrong.append('dash')
    if language not in VALUES:
        if not _spelled(language, shown, said):
            wrong.append('values')
        heard = values
    else:
        heard = VALUES[language](said)
    if not _within(values, heard):
        fractions = [x for x in values if x % 1]
        large = [x for x in values if x >= 1000]
        if fractions and not _within(fractions, heard):
            wrong.append('fraction')
        if large and not _within(large, heard):
            wrong.append('thousands')
        if not wrong:
            wrong.append('values')
    seen, spoken = [], []
    for short, full in UNITS[language]:
        for m in re.finditer(rf'(?<=\d)\s*(?:{short})(?!\w)', shown):
            seen.append((m.start(), full))
        for m in re.finditer(rf'(?<!\w){full}\w*', said):
            spoken.append((m.start(), full))
    order = iter(x for _, x in sorted(spoken))
    if not all(any(x == y for y in order) for _, x in sorted(seen)) or \
            re.search(r'\b(?:cm|kg|km|mm|m|g|l|hz|psi)\b|[%°]', said.lower()):
        wrong.append('units')
    if '\n' in said or len(re.findall(r'[.!?।؟](?:\s|$)', said)) < shown.count('\n') + 1:
        wrong.append('lines')
    return wrong


def main(languages):
    bad = 0
    for language in languages:
        texts = [x for x in script.lines(language) if re.search(r'\d', x[1])]
        for key, shown, said, _, _ in texts:
            wrong = [x for x in faults(language, shown, said)
                     if x != 'values' or key not in BY_HAND.get(language, [])]
            if wrong:
                bad += 1
                print(f'  {key} {wrong} | {shown!r} | {said}')
        others = [x[0] for x in script.lines(language)
                  if '\n' in x[2] or not re.search(r'\d', x[1]) and script.stumbles(x[2])]
        print(language, len(texts), 'texts with numbers checked;', 'look at', others)
    return bad


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    sys.exit(1 if main(sys.argv[1:]) else 0)
