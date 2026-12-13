import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/home_screen/bento/bento_tiles.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/home_drawer.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Home, design "Concept: Bento board" (HomeBento): a grid of live tiles,
/// each opening its feature.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  /// Placeholder for screens that aren't built yet.
  static void comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.comingSoon)));
  }

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return StatusBarStyle(
      child: Scaffold(
        // Inside the tab shell the shell owns the drawer (so it covers the
        // tab bar); on its own, Home has it.
        drawer: MainShell.of(context) == null ? const HomeDrawer() : null,
        drawerScrimColor: t.scrim,
        backgroundColor: t.bg,
        extendBody: true,
        body: Column(
          children: [
            const BentoTopBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => refreshHome(ref),
                child: ListView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(20, 14, 20, 96 + bottom),
                  children: const [BentoGrid()],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppTabBar(
          active: AppTab.home,
          onReselect: () => scrollToTop(_scroll),
        ),
      ),
    );
  }
}

/// Padding 48 20 0 (safe area + 4), gap 12: Menu 44, date over greeting,
/// Quick add 44.
class BentoTopBar extends ConsumerWidget {
  const BentoTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final name = ref.watch(profileProvider.select((p) => p.userName));
    final now = AppUtils.now();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 4,
        20,
        0,
      ),
      child: Row(
        children: [
          Builder(
            builder: (context) => _SquareButton(
              icon: 'menu',
              label: l10n.menu,
              background: t.surface,
              border: t.border,
              iconColor: t.text,
              onTap: () {
                final shell = MainShell.of(context);
                shell != null
                    ? shell.openDrawer()
                    : Scaffold.of(context).openDrawer();
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleFormats.longDate(
                    Localizations.localeOf(context).languageCode,
                    now,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(13, FontWeight.w400, t.muted),
                ),
                Text(
                  AppUtils.greetingLine(l10n, name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(18, FontWeight.w800, t.text),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _SquareButton(
            icon: 'plus_w2_5',
            label: l10n.quickAdd,
            background: t.tint,
            iconColor: t.tintText,
            onTap: () => AppTabBar.quickAdd(context),
          ),
        ],
      ),
    );
  }
}

/// 44 × 44, radius 14, icon 22.
class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.iconColor,
    required this.onTap,
    this.border,
  });

  final String icon;
  final String label;
  final Color background;
  final Color iconColor;
  final Color? border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: border == null ? BorderSide.none : BorderSide(color: border!),
    );
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: background,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: SizedBox.square(
            dimension: 44,
            child: Center(child: AppIcon(icon, size: 22, color: iconColor)),
          ),
        ),
      ),
    );
  }
}

/// Clock · Weather, Next alarm, Features, Location, Streak · Reminder.
class BentoGrid extends StatelessWidget {
  const BentoGrid({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      BentoRow(left: ClockTile(), right: WeatherTile()),
      SizedBox(height: bentoGap),
      NextAlarmTile(),
      SizedBox(height: bentoGap),
      FeaturesTile(),
      SizedBox(height: bentoGap),
      LocationTile(),
      SizedBox(height: bentoGap),
      BentoRow(left: StreakTile(), right: ReminderTile()),
    ],
  );
}
