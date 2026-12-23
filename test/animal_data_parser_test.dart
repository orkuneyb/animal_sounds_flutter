import 'dart:convert';
import 'dart:io';

import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/utils/animal_data_parser.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> texts(String language) => jsonDecode(
      File('assets/translations/$language.json').readAsStringSync(),
    ) as Map<String, dynamic>;

const languages = [
  'en-US', 'tr-TR', 'de-DE', 'es-ES', 'pt-BR', 'ru-RU', 'hi-IN', 'ar-SA', //
];

/// Reads [text] the way the compare page reads the field named [key].
double parse(String key, String text) {
  if (key.endsWith('_size')) return AnimalDataParser.parseSize(text);
  if (key.endsWith('_weight')) return AnimalDataParser.parseWeight(text);
  return AnimalDataParser.parseLifespan(text);
}

void main() {
  group('units', () {
    test('grams become kilograms at any size', () {
      expect(AnimalDataParser.parseWeight('20-30 g'), closeTo(0.025, 0.0001));
      expect(AnimalDataParser.parseWeight('200-600 g'), closeTo(0.4, 0.0001));
      expect(AnimalDataParser.parseWeight('30-65 kg'), 47.5);
      expect(AnimalDataParser.parseWeight('20-30 г'), closeTo(0.025, 0.0001));
      expect(AnimalDataParser.parseWeight('30-65 кг'), 47.5);
    });

    test('centimetres stay, metres are converted', () {
      expect(AnimalDataParser.parseSize('Length: 7-10 cm'), 8.5);
      expect(AnimalDataParser.parseSize('Height: 1.2-1.5 m'), 135);
      expect(AnimalDataParser.parseSize('Длина: 7-10 см'), 8.5);
      expect(AnimalDataParser.parseSize('Males: 1.7-2.5 meters in length'), 210);
    });

    test('Arabic and Hindi digits are read like 0-9', () {
      expect(AnimalDataParser.parseSize('الذكور: ١٫٧-٢٫٥ متر طولاً'), 210);
      expect(AnimalDataParser.parseSize('٣٫٥-٤ أمتار ارتفاعاً'), 375);
      expect(AnimalDataParser.parseWeight('٤٬٠٠٠-٧٬٠٠٠ كغ'), 5500);
      expect(AnimalDataParser.parseLifespan('١٠-١٤ سنة في البرية'), 12);
      expect(AnimalDataParser.parseWeight('१५०-२५० किलो'), 200);
    });

    test('thousands may be marked with a comma, a point or a space', () {
      for (final text in const [
        '4,000-7,000 kg',
        '4.000–7.000 kg',
        '4 000–7 000 кг',
        '4\u00A0000–7\u00A0000 кг',
        '4\u202F000–7\u202F000 кг',
        '٤٬٠٠٠-٧٬٠٠٠ كغ',
        '4000-7000 kg',
      ]) {
        expect(AnimalDataParser.parseWeight(text), 5500, reason: text);
      }
      expect(AnimalDataParser.parseWeight('1,40,000-1,80,000 किलो'), 160000);
      expect(AnimalDataParser.parseWeight('1.200.000 kg'), 1200000);
    });

    test('a number that starts with 0 is always a decimal', () {
      expect(AnimalDataParser.parseWeight('0.001-0.005 g'),
          closeTo(0.000003, 1e-9));
      expect(AnimalDataParser.parseWeight('0,125 kg'), 0.125);
    });

    test('tonnes are read in every language', () {
      for (final text in const [
        '140-180 tonnes',
        '140-180 tons',
        '140-180 t',
        '140-180 ton',
        '140–180 Tonnen',
        '140-180 toneladas',
        '140–180 тонн',
        '140–180 т',
        '140-180 टन',
        '١٤٠-١٨٠ طن',
        '١٤٠-١٨٠ طناً',
      ]) {
        expect(AnimalDataParser.parseWeight(text), 160000, reason: text);
      }
    });

    test('weeks, months and days become years in every language', () {
      for (final text in const [
        '4-6 weeks', '4-6 hafta', '4–6 Wochen', '4-6 semanas', //
        '4–6 недель', '4-6 हफ़्ते', '٤-٦ أسابيع',
      ]) {
        expect(AnimalDataParser.parseLifespan(text), closeTo(5 / 52, 1e-9),
            reason: text);
      }
      for (final text in const [
        '3-9 months', '3-9 ay', '3–9 Monate', '3-9 meses', //
        '3–9 месяцев', '3-9 महीने', '٣-٩ أشهر',
      ]) {
        expect(AnimalDataParser.parseLifespan(text), 0.5, reason: text);
      }
      for (final text in const [
        '30-43 days', '30-43 gün', '30–43 Tage', '30-43 días', '30-43 dias', //
        '30–43 дня', '30–43 дней', '30-43 दिन', '٣٠-٤٣ يوماً',
      ]) {
        expect(AnimalDataParser.parseLifespan(text), closeTo(0.1, 1e-9),
            reason: text);
      }
    });

    test('each end of a range keeps its own unit', () {
      expect(AnimalDataParser.parseSize('10 cm-7.5 meters'), 380);
      expect(AnimalDataParser.parseSize('١٠ سم - ٧٫٥ متر حسب النوع'), 380);
      expect(AnimalDataParser.parseWeight('50 g–4 kg je nach Art'), 2.025);
      expect(AnimalDataParser.parseWeight('Türe göre 50 g-250 kg arası'),
          125.025);
      expect(AnimalDataParser.parseLifespan('6 months-2 years'), 1.25);
    });

    test('a unit inside another word does not count', () {
      // "الجسم" (body) ends with "سم" (cm).
      expect(AnimalDataParser.parseSize('طول الجسم: ١٫٤-٢٫٨ متر'),
          closeTo(210, 1e-9));
      // "Tag" (day) and "ay" (month) are parts of longer words here.
      expect(AnimalDataParser.parseLifespan('Alltag: 10-14 Jahre'), 12);
      expect(AnimalDataParser.parseLifespan('Doğada ayılar: 20-30 yıl'), 25);
    });

    test('only numbers joined by a dash make a range', () {
      expect(AnimalDataParser.parseWeight('5 kg, 90 kg'), 5);
      expect(AnimalDataParser.parseLifespan('Up to 20 years (30 in a zoo)'), 20);
    });

    test('numbers without a unit of the asked kind are skipped', () {
      expect(AnimalDataParser.parseWeight('3 breeds: 10-20 kg'), 15);
      expect(AnimalDataParser.parseSize('Tail 2 of 3: 60-80 cm'), 70);
    });

    test('text without a number gives 0', () {
      expect(AnimalDataParser.parseWeight('unknown'), 0);
      expect(AnimalDataParser.parseSize(''), 0);
      expect(AnimalDataParser.parseLifespan('?'), 0);
    });
  });

  // An error that is the same in all eight languages passes the comparison
  // further below, so the hard texts are also held against fixed numbers.
  group('the hard texts give the right number in every language', () {
    const expected = {
      'whale_weight': 160000.0,
      'elephant_weight': 5500.0,
      'owl_weight': 2.025,
      // The first line is a typical animal, not the whole span.
      'snake_weight': 2.75,
      'dog_weight': 20.0,
      'bee_weight': 0.0001,
      'ant_weight': 0.000003,
      'whale_size': 2700.0,
      'tiger_size': 210.0,
      'snake_size': 150.0,
      'dog_size': 50.0,
      'bee_size': 1.75,
      'bee_lifespan': 5 / 52,
      'cat_lifespan': 15.0,
      'whale_lifespan': 75.0,
    };
    for (final MapEntry(:key, value: number) in expected.entries) {
      test(key, () {
        for (final language in languages) {
          final text = texts(language)[key] as String;
          expect(parse(key, text), closeTo(number, number * 1e-6),
              reason: '$language "$text"');
        }
      });
    }
  });

  test('every animal has the same numbers in all languages', () {
    final english = texts('en-US');
    for (final language in languages.skip(1)) {
      final t = texts(language);
      for (final animal in AnimalRepository.animals) {
        for (final key in [animal.size, animal.weight, animal.lifespan]) {
          final number = parse(key, english[key] as String);
          expect(parse(key, t[key] as String), closeTo(number, number * 0.01),
              reason: '$key: en-US "${english[key]}", $language "${t[key]}"');
        }
      }
    }
  });

  // The compare screen draws bars from these numbers; zero or absurd values
  // would show an empty or a full bar.
  for (final language in languages) {
    test('every animal has plausible numbers in $language', () {
      final t = texts(language);
      for (final animal in AnimalRepository.animals) {
        final size = AnimalDataParser.parseSize(t[animal.size] as String);
        final weight = AnimalDataParser.parseWeight(t[animal.weight] as String);
        final life = AnimalDataParser.parseLifespan(t[animal.lifespan] as String);
        expect(size, inInclusiveRange(0.5, 3500),
            reason: '$language ${animal.name} size "${t[animal.size]}"');
        // An ant weighs a few milligrams.
        expect(weight, inInclusiveRange(0.000001, 200000),
            reason: '$language ${animal.name} weight "${t[animal.weight]}"');
        expect(life, inInclusiveRange(0.05, 120),
            reason: '$language ${animal.name} lifespan "${t[animal.lifespan]}"');
      }
    });
  }

  test('small animals weigh less than big ones in every language', () {
    for (final language in languages) {
      final t = texts(language);
      double kg(String name) =>
          AnimalDataParser.parseWeight(t['${name}_weight'] as String);
      expect(kg('mouse'), lessThan(kg('squirrel')), reason: language);
      expect(kg('squirrel'), lessThan(kg('goat')), reason: language);
      expect(kg('parrot'), lessThan(kg('donkey')), reason: language);
      expect(kg('owl'), lessThan(kg('dog')), reason: language);
      final heaviest = [for (final a in AnimalRepository.animals) a.name]
        ..sort((a, b) => kg(b).compareTo(kg(a)));
      expect(heaviest.take(2), ['whale', 'elephant'], reason: language);
    }
  });
}
