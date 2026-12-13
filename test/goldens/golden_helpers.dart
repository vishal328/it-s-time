import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tests turn shadow blur off by default; goldens need real shadows.
/// Call first in a test; [expectGolden] turns it back off.
void enableShadows() => debugDisableShadows = false;

Future<void> expectGolden(WidgetTester tester, String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}
