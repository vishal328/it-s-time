// S24 · Settings (prototype `settings`): Preferences (Privacy, Notifications, S-02), Account (Block
// list, Account, S-03) and Log out with a confirmation. The Profile and Support cards come with S-04.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/session.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_sheet.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../notifications/notification_settings_screen.dart';
import 'account_screen.dart';
import 'block_list_screen.dart';
import 'privacy_screen.dart';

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
    Widget item(Key key, VIconData icon, Color tint, Color iconColor, String label, VoidCallback onTap) => InkWell(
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
            VIcon(VIcons.chev, size: 18, color: c.subtle),
          ],
        ),
      ),
    );
    return Scaffold(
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
                    child: Text(context.t('settings.preferences').toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
                  ),
                  VibraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        item(
                          const Key('settings-privacy'),
                          VIcons.lock,
                          AppColors.settingsPrivacyTint,
                          AppColors.settingsPrivacyIcon,
                          context.t('privacy.title'),
                          () => context.push(privacyRoute),
                        ),
                        Divider(height: 1, thickness: 1, color: c.rowDivider),
                        item(
                          const Key('settings-notifications'),
                          VIcons.bell,
                          AppColors.settingsNotifyTint,
                          AppColors.settingsNotifyIcon,
                          context.t('notifications.title'),
                          () => context.push(notificationSettingsRoute),
                        ),
                      ],
                    ),
                  ),
                  heading(context.t('settings.account')),
                  VibraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        item(
                          const Key('settings-blocked'),
                          VIcons.block,
                          AppColors.settingsBlockTint,
                          AppColors.settingsBlockIcon,
                          context.t('blockList.title'),
                          () => context.push(blockListRoute),
                        ),
                        Divider(height: 1, thickness: 1, color: c.rowDivider),
                        item(
                          const Key('settings-account'),
                          VIcons.gear,
                          AppColors.settingsNeutralTint,
                          AppColors.settingsNeutralIcon,
                          context.t('account.title'),
                          () => context.push(accountRoute),
                        ),
                      ],
                    ),
                  ),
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
}
