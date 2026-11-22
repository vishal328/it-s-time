import 'package:flutter/material.dart';
import 'package:its_time/constant/constant.dart';
import 'package:its_time/modules/splash_screen/splash_screen_view.dart';
import 'package:its_time/utils/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Constant.appPreferredOrientation();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Constant.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.appTheme,
      home: SplashScreenView(),
    );
  }
}
