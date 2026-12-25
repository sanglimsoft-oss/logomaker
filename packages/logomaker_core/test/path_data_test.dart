import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

void main() {
  String normalized(String data) => formatPathData(parsePathData(data));

  test('lines, relative moves and close', () {
    expect(
      normalized('M10 10 h5 v5 H0 V0 z'),
      'M10 10 L15 10 L15 15 L0 15 L0 0 Z',
    );
    expect(normalized('m1,1 2,0 0,2'), 'M1 1 L3 1 L3 3');
    expect(normalized('M1 1 l1 0 z l0 1'), 'M1 1 L2 1 Z L1 2');
  });

  test('smooth curves mirror the previous handle', () {
    expect(
      normalized('M0 0 C0 10 10 10 10 0 S20-10 20 0'),
      'M0 0 C0 10 10 10 10 0 C10 -10 20 -10 20 0',
    );
    expect(
      normalized('M0 0 Q5 10 10 0 T20 0'),
      'M0 0 Q5 10 10 0 Q15 -10 20 0',
    );
  });

  test('arc flags may be written without separators', () {
    expect(normalized('M0 0a5 5 0 015 5'), 'M0 0 A5 5 0 0 1 5 5');
  });

  test('empty data has no steps', () {
    expect(parsePathData('  '), isEmpty);
  });

  test('malformed data', () {
    for (final bad in [
      'L0 0',
      'M0',
      'M0 0 X',
      'M0 0 z 1 1',
      'M0 0 A1 1 0 2 0 1 1',
      'M1e999 0',
    ]) {
      expect(() => parsePathData(bad), throwsFormatException, reason: bad);
    }
  });
}
