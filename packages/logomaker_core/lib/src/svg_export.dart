import 'dart:math' as math;

import 'arc_text.dart';
import 'document.dart';
import 'number.dart';
import 'objects.dart';

// Characters XML 1.0 does not allow, even escaped.
final _invalid = RegExp(
  '[^\t\n\r\u0020-\uD7FF\uE000-\uFFFD\u{10000}-\u{10FFFF}]',
  unicode: true,
);

/// Makes [text] safe inside SVG content and quoted attributes.
String escapeXml(String text) => text
    .replaceAll(_invalid, '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _paint(String name, int? argb) {
  if (argb == null) return ' $name="none"';
  final rgb = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final alpha = (argb >> 24) & 0xFF;
  return ' $name="#$rgb"'
      '${alpha == 255 ? '' : ' $name-opacity="${formatNumber(alpha / 255)}"'}';
}

/// Renders [document] as a standalone SVG file.
///
/// Images are embedded as data URIs, so the output references nothing outside.
///
/// With [textOutline], text is written as the returned path data (in the
/// object's own coordinates) so that no font is needed to open the file.
String exportSvg(
  LogoDocument document, {
  String Function(TextObject object)? textOutline,
}) {
  final width = formatNumber(document.width);
  final height = formatNumber(document.height);
  final out = StringBuffer(
    '<svg xmlns="http://www.w3.org/2000/svg" width="$width" height="$height" '
    'viewBox="0 0 $width $height">',
  );
  if (document.background != null) {
    out.write(
      '<rect width="$width" height="$height"'
      '${_paint('fill', document.background)}/>',
    );
  }
  for (final object in document.objects) {
    _write(out, object, textOutline);
  }
  out.write('</svg>');
  return out.toString();
}

void _write(
  StringBuffer out,
  LogoObject object,
  String Function(TextObject object)? textOutline,
) {
  final style = object.style;
  final matrix = style.transform.toJson().map(formatNumber).join(' ');
  out.write('<g transform="matrix($matrix)"');
  if (style.opacity != 1) {
    out.write(' opacity="${formatNumber(style.opacity)}"');
  }
  out.write('>');
  final outline = style.outline;
  final paint = '${_paint('fill', style.fill)}'
      '${outline == null ? '' : '${_paint('stroke', outline.color)} '
          'stroke-width="${formatNumber(outline.width)}"'}';
  switch (object) {
    case PathObject():
      out.write('<path d="${escapeXml(object.pathData)}"$paint/>');
    case ImageObject():
      out.write(
        '<image width="${formatNumber(object.width)}" '
        'height="${formatNumber(object.height)}" preserveAspectRatio="none" '
        'href="data:${object.mimeType};base64,${object.data}"/>',
      );
    case TextObject() when textOutline != null:
      out.write('<path d="${escapeXml(textOutline(object))}"$paint/>');
    case TextObject():
      _writeText(out, object, paint);
    case GroupObject():
      for (final child in object.children) {
        _write(out, child, textOutline);
      }
  }
  out.write('</g>');
}

void _writeText(StringBuffer out, TextObject object, String paint) {
  final font = 'font-family="${escapeXml(object.fontFamily)}" '
      'font-size="${formatNumber(object.fontSize)}" text-anchor="middle" '
      'dominant-baseline="central"$paint';
  final cx = object.width / 2, cy = object.height / 2;
  final curve = object.curve;
  if (curve == null) {
    out.write(
      '<text x="${formatNumber(cx)}" y="${formatNumber(cy)}" $font '
      'xml:space="preserve">${escapeXml(object.text)}</text>',
    );
    return;
  }
  // The middle of the arc goes through the middle of the box.
  final centerY = curve.below ? cy - curve.radius : cy + curve.radius;
  final placements = layoutArcText(
    curve.widths,
    radius: curve.radius,
    below: curve.below,
  );
  var i = 0;
  for (final rune in object.text.runes) {
    final p = placements[i++];
    out.write(
      '<text transform="translate(${formatNumber(cx + p.x)} '
      '${formatNumber(centerY + p.y)}) '
      'rotate(${formatNumber(p.angle * 180 / math.pi)})" $font>'
      '${escapeXml(String.fromCharCode(rune))}</text>',
    );
  }
}
