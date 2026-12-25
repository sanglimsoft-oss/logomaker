import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

void main() {
  test('text is centered on the top of the circle', () {
    final glyphs = layoutArcText([10, 10], radius: 100);
    expect(glyphs[0].x, closeTo(-4.997917, 1e-5));
    expect(glyphs[0].y, closeTo(-99.875026, 1e-5));
    expect(glyphs[0].angle, closeTo(-0.05, 1e-9));
    expect(glyphs[1].x, closeTo(4.997917, 1e-5));
    expect(glyphs[1].angle, closeTo(0.05, 1e-9));
  });

  test('bottom text still reads left to right', () {
    final glyphs = layoutArcText([10, 10], radius: 100, below: true);
    expect(glyphs[0].x, closeTo(-4.997917, 1e-5));
    expect(glyphs[0].y, closeTo(99.875026, 1e-5));
    expect(glyphs[0].angle, closeTo(0.05, 1e-9));
  });

  test('arc text edge cases', () {
    expect(layoutArcText([], radius: 1), isEmpty);
    expect(() => layoutArcText([1], radius: 0), throwsArgumentError);
  });

  test('simple shapes', () {
    expect(rectanglePath(10, 20), 'M0 0 L10 0 L10 20 L0 20 Z');
    expect(polygonPath(100, 100, 4), 'M50 0 L100 50 L50 100 L0 50 Z');
    expect(
      ellipsePath(10, 4),
      'M0 2 A5 2 0 0 1 10 2 A5 2 0 0 1 0 2 Z',
    );
    expect(parsePathData(starPath(10, 10)).length, 11);
  });

  test('every shape parses', () {
    for (final path in [
      rectanglePath(10, 10, radius: 3),
      shieldPath(10, 12),
      ribbonPath(40, 10),
    ]) {
      expect(parsePathData(path).last, isA<ClosePath>());
    }
  });

  test('bad shape arguments', () {
    expect(() => rectanglePath(0, 1), throwsArgumentError);
    expect(() => polygonPath(1, 1, 2), throwsArgumentError);
    expect(() => starPath(1, 1, innerRatio: 0), throwsArgumentError);
    expect(() => ribbonPath(1, 1, notch: 0.5), throwsArgumentError);
  });
}
