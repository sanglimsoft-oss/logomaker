import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

void main() {
  test('text can be exported as outlines and keeps letter spacing', () {
    final document = LogoDocument(
      width: 100,
      height: 100,
      objects: [
        TextObject(
          id: 't',
          text: 'Hi',
          width: 20,
          height: 10,
          fontSize: 10,
          letterSpacing: 3,
        ),
      ],
    );
    final svg = exportSvg(document, textOutline: (_) => 'M0 0 L1 1 Z');
    expect(svg, contains('<path d="M0 0 L1 1 Z"'));
    expect(svg, isNot(contains('<text')));
    final copy = LogoDocument.decode(document.encode());
    expect((copy.objects.single as TextObject).letterSpacing, 3);
  });
}
