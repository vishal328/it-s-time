// S24 · Settings (prototype `settings`): Profile (Edit profile, Change avatar, My tags), Preferences
// (Privacy, Notifications, Language, Appearance), Support & safety (Help center, Safety center, Community guidelines, Terms
// of use, About Vibra), Account (Block list, Clear cache, Account) and Log out with a confirmation.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../ads/ad_placement.dart';
import '../ads/ad_widgets.dart';
import '../../core/auth/session.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_sheet.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/providers.dart';
import '../../core/ui/vibra_toast.dart';
import '../../core/media/media_image.dart';
import '../avatar/vibra_avatar.dart';
import '../help/about_and_legal.dart';
import '../help/help_screens.dart';
import '../notifications/notification_settings_screen.dart';
import '../profile/data/me_controller.dart';
import '../../core/l10n/language.dart';
import 'account_screen.dart';
import 'appearance_screen.dart';
import 'language_screen.dart';
import 'block_list_screen.dart';
import 'privacy_screen.dart';
import '../../core/ui/pressable.dart';
import '../../core/ui/vibra_toggle.dart';
import '../../core/sound/vibra_sound.dart';

const settingsRoute = '/settings';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
      child: Text(text.toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
    );
    Widget item(
      Key key,
      VIconData icon,
      Color tint,
      Color iconColor,
      String label,
      VoidCallback onTap, {
      Widget? trailing,
      bool chevron = true,
    }) => Pressable.row(
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
                child: VIcon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(label, style: VibraType.bodyStrong.copyWith(color: c.ink)),
              ),
              if (trailing != null) ...[trailing, if (chevron) const SizedBox(width: 6)],
              if (chevron) VIcon(VIcons.chev, size: 18, color: c.subtle),
            ],
          ),
        ),
      ),
    );
    Widget card(List<Widget> rows) => VibraCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider), r],
        ],
      ),
    );
    final me = ref.watch(meProvider).value?.me;
    final sounds = ref.watch(soundsProvider).value ?? true;
    final version = ref.watch(appVersionProvider).value;
    Widget muted(String text) => Text(
      text,
      style: VibraType.label.copyWith(color: c.subtle, fontWeight: FontWeight.w600),
    );
    return Scaffold(
      // Ads: a banner under the screen (collapses when ads are off).
      bottomNavigationBar: const SafeArea(top: false, child: AdBanner(AdPlacement.bannerSettings)),
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('settings.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                    child: Text(context.t('settings.profile').toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
                  ),
                  card([
                    item(
                      const Key('settings-edit-profile'),
                      VIcons.user,
                      AppColors.settingsLavTint,
                      c.primary,
                      context.t('profile.edit.title'),
                      () => context.push('/profile/edit'),
                    ),
                    item(
                      const Key('settings-avatar'),
                      VIcons.sparkle,
                      AppColors.settingsPinkTint,
                      c.pink,
                      context.t('settings.changeAvatar'),
                      () => context.push('/me/avatar'),
                      trailing: me == null ? null : VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 26),
                    ),
                    item(
                      const Key('settings-tags'),
                      VIcons.tag,
                      AppColors.settingsBlueTint,
                      AppColors.settingsBlueIcon,
                      context.t('settings.myTags'),
                      () => context.push('/profile/tags'),
                      trailing: me == null ? null : muted('${me.tagIds.length}'),
                    ),
                  ]),
                  heading(context.t('settings.preferences')),
                  card([
                    item(
                      const Key('settings-privacy'),
                      VIcons.lock,
                      context.tones.settingsPrivacyTint,
                      AppColors.settingsPrivacyIcon,
                      context.t('privacy.title'),
                      () => context.push(privacyRoute),
                    ),
                    item(
                      const Key('settings-notifications'),
                      VIcons.bell,
                      context.tones.settingsNotifyTint,
                      AppColors.settingsNotifyIcon,
                      context.t('notifications.title'),
                      () => context.push(notificationSettingsRoute),
                    ),
                    item(
                      const Key('settings-language'),
                      VIcons.globe,
                      AppColors.settingsBlueTint,
                      AppColors.settingsBlueIcon,
                      context.t('language.title'),
                      () => context.push(languageRoute),
                      trailing: muted(context.t('language.name.${ref.watch(appLanguageProvider).value ?? deviceLanguage()}')),
                    ),
                    item(
                      const Key('settings-appearance'),
                      VIcons.bulb,
                      AppColors.settingsPurpleTint,
                      AppColors.settingsPurpleIcon,
                      context.t('appearance.title'),
                      () => context.push(appearanceRoute),
                      trailing: muted(context.t(themeModeKey(ref.watch(themeModeProvider).value ?? ThemeMode.system))),
                    ),
                    item(
                      const Key('settings-sounds'),
                      VIcons.sound,
                      AppColors.settingsBlueTint,
                      AppColors.settingsBlueIcon,
                      context.t('settings.sounds'),
                      () async {
                        // Turning them on plays the tick, so you hear what you picked.
                        await ref.read(soundsProvider.notifier).set(!sounds);
                        Feel.tick();
                      },
                      chevron: false,
                      trailing: VibraToggle(
                        key: const Key('settings-sounds-toggle'),
                        label: context.t('settings.sounds'),
                        value: sounds,
                        onChanged: (v) => ref.read(soundsProvider.notifier).set(v),
                      ),
                    ),
                  ]),
                  heading(context.t('settings.support')),
                  card([
                    item(
                      const Key('settings-help'),
                      VIcons.comment,
                      AppColors.settingsPurpleTint,
                      AppColors.settingsPurpleIcon,
                      context.t('help.center'),
                      () => context.push(helpRoute),
                    ),
                    item(
                      const Key('settings-safety'),
                      VIcons.shield,
                      context.tones.settingsPrivacyTint,
                      AppColors.settingsPrivacyIcon,
                      context.t('settings.safety'),
                      () => context.push(pageRoute('safety')),
                    ),
                    item(
                      const Key('settings-guidelines'),
                      VIcons.users,
                      AppColors.settingsNeutralTint,
                      AppColors.settingsNeutralIcon,
                      context.t('settings.guidelines'),
                      () => context.push(pageRoute('guidelines')),
                    ),
                    item(
                      const Key('settings-terms'),
                      VIcons.info,
                      AppColors.settingsNeutralTint,
                      AppColors.settingsNeutralIcon,
                      context.t('settings.terms'),
                      () => context.push(pageRoute('terms')),
                    ),
                    item(
                      const Key('settings-privacy-policy'),
                      VIcons.eye,
                      AppColors.settingsNeutralTint,
                      AppColors.settingsNeutralIcon,
                      context.t('settings.privacyPolicy'),
                      () => context.push(pageRoute('privacy')),
                    ),
                    item(
                      const Key('settings-about'),
                      VIcons.heartF,
                      AppColors.settingsPinkTint,
                      c.pink,
                      context.t('settings.about'),
                      () => showAboutVibra(context),
                      trailing: version == null ? null : muted(version),
                    ),
                  ]),
                  heading(context.t('settings.account')),
                  card([
                    item(
                      const Key('settings-blocked'),
                      VIcons.block,
                      AppColors.settingsBlockTint,
                      AppColors.settingsBlockIcon,
                      context.t('blockList.title'),
                      () => context.push(blockListRoute),
                    ),
                    item(
                      const Key('settings-clear-cache'),
                      VIcons.refresh,
                      AppColors.settingsNeutralTint,
                      AppColors.settingsNeutralIcon,
                      context.t('settings.clearCache'),
                      () => _clearCache(context, ref),
                    ),
                    item(
                      const Key('settings-account'),
                      VIcons.gear,
                      AppColors.settingsNeutralTint,
                      AppColors.settingsNeutralIcon,
                      context.t('account.title'),
                      () => context.push(accountRoute),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  VibraButton(
                    key: const Key('settings-logout'),
                    label: context.t('settings.logout'),
                    variant: VibraButtonVariant.whiteDanger,
                    onPressed: () => _logout(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final c = context.colors;
    final sure = await showVibraSheet<bool>(
      context,
      title: context.t('settings.logoutTitle'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 18),
            child: Text(sheet.t('settings.logoutBody'), style: VibraType.body.copyWith(color: c.muted)),
          ),
          VibraButton(
            key: const Key('settings-logout-confirm'),
            label: sheet.t('settings.logout'),
            variant: VibraButtonVariant.danger,
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
          const SizedBox(height: 8),
          VibraButton(label: sheet.t('common.cancel'), variant: VibraButtonVariant.white, onPressed: () => Navigator.of(sheet).pop(false)),
        ],
      ),
    );
    // Revokes the refresh token and stops pushes to this phone (server), then back to Welcome.
    if (sure == true) await ref.read(sessionProvider.notifier).signOut();
  }

  /// Clear cache: downloaded photos, Flutter's decoded images and the Drift caches (lists refill on open).
  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    // Each part on its own: a missing folder must not stop the rest.
    try {
      await ref.read(mediaImageCacheProvider).clear();
    } on Object catch (_) {}
    PaintingBinding.instance.imageCache.clear();
    await ref.read(databaseProvider).clearCaches();
    if (context.mounted) VibraToast.show(context, context.t('settings.cacheCleared'), icon: VIcons.sparkle);
  }
}
