// S26 · Notification settings (prototype `notifsettings`): a card of switches, one per type (the
// prototype's four first: messages, likes, followers, visitors), then quiet hours. Saved on the
// server, so they hold on every phone; a switch shows at once and rolls back if saving fails.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/ui/vibra_toast.dart';
import '../../core/ui/vibra_toggle.dart';
import '../../core/ui/pressable.dart';

const notificationSettingsRoute = '/settings/notifications';

/// The switches, in S26's order.
/// The switches in four groups (each a heading and a card), so the long list is quick to scan.
const notifyGroups = <(String, List<String>)>[
  ('messages', ['message', 'request', 'call']),
  ('people', ['follow', 'visitor', 'picks', 'live']),
  ('posts', ['like', 'comment', 'reply']),
  ('updates', ['achievement', 'soulmate', 'streak', 'recap', 'news', 'reminders']),
];

const notifyTypes = [
  'message',
  'like',
  'follow',
  'visitor',
  'comment',
  'reply',
  'request',
  'achievement',
  'soulmate',
  'picks',
  'live',
  'streak',
  'recap',
  'call',
  'news',
  'reminders',
];

class NotificationSettingsController extends AsyncNotifier<Map<String, Object?>> {
  @override
  Future<Map<String, Object?>> build() async {
    try {
      return (await ref.read(apiProvider).notifications.getNotificationSettings()).data!.toJson();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Saves [patch] (types and/or quietHours), showing it at once.
  Future<void> save(Map<String, Object?> patch) async {
    final before = state.value;
    if (before != null) {
      state = AsyncData({
        ...before,
        if (patch['types'] case final Map<String, Object?> t) 'types': {...(before['types']! as Map), ...t},
        if (patch.containsKey('quietHours')) 'quietHours': patch['quietHours'],
      });
    }
    try {
      final res = await ref.read(apiProvider).notifications.setNotificationSettings(body: NotificationSettingsPatch.fromJson(patch));
      state = AsyncData(res.data!.toJson());
    } on DioException catch (e) {
      if (before != null) state = AsyncData(before);
      throw ApiException.from(e);
    }
  }
}

final notificationSettingsProvider = AsyncNotifierProvider.autoDispose<NotificationSettingsController, Map<String, Object?>>(
  NotificationSettingsController.new,
  retry: retryOnlyTransient,
);

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _save(BuildContext context, WidgetRef ref, Map<String, Object?> patch) async {
    try {
      await ref.read(notificationSettingsProvider.notifier).save(patch);
    } on ApiException catch (_) {
      if (context.mounted) VibraToast.show(context, context.t('notifySettings.saveError'));
    }
  }

  Future<void> _pickTime(BuildContext context, WidgetRef ref, Map<String, Object?> quiet, String field) async {
    final parts = '${quiet[field]}'.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked == null || !context.mounted) return;
    final hhmm = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _save(context, ref, {
      'quietHours': {...quiet, field: hhmm, 'tzOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes},
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(notificationSettingsProvider);
    final s = async.value;
    final types = (s?['types'] as Map?)?.cast<String, Object?>() ?? const {};
    final quiet = (s?['quietHours'] as Map?)?.cast<String, Object?>();
    final quietOn = quiet?['enabled'] == true;
    final q = quiet ?? {'enabled': false, 'start': '22:00', 'end': '07:00', 'tzOffsetMinutes': 0};
    Widget row(String label, Widget trailing, {Key? key, VoidCallback? onTap}) => Pressable.row(
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: VibraType.bodyStrong.copyWith(color: c.ink)),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('notifications.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: s == null
                  ? Center(
                      child: async.hasError
                          ? Text(context.t('notifySettings.loadError'), style: VibraType.body.copyWith(color: c.muted))
                          : const VibraLoader(),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                      children: [
                        for (final (gi, (group, items)) in notifyGroups.indexed) ...[
                          Padding(
                            padding: EdgeInsets.fromLTRB(8, gi == 0 ? 4 : 20, 8, 8),
                            child: Text(
                              context.t('notifySettings.group.$group').toUpperCase(),
                              key: Key('notify-group-$group'),
                              style: VibraType.overline.copyWith(color: c.muted),
                            ),
                          ),
                          VibraCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (final (i, t) in items.indexed) ...[
                                  if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                                  row(
                                    context.t('notifySettings.$t'),
                                    VibraToggle(
                                      key: Key('notify-$t'),
                                      label: context.t('notifySettings.$t'),
                                      value: types[t] == true,
                                      onChanged: (v) => _save(context, ref, {
                                        'types': {t: v},
                                      }),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
                          child: Text(
                            context.t('notifySettings.quietTitle').toUpperCase(),
                            style: VibraType.overline.copyWith(color: c.muted),
                          ),
                        ),
                        VibraCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              row(
                                context.t('notifySettings.quiet'),
                                VibraToggle(
                                  key: const Key('quiet-hours'),
                                  label: context.t('notifySettings.quiet'),
                                  value: quietOn,
                                  onChanged: (v) => _save(context, ref, {
                                    'quietHours': {...q, 'enabled': v, 'tzOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes},
                                  }),
                                ),
                              ),
                              if (quietOn) ...[
                                Divider(height: 1, thickness: 1, color: c.rowDivider),
                                row(
                                  context.t('notifySettings.from'),
                                  Text('${q['start']}', style: VibraType.label.copyWith(color: c.primary)),
                                  key: const Key('quiet-start'),
                                  onTap: () => _pickTime(context, ref, q, 'start'),
                                ),
                                Divider(height: 1, thickness: 1, color: c.rowDivider),
                                row(
                                  context.t('notifySettings.to'),
                                  Text('${q['end']}', style: VibraType.label.copyWith(color: c.primary)),
                                  key: const Key('quiet-end'),
                                  onTap: () => _pickTime(context, ref, q, 'end'),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                          child: Text(
                            context.t('notifySettings.quietHelp'),
                            style: VibraType.caption.copyWith(color: context.tones.requestBannerMuted),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
