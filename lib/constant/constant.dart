import 'package:flutter/services.dart';

class Constant {
  static const appName = "It's Time";

  /// Must match the family name registered in pubspec.yaml.
  static const fontFamily = "OpenSans";

  /// Scripts Open Sans does not cover (Hindi, Gujarati, Japanese).
  /// Bundle these Noto fonts to keep rendering identical on every phone;
  /// until then the platform's own fallback font is used.
  static const fontFamilyFallback = <String>[
    'NotoSansDevanagari',
    'NotoSansGujarati',
    'NotoSansJP',
  ];

  static void appPreferredOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
}
