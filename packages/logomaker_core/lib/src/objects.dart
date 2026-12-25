import 'dart:convert';

import 'geometry.dart';
import 'object_reader.dart';
import 'path_data.dart';
import 'style.dart';

/// Something placed on the canvas.
///
/// Every object except a group occupies the box from (0, 0) to
/// ([width], [height]) in its own coordinates.
sealed class LogoObject {
  LogoObject(this.id, Style? style) : style = style ?? Style() {
    if (id.isEmpty) throw ArgumentError.value(id, 'id', 'empty');
  }

  /// Reads the output of [toJson].
  factory LogoObject.fromJson(Object? json) => readObject(json, 0);

  /// Unique name within a document.
  final String id;

  /// Placement and paint.
  final Style style;

  /// Returns the same object with another style.
  LogoObject withStyle(Style style);

  /// Returns the same object under another id.
  LogoObject withId(String id);

  Map<String, Object?> get _fields;

  /// The object as JSON.
  Map<String, Object?> toJson() => {
        'id': id,
        'transform': style.transform.toJson(),
        'fill': style.fill,
        if (style.outline != null) 'outline': style.outline!.toJson(),
        'opacity': style.opacity,
        ..._fields,
      };
}

/// An object with its own box.
sealed class LeafObject extends LogoObject {
  LeafObject(super.id, super.style, this.width, this.height) {
    if (!(width > 0 && width.isFinite)) {
      throw ArgumentError.value(width, 'width');
    }
    if (!(height > 0 && height.isFinite)) {
      throw ArgumentError.value(height, 'height');
    }
  }

  /// Box width before the transform.
  final double width;

  /// Box height before the transform.
  final double height;
}

/// A line of text; the app measures it and supplies the box.
final class TextObject extends LeafObject {
  /// Creates a text object.
  TextObject({
    required String id,
    required this.text,
    required double width,
    required double height,
    required this.fontSize,
    this.fontFamily = 'sans-serif',
    this.curve,
    this.letterSpacing = 0,
    Style? style,
  }) : super(id, style, width, height) {
    if (!letterSpacing.isFinite) {
      throw ArgumentError.value(letterSpacing, 'letterSpacing');
    }
    if (!(fontSize > 0 && fontSize.isFinite)) {
      throw ArgumentError.value(fontSize, 'fontSize');
    }
    if (curve != null && curve!.widths.length != text.runes.length) {
      throw ArgumentError.value(curve, 'curve', 'one width per character');
    }
  }

  /// Content.
  final String text;

  /// Font size.
  final double fontSize;

  /// Font family name.
  final String fontFamily;

  /// Circular layout, or null for straight text.
  final Curve? curve;

  /// Extra space between characters.
  final double letterSpacing;

  /// Returns a copy with other content.
  TextObject copyWith({
    String? text,
    double? width,
    double? height,
    double? fontSize,
    String? fontFamily,
    Curve? Function()? curve,
    double? letterSpacing,
  }) =>
      TextObject(
        id: id,
        style: style,
        text: text ?? this.text,
        width: width ?? this.width,
        height: height ?? this.height,
        fontSize: fontSize ?? this.fontSize,
        fontFamily: fontFamily ?? this.fontFamily,
        curve: curve == null ? this.curve : curve(),
        letterSpacing: letterSpacing ?? this.letterSpacing,
      );

  TextObject _with(String id, Style style) => TextObject(
        id: id,
        style: style,
        text: text,
        width: width,
        height: height,
        fontSize: fontSize,
        fontFamily: fontFamily,
        curve: curve,
        letterSpacing: letterSpacing,
      );

  @override
  LogoObject withStyle(Style style) => _with(id, style);

  @override
  LogoObject withId(String id) => _with(id, style);

  @override
  Map<String, Object?> get _fields => {
        'type': 'text',
        'text': text,
        'width': width,
        'height': height,
        'fontSize': fontSize,
        'fontFamily': fontFamily,
        if (curve != null) 'curve': curve!.toJson(),
        if (letterSpacing != 0) 'letterSpacing': letterSpacing,
      };
}

