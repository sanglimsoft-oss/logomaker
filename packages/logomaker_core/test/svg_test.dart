import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

void main() {
  test('export writes background, transform and paint', () {
    final document = LogoDocument(
      width: 100,
      height: 50,
      background: 0xFFFFFFFF,
      objects: [
        PathObject(
          id: 'p',
          pathData: 'M0 0 L1 0 Z',
          width: 1,
          height: 1,
          style: Style(
            transform: Matrix2x3.translation(2, 3),
            fill: 0x80FF0000,
            opacity: 0.5,
          ),
        ),
      ],
    );
    final svg = exportSvg(document);
    expect(
      svg,
      '<svg xmlns="http://www.w3.org/2000/svg" width="100" height="50" '
      'viewBox="0 0 100 50"><rect width="100" height="50" fill="#ffffff"/>'
      '<g transform="matrix(1 0 0 1 2 3)" opacity="0.5">'
      '<path d="M0 0 L1 0 Z" fill="#ff0000" fill-opacity="0.502"/></g></svg>',
    );
    final path = importSvgPaths(svg).single;
    expect(path.transform.toJson(), [1, 0, 0, 1, 2, 3]);
    expect(path.fill, 0xFFFF0000);
  });

  test('export escapes text and embeds images inside groups', () {
    final svg = exportSvg(
      LogoDocument(
        width: 10,
        height: 10,
        objects: [
          GroupObject(
            id: 'g',
            children: [
              TextObject(
                id: 't',
                text: '<a & "b">\u0000',
                fontFamily: 'x" onload="y',
                width: 10,
                height: 10,
                fontSize: 5,
              ),
              ImageObject(
                id: 'i',
                mimeType: 'image/png',
                data: 'AAAA',
                width: 4,
                height: 4,
              ),
            ],
          ),
        ],
      ),
    );
    expect(svg, contains('&lt;a &amp; &quot;b&quot;&gt;</text>'));
    expect(svg, contains('font-family="x&quot; onload=&quot;y"'));
    expect(svg, contains('href="data:image/png;base64,AAAA"'));
    expect(importSvgPaths(svg), isEmpty);
  });

  test('curved text is written one character at a time', () {
    final svg = exportSvg(
      LogoDocument(
        width: 10,
        height: 10,
        objects: [
          TextObject(
            id: 't',
            text: 'ab',
            width: 10,
            height: 10,
            fontSize: 5,
            curve: Curve(radius: 20, widths: [4, 4]),
          ),
        ],
      ),
    );
    expect('<text '.allMatches(svg).length, 2);
    expect(svg, contains('>a</text>'));
    expect(svg, contains('>b</text>'));
  });

  test('import keeps paths only and applies group attributes', () {
    final paths = importSvgPaths(
      '<?xml version="1.0"?><!DOCTYPE svg><svg><!-- note -->'
      '<script><path d="M0 0"/></script>'
      '<use href="https://example.com/a.svg#x"/>'
      '<defs><path d="M9 9"/></defs>'
      '<g transform="translate(10 20)" fill="#0f0">'
      '<path d="M0 0L1 1"/>'
      '<path d="M0 0" transform="scale(2)" style="fill: none"/>'
      '</g></svg>',
    );
    expect(paths.length, 2);
    expect(paths[0].transform.toJson(), [1, 0, 0, 1, 10, 20]);
    expect(paths[0].fill, 0xFF00FF00);
    expect(formatPathData(paths[0].commands), 'M0 0 L1 1');
    expect(paths[1].transform.toJson(), [2, 0, 0, 2, 10, 20]);
    expect(paths[1].fill, isNull);
  });

  test('transform lists apply right to left', () {
    final m = parseSvgTransform('translate(5,0) scale(2) ');
    expect(m.apply((x: 1, y: 1)), (x: 7.0, y: 2.0));
  });

  test('malformed SVG', () {
    for (final bad in [
      '',
      'text',
      '<html/>',
      '<svg>',
      '<svg></g>',
      '<svg><!-- </svg>',
      '<svg><path d="oops"/></svg>',
      '<svg><g transform="spin(1)"/></svg>',
    ]) {
      expect(() => importSvgPaths(bad), throwsFormatException, reason: bad);
    }
  });
}
