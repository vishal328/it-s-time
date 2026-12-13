import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';

/// Loads the bundled Open Sans and Noto fonts so goldens show real text,
/// not boxes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Fixed clock: an evening, as in the design ("Good evening").
  AppUtils.now = () => DateTime(2026, 12, 5, 19, 30);
  final loader = FontLoader('OpenSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/OpenSans-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
  for (final family in [
    'NotoSansDevanagari',
    'NotoSansGujarati',
    'NotoSansJP',
  ]) {
    final noto = FontLoader(family);
    for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) {
      final bytes = File('assets/fonts/noto/$family-$w.ttf').readAsBytesSync();
      noto.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await noto.load();
  }
  await testMain();
}
