"""What the app reads aloud, one entry for every different text of a language.

The app looks a recording up by the text it is about to read. Where a voice
would stumble over that text (digits, units, short forms) the words to say
stand in spoken/<language>.json, those of the measures come from the sentences in
measures/<language>.json; the text on the screen stays as it is.
"""
import json
import pathlib
import re

import numbers_said

ROOT = pathlib.Path(__file__).resolve().parents[2]
LOCALES = {
    'tr': 'tr-TR', 'en': 'en-US', 'de': 'de-DE', 'es': 'es-ES',
    'pt': 'pt-BR', 'ru': 'ru-RU', 'ar': 'ar-SA', 'hi': 'hi-IN',
}
OTHERS = [
    'quiz_completed', 'achievement_great_job', 'game_compare_desc',
    'quiz_description', 'sound_guess_description', 'movement_sound',
    'sound_coming_soon',
]
QUESTIONS = 5
# The rows below "More" on the page of an animal.
DETAILS = ['desc', 'size', 'weight', 'lifespan', 'habitat', 'diet']

# Digits of any script, signs, quotes, units and a dash inside a word.
_STUMBLE = re.compile(
    r"\d|[%°/()\"‘“”«»*]|\B'|'\B|(?<=\w)-(?=\w)"
    r"|\b(?:km|kg|cm|mm|m|g|l|hz|psi|mph)\b")


def stumbles(say):
    """Whether a voice may read [say] in another way than meant."""
    words = re.findall(r'\w+', say)
    return bool(_STUMBLE.search(say.lower())) or any(
        word.isupper() and (len(word) > 1 or word in 'VX') for word in words)


def _flat(tree, path=''):
    for key, value in tree.items():
        if isinstance(value, dict):
            yield from _flat(value, f'{path}{key}.')
        else:
            yield path + key, value


def texts(language):
    file = ROOT / f'assets/translations/{LOCALES[language]}.json'
    return dict(_flat(json.loads(file.read_text(encoding='utf-8'))))


def details(language):
    """Whether the rows below "More" are recorded, too."""
    return (ROOT / f'tool/voice/measures/{language}.json').exists()


def lines(language):
    """[(id, text on the screen, words to say, kind)], every text once."""
    text = texts(language)
    names = [key[:-11] for key in text if re.fullmatch(r'[a-z_]+_fun_fact_1', key)]
    source = (ROOT / 'lib/repositories/quiz_repository.dart').read_text(encoding='utf-8')
    quiz = sorted(set(re.findall(r'"([a-z_]+\.[a-z_0-9]+)"\.tr\(\)', source)))
    said_file = ROOT / f'tool/voice/spoken/{language}.json'
    said = json.loads(said_file.read_text(encoding='utf-8')) if said_file.exists() else {}
    found, order = {}, []

    def add(key, shown, kind, say=None):
        if shown in found:
            found[shown][3].append(key)
            return
        say = said.get(key) or say or shown.strip()
        if kind == 'name':
            say = say.rstrip('.!') + '!'
            if language == 'es':
                say = '¡' + say.lstrip('¡')
        elif say[-1] not in '.!?।؟':
            say += '।' if language == 'hi' else '.'
        entry = [key.replace('.', '-'), shown, say, [key], kind]
        found[shown] = entry
        order.append(entry)

    for name in names:
        add(name, text[name], 'name')
        for i in (1, 2, 3):
            add(f'{name}_fun_fact_{i}', text[f'{name}_fun_fact_{i}'], 'fact')
    for label, start in (('info_lives', 'home_'), ('info_eats', 'food_'), ('info_size', 'size_')):
        for key in text:
            if key.startswith(start):
                add(f'{label}+{key}', f'{text[label]}: {text[key]}', 'label',
                    f'{text[label]}? {text[key]}!')
    for key in quiz:
        add(key, text[key], 'name' if key.startswith('animal_names.') else 'quiz')
    for key in OTHERS:
        add(key, text[key], 'other')
    # A quiz has five questions, so its end has six sentences of each kind.
    for right in range(QUESTIONS + 1):
        rate = right * 100 // QUESTIONS
        add(f'result_correct_answers-{right}',
            text['result_correct_answers'].format(count=right, total=QUESTIONS), 'other')
        add(f'result_success_rate-{rate}',
            text['result_success_rate'].format(percent=rate), 'other')
    for name in names if details(language) else []:
        for row in DETAILS:
            shown = text[f'{name}_{row}']
            # Quotes are not heard.
            add(f'{name}_{row}', shown, 'detail',
                numbers_said.sentence(language, shown) if re.search(r'\d', shown)
                else re.sub(r"(?<!\w)'|'(?!\w)", '', shown))
    return order


if __name__ == '__main__':
    import sys
    sys.stdout.reconfigure(encoding='utf-8')
    for language in sys.argv[1:] or ['tr']:
        all_lines = lines(language)
        print(language, len(all_lines), 'texts', sum(len(x[1]) for x in all_lines),
              'letters shown', sum(len(x[2]) + 2 for x in all_lines), 'to say')
        for key, shown, say, keys, kind in all_lines:
            if stumbles(say):
                print('  look at', key, '|', say)
