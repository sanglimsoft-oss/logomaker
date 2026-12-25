# logomaker_core

Core logic of the SanglimSoft Logo Maker app, in pure Dart with no dependencies.

- Documents of text, shapes, icons, images and nested groups, saved as `logo.json`
- Move, scale, rotate, reorder, group, duplicate, delete, align and distribute, with undo and redo
- Hit testing of rotated boxes, selection bounds, handle positions and snapping guides
- Text along a circle, and paths for rectangles, ellipses, polygons, stars, shields and ribbons
- HSL and OKLCH conversion, color harmonies and WCAG contrast
- SVG export, and import of SVG paths
- Templates with English and Korean search

```dart
import 'package:logomaker_core/logomaker_core.dart';

void main() {
  final history = LogoHistory(
    LogoDocument(width: 512, height: 512, background: 0xFFFFFFFF),
  );
  history
    ..apply(
      AddObject(
        PathObject(
          id: 'badge',
          pathData: shieldPath(200, 240),
          width: 200,
          height: 240,
          style: Style(fill: 0xFF1D4ED8),
        ),
      ),
    )
    ..apply(const AlignObjects({'badge'}, Align.center, toCanvas: true));

  print(exportSvg(history.document));
}
```

## Limits

- The package does not render or measure text: the app supplies text boxes and character widths.
- Commands work on top-level objects; ungroup to edit a member.
- Hit testing uses object boxes, not the exact outline of a shape.
- SVG import reads `path` elements, their transforms and hex fill colors only. Basic shapes, text, gradients, named colors and style sheets are not imported.
- Exported text relies on the viewer having the font.

## License

Apache-2.0. The SanglimSoft name, app names and icons are not included; see `NOTICE`.
