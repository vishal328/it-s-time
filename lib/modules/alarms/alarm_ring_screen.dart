import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/alarm_ring/alarm_ring_view.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_preview.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Design "AlarmRinging" for an alarm that is ringing, or (from New
/// alarm's "Preview alarm") a preview that plays the chosen sound in the
/// app. Snooze uses the alarm's own snooze length.
class AlarmRingScreen extends ConsumerStatefulWidget {
  /// [notificationId] is ringing now.
  const AlarmRingScreen({super.key, required int this.notificationId})
    : alarm = null;

  /// Preview of [alarm] as it is being edited: Stop and Snooze just close.
  const AlarmRingScreen.preview({super.key, required AlarmItem this.alarm})
    : notificationId = null;

  final int? notificationId;
  final AlarmItem? alarm;

  bool get isPreview => alarm != null;

  @override
  ConsumerState<AlarmRingScreen> createState() => _AlarmRingScreenState();
}

class _AlarmRingScreenState extends ConsumerState<AlarmRingScreen> {
  late final DateTime _shownAt = AppUtils.now();
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    if (widget.isPreview) {
      _preview;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(alarmPreviewProvider.notifier)
              .playSound(widget.alarm!.sound);
        }
      });
    }
  }

  late final AlarmPreview _preview = ref.read(alarmPreviewProvider.notifier);

  @override
  void dispose() {
    // After this frame: providers can't change during teardown.
    if (widget.isPreview) Future.microtask(_preview.stop);
    super.dispose();
  }

  /// `pop`, not `maybePop`: the PopScope below blocks only the system
  /// back gesture, never our own Stop / Snooze.
  void _close() {
    if (_closing || !mounted) return;
    final nav = Navigator.of(context);
    if (!nav.canPop()) return;
    _closing = true;
    nav.pop();
  }

  bool _acting = false;

  /// Runs [action] (stop or snooze) and always closes, even if it fails or
  /// hangs, so the user is never left on a ring screen they can't leave.
  Future<void> _finish(Future<void> Function(int id) action) async {
    if (_acting) return;
    _acting = true;
    final id = widget.notificationId;
    try {
      if (id != null) await action(id).timeout(const Duration(seconds: 5));
    } on Object catch (e, st) {
      AppLog.error('Ring screen action failed', e, st);
    }
    _close();
  }

  Future<void> _stop() {
    HapticFeedback.mediumImpact();
    return _finish(ref.read(alarmsProvider.notifier).stopRinging);
  }

  Future<void> _snooze() {
    HapticFeedback.lightImpact();
    return _finish(ref.read(alarmsProvider.notifier).snooze);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.notificationId;
    final AlarmItem? alarm;
    if (id != null) {
      alarm = ref.watch(
        alarmsProvider.select((list) {
          for (final a in list) {
            if (a.notificationId == id) return a;
          }
          return null;
        }),
      );
      // Stopped elsewhere (notification, lock screen): leave.
      ref.listen(ringingAlarmIdsProvider, (_, ids) {
        final now = ids.value;
        if (now != null && !now.contains(id)) _close();
      });
    } else {
      alarm = widget.alarm;
    }
    final label = alarm?.label.trim();
    return PopScope(
      // A ringing alarm is stopped or snoozed, not swiped away.
      canPop: widget.isPreview || _closing,
      child: AlarmRingView(
        time: widget.isPreview && alarm != null
            ? DateTime(
                _shownAt.year,
                _shownAt.month,
                _shownAt.day,
                alarm.hour,
                alarm.minute,
              )
            : _shownAt,
        label: label == null || label.isEmpty ? null : label,
        snoozeMinutes: alarm?.snoozeMinutes ?? 5,
        onSnooze: _snooze,
        onStop: _stop,
      ),
    );
  }
}
