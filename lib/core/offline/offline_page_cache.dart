// The last first page of a list (Discover, Notifications), kept per user in Drift so the screen still
// opens without a connection. Cleared with Settings > Clear cache ("cache." keys).
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../auth/session.dart';
import '../providers.dart';
import 'network_status.dart';

/// Loads [fetch] and saves its JSON as [name]; when the phone cannot reach the API, returns the saved
/// copy instead (null: nothing saved, the error stands). [onBack] runs once the API answers again.
Future<({T value, bool fromCache})> fetchOrCached<T>(
  Ref ref,
  String name, {
  required Future<T> Function() fetch,
  required Map<String, Object?> Function(T) toJson,
  required T Function(Map<String, Object?>) fromJson,
  required void Function() onBack,
}) async {
  final key = 'cache.$name.${ref.read(sessionProvider).user?.id ?? ''}';
  final db = ref.read(databaseProvider);
  try {
    final value = await fetch();
    await db.writeSetting(key, jsonEncode(toJson(value)));
    return (value: value, fromCache: false);
  } on ApiException catch (e) {
    if (e.code != 'OFFLINE') rethrow;
    final raw = await db.readSetting(key);
    if (raw == null || raw.isEmpty) rethrow;
    final T saved;
    try {
      saved = fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
    } on Object catch (_) {
      throw e; // Saved by an older app version.
    }
    ref.listen<bool>(networkStatusProvider, (was, now) {
      if (was == false && now) onBack();
    });
    return (value: saved, fromCache: true);
  }
}
