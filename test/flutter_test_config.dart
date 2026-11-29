import 'dart:async';

import 'package:drift/drift.dart';

/// Each test opens its own in-memory database; that is intended, so drift needn't warn about it.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  await testMain();
}
