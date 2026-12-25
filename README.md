# Logo Maker

Open-source app by SanglimSoft for iOS and Android. 한국어 이름: 로고 만들기

Make simple logos from text and shapes and take them away as transparent PNG, SVG or PDF. No account, no ads, no watermark, no network use; everything stays on the device.

| Templates | Editor | Export |
|---|---|---|
| <img src="docs/home.png" width="240" alt="Built-in templates with category filter"> | <img src="docs/editor.png" width="240" alt="Logo on the canvas with editing tools"> | <img src="docs/export.png" width="240" alt="PNG, SVG and PDF export options"> |

## Features

- 120 built-in templates (20 trades, 6 layouts) with category filter and search, or a blank canvas
- Text with 51 bundled fonts, size, letter spacing, color and curved layout
- 330+ self-drawn shapes and icons with search
- Import your own PNG, JPEG, WebP or SVG (paths and basic shapes with solid fills and strokes; gradients take their first color; SVG text is not imported)
- Select, move, resize, rotate, flip, align, distribute, reorder, group, undo and redo
- Color suggestions, transparent or solid background, five canvas ratios
- Automatic drafts and a "My logos" list
- Export as PNG (up to 4096 px), SVG or PDF. Text is written as outlines, so the files need no fonts

## Limits

- Characters that neither the chosen font nor Nanum Gothic contains (many CJK ideographs, Arabic, emoji) are not drawn.
- No kerning or complex script shaping.
- Check yourself that a logo does not resemble an existing trademark.

- `lib/` — the Flutter app
- `packages/logomaker_core/` — the logic, in pure Dart

## Build

```sh
flutter pub get
flutter run
```

## License

Apache-2.0. The SanglimSoft name, the app name and the icons are not included; see `NOTICE`.
