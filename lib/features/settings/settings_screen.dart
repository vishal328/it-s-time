// S24 · Settings (prototype `settings`). S-02 brings the Preferences card (Privacy, Notifications);
// the Profile, Support and Account cards and Log out come with S-03 and S-04.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../notifications/notification_settings_screen.dart';
import 'privacy_screen.dart';

const settingsRoute = '/settings';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
