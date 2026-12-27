"""Numbers in words, one function for each language.

Every function takes the whole part, the digits after the mark ('' if none)
and a form: '' for the number alone, or a unit (cm, m, kg, g, year, week,
litre), which is then said with it in the shape the number asks for. Russian
says all numbers in the genitive, as "from ... to ..." wants it, and in the
nominative after 'nom' ('nom f' for something feminine). Arabic says them in the genitive, too. 'f' is a number
alone that counts something feminine; only some languages tell the difference.
'~cm' is the first number of a range of centimeters: alone as a rule, but a half,
and in Arabic one and two, cannot stand without what they count.
"""


def _digits(rest, ones):
    return ' '.join(ones[int(d)] for d in rest)


def _with(number, unit, units, one):
    return f'{number} {units[unit][0 if one else 1]}' if unit else number


def turkish(whole, rest, unit=''):
    ones = 'sıfır bir iki üç dört beş altı yedi sekiz dokuz'.split()
    tens = '_ on yirmi otuz kırk elli altmış yetmiş seksen doksan'.split()

    def below(n):
        said = [ones[n // 100]] * (n >= 200) + ['yüz'] * (n >= 100)
        if n % 100 >= 10:
            said.append(tens[n % 100 // 10])
        return said + [ones[n % 10]] * (n % 10 > 0)

    if rest == '5':
        return 'yarım' if whole == 0 else turkish(whole, '') + ' buçuk'
    if rest:
        zeros = len(rest) - len(rest.lstrip('0'))
        return ' '.join([turkish(whole, ''), 'virgül', *['sıfır'] * zeros, turkish(int(rest), '')])
    if whole == 0:
        return ones[0]
    said = below(whole // 10 ** 6) + ['milyon'] if whole >= 10 ** 6 else []
    thousands = whole // 1000 % 1000
    if thousands:
        said += below(thousands) * (thousands > 1) + ['bin']
    return ' '.join(said + below(whole % 1000))


def english(whole, rest, unit=''):
    ones = ('zero one two three four five six seven eight nine ten eleven twelve thirteen '
            'fourteen fifteen sixteen seventeen eighteen nineteen').split()
    tens = '_ _ twenty thirty forty fifty sixty seventy eighty ninety'.split()

    def below(n):
        said = [f'{ones[n // 100]} hundred'] if n >= 100 else []
        n %= 100
        if n >= 20:
            said.append(tens[n // 10] + (f'-{ones[n % 10]}' if n % 10 else ''))
        elif n:
            said.append(ones[n])
        return ' '.join(said)

    said = f'{below(whole // 1000)} thousand ' if whole >= 1000 else ''
    said = (said + below(whole % 1000)).strip() or 'zero'
    if rest == '5' and whole:
        said += ' and a half'
    elif rest:
        said += ' point ' + _digits(rest, ones)
    units = {'cm': ('centimeter', 'centimeters'), 'm': ('meter', 'meters'),
             'kg': ('kilo', 'kilos'), 'g': ('gram', 'grams'), 'year': ('year', 'years'),
             'week': ('week', 'weeks'), 'litre': ('liter', 'liters')}
    return _with(said, unit, units, whole == 1 and not rest)


def german(whole, rest, unit=''):
    ones = ('null ein zwei drei vier fünf sechs sieben acht neun zehn elf zwölf dreizehn '
            'vierzehn fünfzehn sechzehn siebzehn achtzehn neunzehn').split()
    tens = '_ _ zwanzig dreißig vierzig fünfzig sechzig siebzig achtzig neunzig'.split()

    def below(n):
        said = (ones[n // 100] if n >= 200 else '') + 'hundert' if n >= 100 else ''
        n %= 100
        if n >= 20:
            return said + (f'{ones[n % 10]}und' if n % 10 else '') + tens[n // 10]
        return said + (ones[n] if n else '')

    thousands = whole // 1000
    said = (below(thousands) if thousands > 1 else '') + 'tausend' if thousands else ''
    said = said + below(whole % 1000) or 'null'
    if rest == '5' and whole:
        said += 'einhalb'
    elif rest:
        said = f"{'eins' if whole == 1 else said} Komma " + _digits(rest, ['null', 'eins', *ones[2:10]])
    elif not unit and whole > 100 and whole % 100 == 1:
        said += 's'
    if unit in ('cm', 'm') and whole == 1 and not rest:
        # "einen Zentimeter lang": how long, how high.
        said = 'einen'
    units = {'cm': ('Zentimeter',) * 2, 'm': ('Meter',) * 2, 'kg': ('Kilo',) * 2,
             'g': ('Gramm',) * 2, 'year': ('Jahr', 'Jahre'), 'week': ('Woche', 'Wochen'),
             'litre': ('Liter',) * 2}
    return _with(said, unit, units, whole == 1 and not rest)


def spanish(whole, rest, unit=''):
    if unit == 'f':
        said = spanish(whole, rest).replace('cientos', 'cientas').replace('quinientos', 'quinientas')
        return said[:-1] + 'a' if said.endswith('uno') else said
    ones = ('cero uno dos tres cuatro cinco seis siete ocho nueve diez once doce trece catorce '
            'quince dieciséis diecisiete dieciocho diecinueve veinte veintiuno veintidós '
            'veintitrés veinticuatro veinticinco veintiséis veintisiete veintiocho '
            'veintinueve').split()
    tens = '_ _ _ treinta cuarenta cincuenta sesenta setenta ochenta noventa'.split()
    hundreds = ('_ ciento doscientos trescientos cuatrocientos quinientos seiscientos '
                'setecientos ochocientos novecientos').split()

    def below(n):
        if n == 100:
            return 'cien'
        said = [hundreds[n // 100]] if n >= 100 else []
        n %= 100
        if n >= 30:
            said.append(tens[n // 10] + (f' y {ones[n % 10]}' if n % 10 else ''))
        elif n:
            said.append(ones[n])
        return ' '.join(said)

    def before_noun(said):
        if said.endswith('veintiuno'):
            return said[:-9] + 'veintiún'
        return said[:-1] if said.endswith('uno') else said

    thousands = whole // 1000
    said = (before_noun(below(thousands)) + ' ' if thousands > 1 else '') + 'mil ' if thousands else ''
    said = (said + below(whole % 1000)).strip() or 'cero'
    if rest:
        said += ' coma ' + _digits(rest, ones)
    elif unit:
        said = before_noun(said)
    units = {'cm': ('centímetro', 'centímetros'), 'm': ('metro', 'metros'),
             'kg': ('kilo', 'kilos'), 'g': ('gramo', 'gramos'), 'year': ('año', 'años'),
             'week': ('semana', 'semanas'), 'litre': ('litro', 'litros')}
    return _with(said, unit, units, whole == 1 and not rest)


def portuguese(whole, rest, unit=''):
    if unit == 'f':
        said = portuguese(whole, rest).replace('entos', 'entas')
        return said[:-2] + 'uma' if said.endswith('um') else said.replace('dois', 'duas')
    ones = ('zero um dois três quatro cinco seis sete oito nove dez onze doze treze quatorze '
            'quinze dezesseis dezessete dezoito dezenove').split()
    tens = '_ _ vinte trinta quarenta cinquenta sessenta setenta oitenta noventa'.split()
    hundreds = ('_ cento duzentos trezentos quatrocentos quinhentos seiscentos setecentos '
                'oitocentos novecentos').split()

    def below(n):
        if n == 100:
            return 'cem'
        said = [hundreds[n // 100]] if n >= 100 else []
        n %= 100
        if n >= 20:
            said += [tens[n // 10]] + [ones[n % 10]] * (n % 10 > 0)
        elif n:
            said.append(ones[n])
        return ' e '.join(said)

    thousands, last = whole // 1000, whole % 1000
    said = (below(thousands) + ' ' if thousands > 1 else '') + 'mil' if thousands else ''
    if last:
        # "mil e cem", "mil e duzentos", but "mil setecentos e cinquenta".
        joint = ' e ' if last < 100 or last % 100 == 0 else ' '
        said = said + joint + below(last) if said else below(last)
    said = said or 'zero'
    if rest:
        said += ' vírgula ' + _digits(rest, ones)
    units = {'cm': ('centímetro', 'centímetros'), 'm': ('metro', 'metros'),
             'kg': ('quilo', 'quilos'), 'g': ('grama', 'gramas'), 'year': ('ano', 'anos'),
             'week': ('semana', 'semanas'), 'litre': ('litro', 'litros')}
    return _with(said, unit, units, whole < 2)


def russian(whole, rest, unit=''):
    if unit.startswith('~'):
        half = whole == 0 and rest == '5'
        return russian(whole, rest, unit[1:] if half else 'week' if unit == '~week' else '').replace(
            ' недель', '')
    nominative = unit.startswith('nom')
    unit = unit[3:].strip() if nominative else unit
    units = {'cm': 'сантиметр сантиметра сантиметров', 'm': 'метр метра метров',
             'kg': 'килограмм килограмма килограммов', 'g': 'грамм грамма граммов',
             'year': 'год года лет', 'week': 'неделя недели недель',
             'litre': 'литр литра литров'}

    def genitive(n, feminine=False):
        if n == 0:
            return 'нуля'
        small = ('_ {} двух трёх четырёх пяти шести семи восьми девяти десяти одиннадцати '
                 'двенадцати тринадцати четырнадцати пятнадцати шестнадцати семнадцати '
                 'восемнадцати девятнадцати').format('одной' if feminine else 'одного').split()
        tens = ('_ _ двадцати тридцати сорока пятидесяти шестидесяти семидесяти восьмидесяти '
                'девяноста').split()
        hundreds = ('_ ста двухсот трёхсот четырёхсот пятисот шестисот семисот восьмисот '
                    'девятисот').split()
        said = []
        if n >= 1000:
            m = n // 1000
            if m > 1:
                said.append(genitive(m, True))
            said.append('тысячи' if m % 10 == 1 and m % 100 != 11 else 'тысяч')
            n %= 1000
        if n >= 100:
            said.append(hundreds[n // 100])
            n %= 100
        if n >= 20:
            said.append(tens[n // 10])
            n %= 10
        if n:
            said.append(small[n])
        return ' '.join(said)

    def plain(n, feminine=False):
        small = ('ноль {} {} три четыре пять шесть семь восемь девять десять одиннадцать '
                 'двенадцать тринадцать четырнадцать пятнадцать шестнадцать семнадцать '
                 'восемнадцать девятнадцать').format(
                     *(('одна', 'две') if feminine else ('один', 'два'))).split()
        tens = ('_ _ двадцать тридцать сорок пятьдесят шестьдесят семьдесят восемьдесят '
                'девяносто').split()
        hundreds = ('_ сто двести триста четыреста пятьсот шестьсот семьсот восемьсот '
                    'девятьсот').split()
        said = []
        if n >= 1000:
            m = n // 1000
            if m > 1:
                said.append(plain(m, True))
            last = 5 if 10 < m % 100 < 20 else m % 10
            said.append('тысяча' if last == 1 else 'тысячи' if 2 <= last <= 4 else 'тысяч')
            n %= 1000
        if n >= 100:
            said.append(hundreds[n // 100])
            n %= 100
        if n >= 20:
            said.append(tens[n // 10])
            n %= 10
        if n or not said:
            said.append(small[n])
        return ' '.join(said)

    if nominative and rest:
        # Only the few fractions that stand alone.
        said, shape = {
            (1, '5'): ('полтора', 1), (0, '1'): ('одна десятая', 1),
            (0, '02'): ('две сотых', 1), (2, '5'): ('два с половиной', 1),
        }[whole, rest]
    elif nominative:
        last = 5 if 10 < whole % 100 < 20 else whole % 10
        said = plain(whole, unit in ('f', 'week'))
        shape = 0 if last == 1 else 1 if 2 <= last <= 4 else 2
        unit = '' if unit == 'f' else unit
    elif rest == '5':
        said = {0: 'половины', 1: 'полутора'}.get(whole) or genitive(whole) + ' с половиной'
        shape = 2 if whole else 1
    elif rest:
        part = int(rest)
        single = part % 10 == 1 and part % 100 != 11
        name = {1: 'десят', 2: 'сот', 3: 'тысячн'}[len(rest)] + ('ой' if single else 'ых')
        said = f'{genitive(part, True)} {name}'
        if whole:
            all_of_it = 'целой' if whole % 10 == 1 and whole % 100 != 11 else 'целых'
            said = f'{genitive(whole, True)} {all_of_it} {said}'
        shape = 1
    else:
        said = genitive(whole, unit == 'week')
        shape = 1 if whole % 10 == 1 and whole % 100 != 11 else 2
    return f'{said} {units[unit].split()[shape]}' if unit else said


def arabic(whole, rest, unit=''):
    if unit.startswith('~'):
        unit = unit[1:]
        if (whole <= 2 or rest == '5') and rest in ('', '5') and (whole or rest):
            # "from a year to two years", "from two meters to ...".
            said = arabic(whole, rest, unit)
            return said.split()[0] if whole == 1 and not rest else said
        if rest:
            return arabic(whole, rest)
        if unit == 'year' and whole == 8:
            return 'ثمانٍ'
        said = arabic(whole, rest, 'f' if unit == 'year' else '')
        # Alone, a thousand after eleven to ninety-nine stands in the accusative.
        many = whole % 1000 == 0 and whole // 1000 % 100 > 10
        return said + 'اً' if many else said
    feminine = unit in ('f', 'year')
    unit = '' if unit == 'f' else unit
    masculine = 'صفر واحد اثنين ثلاثة أربعة خمسة ستة سبعة ثمانية تسعة عشرة'.split()
    others = 'صفر واحدة اثنتين ثلاث أربع خمس ست سبع ثماني تسع عشر'.split()
    ones = others if feminine else masculine
    tens = '_ _ عشرين ثلاثين أربعين خمسين ستين سبعين ثمانين تسعين'.split()
    hundreds = '_ مئة مئتين ثلاثمئة أربعمئة خمسمئة ستمئة سبعمئة ثمانمئة تسعمئة'.split()
    units = {'cm': 'سنتيمتر سنتيمترين سنتيمترات سنتيمتراً', 'm': 'متر مترين أمتار متراً',
             'kg': 'كيلوغرام كيلوغرامين كيلوغرامات كيلوغراماً',
             'g': 'غرام غرامين غرامات غراماً', 'year': 'سنة سنتين سنوات سنة',
             'week': 'أسبوع أسبوعين أسابيع أسبوعاً', 'litre': 'لتر لترين لترات لتراً'}

    def small(n, ones):
        if n <= 10:
            return ones[n]
        if n < 20:
            ten = 'عشرة' if ones is others else 'عشر'
            first = {11: 'إحدى' if ones is others else 'أحد',
                     12: 'اثنتي' if ones is others else 'اثني'}.get(n) or ones[n - 10]
            return f'{first} {ten}'
        first = 'إحدى' if ones is others and n % 10 == 1 else ones[n % 10]
        return (f'{first} و' if n % 10 else '') + tens[n // 10]

    def below(n, ones):
        said = [hundreds[n // 100]] if n >= 100 else []
        return ' و'.join(said + [small(n % 100, ones)] * (n % 100 > 0))

    def number(n):
        said = []
        thousands = n // 1000
        if thousands == 1:
            said.append('ألف')
        elif thousands == 2:
            said.append('ألفين')
        elif thousands:
            said.append(below(thousands, masculine) + (
                ' آلاف' if 3 <= thousands % 100 <= 10 else ' ألف'))
        if n % 1000 or not n:
            said.append(below(n % 1000, ones) or ones[0])
        return ' و'.join(said)

    def counted(n):
        one, two, few, many = units[unit].split()
        if n == 1:
            return f'{one} {ones[1]}'
        if n == 2:
            return two
        said, last = number(n), n % 100
        # Two hundred and two thousand lose their ending before what they count.
        if last == 0 and said.endswith(('مئتين', 'ألفين')):
            said = said[:-1]
        return f'{said} {few if 3 <= last <= 10 else many if last > 10 else one}'

    if rest == '5':
        if whole == 0:
            return f'نصف {units[unit].split()[0]}' if unit else 'نصف'
        if unit and whole == 1:
            return units[unit].split()[0] + ' ونصف'
        return (counted(whole) if unit else number(whole)) + ' ونصف'
    if rest:
        said = f'{number(whole)} فاصلة {_digits(rest, masculine)}'
        return f'{said} {units[unit].split()[0]}' if unit else said
    return counted(whole) if unit else number(whole)


def hindi(whole, rest, unit=''):
    ones = ('शून्य एक दो तीन चार पाँच छह सात आठ नौ दस ग्यारह बारह तेरह चौदह पंद्रह सोलह सत्रह '
            'अठारह उन्नीस बीस इक्कीस बाईस तेईस चौबीस पच्चीस छब्बीस सत्ताईस अट्ठाईस उनतीस तीस '
            'इकतीस बत्तीस तैंतीस चौंतीस पैंतीस छत्तीस सैंतीस अड़तीस उनतालीस चालीस इकतालीस '
            'बयालीस तैंतालीस चौवालीस पैंतालीस छियालीस सैंतालीस अड़तालीस उनचास पचास इक्यावन '
            'बावन तिरेपन चौवन पचपन छप्पन सत्तावन अट्ठावन उनसठ साठ इकसठ बासठ तिरेसठ चौंसठ '
            'पैंसठ छियासठ सड़सठ अड़सठ उनहत्तर सत्तर इकहत्तर बहत्तर तिहत्तर चौहत्तर पचहत्तर '
            'छिहत्तर सतहत्तर अठहत्तर उनासी अस्सी इक्यासी बयासी तिरासी चौरासी पचासी छियासी '
            'सत्तासी अट्ठासी नवासी नब्बे इक्यानबे बानबे तिरानबे चौरानबे पंचानबे छियानबे '
            'सत्तानबे अट्ठानबे निन्यानबे').split()
    said, left = [], whole
    for size, name in ((10 ** 5, 'लाख'), (1000, 'हज़ार'), (100, 'सौ')):
        if left >= size:
            said.append(f'{ones[left // size]} {name}')
            left %= size
    if left or not said:
        said.append(ones[left])
    said = ' '.join(said)
    if rest == '5':
        # Alone it stands before "to", which bends it.
        half = 'आधा' if unit else 'आधे'
        said = {0: half, 1: 'डेढ़', 2: 'ढाई'}.get(whole) or f'साढ़े {said}'
    elif rest:
        said += ' दशमलव ' + _digits(rest, ones)
    units = {'cm': 'सेंटीमीटर', 'm': 'मीटर', 'kg': 'किलो', 'g': 'ग्राम', 'year': 'साल',
             'week': 'हफ़्ते', 'litre': 'लीटर'}
    return f'{said} {units[unit]}' if unit else said


LANGUAGES = {'tr': turkish, 'en': english, 'de': german, 'es': spanish,
             'pt': portuguese, 'ru': russian, 'ar': arabic, 'hi': hindi}
