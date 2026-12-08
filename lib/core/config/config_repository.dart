// Remote config on launch: GET /config with the cached ETag. A fresh answer is cached; when the API
// can't be reached the cached copy is used, and with no cache the built-in defaults.
import 'dart:convert';

import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../api/generated/vibra_api.dart';
import '../db/app_database.dart';

enum ConfigSource { network, notModified, cache, defaults }

class LoadedConfig {
  const LoadedConfig({required this.config, required this.source, this.fetchedAt});
  final PublicConfig config;
  final ConfigSource source;
  final DateTime? fetchedAt;

  bool get isOffline => source == ConfigSource.cache || source == ConfigSource.defaults;
}

/// Used only when the app has never reached the API: everything on, no minimum version, no maintenance.
final PublicConfig kDefaultConfig = PublicConfig.fromJson(const {
  'version': 0,
  'features': <String, Object?>{},
  'login': {'google': true, 'apple': true, 'email': false},
  'minAppVersion': {'ios': '0.0.0', 'android': '0.0.0'},
  'maintenance': {'enabled': false, 'message': ''},
  'uploads': {
    'imageMaxBytes': 307200,
    'imageMaxDimension': 1600,
    'imageFormats': ['webp'],
    'voiceMaxSeconds': 60,
  },
  'onboarding': {
    'minAge': 18,
    'minTags': 3,
    'vibeHours': 24,
    'welcomeText': {'en': 'Welcome to Vibra, {name}!'},
    'vibes': <Object?>[],
  },
  'legal': {
    'termsUrl': 'https://vibra.app/terms',
    'privacyUrl': 'https://vibra.app/privacy',
    'guidelinesUrl': 'https://vibra.app/guidelines',
    'supportUrl': 'https://vibra.app/support',
    'deleteAccountUrl': 'https://vibra.app/delete-account',
  },
  'chat': {
    // emoji-ok: the reaction set is chat content people send, not UI.
    'reactions': ['❤️', '😂', '😮', '😢', '🙏', '👍'],
  },
  'posts': {'maxImages': 4, 'maxLength': 1000, 'maxHashtags': 10},
  'analytics': {
    'clientEvents': ['app.open', 'screen.view', 'push.opened', 'banner.seen', 'banner.tapped'],
  },
  'discover': {
    'genderOptions': ['man', 'woman', 'trans-woman', 'trans-man', 'non-binary'],
    'orientationOptions': ['straight', 'gay', 'lesbian', 'bisexual', 'pansexual', 'asexual', 'queer'],
    'ageMin': 18,
    'ageMax': 99,
    'vipOnlyFilters': <Object?>[],
  },
});

class ConfigRepository {
  ConfigRepository({required this.api, required this.db, DateTime Function()? now}) : _now = now ?? DateTime.now;

  final VibraApi api;
  final AppDatabase db;
  final DateTime Function() _now;

  Future<LoadedConfig> load() async {
    final cached = await db.readConfig();
    PublicConfig? parse() {
      if (cached == null) return null;
      try {
        return PublicConfig.fromJson(jsonDecode(cached.body) as Map<String, Object?>);
      } catch (_) {
        return null; // A cache from an older contract: ignore it.
      }
    }

    final cachedConfig = parse();

    try {
      final res = await api.config.getConfig(
        options: Options(
          extra: {kSkipAuth: true},
          // An unreadable cache must not be revalidated (a 304 would leave the app without a config).
          headers: {if (cachedConfig != null && cached?.etag != null) 'If-None-Match': cached!.etag},
        ),
      );
      final config = res.data!;
      final at = _now();
      await db.saveConfig(body: jsonEncode(config.toJson()), etag: res.headers.value('etag'), fetchedAt: at);
      return LoadedConfig(config: config, source: ConfigSource.network, fetchedAt: at);
    } on DioException catch (e) {
      if (e.response?.statusCode == 304 && cachedConfig != null) {
        final at = _now();
        await db.saveConfig(body: cached!.body, etag: cached.etag, fetchedAt: at);
        return LoadedConfig(config: cachedConfig, source: ConfigSource.notModified, fetchedAt: at);
      }
      if (cachedConfig != null) {
        return LoadedConfig(config: cachedConfig, source: ConfigSource.cache, fetchedAt: cached!.fetchedAt);
      }
      return LoadedConfig(config: kDefaultConfig, source: ConfigSource.defaults);
    }
  }
}
