import 'dart:math';

import 'package:animal_sounds_flutter/front/hand_hint.dart';
import 'package:animal_sounds_flutter/map/shelf.dart';
import 'package:animal_sounds_flutter/nature/log_button.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paw.dart';
import 'package:animal_sounds_flutter/nature/plank.dart';
import 'package:animal_sounds_flutter/nature/tones.dart';
import 'package:animal_sounds_flutter/nature/touch.dart';
import 'package:animal_sounds_flutter/pages/animal_info_page.dart';
import 'package:animal_sounds_flutter/pages/animal_list_page.dart';
import 'package:animal_sounds_flutter/pages/credits_page.dart';
import 'package:animal_sounds_flutter/pages/gear_page.dart';
import 'package:animal_sounds_flutter/pages/parent_dashboard_page.dart';
import 'package:animal_sounds_flutter/pages/remove_ads_page.dart';
import 'package:animal_sounds_flutter/pages/settings.dart';
import 'package:animal_sounds_flutter/pages/stage_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/stage/animal_photo.dart';
import 'package:animal_sounds_flutter/widgets/pressable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_pages.dart';
import 'audio_fakes.dart';
import 'layout_harness.dart';

/// Something a finger can tap, as it lies on the screen.
class _Thing {
  _Thing(this.element, this.rect, this.seen);

  final Element element;
  final Rect rect;

  /// What is left of [rect] in the list it may be in.
  final Rect seen;

  Widget get widget => element.widget;

  @override
  String toString() {
    final widget = this.widget;
    final parents = <String>[];
    element.visitAncestorElements((parent) {
      final name = '${parent.widget.runtimeType}';
      if (RegExp(r'^_?[A-Z]\w+$').hasMatch(name) &&
          parent.widget is! SingleChildRenderObjectWidget &&
          !name.contains('Builder')) {
        parents.add(name);
      }
      return parents.length < 3;
    });
    return '${widget is Pressable ? widget.semanticLabel : widget.runtimeType}'
        ' in ${parents.join(' < ')}'
        ' ${rect.left.round()},${rect.top.round()}'
        ' ${rect.width.toStringAsFixed(1)}x${rect.height.toStringAsFixed(1)}';
  }
}

/// A child is not meant to find these: small and at the edge.
bool _forParents(Element element) {
  bool isOne(Widget widget) =>
      widget is ParentButton || widget is LogButton && widget.forParents;
  if (isOne(element.widget)) return true;
  var found = false;
  element.visitAncestorElements((parent) => !(found = isOne(parent.widget)));
  return found;
}

bool _taps(Widget widget) => switch (widget) {
      Pressable() => widget.onTap != null,
      GestureDetector() => widget.onTap != null || widget.onTapDown != null,
      ButtonStyleButton() => widget.onPressed != null,
      IconButton() => widget.onPressed != null,
      InkResponse() => widget.onTap != null,
      _ => false,
    };

Rect _rectOf(RenderBox box) =>
    MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

List<_Thing> _things(WidgetTester tester) {
  final things = <_Thing>[];
  void look(Element element) {
    if (_taps(element.widget)) {
      final box = element.renderObject! as RenderBox;
      final rect = _rectOf(box);
      var seen = rect.intersect(Offset.zero &
          tester.view.physicalSize / tester.view.devicePixelRatio);
      RenderObject child = box;
      for (var parent = box.parent; parent != null; parent = parent.parent) {
        final clip = parent.describeApproximatePaintClip(child);
        if (clip != null) {
          seen = seen.intersect(
              MatrixUtils.transformRect(parent.getTransformTo(null), clip));
        }
        child = parent;
      }
      if (seen.width > 1 && seen.height > 1) {
        things.add(_Thing(element, rect, seen));
      }
      // What it is made of is not a second thing, but one may lie on it.
      if (element.widget is! Pressable) return;
      final inside = element.findRenderObject();
      void deeper(Element child) {
        if (child.widget is Pressable) {
          look(child);
        } else {
          child.visitChildren(deeper);
        }
      }

      if (inside != null) element.visitChildren(deeper);
      return;
    }
    element.debugVisitOnstageChildren(look);
  }

  look(tester.element(find.byType(Navigator).first));
  return things;
}

