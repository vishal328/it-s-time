import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';

enum QuickAddAction { alarm, reminder, locationAlarm, note, stopwatch, compass }

/// Design "QuickAdd": the four things to add, plus Stopwatch and Compass
/// shortcuts. Returns the choice, or null when closed.
Future<QuickAddAction?> showQuickAddSheet(BuildContext context) {
  final t = context.tokens;
  return showModalBottomSheet<QuickAddAction>(
    context: context,
    backgroundColor: t.bg,
    barrierColor: t.scrim,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const QuickAddSheet(),
  );
}

/// Padding 12 20 34, gap 16: handle, title + close, 2×2 cards, shortcuts.
class QuickAddSheet extends StatelessWidget {
  const QuickAddSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    void pick(QuickAddAction a) => Navigator.pop(context, a);

    Widget card(QuickAddAction a, String icon, String title, String sub) =>
        _AddCard(icon: icon, title: title, subtitle: sub, onTap: () => pick(a));

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        34 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: t.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.whatToAdd,
                    style: ts(22, FontWeight.w800, t.text),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                button: true,
                label: l10n.close,
                excludeSemantics: true,
                child: Material(
                  color: t.surface2,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(context),
                    child: SizedBox.square(
                      dimension: 40,
                      child: Center(
                        child: AppIcon('x', size: 20, color: t.text),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: card(
                    QuickAddAction.alarm,
                    'alarm',
                    l10n.alarm,
                    l10n.alarmSub,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: card(
                    QuickAddAction.reminder,
                    'bell',
                    l10n.reminder,
                    l10n.reminderSub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: card(
                    QuickAddAction.locationAlarm,
                    'pin',
                    l10n.locationAlarm,
                    l10n.locationAlarmSub,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: card(
                    QuickAddAction.note,
                    'note',
                    l10n.note,
                    l10n.noteSub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppButton.secondary(
                  label: l10n.stopwatch,
                  leadingIcon: 'play',
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  onTap: () => pick(QuickAddAction.stopwatch),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton.secondary(
                  label: l10n.compass,
                  leadingIcon: 'compass',
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  onTap: () => pick(QuickAddAction.compass),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// `AppCard` padding 16, gap 12: icon tile 48 (radius 16, icon 24), title
/// 16/700 and a 13 muted line.
class _AddCard extends StatelessWidget {
  const _AddCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      child: AppCard(
        clip: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(icon: icon, size: 48, radius: 16, iconSize: 24),
                  const SizedBox(height: 12),
                  Text(title, style: ts(16, FontWeight.w700, t.text)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: ts(13, FontWeight.w400, t.muted)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
