/// Letters that count as another one while searching: people leave out
/// accents, and many keyboards do not have them.
const _plain = {
  'a': 'àáâãäåāă',
  'c': 'çćč',
  'e': 'èéêëē',
  'g': 'ğ',
  'i': 'ìíîïīı',
  'n': 'ñń',
  'o': 'òóôõöøō',
  's': 'şšś',
  'u': 'ùúûüū',
  'y': 'ýÿ',
  'z': 'ž',
  'ss': 'ß',
  'е': 'ё',
  'ا': 'أإآٱ',
  'ه': 'ة',
  'ي': 'ى',
  '\u0902': '\u0901',
};

final Map<int, String> _letters = {
  for (final MapEntry(key: plain, value: variants) in _plain.entries)
    for (final letter in variants.runes) letter: plain,
};

/// Accents and vowel signs written after their letter, the Arabic lengthening
/// stroke and the Hindi dot below. "İ" in lower case is "i" and such a sign.
final _signs = RegExp('[\u0300-\u036f\u0640\u064b-\u065f\u093c]');

/// [text] as the searches compare it: "İnek", "inek" and "INEK" are the same,
/// and so are "köpek" and "kopek".
String searchText(String text) => text
    .toLowerCase()
    .replaceAll(_signs, '')
    .runes
    .map((letter) => _letters[letter] ?? String.fromCharCode(letter))
    .join()
    .trim();
