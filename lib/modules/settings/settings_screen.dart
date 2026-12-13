import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/photo_sheet.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/profile_avatar.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/language_setup/language_options.dart';
import 'package:its_time/modules/settings/edit_profile_screen.dart';
import 'package:its_time/services/cloud/cloud_sync.dart';
import 'package:its_time/services/cloud/support_id.dart';
import 'package:its_time/services/cloud/user_profile_sync.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/settings_service.dart';
import 'package:its_time/services/telemetry/analytics.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Designs "Settings" and "SettingsNotifOff", opened from the drawer's
/// Settings pill. Scrolls; profile, notifications, theme, language, more.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static void _openEditProfile(
    BuildContext context, {
    bool focusName = false,
  }) =>
      Navigator.of(context)
          .push(appRoute<void>(EditProfileScreen(focusName: focusName)));

  /// Turning on asks for the permission; when the phone blocks it for
  /// good, a SnackBar points to the phone's settings and the switch stays
  /// off.
  static Future<void> _setNotifications(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    final settings = ref.read(notificationSettingsProvider.notifier);
    if (!on) return settings.setEnabled(false);
    final platform = ref.read(settingsPlatformProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final permission = await platform.requestNotifications();
    Analytics.permissionResult(
      'notification',
      granted: permission == NotificationPermission.granted,
    );
    switch (permission) {
      case NotificationPermission.granted:
        await settings.setEnabled(true);
      case NotificationPermission.permanentlyDenied:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.notifOffInPhone),
              action: SnackBarAction(
                label: l10n.openSettings,
                onPressed: platform.openAppSettings,
              ),
            ),
          );
      case NotificationPermission.denied:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final name = ref.watch(profileProvider.select((p) => p.userName));
    final themeMode = ref.watch(profileProvider.select((p) => p.themeMode));
    final notif = ref.watch(notificationSettingsProvider);
    final platform = ref.watch(settingsPlatformProvider);
    final version = ref.watch(appVersionProvider).value;
    final language = languageOptionFor(
      Localizations.localeOf(context).languageCode,
    );

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 8,
                20,
                12,
              ),
              child: Row(
                children: [
                  SquareBackButton(onTap: () => AppNavigation.goBack(context)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.drawerSettings,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(24, FontWeight.w800, t.text),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.paddingOf(context).bottom,
                ),
                children: _gapped([
                  ProfileCard(onTap: () => _openEditProfile(context)),
                  SettingsSectionLabel(l10n.settingsProfile),
                  AppCard(
                    child: Column(
                      children: [
                        SettingsTile(
                          icon: 'edit',
                          title: l10n.settingName,
                          value: name,
                          onTap: () =>
                              _openEditProfile(context, focusName: true),
                        ),
                        const AppDivider(),
                        SettingsTile(
                          icon: 'image',
                          title: l10n.profilePicture,
                          trailingValue: const ProfileAvatar(
                            size: 28,
                            initialFontSize: 13,
                          ),
                          onTap: () => changeProfilePhoto(
                            context,
                            ref,
                            title: l10n.changePicture,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SettingsSectionLabel(l10n.settingsNotifications),
                  AppCard(
                    child: Column(
                      children: [
                        SettingsTile(
                          icon: 'bell',
                          title: l10n.settingsNotifications,
                          subtitle: l10n.notificationsSub,
                          trailing: AppSwitch(
                            value: notif.enabled,
                            label: l10n.settingsNotifications,
                            onChanged: (v) =>
                                _setNotifications(context, ref, v),
                          ),
                        ),
                        const AppDivider(),
                        SettingsTile(
                          icon: 'clock',
                          title: l10n.reminderAlerts,
                          disabled: !notif.enabled,
                          trailing: AppSwitch(
                            value: notif.enabled && notif.reminders,
                            label: l10n.reminderAlerts,
                            onChanged: notif.enabled
                                ? ref
                                      .read(
                                        notificationSettingsProvider.notifier,
                                      )
                                      .setReminders
                                : null,
                          ),
                        ),
                        const AppDivider(),
                        SettingsTile(
                          icon: 'target',
                          title: l10n.goalNudges,
                          disabled: !notif.enabled,
                          trailing: AppSwitch(
                            value: notif.enabled && notif.goals,
                            label: l10n.goalNudges,
                            onChanged: notif.enabled
                                ? ref
                                      .read(
                                        notificationSettingsProvider.notifier,
                                      )
                                      .setGoals
                                : null,
                          ),
                        ),
                        if (!notif.enabled) const NotificationsPausedNote(),
                      ],
                    ),
                  ),
                  SettingsSectionLabel(l10n.settingsAppearance),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
                          child: Text(
                            l10n.theme,
                            style: ts(16, FontWeight.w600, t.text),
                          ),
                        ),
                        ThemeSegmented(
                          value: themeMode,
                          onChanged: ref
                              .read(profileProvider.notifier)
                              .setThemeMode,
                        ),
                      ],
                    ),
                  ),
                  SettingsSectionLabel(l10n.language),
                  AppCard(
                    child: SettingsTile(
                      icon: 'globe',
                      title: l10n.appLanguage,
                      value: language.nativeName,
                      valueLocale: Locale(language.code),
                      onTap: () => AppNavigation.openLanguage(context),
                    ),
                  ),
                  SettingsSectionLabel(l10n.settingsBackupSupport),
                  const AppCard(
                    child: Column(
                      children: [
                        CloudBackupTile(),
                        AppDivider(),
                        SupportIdTile(),
                      ],
                    ),
                  ),
                  SettingsSectionLabel(l10n.settingsMore),
                  AppCard(
                    child: Column(
                      children: [
                        SettingsTile(
                          icon: 'help',
                          title: l10n.helpAndFeedback,
                          onTap: () => HomeScreen.comingSoon(context),
                        ),
                        const AppDivider(),
                        SettingsTile(
                          icon: 'star',
                          title: l10n.rateApp,
                          onTap: platform.rateApp,
                        ),
                        const AppDivider(),
                        SettingsTile(
                          icon: 'shield',
                          title: l10n.privacyPolicy,
                          onTap: platform.openPrivacyPolicy,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 6, 0, 24),
                    child: Text(
                      version == null ? '' : l10n.appVersion(version),
                      textAlign: TextAlign.center,
                      style: ts(12, FontWeight.w400, t.faint),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Column gap 8.
  static List<Widget> _gapped(List<Widget> items) => [
    for (var i = 0; i < items.length; i++) ...[
      if (i > 0) const SizedBox(height: 8),
      items[i],
    ],
  ];
}

/// Brand gradient card: avatar 52, name 19/800 over "Tap to change name or
/// picture" 13 light blue, `chev` 20. Radius 20, padding 14 16, gap 14.
class ProfileCard extends ConsumerWidget {
  const ProfileCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final name = ref.watch(profileProvider.select((p) => p.userName));
    final title = name.isEmpty ? l10n.editProfile : name;
    final radius = BorderRadius.circular(20);
    return Semantics(
      button: true,
      label: '$title, ${l10n.tapToChangeProfile}',
      excludeSemantics: true,
      child: Material(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primary,
                AppColors.secondary,
                AppColors.accentSky,
              ],
              stops: [0, 0.6, 1],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const ProfileAvatar(size: 52, initialFontSize: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(19, FontWeight.w800, AppColors.white),
                        ),
                        Text(
                          l10n.tapToChangeProfile,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ts(13, FontWeight.w400, AppColors.lightBlue),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  const AppIcon('chev', size: 20, color: AppColors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Profile", "Notifications"…: 13/800 muted, padding 6 4 0.
class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
    child: Semantics(
      header: true,
      child: Text(text, style: ts(13, FontWeight.w800, context.tokens.muted)),
    ),
  );
}

/// Settings row: padding 12 16, min height 58, gap 14, IconTile 36 (radius
/// 11, icon 18), title 16/600 with an optional 13 muted subtitle; then a
/// value 14 muted (or [trailingValue]) and `chev` 18 faint, or [trailing].
/// [disabled] draws it at 45%.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.valueLocale,
    this.trailingValue,
    this.trailing,
    this.onTap,
    this.disabled = false,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final String? value;
  final Locale? valueLocale;

  /// In place of [value], e.g. the 28 avatar.
  final Widget? trailingValue;

  /// In place of the value and chevron, e.g. an [AppSwitch].
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasValue = value != null && value!.isNotEmpty;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconTile(icon: icon, size: 36, radius: 11, iconSize: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ts(16, FontWeight.w600, t.text)),
                if (subtitle != null)
                  Text(subtitle!, style: ts(13, FontWeight.w400, t.muted)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          trailing ??
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (trailingValue != null) ...[
                    trailingValue!,
                    const SizedBox(width: 6),
                  ] else if (hasValue) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Text(
                        value!,
                        locale: valueLocale,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(14, FontWeight.w400, t.muted),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  AppIcon('chev', size: 18, color: t.faint),
                ],
              ),
        ],
      ),
    );
    if (trailing != null) {
      return Opacity(opacity: disabled ? 0.45 : 1, child: row);
    }
    return Semantics(
      button: true,
      label: hasValue ? '$title, $value' : title,
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// Under the switches when notifications are off: margin 0 16 6, padding
/// 10 12, radius 14, danger tint, `bell` 18, gap 10, 13/600 line 1.45.
class NotificationsPausedNote extends StatelessWidget {
  const NotificationsPausedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.dangerTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon('bell', size: 18, color: t.danger),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.notifPausedNote,
              style: ts(13, FontWeight.w600, t.danger, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// Light / Dark / Auto: margin 4 16 14, padding 4, radius 14, surface2;
/// options flex 1, height 40, radius 11, gap 6, icon 16 + 14/700. The
/// selected one is surface with a soft shadow.
class ThemeSegmented extends StatelessWidget {
  const ThemeSegmented({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final options = [
      (ThemeMode.light, 'sun', l10n.themeLight),
      (ThemeMode.dark, 'moon', l10n.themeDark),
      (ThemeMode.system, 'clock', l10n.themeAuto),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.surface2,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _Segment(
                icon: options[i].$2,
                label: options[i].$3,
                selected: options[i].$1 == value,
                onTap: () => onChanged(options[i].$1),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = selected ? t.text : t.muted;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? t.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      offset: Offset(0, 1),
                      blurRadius: 3,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(14, FontWeight.w700, color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cloud backup on/off. Off asks first, then deletes the online copy;
/// if that fails the switch stays on.
class CloudBackupTile extends ConsumerStatefulWidget {
  const CloudBackupTile({super.key});

  @override
  ConsumerState<CloudBackupTile> createState() => _CloudBackupTileState();
}

class _CloudBackupTileState extends ConsumerState<CloudBackupTile> {
  late bool _on = ref.read(cloudSyncProvider).enabled;
  bool _busy = false;

  Future<void> _set(bool on) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    if (!on && !await _confirmOff()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(cloudSyncProvider)
          .setEnabled(on)
          .timeout(const Duration(seconds: 30));
      if (!on) await ref.read(userProfileSyncProvider).forget();
      if (on) unawaited(ref.read(userProfileSyncProvider).syncNow(force: true));
      if (mounted) setState(() => _on = on);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.cloudBackupOffFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmOff() async {
    final t = context.tokens;
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: t.scrim,
      builder: (context) => AlertDialog(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          l10n.cloudBackupOffTitle,
          style: ts(18, FontWeight.w800, t.text),
        ),
        content: Text(
          l10n.cloudBackupOffBody,
          style: ts(15, FontWeight.w400, t.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              l10n.cancel,
              style: ts(15, FontWeight.w700, t.tintText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.turnOff, style: ts(15, FontWeight.w700, t.danger)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SettingsTile(
      icon: 'layers',
      title: l10n.cloudBackup,
      subtitle: l10n.cloudBackupSub,
      trailing: AppSwitch(
        value: _on,
        label: l10n.cloudBackup,
        onChanged: _busy ? null : _set,
      ),
    );
  }
}

/// The ID support asks for (also on crash reports). Tap copies it.
class SupportIdTile extends ConsumerWidget {
  const SupportIdTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final id = SupportId.of(ref.watch(sharedPreferencesProvider));
    return SettingsTile(
      icon: 'info',
      title: l10n.supportId,
      value: id,
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        await Clipboard.setData(ClipboardData(text: id));
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.supportIdCopied)));
      },
    );
  }
}