/// A vector path, either a basic shape or a named icon.
final class PathObject extends LeafObject {
  /// Creates a shape, or an icon when [icon] names one.
  ///
  /// [pathData] is SVG path syntax; bad data throws a [FormatException].
  PathObject({
    required String id,
    required this.pathData,
    required double width,
    required double height,
    this.icon,
    Style? style,
  }) : super(id, style, width, height) {
    parsePathData(pathData);
  }

  /// Outline of the shape in its own coordinates.
  final String pathData;

  /// Icon name; null for a plain shape.
  final String? icon;

  PathObject _with(String id, Style style) => PathObject(
        id: id,
        style: style,
        pathData: pathData,
        width: width,
        height: height,
        icon: icon,
      );

  @override
  LogoObject withStyle(Style style) => _with(id, style);

  @override
  LogoObject withId(String id) => _with(id, style);

  @override
  Map<String, Object?> get _fields => {
        'type': icon == null ? 'shape' : 'icon',
        if (icon != null) 'icon': icon,
        'path': pathData,
        'width': width,
        'height': height,
      };
}

/// An embedded raster picture.
final class ImageObject extends LeafObject {
  /// Creates an image from base64 [data] of a PNG, JPEG, GIF or WebP file.
  ImageObject({
    required String id,
    required this.mimeType,
    required this.data,
    required double width,
    required double height,
    Style? style,
  }) : super(id, style, width, height) {
    if (!const {'image/png', 'image/jpeg', 'image/gif', 'image/webp'}
        .contains(mimeType)) {
      throw ArgumentError.value(mimeType, 'mimeType', 'unsupported');
    }
    try {
      base64.decode(data);
    } on FormatException {
      throw ArgumentError.value('...', 'data', 'not base64');
    }
  }

  // Restyling must not decode the whole picture again on every drag frame.
  ImageObject._copy(
    String id,
    Style style,
    this.mimeType,
    this.data,
    double width,
    double height,
  ) : super(id, style, width, height);

  /// Media type of the picture.
  final String mimeType;

  /// Base64 file content.
  final String data;

  ImageObject _with(String id, Style style) =>
      ImageObject._copy(id, style, mimeType, data, width, height);

  @override
  LogoObject withStyle(Style style) => _with(id, style);

  @override
  LogoObject withId(String id) => _with(id, style);

  @override
  Map<String, Object?> get _fields => {
        'type': 'image',
        'mimeType': mimeType,
        'data': data,
        'width': width,
        'height': height,
      };
}

/// Objects that move together; groups may nest.
final class GroupObject extends LogoObject {
  /// Creates a group of at least one child, listed bottom first.
  GroupObject({
    required String id,
    required Iterable<LogoObject> children,
    Style? style,
  })  : children = List.unmodifiable(children),
        super(id, style) {
    if (this.children.isEmpty) {
      throw ArgumentError.value(children, 'children', 'empty');
    }
  }

  /// Members from bottom to top.
  final List<LogoObject> children;

  @override
  LogoObject withStyle(Style style) =>
      GroupObject(id: id, children: children, style: style);

  @override
  LogoObject withId(String id) =>
      GroupObject(id: id, children: children, style: style);

  @override
  Map<String, Object?> get _fields => {
        'type': 'group',
        'children': [for (final c in children) c.toJson()],
      };
}

/// Corners of every leaf box under [object], in its parent's coordinates.
Iterable<Point2> cornersOf(LogoObject object) sync* {
  final matrix = object.style.transform;
  switch (object) {
    case LeafObject(:final width, :final height):
      yield matrix.apply((x: 0, y: 0));
      yield matrix.apply((x: width, y: 0));
      yield matrix.apply((x: width, y: height));
      yield matrix.apply((x: 0, y: height));
    case GroupObject(:final children):
      for (final child in children) {
        yield* cornersOf(child).map(matrix.apply);
      }
  }
}

/// Axis-aligned box of [object] in its parent's coordinates.
Bounds boundsOf(LogoObject object) => Bounds.around(cornersOf(object));
