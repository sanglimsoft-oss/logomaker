import 'package:flutter/widgets.dart';

extension Tr on BuildContext {
  bool get isKorean => Localizations.localeOf(this).languageCode == 'ko';

  /// Picks the text for the current language.
  String tr(String en, String ko) => isKorean ? ko : en;
}
