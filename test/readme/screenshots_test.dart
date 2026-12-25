// Walks through the main screens. To save them for the README:
// SHOTS=1 flutter test test/readme
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logomaker/app.dart';
import 'package:logomaker/data/drafts.dart';
import 'package:logomaker/features/thumbnail.dart';
import 'package:logomaker/fonts/font_book.dart';

import '../support.dart';
import 'shot.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadShotFonts);

  testWidgets('screenshots', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fontBookProvider.overrideWithValue(FontBook(DiskBundle())),
          draftStoreProvider.overrideWithValue(MemoryDraftStore()),
        ],
        child: const App(),
      ),
    );
    await _settle(tester);
    await saveShot(tester, 'home');

    await tester.tap(find.byType(LogoThumbnail).first);
    await _settle(tester);
    await saveShot(tester, 'editor');

    await tester.tap(find.byTooltip('Export'));
    await _settle(tester);
    await saveShot(tester, 'export');
  });
}
