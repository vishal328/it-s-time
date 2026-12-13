import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/app_pref_keys.dart';

/// A short code the user reads out or pastes to support, e.g.
/// `ITS-7K3P-Q9XM`. Created once per install; shown in Settings and set
/// as the Crashlytics and Analytics user id, so one code finds the user's
/// data, crashes and events. Letters that look alike (0/O, 1/I/L) are left
/// out.
abstract final class SupportId {
  static const _alphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

  static String of(SharedPreferences prefs) {
    final saved = prefs.getString(AppPrefKeys.supportId);
    if (saved != null && saved.isNotEmpty) return saved;
    final id = generate(Random.secure());
    prefs.setString(AppPrefKeys.supportId, id);
    return id;
  }

  static String generate(Random random) {
    String part(int n) => [
      for (var i = 0; i < n; i++) _alphabet[random.nextInt(_alphabet.length)],
    ].join();
    return 'ITS-${part(4)}-${part(4)}';
  }
}
