import 'dart:async';

// App-wide dependencies (Riverpod). main.dart overrides the ones that need setup; tests override any.
import 'offline/network_status.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'api/api_client.dart';
import 'api/generated/vibra_api.dart';
import 'auth/auth_repository.dart';
import 'config/app_version.dart';
import 'config/config_repository.dart';
import 'db/app_database.dart';
import 'env.dart';
import 'media/image_encoder.dart';
import 'media/media_uploader.dart';
import 'storage/secure_store.dart';
import 'l10n/language.dart';
import 'sound/vibra_sound.dart';

final envProvider = Provider<Env>((_) => Env.app);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final secureStoreProvider = Provider<SecureStore>((_) => SecureStore(PlatformSecureKeyValue()));

/// Tests swap the network for a fake server here.
final httpAdapterProvider = Provider<HttpClientAdapter?>((_) => null);

final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  final store = ref.watch(secureStoreProvider);
  late final Dio dio;
  dio = createDio(
    env: ref.watch(envProvider),
    adapter: ref.watch(httpAdapterProvider),
    store: store,
    refresher: (refreshToken) => refreshSessionTokens(VibraApi(dio), store, refreshToken),
    language: () => currentLanguage(ref),
    onReachability: (reachable) => ref.read(networkStatusProvider.notifier).report(reachable),
  );
  return dio;
});

final Provider<VibraApi> apiProvider = Provider<VibraApi>((ref) => createApi(ref.watch(dioProvider)));

final configRepositoryProvider = Provider<ConfigRepository>(
  (ref) => ConfigRepository(api: ref.watch(apiProvider), db: ref.watch(databaseProvider)),
);

/// The remote config. On launch the saved copy is used at once (no waiting on the network to open the
/// app) and the fetched one replaces it a moment later: maintenance or a required update then show from
/// there. With nothing saved (first launch) it waits for the fetch. ref.invalidate(configProvider) refetches.
class ConfigNotifier extends AsyncNotifier<LoadedConfig> {
  @override
  Future<LoadedConfig> build() async {
    final repo = ref.watch(configRepositoryProvider);
    final saved = await repo.saved();
    if (saved == null) return repo.load();
    unawaited(
      repo.load().then((fresh) {
        if (ref.mounted) state = AsyncData(fresh);
      }),
    );
    return saved;
  }
}

final configProvider = AsyncNotifierProvider<ConfigNotifier, LoadedConfig>(ConfigNotifier.new);

/// The installed app version (pubspec version, e.g. 1.0.0).
final appVersionProvider = FutureProvider<String>((_) async => (await PackageInfo.fromPlatform()).version);

final platformProvider = Provider<TargetPlatform>((_) => defaultTargetPlatform);

enum LaunchStatus { loading, maintenance, updateRequired, ready }

class LaunchState {
  const LaunchState(this.status, {this.config, this.installedVersion, this.minimumVersion});
  final LaunchStatus status;
  final LoadedConfig? config;
  final String? installedVersion;
  final String? minimumVersion;
}

/// What the app may show: maintenance first, then a required update, else the app.
final launchStateProvider = Provider<LaunchState>((ref) {
  final config = ref.watch(configProvider);
  final version = ref.watch(appVersionProvider);
  final loaded = config.value;
  final installed = version.value;
  if (loaded == null || installed == null) return const LaunchState(LaunchStatus.loading);
  final c = loaded.config;
  if (c.maintenance.enabled) return LaunchState(LaunchStatus.maintenance, config: loaded);
  final minimum = ref.watch(platformProvider) == TargetPlatform.iOS ? c.minAppVersion.ios : c.minAppVersion.android;
  if (isOlderThan(installed, minimum)) {
    return LaunchState(LaunchStatus.updateRequired, config: loaded, installedVersion: installed, minimumVersion: minimum);
  }
  return LaunchState(LaunchStatus.ready, config: loaded, installedVersion: installed);
});

/// System / Light / Dark, saved locally (the picker comes with Settings).
class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  Future<ThemeMode> build() async {
    final saved = await ref.watch(databaseProvider).readSetting(_key);
    return ThemeMode.values.firstWhere((m) => m.name == saved, orElse: () => ThemeMode.system);
  }

  Future<void> set(ThemeMode mode) async {
    await ref.read(databaseProvider).writeSetting(_key, mode.name);
    state = AsyncData(mode);
  }
}

final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// The quiet UI sounds (taps, swipes, likes, sends). On by default; they still follow the phone's silent switch.
class SoundsNotifier extends AsyncNotifier<bool> {
  static const _key = 'ui_sounds';

  @override
  Future<bool> build() async {
    final on = await ref.watch(databaseProvider).readSetting(_key) != 'off';
    VibraSound.enabled = on;
    return on;
  }

  Future<void> set(bool on) async {
    VibraSound.enabled = on;
    state = AsyncData(on);
    await ref.read(databaseProvider).writeSetting(_key, on ? 'on' : 'off');
  }
}

final soundsProvider = AsyncNotifierProvider<SoundsNotifier, bool>(SoundsNotifier.new);

final imageEncoderProvider = Provider<ImageEncoder>((_) => const PlatformImageEncoder());

/// Photo uploads, with the size limit from the remote config.
final mediaUploaderProvider = Provider<MediaUploader>((ref) {
  final uploads = ref.watch(configProvider).value?.config.uploads;
  return MediaUploader(
    api: ref.watch(apiProvider),
    encoder: ref.watch(imageEncoderProvider),
    maxBytes: uploads?.imageMaxBytes ?? 300 * 1024,
    formats: uploads?.imageFormats ?? const ['webp'],
  );
});
