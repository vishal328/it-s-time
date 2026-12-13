import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';

/// Shared pieces of the Reminders and Planner screens.

enum PlannerTab { reminders, planner }

/// Reminders / Planner switch under the header: padding 4, radius 18,
/// surface with a 1px border, gap 6. Tabs: height 42, radius 14, icon 17
/// (`bell`, `calendar`), 14/800; the selected one is primary.
class PlannerTabs extends StatelessWidget {
  const PlannerTabs({super.key, required this.active, required this.onSelect});

  final PlannerTab active;
  final ValueChanged<PlannerTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    Widget tab(PlannerTab tab, String icon, String label) {
      final selected = tab == active;
      final fg = selected ? t.onPrimary : t.muted;
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      );
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: selected ? t.primary : Colors.transparent,
            shape: shape,
            child: InkWell(
              customBorder: shape,
              onTap: () => onSelect(tab),
              child: SizedBox(
                height: 42,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(icon, size: 17, color: fg),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(14, FontWeight.w800, fg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          tab(PlannerTab.reminders, 'bell', l10n.reminders),
          const SizedBox(width: 6),
          tab(PlannerTab.planner, 'calendar', l10n.planner),
        ],
      ),
    );
  }
}

/// Segmented control: surface2, radius 16, padding 4. Options: height 40,
/// radius 12, 14/700; the selected one is surface with a soft shadow
/// (0 1 4 rgba(0,0,0,.08)) and text colour, the rest muted.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.surface2,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected ? t.surface : null,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: value == selected
                          ? const [
                              BoxShadow(
                                color: Color(0x14000000),
                                offset: Offset(0, 1),
                                blurRadius: 4,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        14,
                        FontWeight.w700,
                        value == selected ? t.text : t.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Group heading in a list: 13/800, muted (or [color]), 4 above.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: ts(13, FontWeight.w800, color ?? context.tokens.muted),
        ),
      ),
    );
  }
}

/// Square-ish tick box: 26, radius 9. Done: primary with a white `check`
/// 16 (stroke 3). Not done: 2px primary border.
class CheckCircle extends StatelessWidget {
  const CheckCircle({super.key, required this.done, this.onTap, this.label});

  final bool done;
  final VoidCallback? onTap;

  /// Read out by screen readers, e.g. "Mark done".
  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? t.primary : null,
        borderRadius: BorderRadius.circular(9),
        border: done ? null : Border.all(color: t.primary, width: 2),
      ),
      child: done
          ? AppIcon('check', size: 16, color: t.onPrimary, strokeWidth: 3)
          : null,
    );
    if (onTap == null) return ExcludeSemantics(child: box);
    return Semantics(
      button: true,
      checked: done,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: box,
      ),
    );
  }
}

/// Red trash shown behind a card while swiping it away.
class SwipeDeleteBackground extends StatelessWidget {
  const SwipeDeleteBackground({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: t.dangerTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: AppIcon('trash', size: 22, color: t.danger, semanticLabel: label),
    );
  }
}
