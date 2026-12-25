import 'dart:convert';

import 'json.dart';
import 'objects.dart';

/// A logo: canvas size, background and objects. This is `logo.json`.
final class LogoDocument {
  /// Creates a document. A null [background] is transparent.
  LogoDocument({
    required this.width,
    required this.height,
    this.background,
    Iterable<LogoObject> objects = const [],
  }) : objects = List.unmodifiable(objects) {
    if (!(width > 0 && width.isFinite)) {
      throw ArgumentError.value(width, 'width');
    }
    if (!(height > 0 && height.isFinite)) {
      throw ArgumentError.value(height, 'height');
    }
    if (background != null && (background! < 0 || background! > 0xFFFFFFFF)) {
      throw ArgumentError.value(background, 'background');
    }
    final ids = <String>{};
    void check(LogoObject object) {
      if (!ids.add(object.id)) {
        throw ArgumentError.value(object.id, 'id', 'used twice');
      }
      if (object is GroupObject) object.children.forEach(check);
    }

    this.objects.forEach(check);
  }

  /// Reads the output of [toJson]; unknown fields are ignored.
  factory LogoDocument.fromJson(Object? json) {
    final map = asObject(json, 'logo');
    if (map['version'] != 1) {
      throw const FormatException('unsupported version');
    }
    return guarded(
      () => LogoDocument(
        width: asDouble(map['width'], 'width'),
        height: asDouble(map['height'], 'height'),
        background: asColor(map['background'], 'background'),
        objects: asList(map['objects'], 'objects').map(LogoObject.fromJson),
      ),
    );
  }

  /// Parses the text of a `logo.json` file.
  factory LogoDocument.decode(String text) =>
      LogoDocument.fromJson(jsonDecode(text));

  /// Canvas width.
  final double width;

  /// Canvas height.
  final double height;

  /// ARGB background color, or null for transparency.
  final int? background;

  /// Top-level objects from bottom to top.
  final List<LogoObject> objects;

  /// Returns a copy; pass `background: () => null` for transparency.
  LogoDocument copyWith({
    double? width,
    double? height,
    int? Function()? background,
    Iterable<LogoObject>? objects,
  }) =>
      LogoDocument(
        width: width ?? this.width,
        height: height ?? this.height,
        background: background == null ? this.background : background(),
        objects: objects ?? this.objects,
      );

  /// The document as JSON.
  Map<String, Object?> toJson() => {
        'version': 1,
        'width': width,
        'height': height,
        'background': background,
        'objects': [for (final o in objects) o.toJson()],
      };

  /// The text of a `logo.json` file.
  String encode() => jsonEncode(toJson());
}
