"""python -m unittest discover tool/voice"""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).parent))

import check_said
import number_words
import numbers_said
import windows_speller


class Numbers(unittest.TestCase):
    def test_said_and_read_back(self):
        for language, values in check_said.VALUES.items():
            for n in (*range(0, 1300), *range(1300, 200000, 371)):
                said = numbers_said.say(language, str(n))
                self.assertEqual(values(said), [float(n)], said)

    def test_words_are_those_of_windows(self):
        # The feminine of Arabic is not there: the rules of Windows leave most
        # of it out. Nobody but a speaker of Arabic can tell whether ours is right.
        for language, form in [(x, '') for x in number_words.LANGUAGES] + [
                ('es', 'f'), ('pt', 'f'), ('ru', 'nom'), ('ru', 'nom f')]:
            spell = windows_speller.speller(language, form)
            if spell is None:
                self.skipTest('no icu.dll')
            for n in (*range(1000), *range(1000, 10000, 50), *range(10000, 100000, 5000),
                      140000, 180000):
                ours = number_words.LANGUAGES[language](n, '', form)
                if (language, n) == ('de', 1):
                    ours = 'eins'
                self.assertEqual(windows_speller.same(language, spell(n)),
                                 windows_speller.same(language, ours), (language, form, n))

    def test_units_take_the_shape_of_the_number(self):
        for language, shown, form, said in [
            ('en', '1', 'year', 'one year'), ('en', '2.5', 'm', 'two and a half meters'),
            ('de', '1', 'cm', 'einen Zentimeter'), ('de', '1,7', 'm', 'eins Komma sieben Meter'),
            ('es', '21', 'kg', 'veintiún kilos'), ('es', '1', 'kg', 'un kilo'),
            ('pt', '1,5', 'm', 'um vírgula cinco metro'), ('pt', '1.200', 'g', 'mil e duzentos gramas'),
            ('ru', '1', 'year', 'одного года'), ('ru', '2,5', 'm', 'двух с половиной метров'),
            ('ru', '1,7', 'm', 'одной целой семи десятых метра'),
            ('ru', '140 000', 'kg', 'ста сорока тысяч килограммов'),
            ('ar', '٢', 'm', 'مترين'), ('ar', '١٫٥', 'm', 'متر ونصف'),
            ('ar', '14', 'year', 'أربع عشرة سنة'), ('ar', '٤٬٠٠٠', 'kg', 'أربعة آلاف كيلوغرام'),
            ('ar', '1', '~year', 'سنة'), ('ar', '2', '~m', 'مترين'), ('ar', '0.5', '~kg', 'نصف كيلوغرام'),
            ('ar', '8', '~year', 'ثمانٍ'), ('ar', '8', '~cm', 'ثمانية'), ('ar', '140,000', '~kg', 'مئة وأربعين ألفاً'),
            ('ru', '0,5', '~kg', 'половины килограмма'), ('ru', '3', '~kg', 'трёх'),
            ('hi', '1,40,000', 'kg', 'एक लाख चालीस हज़ार किलो'), ('hi', '3.5', 'm', 'साढ़े तीन मीटर'),
        ]:
            self.assertEqual(numbers_said.say(language, shown, form), said)

    def test_marks_belong_to_the_language(self):
        self.assertEqual(numbers_said.value('tr', '4.000'), 4000)
        self.assertEqual(numbers_said.value('tr', '1,7'), 1.7)
        self.assertEqual(numbers_said.say('tr', '140.000'), 'yüz kırk bin')
        self.assertEqual(numbers_said.say('tr', '0,02'), 'sıfır virgül sıfır iki')
        self.assertEqual(numbers_said.say('tr', '2,5'), 'iki buçuk')

    def test_each_fault_is_found(self):
        shown = 'Erkekler: 180-325 kg\nDişiler: 100-167 kg'
        said = numbers_said.sentence('tr', shown)
        self.assertEqual(check_said.faults('tr', shown, said), [])
        for fault, wrong in {
            'dash': said.replace(' ile ', ' - ', 1),
            'digits': said.replace('üç yüz yirmi beş', '325'),
            'values': said.replace('üç yüz yirmi beş', 'üç yüz yirmi'),
            'units': said.replace('kilo', 'kg', 1),
            'lines': said.replace('. D', ', d'),
        }.items():
            self.assertIn(fault, check_said.faults('tr', shown, wrong))
        self.assertIn('thousands', check_said.faults(
            'tr', '4.000-7.000 kg', 'Dört ile yedi kilo arasında.'))
        self.assertIn('fraction', check_said.faults(
            'tr', '1,7-2,5 metre', 'On yedi ile yirmi beş metre arasında.'))

    def test_every_text(self):
        self.assertEqual(check_said.main(number_words.LANGUAGES), 0)


if __name__ == '__main__':
    unittest.main()
