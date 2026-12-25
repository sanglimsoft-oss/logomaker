import 'document.dart';
import 'json.dart';

/// A starting design: a `logo.json` document with a few extra fields.
final class LogoTemplate {
  /// Creates a template. [names] and [tags] are keyed by language code.
  LogoTemplate({
    required this.id,
    required this.category,
    required Map<String, String> names,
    Map<String, List<String>> tags = const {},
    required this.document,
  })  : names = Map.unmodifiable(names),
        tags = Map.unmodifiable({
          for (final e in tags.entries)
            e.key: List<String>.unmodifiable(e.value),
        }) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id');
    if (category.isEmpty) throw ArgumentError.value(category, 'category');
    if (names.isEmpty) throw ArgumentError.value(names, 'names');
  }

  /// Reads the output of [toJson].
  factory LogoTemplate.fromJson(Object? json) {
    final map = asObject(json, 'template');
    final names = asObject(map['names'], 'names');
    final tags = asObject(map['tags'] ?? const <String, Object?>{}, 'tags');
    return guarded(
      () => LogoTemplate(
        id: asString(map['id'], 'id'),
        category: asString(map['category'], 'category'),
        names: {
          for (final e in names.entries) e.key: asString(e.value, 'names'),
        },
        tags: {
          for (final e in tags.entries)
            e.key: [
              for (final t in asList(e.value, 'tags')) asString(t, 'tags'),
            ],
        },
        document: LogoDocument.fromJson(map),
      ),
    );
  }

  /// Unique name.
  final String id;

  /// Group the template is listed under.
  final String category;

  /// Display names, for example `en` and `ko`.
  final Map<String, String> names;

  /// Search words per language.
  final Map<String, List<String>> tags;

  /// The design.
  final LogoDocument document;

  /// Name in [language], falling back to English and then to any name.
  String nameFor(String language) =>
      names[language] ?? names['en'] ?? names.values.first;

  /// The template as JSON, readable as a `logo.json` too.
  Map<String, Object?> toJson() => {
        ...document.toJson(),
        'id': id,
        'category': category,
        'names': names,
        'tags': tags,
      };
}

/// Templates of [category] (any when null) that match every word of [query].
///
/// Names and tags of all languages are searched, ignoring case and spaces.
List<LogoTemplate> searchTemplates(
  Iterable<LogoTemplate> templates,
  String query, {
  String? category,
}) {
  String fold(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  final words = [
    for (final w in query.split(RegExp(r'\s+')))
      if (w.isNotEmpty) fold(w),
  ];
  return [
    for (final t in templates)
      if (category == null || t.category == category)
        if (words.every(
          (word) => [...t.names.values, ...t.tags.values.expand((l) => l)]
              .any((text) => fold(text).contains(word)),
        ))
          t,
  ];
}
