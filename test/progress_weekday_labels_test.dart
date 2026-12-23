import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/providers/usage_stats_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_harness.dart';

/// Weekday names from Monday to Sunday.
const weekdays = {
  'tr-TR': ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'],
  'ar-SA': [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد', //
  ],
  'hi-IN': ['सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि', 'रवि'],
};

void main() {
  setUpAll(loadAppFonts);

  for (final MapEntry(key: language, value: names) in weekdays.entries) {
    testWidgets('the activity chart names the days in $language',
        (tester) async {
      await pumpPage(tester, const ParentDashboardPage(),
          language: language, width: 320, textScale: 1.3);
      await scrollThrough(tester);

      // Today is last; the six days before it lead up to it.
      final today = DateTime.now().weekday - 1;
      final expected = [for (var i = 1; i <= 7; i++) names[(today + i) % 7]];
      expect(
        UsageStatsProvider().getWeeklyLabels(language.replaceAll('-', '_')),
        expected,
      );
      for (final name in expected) {
        expect(find.text(name), findsOneWidget);
        // One line, also with large text on the narrowest phone.
        expect(tester.getSize(find.text(name)).height, lessThan(20));
      }
      expect(find.text('Mon'), findsNothing);
    });
  }
}
