import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logomaker_core/logomaker_core.dart';

import 'catalog.dart';
import 'ttf.dart';

/// Loads bundled fonts on demand.
class FontBook {
  FontBook([AssetBundle? bundle]) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, TtfFont> _fonts = {};
  final Map<String, Future<void>> _loading = {};

  Future<void> load(String family) {
    // Completes at once for a loaded font, so repaints do not flicker.
    if (_fonts.containsKey(family)) return SynchronousFuture(null);
    return _loading[family] ??= () async {
      if (!fontFamilies.contains(family)) return;
      final data = await _bundle.load('assets/fonts/$family.ttf');
      _fonts[family] = TtfFont(data);
    }();
  }

  Future<void> ensure(Iterable<String> families) =>
      Future.wait([load(fallbackFamily), ...families.map(load)]);

  Future<void> ensureFor(LogoDocument document) =>
      ensure(familiesOf(document.objects));

  /// The font, or the fallback when [family] is unknown or not loaded yet.
  TtfFont get(String family) => _fonts[family] ?? _fonts[fallbackFamily]!;

  TtfFont get fallback => _fonts[fallbackFamily]!;
}

Iterable<String> familiesOf(Iterable<LogoObject> objects) sync* {
  for (final object in objects) {
    if (object is TextObject) yield object.fontFamily;
    if (object is GroupObject) yield* familiesOf(object.children);
  }
}

final fontBookProvider = Provider<FontBook>((ref) => FontBook());
