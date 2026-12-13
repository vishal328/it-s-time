import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/profile_avatar.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/drawer_data.dart';
import 'package:its_time/modules/language_setup/language_options.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Design "Drawer options", option F "Floating card": a rounded card with a
/// gap on every side, over the dimmed screen. Put it in `Scaffold.drawer`
/// (edge swipe, scrim tap and Android back keep working) and set
/// `drawerScrimColor` to `tokens.scrim`.
class HomeDrawer extends ConsumerWidget {
  const HomeDrawer({super.key, this.active = DrawerDestination.home});

  /// The screen the drawer was opened from.
  final DrawerDestination active;

  /// Closes the drawer, then opens [dest]: Home just closes, a registered
  /// screen is pushed, anything else shows "Coming soon".
  void _open(BuildContext context, WidgetRef ref, DrawerDestination dest) {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final builder = ref.read(drawerScreensProvider)[dest];
    Scaffold.of(context).closeDrawer();
    if (dest == active) return;
    if (dest == DrawerDestination.home) {
      MainShell.current?.select(AppTab.home);
      return;
    }
    // Alarms, Reminders and Notes are tabs: switch to them rather than
    // pushing.
    if (dest == DrawerDestination.alarms && MainShell.current != null) {
      AppNavigation.openAlarms(context);
    } else if (dest == DrawerDestination.reminders &&
        MainShell.current != null) {
      AppNavigation.openReminders(context);
    } else if (dest == DrawerDestination.notes && MainShell.current != null) {
      AppNavigation.openNotes(context);
    } else if (builder != null) {
      navigator.push(appRoute<void>(builder(context)));
    } else {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.comingSoon)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final counts = ref.watch(drawerCountsProvider);

    Widget row(DrawerDestination d, String icon, String label, [int? count]) =>
        _DrawerRow(
          icon: icon,
          label: label,
          count: count ?? 0,
          active: d == active,
          onTap: () => _open(context, ref, d),
        );

    return Drawer(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      width: 312,
      // No clipping, so the card's shadow shows past the drawer's edge.
      shape: const RoundedRectangleBorder(),
      clipBehavior: Clip.none,
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8, bottom: 24),
          child: Container(
            width: 300,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: t.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D000000),
                  offset: Offset(0, 24),
                  blurRadius: 60,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  onEdit: () =>
                      _open(context, ref, DrawerDestination.editProfile),
                  onClose: () => Scaffold.of(context).closeDrawer(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SectionLabel(l10n.planYourDay),
                        _Group([
                          row(DrawerDestination.home, 'home', l10n.home),
                          row(
                            DrawerDestination.alarms,
                            'alarm',
                            l10n.alarms,
                            counts.alarms,
                          ),
                          row(
                            DrawerDestination.locationAlarms,
                            'pin',
                            l10n.locationAlarms,
                            counts.locationAlarms,
                          ),
                          row(
                            DrawerDestination.reminders,
                            'bell',
                            l10n.reminders,
                            counts.reminders,
                          ),
                          if (counts.goals != null)
                            row(
                              DrawerDestination.goals,
                              'target',
                              l10n.goals,
                              counts.goals,
                            ),
                        ]),
                        _SectionLabel(l10n.tools),
                        _Group([
                          row(
                            DrawerDestination.notes,
                            'note',
                            l10n.notes,
                            counts.notes,
                          ),
                          row(
                            DrawerDestination.compass,
                            'compass',
                            l10n.compass,
                          ),
                          row(
                            DrawerDestination.stopwatch,
                            'timer',
                            l10n.stopwatch,
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: _SettingsPill(
                          onTap: () =>
                              _open(context, ref, DrawerDestination.settings),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: LanguagePill(
                          onTap: () {
                            final navigator = Navigator.of(context);
                            Scaffold.of(context).closeDrawer();
                            AppNavigation.openLanguage(navigator.context);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Padding 22 20 14: avatar 50, name and "Edit profile", close button 36.
class _Header extends ConsumerWidget {
  const _Header({required this.onEdit, required this.onClose});

  final VoidCallback onEdit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final name = ref.watch(profileProvider.select((p) => p.userName));
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: name.isEmpty
                  ? l10n.editProfile
                  : l10n.editProfileFor(name),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onEdit,
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: t.surface, width: 2),
                      ),
                      // Buddy at 55% of the 50 px circle; initial 22/800.
                      child: const ProfileAvatar(
                        size: 46,
                        buddyFraction: 50 * 0.55 / 46,
                        initialFontSize: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (name.isNotEmpty)
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(18, FontWeight.w800, t.text),
                            ),
                          Text(
                            l10n.editProfile,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(12, FontWeight.w700, t.tintText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: l10n.closeMenu,
            excludeSemantics: true,
            child: Material(
              color: t.surface2,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onClose,
                customBorder: const CircleBorder(),
                child: SizedBox.square(
                  dimension: 36,
                  child: Center(child: AppIcon('x', size: 18, color: t.muted)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Plan your day", "Tools": padding 0 24, 12/700 muted.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: ts(12, FontWeight.w700, context.tokens.muted),
    ),
  );
}

/// Rows with margin 6 top and 10 bottom, gap 2.
class _Group extends StatelessWidget {
  const _Group(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 2),
          rows[i],
        ],
      ],
    ),
  );
}

/// Margin 0 12, height 46 (grows with text scale), padding 0 12, radius 14,
/// gap 14: icon 20, label 15, count badge.
class _DrawerRow extends StatelessWidget {
  const _DrawerRow({
    required this.icon,
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final String icon;
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(14);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Semantics(
        button: true,
        selected: active,
        label: count > 0 ? '$label, $count' : label,
        excludeSemantics: true,
        child: Material(
          color: active ? t.tint : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    AppIcon(
                      icon,
                      size: 20,
                      color: active ? t.tintText : t.muted,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: active
                            ? ts(15, FontWeight.w800, t.tintText)
                            : ts(15, FontWeight.w600, t.text),
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: 14),
                      Container(
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: t.surface2,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(
                          '$count',
                          style: ts(11, FontWeight.w800, t.muted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Height 40, padding 0 14 0 10, radius 20, tint, gear 19, gap 8,
/// "Settings" 14/800 tintText.
class _SettingsPill extends StatelessWidget {
  const _SettingsPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(20);
    return Semantics(
      button: true,
      label: context.l10n.drawerSettings,
      excludeSemantics: true,
      child: Material(
        color: t.tint,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.only(left: 10, right: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon('settings', size: 19, color: t.tintText),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    context.l10n.drawerSettings,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(14, FontWeight.w800, t.tintText),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Current language's native name (design "Drawer"): height 32, padding
/// 0 12, radius 16, surface2, `globe` 15 muted, gap 6, 13/700.
class LanguagePill extends StatelessWidget {
  const LanguagePill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final code = Localizations.localeOf(context).languageCode;
    final option = languageOptionFor(code);
    return Semantics(
      button: true,
      label: context.l10n.language,
      child: Material(
        color: t.surface2,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon('globe', size: 15, color: t.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    option.nativeName,
                    locale: Locale(option.code),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, FontWeight.w700, t.text),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
