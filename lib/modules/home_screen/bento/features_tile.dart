import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Every feature in one row (2 columns wide): padding 12 8, 6 equal
/// columns, gap 4; IconTile 44 (radius 15, icon 22) over a 10/700 label.
class FeaturesTile extends StatelessWidget {
  const FeaturesTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <(String, String, VoidCallback)>[
      ('alarm', l10n.alarms, () => AppNavigation.openAlarms(context)),
      (
        'pin',
        l10n.location,
        () =>
            Navigator.of(context)
                .push(appRoute<void>(const LocationListScreen())),
      ),
      ('bell', l10n.reminders, () => AppNavigation.openReminders(context)),
      ('note', l10n.notes, () => AppNavigation.openNotes(context)),
      ('compass', l10n.compass, () => AppNavigation.openCompass(context)),
      ('timer', l10n.stopwatch, () => AppNavigation.openStopwatch(context)),
    ];
    return BentoTile(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _Feature(
                icon: items[i].$1,
                label: items[i].$2,
                onTap: items[i].$3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Column(
          children: [
            IconTile(icon: icon, size: 44, radius: 15, iconSize: 22),
            const SizedBox(height: 5),
            // One line: long names shrink to fit instead of being cut.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: ts(10, FontWeight.w700, t.text, letterSpacing: -0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
