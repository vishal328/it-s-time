// The profile layout both profiles share (yours and someone else's), in the familiar social-app shape:
//
//   ┌ top bar (pinned): back · the small avatar and name, fading in once the band scrolls off · actions
//   ├ band (scrolls):   the avatar | name, @handle and the counts
//   ├ info (scrolls):   who they are, bio, vibe, buttons (each screen builds its own)
//   ├ tabs (pinned):    Posts · Tags · ... with a sliding gradient bar; swipe sideways between them
//   └ the chosen tab's page, scrolling under the pinned tabs
//
// The bar and the band share one left-to-right gradient, so where one ends and the other starts never
// shows. Pull down anywhere to refresh.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/compact_count.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/pressable.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/sound/vibra_sound.dart';

/// One tab: its icon and word, and the slivers of its page.
class ProfileTab {
  const ProfileTab({required this.key, required this.icon, required this.label, required this.slivers});
  final Key key;
  final VIconData icon;
  final String label;
  final List<Widget> Function(BuildContext context) slivers;
}

/// One count in the band (Posts, Followers, Following, Visitors).
class ProfileStat {
  const ProfileStat({required this.key, required this.value, required this.label, this.onTap, this.badge = 0, this.badgeLabel});
  final Key key;
  final int value;
  final String label;
  final VoidCallback? onTap;

  /// New since last opened (the pink count, as on the tab bar).
  final int badge;
  final String? badgeLabel;
}

/// [gradient]'s colours running left to right (so the bar and the band below it match at the seam),
/// shaded for readable white text.
LinearGradient profileGradient(Gradient gradient) => LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  // A little deeper than the brand gradient, so the white text on it is readable everywhere: each colour
  // keeps its full saturation and only loses some lightness (mixing in a dark grey made it dull).
  colors: [for (final c in gradient.colors) _deepen(c)],
);

Color _deepen(Color c) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness - .1).clamp(0.0, 1.0)).withSaturation((hsl.saturation * 1.05).clamp(0.0, 1.0)).toColor();
}

class ProfileScaffold extends StatefulWidget {
  const ProfileScaffold({
    super.key,
    required this.gradient,
    this.leading,
    this.actions = const [],
    required this.title,
    required this.band,
    required this.info,
    required this.tabs,
    this.initialTab = 0,
    this.onRefresh,
    this.bottomInset = 0,
  });

  final Gradient gradient;

  /// The round button at the top left (back), if any.
  final Widget? leading;

  /// The round buttons at the top right.
  final List<Widget> actions;

  /// The bar's title: the @handle, always shown (the band below holds the avatar and counts).
  final Widget title;

  /// The band's content (see [ProfileBand]), drawn on the gradient.
  final Widget band;

  /// Everything between the band and the tabs. [selectTab] switches tabs (e.g. "tags in common").
  final Widget Function(BuildContext context, ValueChanged<int> selectTab) info;
  final List<ProfileTab> tabs;
  final int initialTab;
  final Future<void> Function()? onRefresh;

  /// Room left under each page (the floating tab bar on your own profile).
  final double bottomInset;

  /// The pinned bar's height under the status bar.
  static const barHeight = 56.0;

  @override
  State<ProfileScaffold> createState() => _ProfileScaffoldState();
}

