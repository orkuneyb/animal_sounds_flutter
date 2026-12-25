import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_purchase_store.dart';

/// What a page shows only after something was done on it: an answer, a result,
/// a window. [reach] gets there from the fresh page.
class Moment {
  const Moment(this.name, this.page, this.reach,
      {this.ads = true, this.saved, this.store});

  final String name;
  final Widget Function() page;
  final Future<void> Function(WidgetTester tester) reach;

  /// False for those who removed the ads.
  final bool ads;

  /// What the app remembers, in place of what a well-used one does.
  final Map<String, Object>? saved;

  /// Where the ads can be removed.
  final FakePurchaseStore Function()? store;
}

/// Lets the page move on, a tenth of a second at a time.
Future<void> passTime(WidgetTester tester, [int tenths = 6]) async {
  for (var i = 0; i < tenths; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tapOn(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await passTime(tester, 4);
  await tester.tapAt(tester.getCenter(what));
  await passTime(tester);
}
