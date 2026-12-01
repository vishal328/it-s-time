// Bottom tab bar: a floating pill (ink background, fully rounded) above the bottom inset, with icon-only
// tabs. The selected tab sits in a card-coloured circle; the others are card-tinted icons on the pill.
// Each tab keeps its name for screen readers and a pink count badge.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

class VibraTab {
  const VibraTab({required this.label, required this.icon, this.badge});

  /// Not shown; read out by screen readers and used as the tooltip.
  final String label;

  /// Usually VIcon(..., size: 23); the profile tab passes the user's avatar.
  final Widget icon;
  final int? badge;
}

class VibraTabBar extends StatelessWidget {
  const VibraTabBar({super.key, required this.tabs, required this.currentIndex, required this.onTap});
  final List<VibraTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  static const pillHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      // Floats above the system gesture/home area.
      padding: EdgeInsets.fromLTRB(20, 6, 20, bottom + 10),
      child: Container(
        height: pillHeight,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(pillHeight / 2),
          boxShadow: [
            BoxShadow(
              color: c.shadow.withValues(alpha: c.shadow.a * 2),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: _TabButton(tab: tabs[i], selected: i == currentIndex, onTap: () => onTap(i)),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.tab, required this.selected, required this.onTap});
  final VibraTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.ink : c.card.withValues(alpha: .72);
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: Tooltip(
        message: tab.label,
        excludeFromSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: selected ? c.card : c.card.withValues(alpha: 0), shape: BoxShape.circle),
                  child: IconTheme(
                    data: IconThemeData(color: color, size: 23),
                    child: tab.icon,
                  ),
                ),
                if (tab.badge != null && tab.badge! > 0)
                  Positioned(
                    top: -2,
                    right: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.pink,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: c.ink, width: 2),
                      ),
                      child: Text('${tab.badge}', style: VibraType.badge.copyWith(color: c.onPrimary)),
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
