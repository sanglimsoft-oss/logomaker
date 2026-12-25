import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logomaker/data/drafts.dart';
import 'package:logomaker/export/export.dart';
import 'package:logomaker/export/import.dart';
import 'package:logomaker/fonts/catalog.dart';
import 'package:logomaker/fonts/font_book.dart';
import 'package:logomaker/library/shapes_library.dart';
import 'package:logomaker/library/templates.dart';
import 'package:logomaker/render/renderer.dart';
import 'package:logomaker/render/text_layout.dart';
import 'package:logomaker_core/logomaker_core.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonts = FontBook(DiskBundle());

  test('icons are many, unique and valid', () {
    expect(libraryIcons.length, greaterThanOrEqualTo(300));
    expect(iconsById.length, libraryIcons.length);
    for (final icon in libraryIcons) {
      expect(parsePathData(icon.path), isNotEmpty, reason: icon.id);
      expect(iconCategories, contains(icon.category), reason: icon.id);
    }
    expect(searchIcons('coffee'), isNotEmpty);
  });

  test('every font draws letters', () async {
    await fonts.ensure(fontFamilies);
    for (final family in fontFamilies) {
      expect(File('assets/fonts/$family.ttf').existsSync(), isTrue);
      final shape = layoutText(fonts, text: 'A가', family: family, size: 100);
      expect(shape.commands, isNotEmpty, reason: family);
      expect(shape.widths, hasLength(2));
    }
  });

  test('every template builds in both languages and exports SVG', () async {
    await fonts.ensure(fontFamilies);
    expect(templateSpecs.length, greaterThanOrEqualTo(100));
    final renderer = LogoRenderer(fonts);
    for (final spec in templateSpecs) {
      for (final language in ['en', 'ko']) {
        final document = spec.build(fonts, language);
        final svg = await exportSvgText(renderer, document);
        expect(svg, isNot(contains('<text')), reason: spec.id);
      }
    }
    expect(findTemplates('카페'), isNotEmpty);
    expect(findTemplates('zzzz'), isEmpty);
  });

  test('curved text and spacing survive a round trip', () async {
    await fonts.ensure(['Poppins-Bold']);
    final text = makeText(
      fonts,
      id: 'a',
      text: 'ROUND LOGO',
      family: 'Poppins-Bold',
      size: 80,
      spacing: 6,
      radius: 300,
    );
    final document = LogoDocument(width: 1000, height: 1000, objects: [text]);
    final copy = LogoDocument.decode(document.encode());
    expect((copy.objects.single as TextObject).letterSpacing, 6);
    final pdf = await exportPdf(LogoRenderer(fonts), copy);
    expect(latin1.decode(pdf.sublist(0, 4)), '%PDF');
  });

  test('imports SVG paths as a centered group', () {
    final document = LogoDocument(width: 1000, height: 1000);
    final object = importSvg(
      '<svg viewBox="0 0 10 10"><path d="M2 2 H8 V8 Z" fill="#f00"/></svg>',
      'g',
      document,
    );
    final box = boundsOf(object);
    expect(box.center.x, closeTo(500, 0.01));
    expect(box.width, closeTo(600, 0.01));
    expect(() => importSvg('<svg/>', 'g', document), throwsFormatException);
  });

  test('imports basic SVG shapes, strokes and class colors', () {
    final document = LogoDocument(width: 1000, height: 1000);
    final object = importSvg(
      '<svg><style>.a{fill:#00f}</style>'
          '<defs><linearGradient id="g"><stop stop-color="red"/>'
          '</linearGradient></defs>'
          '<rect class="a" width="10" height="10"/>'
          '<circle cx="5" cy="5" r="5" fill="url(#g)"/>'
          '<polygon points="0,0 10,0 5,10"/>'
          '<line x1="0" y1="0" x2="10" y2="10" stroke="white"/></svg>',
      'g',
      document,
    ) as GroupObject;
    expect(object.children.map((c) => c.style.fill), [
      0xFF0000FF,
      0xFFFF0000,
      0xFF000000,
      null,
    ]);
    expect(object.children.last.style.outline?.color, 0xFFFFFFFF);
    expect(boundsOf(object).width, closeTo(600, 0.1));
  });

  test('characters no font has are reported', () async {
    await fonts.ensure(['Poppins-Bold']);
    expect(missingCharacters(fonts, 'A 가', 'Poppins-Bold'), isEmpty);
    expect(missingCharacters(fonts, 'A😀', 'Poppins-Bold'), '😀');
  });

  test('file store skips a damaged file', () async {
    final dir = await Directory.systemTemp.createTemp('logos');
    addTearDown(() => dir.delete(recursive: true));
    File('${dir.path}/bad.json').writeAsStringSync('{"id":1');
    File('${dir.path}/list.json').writeAsStringSync('[]');
    expect(await FileDraftStore(dir).load(), isEmpty);
  });

  test('file store saves, loads and deletes', () async {
    final dir = await Directory.systemTemp.createTemp('logos');
    addTearDown(() => dir.delete(recursive: true));
    final store = FileDraftStore(dir);
    await store.save(
      Draft(
        id: 'one',
        name: '로고',
        updated: DateTime(2026),
        document: LogoDocument(width: 10, height: 10),
      ),
    );
    expect((await store.load()).single.name, '로고');
    await store.delete('one');
    expect(await store.load(), isEmpty);
  });
}
