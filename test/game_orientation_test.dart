import 'package:animal_sounds_flutter/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final requests = <List<Object?>>[];

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    requests.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        requests.add(call.arguments as List<Object?>);
      }
      return null;
    });
  });

  void useDisplay(WidgetTester tester, Size size) {
    tester.view.display
      ..devicePixelRatio = 3
      ..size = size * 3;
    addTearDown(tester.view.display.reset);
    addTearDown(tester.view.reset);
  }

  const portrait = ['DeviceOrientation.portraitUp'];
  const app = PhonePortraitLock(child: SizedBox());

  for (final (name, size, expected) in const [
    ('a phone', Size(411, 891), portrait),
    ('a phone started on its side', Size(891, 411), portrait),
    ('a small tablet', Size(600, 960), <String>[]),
    ('a tablet on its side', Size(1280, 800), <String>[]),
  ]) {
    testWidgets('$name asks for ${expected.isEmpty ? 'any' : 'portrait'}',
        (tester) async {
      useDisplay(tester, size);
      await tester.pumpWidget(app);
      expect(requests, [expected]);
    });
  }

  testWidgets('a tablet in split screen still turns freely', (tester) async {
    useDisplay(tester, const Size(800, 1280));
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(390, 1280) * 3;
    await tester.pumpWidget(app);
    expect(requests, [<String>[]]);
  });

  testWidgets('waits for the display size and follows a foldable',
      (tester) async {
    useDisplay(tester, Size.zero);
    await tester.pumpWidget(app);
    expect(requests, isEmpty);

    tester.view.display.size = const Size(360, 800) * 3;
    tester.binding.handleMetricsChanged();
    tester.binding.handleMetricsChanged();
    expect(requests, [portrait]);

    tester.view.display.size = const Size(700, 800) * 3;
    tester.binding.handleMetricsChanged();
    expect(requests, [portrait, <String>[]]);
  });
}
