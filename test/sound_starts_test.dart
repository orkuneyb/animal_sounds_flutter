import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// A tap on an animal is heard at once: no sound file begins with a wait.
///
/// The files are measured by `tool/sounds/starts.py`; here is looked whether
/// they are still the measured ones and whether what was measured is short.
void main() {
  const limit = 0.1;

  /// Sounds that swell from their first moment; there is nothing to cut.
  const swelling = {
    'lion': 'a growl that rises for 0.4 s',
    'shark': 'water that comes nearer for 0.8 s',
  };

  final starts = jsonDecode(
    File('tool/sounds/starts.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  /// A gzip file ends with the CRC-32 of what is in it, then with its length.
  int crc(List<int> bytes) {
    final packed = Uint8List.fromList(GZipCodec(level: 1).encode(bytes));
    return ByteData.sublistView(packed, packed.length - 8)
        .getUint32(0, Endian.little);
  }

  for (final animal in AnimalRepository.animals) {
    test('${animal.name} is heard at once', () {
      final start = starts[animal.name] as Map<String, dynamic>?;
      expect(
        start?['crc'],
        crc(File(animal.soundPath).readAsBytesSync()),
        reason: 'run: python tool/sounds/starts.py measure',
      );
      expect(start!['silent'], lessThanOrEqualTo(limit));
      expect(
        start['heard'],
        swelling.containsKey(animal.name)
            ? inExclusiveRange(limit, 2 * limit)
            : lessThanOrEqualTo(limit),
      );
    });
  }

  test('nothing else is measured', () {
    expect(starts.keys.toSet(),
        {for (final animal in AnimalRepository.animals) animal.name});
  });
}
