import 'package:animal_sounds_flutter/stage/stage_facts.dart';
import 'package:animal_sounds_flutter/stage/stage_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Lets [seconds] pass at 60 frames a second.
  void pass(StageModel model, double seconds, [void Function()? eachFrame]) {
    for (var i = 0; i < (seconds * 60).round(); i++) {
      model.tick(1 / 60);
      eachFrame?.call();
    }
  }

  // One second at full voice.
  final loud = CallLevels('z' * 30);

  test('the level follows the call and falls after it', () {
    final model = StageModel()..call(loud);
    pass(model, .5);
    expect(model.level, greaterThan(.9));
    expect(model.calling, isTrue);
    pass(model, 1);
    expect(model.calling, isFalse);
    expect(model.level, lessThan(.05));
  });

  test('hushing ends the call at once', () {
    final model = StageModel()..call(loud);
    pass(model, .4);
    model.hush();
    expect(model.calling, isFalse);
    pass(model, .4);
    expect(model.level, lessThan(.05));
  });

  test('a hop goes up, comes down and lands', () {
    final model = StageModel()..hop();
    var highest = 0.0, hardest = 0.0;
    pass(model, 1, () {
      if (model.lift > highest) highest = model.lift;
      if (model.land > hardest) hardest = model.land;
    });
    expect(highest, closeTo(1, .02));
    expect(hardest, greaterThan(.9));
    expect(model.lift, 0);
    expect(model.land, 0);
  });

  test('a loud call bends the grass and sends out rings', () {
    final model = StageModel()..call(loud);
    pass(model, .7);
    expect(model.wind, greaterThan(.5));
    expect(model.rings, isNotEmpty);
    expect(model.bits, isNotEmpty);
    pass(model, 8);
    expect(model.wind, lessThan(.05));
    expect(model.rings, isEmpty);
  });

  test('with reduced motion only the level is left', () {
    final model = StageModel()
      ..calm = true
      ..hop()
      ..call(loud);
    pass(model, .5, () {
      expect(model.lift, 0);
      expect(model.land, 0);
      expect(model.wind, 0);
      expect(model.rings, isEmpty);
      expect(model.bits, isEmpty);
    });
    expect(model.level, greaterThan(.9));
  });

  test('switching to reduced motion stops what is under way', () {
    final model = StageModel()
      ..hop()
      ..call(loud);
    pass(model, .3);
    model.calm = true;
    expect(model.lift, 0);
    expect(model.wind, 0);
    expect(model.rings, isEmpty);
    expect(model.bits, isEmpty);
  });

  test('a minute in the background counts as one frame', () {
    final model = StageModel()..call(loud);
    pass(model, .2);
    final before = model.time;
    model.tick(60);
    expect(model.time - before, closeTo(.05, .001));
    expect(model.calling, isTrue);
  });

  test('ten taps a second for a minute do not pile up', () {
    final model = StageModel();
    var most = 0;
    for (var tap = 0; tap < 600; tap++) {
      model
        ..hop()
        ..call(loud);
      pass(model, .1, () {
        if (model.bits.length > most) most = model.bits.length;
      });
    }
    expect(most, inInclusiveRange(1, StageModel.mostBits));
    expect(model.rings.length, lessThan(10));
  });

  test('the listeners are told once per frame', () {
    var told = 0;
    final model = StageModel()..addListener(() => told++);
    pass(model, 1);
    expect(told, 60);
  });
}
