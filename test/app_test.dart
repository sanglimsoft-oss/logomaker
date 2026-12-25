import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logomaker/app.dart';
import 'package:logomaker/data/drafts.dart';
import 'package:logomaker/features/editor/export_sheet.dart';
import 'package:logomaker/fonts/catalog.dart';
import 'package:logomaker/fonts/font_book.dart';

import 'support.dart';

class _Sink implements FileSink {
  final saved = <String>[];

  @override
  Future<bool> save(String name, Uint8List bytes, String mime) async {
    saved.add(name);
    return true;
  }

  @override
  Future<void> share(String name, Uint8List b, String m, Rect? o) async {}
}

Future<(MemoryDraftStore, _Sink)> _start(
  WidgetTester tester,
  Locale locale,
) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  final fonts = FontBook(DiskBundle());
  await tester.runAsync(() => fonts.ensure(fontFamilies));
  final store = MemoryDraftStore();
  final sink = _Sink();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fontBookProvider.overrideWithValue(fonts),
        draftStoreProvider.overrideWithValue(store),
        fileSinkProvider.overrideWithValue(sink),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
  return (store, sink);
}

void main() {
  testWidgets('create text, undo, redo, export and keep the draft', (
    tester,
  ) async {
    final (store, sink) = await _start(tester, const Locale('en'));
    await tester.tap(find.text('Blank canvas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'A rather long company name that must not overflow',
    );
    await tester.ensureVisible(find.text('Add'));
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(store.drafts.values.single.document.objects, hasLength(1));

    await tester.tap(find.byTooltip('Export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SVG'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save file'));
    await tester.tap(find.text('Save file'));
    await tester.pumpAndSettle();
    expect(sink.saved.single, endsWith('.svg'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Korean screens fit a small phone', (tester) async {
    final (store, _) = await _start(tester, const Locale('ko'));
    await tester.enterText(find.byType(TextField), '카페');
    await tester.pumpAndSettle();
    await tester.tap(find.text('카페 · 세로형'));
    await tester.pumpAndSettle();
    expect(store.drafts, hasLength(1));
    for (final tool in ['도형', '캔버스', '레이어']) {
      await tester.tap(find.text(tool));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tool);
      await tester.tapAt(const Offset(180, 20));
      await tester.pumpAndSettle();
    }
    // pageBack() only knows the English tooltip.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('내 로고'));
    await tester.pumpAndSettle();
    expect(find.text('카페 · 세로형'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
