// S-07 languages. The app language is the person's pick (Settings > Language, S27), else the device
// language when it is one of the seven, else English. It is kept in Drift, sent with every request
// (Accept-Language) and saved on the profile so pushes and emails use it. Each language's texts come
// from GET /strings (cached in Drift with their version, refreshed in the background); English is
// bundled, so a missing key or an offline first launch still reads well.
import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/generated/vibra_api.dart';
import '../auth/session.dart';
import '../providers.dart';

const appLanguages = ['en', 'hi', 'gu', 'fil', 'es', 'pt', 'ja'];
const _languageKey = 'app.language';

/// The device language when it is one of the seven, else English.
String deviceLanguage() {
  final code = PlatformDispatcher.instance.locale.languageCode;
  return appLanguages.contains(code) ? code : (code == 'tl' ? 'fil' : 'en');
}

class AppLanguageController extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    final saved = await ref.read(databaseProvider).readSetting(_languageKey);
    return saved != null && appLanguages.contains(saved) ? saved : deviceLanguage();
  }

  /// Switches at once (no restart) and tells the server for pushes and emails.
  Future<void> set(String code) async {
    if (!appLanguages.contains(code)) return;
    state = AsyncData(code);
    await ref.read(databaseProvider).writeSetting(_languageKey, code);
    if (ref.read(sessionProvider).user != null) {
      unawaited(
        ref
            .read(apiProvider)
            .profile
            .updateMe(body: MePatch(language: MePatchLanguage.fromJson(code)))
            .then((_) {}, onError: (Object _) {}),
      );
    }
  }
}

final appLanguageProvider = AsyncNotifierProvider<AppLanguageController, String>(AppLanguageController.new);

/// The current language now (for Accept-Language before the saved choice has loaded).
String currentLanguage(Ref ref) => ref.read(appLanguageProvider).value ?? deviceLanguage();

/// [lang]'s server texts: the Drift copy at once, refreshed in the background (304 when unchanged).
final stringsTableProvider = FutureProvider.family<Map<String, String>, String>((ref, lang) async {
  final db = ref.read(databaseProvider);
  final key = 'strings.$lang';
  Map<String, Object?>? cached;
  final raw = await db.readSetting(key);
  if (raw != null && raw.isNotEmpty) {
    try {
      cached = (jsonDecode(raw) as Map).cast<String, Object?>();
    } on Object catch (_) {}
  }
  Future<void> refresh() async {
    try {
      final version = cached?['version'] as String?;
      final res = await ref
          .read(apiProvider)
          .strings
          .getStrings(
            lang: lang,
            options: Options(headers: {if (version != null) 'If-None-Match': 'W/"$version"'}),
          );
      final table = res.data!;
      if (table.version == version) return;
      await db.writeSetting(key, jsonEncode({'version': table.version, 'strings': table.strings}));
      ref.invalidateSelf();
    } on Object catch (_) {
      // 304 (unchanged), offline or a bad answer: keep what we have.
    }
  }

  unawaited(refresh());
  return ((cached?['strings'] as Map?) ?? const {}).cast<String, String>();
});
