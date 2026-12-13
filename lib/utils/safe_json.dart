import 'dart:convert';

import 'package:its_time/services/telemetry/app_log.dart';

/// Saved lists from older versions or a damaged file must never crash a
/// screen: a broken entry is skipped (the rest are kept), and unreadable
/// JSON gives an empty list.
List<T> decodeList<T>(String? raw, T Function(Map<String, dynamic>) from) {
  if (raw == null || raw.isEmpty) return <T>[];
  final Object? data;
  try {
    data = jsonDecode(raw);
  } on Object catch (e, st) {
    AppLog.error('Saved list unreadable', e, st);
    return <T>[];
  }
  if (data is! List) return <T>[];
  final out = <T>[];
  for (final j in data) {
    try {
      out.add(from(Map<String, dynamic>.from(j as Map)));
    } on Object catch (e, st) {
      AppLog.error('Skipped a saved ${T.toString()}', e, st);
    }
  }
  return out;
}

/// One saved object; [fallback] when missing or unreadable.
T decodeObject<T>(
  String? raw,
  T Function(Map<String, dynamic>) from,
  T fallback,
) {
  if (raw == null || raw.isEmpty) return fallback;
  try {
    return from(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  } on Object catch (e, st) {
    AppLog.error('Saved ${T.toString()} unreadable', e, st);
    return fallback;
  }
}
