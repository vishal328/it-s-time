// Bottom tab bar (.nav): sized to its content plus the bottom inset, with a top hairline and soft shadow, 24 px top corners. Each tab: icon
// in a 52x32 pill (lavender when on), 11/700 label; inactive grey, active primary; pink count badge.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

class VibraTab {
  const VibraTab({required this.label, required this.icon, this.badge});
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

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      // Content plus the system gesture/home area, so the labels never sit on the home indicator.
      padding: EdgeInsets.fromLTRB(6, 10, 6, (bottom > 0 ? bottom : 0) + 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: c.line)),
        boxShadow: [BoxShadow(color: c.shadow.withValues(alpha: c.shadow.a * 1.2), blurRadius: 24, offset: const Offset(0, -6))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(child: _TabButton(tab: tabs[i], selected: i == currentIndex, onTap: () => onTap(i))),
        ],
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
    final color = selected ? c.primary : c.navInactive;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 52,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: selected ? c.lav2 : null, borderRadius: BorderRadius.circular(16)),
                    child: IconTheme(data: IconThemeData(color: color, size: 23), child: tab.icon),
                  ),
                  if (tab.badge != null && tab.badge! > 0)
                    Positioned(
                      top: -3,
                      right: 6,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.pink,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: c.card, width: 2),
                        ),
                        child: Text('${tab.badge}', style: VibraType.badge.copyWith(color: c.onPrimary)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(tab.label, style: VibraType.micro.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
