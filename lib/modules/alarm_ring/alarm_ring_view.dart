import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Design "Alarm ringing" (LangRingHi / LangRingDe / LangRingJa).
///
/// Presentational only: the alarm engine is not built yet, so it is shown
/// by whatever rings the alarm later. Date, time and buttons follow the app
/// language; [label] is the alarm's own name (default "Wake up").
class AlarmRingView extends StatelessWidget {
  const AlarmRingView({
    super.key,
    required this.time,
    this.label,
    this.snoozeMinutes = 5,
    required this.onSnooze,
    required this.onStop,
  });

  final DateTime time;
  final String? label;
  final int snoozeMinutes;
  final VoidCallback onSnooze;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final padding = MediaQuery.paddingOf(context);
    final ft = LocaleFormats.time(context, time);
    const white = AppColors.white;

    return StatusBarStyle(
      lightIcons: true,
      child: Scaffold(
        backgroundColor: t.hero,
        body: Padding(
          // Design 76 28 44 with a 44 status bar.
          padding: EdgeInsets.fromLTRB(
            28,
            padding.top + 32,
            28,
            44 + padding.bottom,
          ),
          child: Column(
            children: [
              Text(
                LocaleFormats.longDateOf(context, time),
                textAlign: TextAlign.center,
                style: ts(16, FontWeight.w400, AppColors.lightBlue),
              ),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                label: ft.text,
                excludeSemantics: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      if (ft.period != null && ft.periodFirst) ...[
                        Text(ft.period!, style: ts(28, FontWeight.w800, white)),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        ft.digits,
                        style: ts(88, FontWeight.w800, white, height: 1),
                      ),
                      if (ft.trailing != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          ft.trailing!,
                          style: ts(24, FontWeight.w700, white),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label ?? l10n.defaultAlarmLabel,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ts(22, FontWeight.w700, white),
              ),
              const Expanded(
                child: Center(child: RingRings(icon: 'alarm', pulse: true)),
              ),
              RingButton(
                height: 56,
                radius: 18,
                color: white.withValues(alpha: 0.14),
                icon: const AppIcon('snooze', size: 20, color: white),
                gap: 8,
                label: l10n.snoozeFor(snoozeMinutes),
                style: ts(17, FontWeight.w700, white),
                onTap: onSnooze,
              ),
              const SizedBox(height: 12),
              RingButton(
                height: 64,
                radius: 20,
                color: white,
                icon: const AppIcon(
                  'check',
                  size: 22,
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
                gap: 10,
                label: l10n.stop,
                style: ts(18, FontWeight.w800, AppColors.primary),
                onTap: onStop,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 240 / 180 rings around a 120 white disc with [icon] (56, primary).
/// With [pulse], the rings breathe (scale 1 → 1.06, 1.2 s) unless
/// animations are off.
class RingRings extends StatelessWidget {
  const RingRings({super.key, required this.icon, this.pulse = false});

  final String icon;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    Widget circle(double size, Color color, Widget child) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: child,
    );
    final white = AppColors.white;
    final rings = circle(
      240,
      white.withValues(alpha: 0.07),
      circle(
        180,
        white.withValues(alpha: 0.12),
        Container(
          width: 120,
          height: 120,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: white.withValues(alpha: 0.08), spreadRadius: 10),
            ],
          ),
          child: AppIcon(icon, size: 56, color: AppColors.primary),
        ),
      ),
    );
    return ExcludeSemantics(child: pulse ? _Breathe(child: rings) : rings);
  }
}

/// Scale 1 → 1.06 and back, 1.2 s each way; still when animations are off.
class _Breathe extends StatefulWidget {
  const _Breathe({required this.child});

  final Widget child;

  @override
  State<_Breathe> createState() => _BreatheState();
}

class _BreatheState extends State<_Breathe>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c
        ..stop()
        ..value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween(
      begin: 1.0,
      end: 1.06,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
    child: widget.child,
  );
}

/// Ring screen button: [icon] and label centred, grows with large text.
class RingButton extends StatelessWidget {
  const RingButton({
    super.key,
    required this.height,
    required this.radius,
    required this.color,
    required this.icon,
    required this.gap,
    required this.label,
    required this.style,
    required this.onTap,
  });

  final double height;
  final double radius;
  final Color color;
  final Widget icon;
  final double gap;
  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Semantics(
      button: true,
      child: Material(
        color: color,
        borderRadius: r,
        child: InkWell(
          onTap: onTap,
          borderRadius: r,
          child: ConstrainedBox(
            // Grows instead of clipping at large text sizes.
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  SizedBox(width: gap),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: style.copyWith(height: 1.2),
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
}
