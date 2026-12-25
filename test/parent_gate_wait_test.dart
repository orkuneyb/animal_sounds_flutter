import 'package:animal_sounds_flutter/utils/parent_gate_wait.dart';
import 'package:flutter_test/flutter_test.dart';

/// How long the parent gate takes no answer after a wrong one.
void main() {
  late Duration now;
  late ParentGateWait wait;

  setUp(() {
    now = const Duration(hours: 1);
    wait = ParentGateWait(elapsed: () => now);
  });

  void pass(Duration time) => now += time;

  test('there is none before a wrong answer', () {
    expect(wait.left, Duration.zero);
  });

  test('it is 10 seconds after the first wrong answer', () {
    wait.wrongAnswer();
    expect(wait.left, const Duration(seconds: 10));
    pass(const Duration(milliseconds: 9999));
    expect(wait.left, const Duration(milliseconds: 1));
    pass(const Duration(milliseconds: 1));
    expect(wait.left, Duration.zero);
    pass(const Duration(days: 1));
    expect(wait.left, Duration.zero);
  });

  test('it is 30 seconds after every further wrong answer', () {
    wait.wrongAnswer();
    for (var i = 0; i < 3; i++) {
      pass(const Duration(minutes: 5));
      wait.wrongAnswer();
      expect(wait.left, const Duration(seconds: 30));
    }
  });

  test('a right answer starts the count again', () {
    wait.wrongAnswer();
    pass(const Duration(seconds: 10));
    wait.wrongAnswer();
    pass(const Duration(seconds: 30));
    wait.rightAnswer();
    expect(wait.left, Duration.zero);
    wait.wrongAnswer();
    expect(wait.left, const Duration(seconds: 10));
  });

  test('without a given clock it runs on real time', () async {
    final real = ParentGateWait()..wrongAnswer();
    final before = real.left;
    expect(before, lessThanOrEqualTo(const Duration(seconds: 10)));
    expect(before, greaterThan(const Duration(seconds: 9)));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(
      before - real.left,
      greaterThanOrEqualTo(const Duration(milliseconds: 50)),
    );
  });
}
