import 'package:animal_sounds_flutter/services/external_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the shared address is the store page of this app', () {
    expect(ExternalLinks.storePageUrl(ExternalLinks.appPackage),
        'https://play.google.com/store/apps/details?id=com.devork.animalsounds');
  });
}
