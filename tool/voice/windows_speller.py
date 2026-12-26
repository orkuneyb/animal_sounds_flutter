"""Numbers in words as Windows spells them, to compare ours with.

Windows brings ICU along (icu.dll, since Windows 10), whose rules were written
by people who speak these languages. It has no units and no "half".
"""
import ctypes
import re

SPELLOUT, RULESET = 5, 6
LOCALES = {'pt': 'pt_BR'}
RULES = {
    ('de', ''): '%spellout-numbering',
    ('es', 'f'): '%spellout-cardinal-feminine',
    ('pt', 'f'): '%spellout-cardinal-feminine',
    ('ru', ''): '%spellout-cardinal-masculine-genitive',
    ('ru', 'nom'): '%spellout-cardinal-masculine',
    ('ru', 'nom f'): '%spellout-cardinal-feminine',
    ('ar', ''): '%spellout-cardinal-masculine',
}


def speller(language, form=''):
    """A function from a number to its words, or None without icu.dll."""
    try:
        icu = ctypes.WinDLL('icu.dll')
    except (AttributeError, OSError):
        return None
    icu.unum_open.restype = ctypes.c_void_p
    error = ctypes.c_int(0)
    made = ctypes.c_void_p(icu.unum_open(
        SPELLOUT, None, 0, LOCALES.get(language, language).encode(), None, ctypes.byref(error)))
    rule = RULES.get((language, form))
    if rule:
        icu.unum_setTextAttribute(made, RULESET, ctypes.c_wchar_p(rule), len(rule), ctypes.byref(error))
    if error.value > 0:
        return None

    def spell(number):
        text = ctypes.create_unicode_buffer(500)
        icu.unum_formatDouble(made, ctypes.c_double(number), text, 500, None, ctypes.byref(error))
        return text.value

    return spell


def same(language, words):
    """[words] without what is only another way to write the same."""
    words = words.replace('\xad', '')
    if language == 'de':
        return re.sub('^ein(?=hundert|tausend)', '', words).replace('tausendeinhundert', 'tausendhundert')
    if language == 'pt':
        return words.replace('catorze', 'quatorze')
    if language == 'ru':
        words = words.replace('ё', 'е').replace('нуля', 'ноля')
        return re.sub('^одн(?:ой|а) (?=тысяч)', '', words)
    if language == 'hi':
        return words.replace('पन्द्रह', 'पंद्रह')
    if language == 'ar':
        # Windows gives the nominative, ours follows "from" and "to".
        for theirs, ours in (('مائة', 'مئة'), ('مائتان', 'مئتين'), ('مئتان', 'مئتين'),
                             ('إثنان', 'اثنين'), ('إثنا', 'اثني'), ('ألفان', 'ألفين'),
                             ('ألفي ', 'ألفين '), ('إحدى عشر', 'أحد عشر')):
            words = words.replace(theirs, ours)
        words = re.sub('ألفي$', 'ألفين', re.sub('ون(?= |$)', 'ين', words))
        words = words.replace('تسعة مئة', 'تسعمئة')
        return re.sub('(ثلاث|أربع|خمس|ست|سبع|ثمان)[يةى]* مئة', r'\1مئة', words)
    return words
