// Text-only tabs (Chats: All · Unread · Soulmates): plain words, the selected one in ink and bold with a
// short brand-gradient bar under it that slides across when the choice changes; others muted. A count
// can sit beside a word (unread chats). The one style for every screen's top switcher: Home, Explore,
// Chats, Notifications, Visitors, Follows and the avatar studio (VibraSegment draws these too).
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

class VibraTextTab {
  const VibraTextTab({this.key, required this.label, this.count = 0});

  /// Widget key for the tab (tests tap it).
  final Key? key;
  final String label;

  /// Shown beside the label when above 0.
  final int count;
}

class VibraTextTabs extends StatelessWidget {
  const VibraTextTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
    this.padding = EdgeInsets.zero,
    this.scrollable = false,
  });
  final List<VibraTextTab> tabs;
  final int selected;
  final ValueChanged<int> onSelect;
  final EdgeInsetsGeometry padding;

  /// Kept for call sites that list many tabs; every row scrolls sideways anyway when its words do not
  /// fit (long translations, large text), so nothing is ever cut off.
  final bool scrollable;

  static const _motion = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, t) in tabs.indexed) ...[
          if (i > 0) const SizedBox(width: 22),
          Semantics(
            button: true,
            selected: i == selected,
            child: GestureDetector(
              key: t.key,
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: _motion,
                          style: VibraType.bodyStrong.copyWith(
                            color: i == selected ? c.ink : c.muted,
                            fontWeight: i == selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                          child: Text(t.label),
                        ),
                        if (t.count > 0) ...[
                          const SizedBox(width: 5),
                          Text(
                            t.count > 99 ? '99+' : '${t.count}',
                            style: VibraType.caption.copyWith(color: c.pink, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    AnimatedContainer(
                      duration: _motion,
                      curve: Curves.easeOutCubic,
                      height: 3,
                      width: i == selected ? 18 : 0,
                      decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(2)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(scrollDirection: Axis.horizontal, padding: padding, child: row),
    );
  }
}