/// The rim of [Touch], in one of the shapes it comes in.
bool _isRim(Widget widget) => switch (widget) {
      TouchFrame() => {Colors.white, Tones.paw}.contains(widget.rimColor),
      Plank() => widget.rim,
      PaperTile() => widget.raised || widget.onTap != null,
      PhotoPrint() => true,
      // Grey while its animal has no sound.
      PawFace() => widget.edge != null,
      PaperSheet() => widget.rim,
      DecoratedBox(
        decoration: BoxDecoration(border: Border(top: final BorderSide side))
      ) =>
        side.width >= 4 && {Colors.white, Tones.paw}.contains(side.color),
      _ => false,
    };

bool _hasRim(Element element) {
  var found = _isRim(element.widget);
  void look(Element child) {
    if (found) return;
    found = _isRim(child.widget);
    child.visitChildren(look);
  }

  element.visitChildren(look);
  if (!found) {
    element.visitAncestorElements((parent) {
      found = _isRim(parent.widget);
      return !found && parent.widget is! Scrollable;
    });
  }
  return found;
}

double _between(Rect a, Rect b) {
  final dx = max(0.0, max(a.left - b.right, b.left - a.right));
  final dy = max(0.0, max(a.top - b.bottom, b.top - a.bottom));
  return sqrt(dx * dx + dy * dy);
}

void main() {
  setUpAll(loadAppFonts);
  setUp(FakeAudio.install);
  tearDown(() => AdService().resetEntitlementForTesting());

  // The animals of the longest names are not the ones that call.
  final dog = AnimalRepository.familiarFirst.first;
  for (final page in [
    ...appPages,
    () => StagePage(animal: dog),
    () => AnimalInfoPage(animal: dog),
  ]) {
    final widget = page();
    if (widget is AnimalListPage ||
        widget is GearPage ||
        widget is RemoveAdsPage ||
        widget is ParentDashboardPage ||
        widget is SettingsPage ||
        widget is CreditsPage) {
      continue;
    }
    testWidgets('${widget.runtimeType}', (tester) async {
      final wrong = <String>[];
      for (final screen in const [
        Size(320, 568), Size(360, 640), Size(360, 800), Size(411, 915), //
        Size(740, 360), Size(800, 1280), Size(1280, 800),
      ]) {
        await pumpPage(tester, page(),
            language: 'de-DE', width: screen.width, height: screen.height);
        await tester.pump(const Duration(milliseconds: 1500));
        final things = _things(tester);
        for (final (i, thing) in things.indexed) {
          // Around the sign of a home a finger opens the home as well.
          final sign = find
              .descendant(
                  of: find.byWidget(thing.widget),
                  matching: find.byType(HomeSign))
              .evaluate()
              .isNotEmpty;
          final least = sign || _forParents(thing.element) ? 48 : Touch.least;
          if (thing.rect.shortestSide < least - .5) {
            wrong.add('$screen small: $thing');
          }
          final widget = thing.widget;
          // The animal on the stage: it is no button.
          final animal = widget is GestureDetector && widget.child == null;
          if (!animal &&
              !_forParents(thing.element) &&
              !_hasRim(thing.element)) {
            wrong.add('$screen no rim: $thing');
          }
          for (final other in things.skip(i + 1)) {
            final near = _between(thing.seen, other.seen);
            if (near < Touch.gap - .5) {
              wrong.add('$screen near ${near.toStringAsFixed(1)}: '
                  '$thing | $other');
            }
          }
        }
        // And nothing else has the rim.
        final tappable = {for (final thing in things) thing.element};
        for (final element in find
            .byWidgetPredicate(_isRim, skipOffstage: true)
            .evaluate()) {
          var taps = _taps(element.widget);
          void look(Element child) {
            taps = taps || tappable.contains(child) || _taps(child.widget);
            if (!taps) child.visitChildren(look);
          }

          element.visitChildren(look);
          element.visitAncestorElements((parent) {
            taps = taps ||
                _taps(parent.widget) ||
                parent.widget is Pressable ||
                // It shows where to tap.
                parent.widget is HandHint;
            return !taps;
          });
          if (!taps) wrong.add('$screen only looks so: ${element.widget}');
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
      }
      expect(wrong, isEmpty, reason: wrong.join('\n'));
    });
  }
}