class _ProfileScaffoldState extends State<ProfileScaffold> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: widget.tabs.length,
    vsync: this,
    initialIndex: widget.initialTab.clamp(0, widget.tabs.length - 1),
  );
  final _scroll = ScrollController();

  /// How far the page is pulled down past its top (iOS bounce): the gradient behind it grows to match.
  final _pull = ValueNotifier<double>(0);

  @override
  void dispose() {
    _tabs.dispose();
    _scroll.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _select(int i) => _tabs.animateTo(i, duration: VibraMotion.medium, curve: VibraMotion.enter);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = MediaQuery.paddingOf(context).top;
    final gradient = profileGradient(widget.gradient);
    final view = NestedScrollView(
      controller: _scroll,
      headerSliverBuilder: (context, _) => [
        SliverToBoxAdapter(
          child: Container(
            key: const Key('profile-band'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: widget.band,
          ),
        ),
        SliverToBoxAdapter(child: widget.info(context, _select)),
        // The tabs pin under the bar; each page starts below them.
        SliverOverlapAbsorber(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          sliver: SliverPersistentHeader(
            pinned: true,
            delegate: _TabsDelegate(controller: _tabs, tabs: widget.tabs, background: c.bg, line: c.line),
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabs,
        children: [
          for (final t in widget.tabs)
            Builder(
              builder: (context) => CustomScrollView(
                key: PageStorageKey(t.key),
                slivers: [
                  SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  ...t.slivers(context),
                  // A short page (Activity, a few tags) still fills the screen, so switching to it while
                  // the header is collapsed shows its top under the tabs.
                  SliverFillRemaining(hasScrollBody: false, child: SizedBox(height: widget.bottomInset + 24)),
                ],
              ),
            ),
        ],
      ),
    );
    // Pulled down past the top (iOS bounce), the gap above the band shows the gradient, not a blank band.
    Widget page = Stack(
      children: [
        ValueListenableBuilder<double>(
          valueListenable: _pull,
          builder: (context, pull, _) => Container(
            key: const Key('header-backdrop'),
            height: 40 + pull,
            decoration: BoxDecoration(gradient: gradient),
          ),
        ),
        NotificationListener<ScrollUpdateNotification>(
          // The inner page's pull counts too (NestedScrollView hands the bounce to it).
          onNotification: (n) {
            if (n.metrics.axis == Axis.vertical) {
              final over = n.metrics.minScrollExtent - n.metrics.pixels;
              _pull.value = over > 0 ? over : 0;
            }
            return false;
          },
          child: view,
        ),
      ],
    );
    if (widget.onRefresh != null) {
      page = RefreshIndicator(
        color: c.primary,
        notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
        onRefresh: widget.onRefresh!,
        child: page,
      );
    }
    // The bar stays put above the scrolling page: back, the @handle, actions.
    return Column(
      children: [
        // The bar sits under the status bar and is always the deep gradient: white status icons on it,
        // in light and dark mode (only this bar's region, so the bottom bar keeps the page's own style).
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          ),
          child: _Bar(
            key: const Key('profile-bar'),
            height: top + ProfileScaffold.barHeight,
            top: top,
            gradient: gradient,
            leading: widget.leading,
            actions: widget.actions,
            title: DefaultTextStyle.merge(
              style: VibraType.bodyStrong.copyWith(color: context.colors.onPrimary, fontWeight: FontWeight.w800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: widget.title,
            ),
          ),
        ),
        Expanded(child: page),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    super.key,
    required this.height,
    required this.top,
    required this.gradient,
    required this.leading,
    required this.actions,
    required this.title,
  });
  final double height;
  final double top;
  final Gradient gradient;
  final Widget? leading;
  final List<Widget> actions;
  final Widget title;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('profile-bar'),
    height: height,
    padding: EdgeInsets.fromLTRB(12, top + 6, 12, 8),
    decoration: BoxDecoration(gradient: gradient),
    child: Row(
      children: [
        ?leading,
        const SizedBox(width: 10),
        Expanded(child: title),
        for (final (i, a) in actions.indexed) ...[if (i > 0) const SizedBox(width: 8), a],
      ],
    ),
  );
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  _TabsDelegate({required this.controller, required this.tabs, required this.background, required this.line});
  final TabController controller;
  final List<ProfileTab> tabs;
  final Color background;
  final Color line;

  static const height = 50.0;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final c = context.colors;
    return Container(
      height: height,
      color: background,
      child: TabBar(
        controller: controller,
        indicator: const _GradientBar(),
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: c.ink,
        unselectedLabelColor: c.muted,
        labelStyle: VibraType.label.copyWith(fontWeight: FontWeight.w800),
        unselectedLabelStyle: VibraType.label.copyWith(fontWeight: FontWeight.w600),
        dividerColor: line,
        dividerHeight: 1,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        onTap: (_) => Feel.tick(),
        splashFactory: NoSplash.splashFactory,
        tabs: [
          for (final t in tabs)
            Tab(
              key: t.key,
              height: height - 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VIcon(t.icon, size: 18),
                  const SizedBox(width: 6),
                  Flexible(child: Text(t.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TabsDelegate old) =>
      old.controller != controller || old.tabs != tabs || old.background != background || old.line != line;
}

/// The selected tab's short brand-gradient bar, under its word (as in [VibraTextTabs]).
class _GradientBar extends Decoration {
  const _GradientBar();

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _GradientBarPainter();
}

class _GradientBarPainter extends BoxPainter {
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    final rect = Rect.fromLTWH(offset.dx, offset.dy + size.height - 3, size.width, 3);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), Paint()..shader = AppColors.gradient.createShader(rect));
  }
}

/// The band: the avatar on the left and the counts beside it, centred, in white on the gradient. The name
/// and everything about the person sit below the band, on the page.
class ProfileBand extends StatelessWidget {
  const ProfileBand({super.key, required this.avatar, required this.stats});
  final Widget avatar;
  final List<ProfileStat> stats;

  static const avatarSize = 84.0;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      avatar,
      const SizedBox(width: 8),
      for (final s in stats) Expanded(child: _BandStat(stat: s)),
    ],
  );
}

class _BandStat extends StatelessWidget {
  const _BandStat({required this.stat});
  final ProfileStat stat;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(compactCount(stat.value), style: VibraType.titleSmall.copyWith(color: c.onPrimary)),
                ),
              ),
              if (stat.badge > 0) ...[
                const SizedBox(width: 4),
                Semantics(
                  label: stat.badgeLabel,
                  child: Container(
                    key: const Key('visitors-badge'),
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.pink, borderRadius: BorderRadius.circular(9)),
                    child: Text(stat.badge > 99 ? '99+' : '+${stat.badge}', style: VibraType.badge.copyWith(color: c.onPrimary)),
                  ),
                ),
              ],
            ],
          ),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VibraType.caption.copyWith(color: c.onPrimary, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    if (stat.onTap == null) return KeyedSubtree(key: stat.key, child: body);
    return Semantics(
      button: true,
      child: Pressable(
        child: GestureDetector(key: stat.key, behavior: HitTestBehavior.opaque, onTap: stat.onTap, child: body),
      ),
    );
  }
}

/// A round glass button on the gradient (back, more, settings, saved).
class ProfileBarButton extends StatelessWidget {
  const ProfileBarButton({super.key, required this.icon, required this.label, required this.onTap});
  final VIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Pressable(
      scale: .9,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: AppColors.heroButton, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: VIcon(icon, size: 20, color: context.colors.onPrimary),
        ),
      ),
    ),
  );
}
