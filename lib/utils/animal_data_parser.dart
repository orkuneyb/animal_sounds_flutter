/// Utility to extract comparable numeric values from translated animal data
/// strings such as "150-250 kg", "1.7-2.5 meters", "10-14 years", etc.
///
/// When a range is found (e.g. "150-250") the average of the two extremes is
/// returned. When the string names several figures (sub-species, males and
/// females, tail length) only the first one is read — this avoids mixing
/// unrelated data.
///
/// The unit is the word right after a number, never one found elsewhere in
/// the text, so the "سم" (cm) in "الجسم" (body) does not count and
/// "50 g-4 kg" is read as 0.05 to 4 kg.
class AnimalDataParser {
  AnimalDataParser._();

  // Unit words in the app's eight languages (en, tr, ru, pt, hi, es, ar, de)
  // and their size in kg, cm or years. A pattern is the beginning of the word
  // that follows the number; "$" marks an abbreviation that is the whole word.
  static final _weightUnits = {
    1000.0: RegExp(r'^(t$|ton|т$|тонн|टन|طن|أطنان)'),
    1.0: RegExp(r'^(kg|kilo|кг|кило|किलो|किग्रा|كغ|كجم|كيلو)'),
    0.001: RegExp(r'^(g$|gr$|gram|г$|гр$|грамм|ग्राम|غرام|جرام)'),
  };
  static final _sizeUnits = {
    1.0: RegExp(r'^(cm|centi|centí|zenti|santi|см|санти|सेमी|सेंटी|سم|سنتي)'),
    100.0: RegExp(r'^(m$|met|м$|метр|मीटर|متر|أمتار)'),
  };
  static final _lifespanUnits = {
    1.0: RegExp(r'^(year|yıl|jahr|año|ano|год|лет|साल|वर्ष|سن|عام|أعوام)'),
    1 / 12: RegExp(r'^(month|ay|monat|mes|mês|месяц|महीन|माह|شهر|أشهر|شهور)'),
    1 / 52: RegExp(r'^(week|hafta|woche|seman|недел|हफ़्त|हफ्त|सप्ताह|أسبوع|أسابيع)'),
    1 / 365: RegExp(r'^(day|gün|tag|día|dia|день|дня|дней|दिन|يوم|أيام)'),
  };

  // The space may be a plain, a no-break or a narrow no-break one.
  static const _space = r'[ \u00A0\u202F]';

  // Whole numbers with thousands marks: "4,000", "4.000", "4 000", and the
  // Indian "1,40,000". A number starting with 0 is a decimal ("0.001").
  static const _grouped = '[1-9]\\d{0,2}(?:(?:[.,]|$_space)\\d{3})+(?!\\d)'
      '|[1-9]\\d?(?:,\\d{2})+,\\d{3}(?!\\d)';

  static const _number = '$_grouped|\\d+(?:[.,]\\d+)?';
  static const _word = r'[\p{L}\p{M}]*';

  static final _groupedOnly = RegExp('^(?:$_grouped)\$');

  // A number, or two of them joined by a dash, each with the word after it.
  static final _range = RegExp(
    '(?<from>$_number)$_space*(?<fromUnit>$_word)'
    '(?:$_space*[-–—]$_space*(?<to>$_number)$_space*(?<toUnit>$_word))?',
    unicode: true,
  );

  /// Extracts a weight value in **kg** from strings like:
  /// - "150-250 kg"
  /// - "Males: 150-250 kg, Females: 120-182 kg"
  /// - "0.1 gram"
  /// - "4,000-7,000 kg", "4.000-7.000 kg", "4 000–7 000 кг"
  /// - "140-180 tonnes"
  ///
  /// Returns 0 when no usable number is found.
  static double parseWeight(String raw) => _parse(raw, _weightUnits);

  /// Extracts a size/height value in **cm** from strings like:
  /// - "Males: 1.7-2.5 meters in length"
  /// - "Height: 120-150 cm"
  /// - "1-2.5 cm"
  /// - "10 cm-7.5 meters"
  ///
  /// Returns 0 when no usable number is found.
  static double parseSize(String raw) => _parse(
        raw,
        _sizeUnits,
        // Without a unit, numbers below 50 are taken as metres.
        withoutUnit: (value) => value < 50 ? value * 100 : value,
      );

  /// Extracts a lifespan value in **years** from strings like:
  /// - "10-14 years in the wild"
  /// - "Worker bees: 4-6 weeks\nQueen bee: 3-4 years"
  /// - "50-100 years"
  ///
  /// Returns 0 when no usable number is found.
  static double parseLifespan(String raw) => _parse(raw, _lifespanUnits);

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Average of the first number or range that carries one of [units]. When
  /// none does, the first number counts and goes through [withoutUnit].
  static double _parse(
    String raw,
    Map<double, RegExp> units, {
    double Function(double value)? withoutUnit,
  }) {
    double? first;
    for (final match in _range.allMatches(_western(raw).toLowerCase())) {
      final from = _toDouble(match.namedGroup('from')!);
      final toText = match.namedGroup('to');
      final to = toText == null ? from : _toDouble(toText);
      first ??= (from + to) / 2;

      // In "150-250 kg" the unit is written once, for both numbers.
      final fromUnit = _unitSize(match.namedGroup('fromUnit'), units);
      final toUnit = _unitSize(match.namedGroup('toUnit'), units);
      final unit = fromUnit ?? toUnit;
      if (unit == null) continue;
      return (from * unit + to * (toUnit ?? unit)) / 2;
    }
    if (first == null) return 0;
    return withoutUnit?.call(first) ?? first;
  }

  static double? _unitSize(String? word, Map<double, RegExp> units) {
    if (word == null) return null;
    for (final MapEntry(key: size, value: pattern) in units.entries) {
      if (pattern.hasMatch(word)) return size;
    }
    return null;
  }

  static double _toDouble(String number) => double.parse(
        _groupedOnly.hasMatch(number)
            ? number.replaceAll(RegExp(r'\D'), '')
            : number.replaceAll(',', '.'),
      );

  /// Rewrites Arabic and Hindi digits and the Arabic decimal and thousands
  /// marks as 0-9, "." and ",", so texts written with them can be read.
  static String _western(String raw) {
    final out = StringBuffer();
    for (final rune in raw.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        out.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x0966 && rune <= 0x096F) {
        out.writeCharCode(0x30 + rune - 0x0966);
      } else if (rune == 0x066B) {
        out.write('.');
      } else if (rune == 0x066C) {
        out.write(',');
      } else {
        out.writeCharCode(rune);
      }
    }
    return out.toString();
  }
}
