import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

void main() {
  test('HSL', () {
    expect(toHsl(0xFF0000FF), (h: 240.0, s: 1.0, l: 0.5));
    expect(fromHsl((h: 120, s: 1, l: 0.5)), 0xFF00FF00);
    expect(fromHsl(toHsl(0xFF336699)), 0xFF336699);
  });

  test('OKLCH', () {
    final red = toOklch(0xFFFF0000);
    expect(red.l, closeTo(0.628, 0.001));
    expect(red.c, closeTo(0.2577, 0.001));
    expect(red.h, closeTo(29.23, 0.1));
    expect(toOklch(0xFFFFFFFF).l, closeTo(1, 0.001));
    expect(toOklch(0xFF808080).c, closeTo(0, 0.001));
    for (final color in [0xFF000000, 0xFF336699, 0xFFFFCC00]) {
      expect(fromOklch(toOklch(color)), color);
    }
  });

  test('harmonies', () {
    expect(harmonyColors(0xFFFF0000, Harmony.complementary), [0xFF00FFFF]);
    expect(
      harmonyColors(0xFFFF0000, Harmony.analogous),
      [0xFFFF0080, 0xFFFF8000],
    );
    expect(
      harmonyColors(0x80FF0000, Harmony.triadic),
      [0x8000FF00, 0x800000FF],
    );
  });

  test('contrast', () {
    expect(contrastRatio(0xFF000000, 0xFFFFFFFF), closeTo(21, 1e-9));
    expect(contrastRatio(0x00000000, 0xFFFFFFFF), closeTo(1, 1e-9));
    expect(contrastRatio(0xFF777777, 0xFFFFFFFF), closeTo(4.48, 0.01));
    expect(hasReadableContrast(0xFF777777, 0xFFFFFFFF), isFalse);
    expect(hasReadableContrast(0xFF777777, 0xFFFFFFFF, large: true), isTrue);
  });
}
