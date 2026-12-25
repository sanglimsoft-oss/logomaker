import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'features/home/home_page.dart';
import 'fonts/catalog.dart';

/// Adds the bundled font licenses to the license page.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final folders = {
      for (final f in fontFamilies) f.split('-').first.toLowerCase(),
    };
    for (final folder in folders) {
      yield LicenseEntryWithLineBreaks([
        'font: $folder',
      ], await rootBundle.loadString('assets/licenses/OFL-$folder.txt'));
    }
  });
}

class App extends StatelessWidget {
  const App({super.key});

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1F6F78),
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      supportedLocales: const [Locale('en'), Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: const HomePage(),
    );
  }
}
