import 'dart:math';

import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final tilted = box('r', 0, 0, 100, 10).withStyle(
    Style(transform: Matrix2x3.rotation(pi / 4)),
  );

  test('a rotated box is tested exactly', () {
    expect(containsPoint(tilted, (x: 30, y: 32)), isTrue);
    // Inside the axis-aligned bounds but outside the box.
    expect(containsPoint(tilted, (x: 30, y: 5)), isFalse);
  });

  test('the topmost object wins, also inside groups', () {
    final document = LogoDocument(
      width: 100,
      height: 100,
      objects: [
        box('low', 0, 0, 20, 20),
        GroupObject(id: 'g', children: [box('in', 10, 10, 20, 20)]),
      ],
    );
    expect(hitTest(document, (x: 15, y: 15)), 'g');
    expect(hitTest(document, (x: 5, y: 5)), 'low');
    expect(hitTest(document, (x: 90, y: 90)), isNull);
    expect(
      selectionBounds(document, {'low', 'g'}),
      const Bounds(0, 0, 30, 30),
    );
    expect(selectionBounds(document, {}), isNull);
  });

  test('handles follow rotation', () {
    final plain = handlesOf(box('b', 0, 0, 10, 20));
    expect(plain[Handle.bottomRight], (x: 10.0, y: 20.0));
    expect(plain[Handle.rotate], (x: 5.0, y: -24.0));
    final turned = handlesOf(
      box('b', 0, 0, 10, 20).withStyle(
        Style(transform: Matrix2x3.rotation(pi / 2)),
      ),
    );
    expect(turned[Handle.rotate]!.x, closeTo(24, 1e-9));
    expect(turned[Handle.rotate]!.y, closeTo(5, 1e-9));
  });

  test('snapping finds the nearest line per axis', () {
    final snap = snapToGuides(
      const Bounds(103, 50, 123, 70),
      [const Bounds(0, 0, 200, 200)],
    );
    expect(snap, (dx: -3.0, dy: 0.0, guideX: 100.0, guideY: null));
  });

  test('a flattened object cannot be hit', () {
    final flat = box('b', 0, 0, 1, 1).withStyle(
      Style(transform: Matrix2x3(0, 0, 0, 0, 0, 0)),
    );
    expect(containsPoint(flat, (x: 0, y: 0)), isFalse);
  });
}
