import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/services/locale_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/services/telemetry/analytics.dart';

/// Loaded in `main()` and injected with `overrideWithValue`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider'),
);

final profileProvider = NotifierProvider<ProfileController, ProfileState>(
  ProfileController.new,
);

enum AvatarKind { initial, buddy, photo }

@immutable
class ProfileState {
  const ProfileState({
    this.firstRunDone = false,
    this.localeCode,
    this.themeMode = ThemeMode.system,
    this.userName = '',
    this.avatarKind = AvatarKind.initial,
    this.avatarBuddy,
    this.avatarPhotoPath,
    this.photoVersion = 0,
  });

  final bool firstRunDone;

  /// Null = follow the phone if supported, else English.
  final String? localeCode;
  final ThemeMode themeMode;
  final String userName;
  final AvatarKind avatarKind;
  final String? avatarBuddy;
  final String? avatarPhotoPath;

  /// Bumped when the photo file is overwritten so images reload.
  final int photoVersion;

  Locale? get locale => localeCode == null ? null : Locale(localeCode!);

  String get initial {
    final n = userName.trim();
    return n.isEmpty ? '' : n.characters.first.toUpperCase();
  }

  ProfileState copyWith({
    bool? firstRunDone,
    String? localeCode,
    ThemeMode? themeMode,
    String? userName,
    AvatarKind? avatarKind,
    String? avatarBuddy,
    String? avatarPhotoPath,
    int? photoVersion,
    bool clearBuddy = false,
    bool clearPhoto = false,
    bool clearLocale = false,
  }) => ProfileState(
    firstRunDone: firstRunDone ?? this.firstRunDone,
    localeCode: clearLocale ? null : (localeCode ?? this.localeCode),
    themeMode: themeMode ?? this.themeMode,
    userName: userName ?? this.userName,
    avatarKind: avatarKind ?? this.avatarKind,
    avatarBuddy: clearBuddy ? null : (avatarBuddy ?? this.avatarBuddy),
    avatarPhotoPath: clearPhoto
        ? null
        : (avatarPhotoPath ?? this.avatarPhotoPath),
    photoVersion: photoVersion ?? this.photoVersion,
  );
}

class ProfileController extends Notifier<ProfileState> {
  static const maxNameLength = 24;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ProfileState build() {
    final p = ref.watch(sharedPreferencesProvider);
    AppLocales.applyIntl(AppLocales.effective(p.getString(AppPrefKeys.locale)));
    return ProfileState(
      firstRunDone: p.getBool(AppPrefKeys.firstRunDone) ?? false,
      localeCode: p.getString(AppPrefKeys.locale),
      themeMode: _themeFrom(p.getString(AppPrefKeys.themeMode)),
      userName: p.getString(AppPrefKeys.userName) ?? '',
      avatarKind: AvatarKind.values.firstWhere(
        (k) => k.name == p.getString(AppPrefKeys.avatarKind),
        orElse: () => AvatarKind.initial,
      ),
      avatarBuddy: p.getString(AppPrefKeys.avatarBuddy),
      avatarPhotoPath: p.getString(AppPrefKeys.avatarPhotoPath),
    );
  }

  static ThemeMode _themeFrom(String? v) => switch (v) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> setFirstRunDone() async {
    Analytics.onboardingCompleted(
      language: AppLocales.effective(state.localeCode),
    );
    state = state.copyWith(firstRunDone: true);
    await _prefs.setBool(AppPrefKeys.firstRunDone, true);
  }

  /// Saves the choice and switches the whole app at once (no restart).
  Future<void> setLocale(String code) async {
    if (code != state.localeCode) Analytics.languageChanged(code);
    AppLocales.applyIntl(code);
    state = state.copyWith(localeCode: code);
    await _prefs.setString(AppPrefKeys.locale, code);
  }

  /// Forget the saved choice and follow the phone language again.
  Future<void> followPhoneLanguage() async {
    AppLocales.applyIntl(AppLocales.phoneCode());
    state = state.copyWith(clearLocale: true);
    await _prefs.remove(AppPrefKeys.locale);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode != state.themeMode) Analytics.themeChanged(mode.name);
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(AppPrefKeys.themeMode, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }

  Future<void> setUserName(String name) async {
    var n = name.trim();
    if (n.characters.length > maxNameLength) {
      n = n.characters.take(maxNameLength).toString();
    }
    state = state.copyWith(userName: n);
    await _prefs.setString(AppPrefKeys.userName, n);
  }

  Future<void> selectBuddy(String id) async {
    Analytics.avatarChosen('buddy');
    state = state.copyWith(avatarKind: AvatarKind.buddy, avatarBuddy: id);
    await _prefs.setString(AppPrefKeys.avatarKind, AvatarKind.buddy.name);
    await _prefs.setString(AppPrefKeys.avatarBuddy, id);
  }

  Future<void> setPhoto(String path) async {
    Analytics.avatarChosen('photo');
    state = state.copyWith(
      avatarKind: AvatarKind.photo,
      avatarPhotoPath: path,
      photoVersion: state.photoVersion + 1,
    );
    await _prefs.setString(AppPrefKeys.avatarKind, AvatarKind.photo.name);
    await _prefs.setString(AppPrefKeys.avatarPhotoPath, path);
  }

  /// Back to the name's first letter.
  Future<void> clearAvatar() async {
    state = state.copyWith(
      avatarKind: AvatarKind.initial,
      clearBuddy: true,
      clearPhoto: true,
    );
    await _prefs.setString(AppPrefKeys.avatarKind, AvatarKind.initial.name);
    await _prefs.remove(AppPrefKeys.avatarBuddy);
    await _prefs.remove(AppPrefKeys.avatarPhotoPath);
  }
}
