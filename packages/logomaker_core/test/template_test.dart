import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

void main() {
  LogoTemplate template(String id, String category, String en, String ko) =>
      LogoTemplate(
        id: id,
        category: category,
        names: {'en': en, 'ko': ko},
        tags: {
          'en': ['simple'],
          'ko': ['간단'],
        },
        document: LogoDocument(width: 10, height: 10),
      );
  final templates = [
    template('1', 'cafe', 'Coffee Shop', '커피 가게'),
    template('2', 'sport', 'Team Shield', '팀 방패'),
  ];
  List<String> search(String query, {String? category}) => [
        for (final t in searchTemplates(templates, query, category: category))
          t.id,
      ];

  test('search in both languages, ignoring case and spaces', () {
    expect(search('COFFEE'), ['1']);
    expect(search('커피가게'), ['1']);
    expect(search('방패'), ['2']);
    expect(search('간단'), ['1', '2']);
    expect(search('simple shield'), ['2']);
    expect(search('', category: 'sport'), ['2']);
    expect(search('coffee', category: 'sport'), isEmpty);
  });

  test('template JSON is also a logo.json', () {
    final json = templates.first.toJson();
    expect(LogoTemplate.fromJson(json).toJson(), json);
    expect(LogoDocument.fromJson(json).width, 10);
    expect(templates.first.nameFor('ko'), '커피 가게');
    expect(templates.first.nameFor('fr'), 'Coffee Shop');
  });

  test('broken templates', () {
    final json = templates.first.toJson();
    expect(
      () => LogoTemplate.fromJson({...json, 'names': <String, Object?>{}}),
      throwsFormatException,
    );
    expect(
      () => LogoTemplate.fromJson({...json}..remove('id')),
      throwsFormatException,
    );
  });
}
