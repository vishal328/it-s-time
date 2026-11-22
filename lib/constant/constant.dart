import 'package:flutter/services.dart';

class Constant {
  static const appName = "It`s Time";
  static const fontFamily = "Open sans";

  static void appPreferredOrientation(){
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
}