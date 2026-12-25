import 'package:animal_sounds_flutter/home/home_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Who hides and who has come out.
void main() {
  void run(HomeModel model, double seconds) {
    for (var t = 0.0; t < seconds; t += .02) {
      model.tick(.02);
    }
  }

  test('an animal is where it was left', () {
    final model = HomeModel()
      ..show(1, found: true)
      ..show(2, found: false);
    expect(model.out(1), 1);
    expect(model.out(2), 0);
    run(model, 2);
    expect(model.out(1), 1);
    expect(model.out(2), 0);
  });

  test('one that was found in the meantime comes out', () {
    final model = HomeModel()
      ..show(1, found: false)
      ..show(1, found: true);
    expect(model.out(1), 0);
    var last = 0.0;
    for (var t = 0.0; t < 2; t += .02) {
      model.tick(.02);
      expect(model.out(1), inInclusiveRange(last, 1));
      last = model.out(1);
    }
    expect(last, 1);
  });

  test('two come out one after the other', () {
    final model = HomeModel();
    for (final found in [false, true]) {
      model
        ..show(1, found: found)
        ..show(2, found: found);
    }
    run(model, .7);
    expect(model.out(1), greaterThan(model.out(2)));
    run(model, 2);
    expect(model.out(2), 1);
  });

  test('being told again does not start it again', () {
    final model = HomeModel()
      ..show(1, found: false)
      ..show(1, found: true);
    run(model, .7);
    final half = model.out(1);
    expect(half, inExclusiveRange(0, 1));
    model.show(1, found: true);
    expect(model.out(1), half);
    run(model, 2);
    expect(model.out(1), 1);
  });

  test('a long pause is not made up for', () {
    final model = HomeModel()
      ..show(1, found: false)
      ..show(1, found: true)
      ..tick(60);
    expect(model.time, lessThan(.1));
    expect(model.out(1), lessThan(.5));
  });

  test('with reduced motion nothing moves and all is said at once', () {
    final model = HomeModel()
      ..calm = true
      ..show(1, found: false)
      ..show(1, found: true);
    expect(model.out(1), 1);
    run(model, 1);
    expect(model.time, 0);
  });

  test('reduced motion ends a jump that is under way', () {
    final model = HomeModel()
      ..show(1, found: false)
      ..show(1, found: true);
    run(model, .7);
    model.calm = true;
    expect(model.out(1), 1);
  });

  test('its listeners hear of every step', () {
    var heard = 0;
    final model = HomeModel()..addListener(() => heard++);
    model
      ..tick(.02)
      ..tick(.02);
    expect(heard, 2);
  });
}
