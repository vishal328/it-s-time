import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_edit_screen.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Segments under the next alarm's time.
const alarmSegments = 8;

/// The 8 segments are the last 8 hours before the alarm; one fills for each
/// whole hour of that window already gone, so the bar fills overnight.
int alarmSegmentsFilled(DateTime now, DateTime at) {
  final start = at.subtract(const Duration(hours: alarmSegments));
  if (!now.isAfter(start)) return 0;
  return (now.difference(start).inMinutes ~/ 60).clamp(0, alarmSegments);
}

/// Brand gradient, 135°: #2563EB → #3B82F6 at 60% → #38BDF8.
const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.primary, AppColors.secondary, AppColors.accentSky],
  stops: [0, 0.6, 1],
);

/// 0 14 30 rgba(37,99,235,.35).
const brandShadow = [
  BoxShadow(color: Color(0x592563EB), offset: Offset(0, 14), blurRadius: 30),
];

/// Rebuilds every 20 s so "Rings in" and the segments stay current.
mixin MinuteTick<T extends StatefulWidget> on State<T> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}

/// Next alarm on (2 columns, tap → Alarms), or "Add alarm" (tap → New
/// alarm).
class NextAlarmTile extends ConsumerStatefulWidget {
  const NextAlarmTile({super.key});

  @override
  ConsumerState<NextAlarmTile> createState() => _NextAlarmTileState();
}

class _NextAlarmTileState extends ConsumerState<NextAlarmTile> with MinuteTick {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = AppUtils.now();
    final next = nextAlarmOf(ref.watch(alarmsProvider), now);
    const white = AppColors.white;
    const light = AppColors.lightBlue;

    if (next == null) {
      return BentoTile(
        gradient: brandGradient,
        shadow: brandShadow,
        onTap: () => openAlarmEditor(context),
        semanticLabel: '${l10n.noAlarmSet}, ${l10n.addAlarm}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(text: l10n.noAlarmSet),
            const SizedBox(height: 6),
            Text(
              l10n.addAlarm,
              style: ts(32, FontWeight.w800, white, height: 1.1),
            ),
          ],
        ),
      );
    }

    final AlarmItem alarm = next.alarm;
    final code = Localizations.localeOf(context).languageCode;
    final time = LocaleFormats.time(context, next.at);
    final repeat = alarm.repeats
        ? AlarmFormat.repeatText(l10n, code, alarm)
        : AlarmFormat.onceText(context, alarm, now);
    final ringsIn = LocaleFormats.ringsIn(l10n, ringsInDuration(now, next.at));
    final header = l10n.nextAlarmWithLabel(AlarmFormat.label(l10n, alarm));
    final footer = '$ringsIn · $repeat';
    final filled = alarmSegmentsFilled(now, next.at);
    final period = ts(18, FontWeight.w700, white);

    return BentoTile(
      gradient: brandGradient,
      shadow: brandShadow,
      onTap: () => AppNavigation.openAlarms(context),
      semanticLabel: '$header, ${time.text}, $footer',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(text: header),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              if (time.period != null && time.periodFirst) ...[
                Text(time.period!, style: period),
                const SizedBox(width: 6),
              ],
              Text(
                time.digits,
                style: ts(
                  44,
                  FontWeight.w800,
                  white,
                  height: 1,
                  letterSpacing: -1.5,
                ),
              ),
              if (time.trailing != null) ...[
                const SizedBox(width: 6),
                Text(time.trailing!, style: period),
              ],
            ],
          ),
          const SizedBox(height: 12),
          AlarmSegments(filled: filled),
          const SizedBox(height: 8),
          Text(footer, style: ts(13, FontWeight.w400, light)),
        ],
      ),
    );
  }
}

/// "Next alarm · Wake up" 13/700 light blue, `alarm` 22 white on the right.
class _Header extends StatelessWidget {
  const _Header({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ts(13, FontWeight.w700, AppColors.lightBlue),
        ),
      ),
      const SizedBox(width: 8),
      const AppIcon('alarm', size: 22, color: AppColors.white),
    ],
  );
}

/// 8 segments, gap 6, height 6, radius 3: white when filled, else white 25%.
class AlarmSegments extends StatelessWidget {
  const AlarmSegments({super.key, required this.filled});

  final int filled;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < alarmSegments; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: i < filled ? 1 : 0.25),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ],
    ],
  );
}
