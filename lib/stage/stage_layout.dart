import 'dart:math';

import 'package:flutter/widgets.dart';

import 'stage_facts.dart';

/// Where everything on the stage has its place. The animal gets all the room
/// between the texts and the buttons, and nothing lies on top of anything.
class StageLayout {
  /// For a screen of this [size], whose system bars cover the [padding], and
  /// an animal that fills the [box] of its picture.
  StageLayout(
    this.size,
    EdgeInsets padding,
    StageBox box,
    TextDirection direction,
  ) {
    final mirrored = direction == TextDirection.rtl;
    final safe = Rect.fromLTRB(
      mirrored ? padding.right : padding.left,
      padding.top,
      size.width - (mirrored ? padding.left : padding.right),
      size.height - padding.bottom,
    );
    if (size.width > size.height && size.height < 480) {
      _placeBeside(safe, box);
    } else {
      _placeBelow(safe, box);
    }
    if (mirrored) _mirror();
  }

  final Size size;

  late Rect back, heart, paw, previous, next;

  /// The most room the sign with the name may take.
  late Rect name;

  /// The most room the fact may take; null when the animal needs it.
  Rect? fact;

  /// Information, colouring and recorder.
  late List<Rect> tools;

  /// The animal itself, without the empty edge of its picture.
  late Rect animal;

  Offset get feet => animal.bottomCenter;

  /// [usual] on a phone of 360 x 640, more on a bigger screen.
  double _grown(double usual, double least, double most) {
    final upright = size.height >= 480;
    final side = upright
        ? min(size.width, size.height * 360 / 640)
        : size.height;
    return (usual * side / 360).clamp(least, most);
  }

  /// A phone that is held upright, and every tablet: the buttons in a row
  /// below the animal, the tools in a column beside it.
  void _placeBelow(Rect safe, StageBox box) {
    final button = _grown(52, 48, 84), tool = _grown(48, 48, 76);
    final print = _grown(112, 92, 168), board = _grown(66, 56, 104);
    final edge = _grown(12, 10, 24), gap = _grown(10, 8, 18);

    final top = safe.top + 8;
    back = Rect.fromLTWH(safe.left + edge, top, button, button);
    heart =
        Rect.fromLTWH(safe.right - edge - button, top, button, button);
    name = Rect.fromLTRB(back.right + gap, top, heart.left - gap, top + button);

    final row = safe.bottom - edge - print / 2;
    paw = Rect.fromCenter(
        center: Offset(safe.center.dx, row), width: print, height: print);
    final wide = board * 1.42;
    final aside = max(edge, safe.width / 2 - print / 2 - wide - edge * 3);
    previous = Rect.fromLTWH(safe.left + aside, row - board / 2, wide, board);
    next = Rect.fromLTWH(
        safe.right - aside - wide, row - board / 2, wide, board);

    final floor = paw.top - gap * 2;
    final slot = _grown(58, 50, 92);
    final room = min(safe.width - edge * 4, 560.0);
    final text = Rect.fromCenter(
      center: Offset(safe.center.dx, name.bottom + gap + slot / 2),
      width: room,
      height: slot,
    );
    // The animal comes first.
    fact = floor - text.bottom - gap >= size.height * .34 ? text : null;
    final ceiling = (fact ?? name).bottom + gap;

    final column = tool * 3 + gap * 2;
    final start = min(floor - column, (ceiling + floor - column) / 2 + gap);
    tools = [
      for (var i = 0; i < 3; i++)
        Rect.fromLTWH(safe.right - edge - tool, start + i * (tool + gap), tool,
            tool),
    ];
    _placeAnimal(
      Rect.fromLTRB(
          safe.left + edge / 2, ceiling, tools.first.left - gap / 2, floor),
      box,
    );
  }

  /// A phone on its side: texts on one side of the animal, buttons on the
  /// other.
  void _placeBeside(Rect safe, StageBox box) {
    const button = 48.0, gap = 8.0, edge = 12.0;
    final print = _grown(92, 80, 104), board = _grown(56, 48, 64);
    final wide = board * 1.42;
    final top = safe.top + gap, bottom = safe.bottom - gap;
    final column = max(safe.width * .29, button * 2 + gap);

    back = Rect.fromLTWH(safe.left + edge, top, button, button);
    heart = Rect.fromLTWH(back.right + gap, top, button, button);
    name = Rect.fromLTWH(back.left, back.bottom + gap, column, 44);
    previous = Rect.fromLTWH(back.left, bottom - board, wide, board);
    final text = Rect.fromLTRB(name.left, name.bottom + gap, name.right,
        min(name.bottom + gap + 72, previous.top - gap));
    fact = text.height >= 44 ? text : null;

    tools = [
      for (var i = 0; i < 3; i++)
        Rect.fromLTWH(safe.right - edge - button * (3 - i) - gap * (2 - i), top,
            button, button),
    ];
    next = Rect.fromLTWH(safe.right - edge - wide, bottom - board, wide, board);
    paw = Rect.fromLTWH(
      (tools.first.left + tools.last.right - print) / 2,
      min(next.top - gap, (tools.first.bottom + next.top + print) / 2) - print,
      print,
      print,
    );
    _placeAnimal(
      Rect.fromLTRB(name.right + gap, top, tools.first.left - gap,
          bottom - board * .35),
      box,
    );
  }

  /// As big as it can be in [room], on its lower edge, and in the middle of
  /// the screen if that is possible. A little headroom is left for the hop.
  void _placeAnimal(Rect room, StageBox box) {
    final shape = box.width / box.height;
    final height = min(room.height * .96, room.width / shape);
    final half = height * shape / 2;
    final middle =
        (size.width / 2).clamp(room.left + half, room.right - half + .001);
    animal = Rect.fromLTWH(
        middle - half, room.bottom - height, half * 2, height);
  }

  void _mirror() {
    Rect flip(Rect rect) => Rect.fromLTRB(
        size.width - rect.right, rect.top, size.width - rect.left, rect.bottom);
    back = flip(back);
    heart = flip(heart);
    name = flip(name);
    fact = fact == null ? null : flip(fact!);
    tools = [for (final tool in tools) flip(tool)];
    paw = flip(paw);
    previous = flip(previous);
    next = flip(next);
    animal = flip(animal);
  }
}
