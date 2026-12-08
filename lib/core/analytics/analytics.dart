// H-05: the few client events (the admin's allow-list from the remote config), queued in Drift and
// sent in one batch at most every 60 seconds while the app is open, and when it goes to the
// background; never from a background task. "Share usage data" off (the server says so) stops it.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/generated/vibra_api.dart';
import '../auth/session.dart';
import '../db/app_database.dart';
import '../providers.dart';
import '../push/push_backend.dart';
import '../push/push_providers.dart';
import '../realtime/realtime_manager.dart';

const analyticsBatchMax = 50;
const analyticsEvery = Duration(seconds: 60);
const _shareKey = 'analytics.share';

class AnalyticsClient {
  AnalyticsClient(this.ref);
  final Ref ref;

  AppDatabase get _db => ref.read(databaseProvider);

  /// Queues [name] if the admin allows it and usage sharing is on. Cheap: no network.
  Future<void> track(String name, [Map<String, Object?> props = const {}]) async {
    if (ref.read(sessionProvider).user == null) return;
    final allowed = ref.read(configProvider).value?.config.analytics.clientEvents ?? const [];
    if (!allowed.contains(name)) return;
    if (await _db.readSetting(_shareKey) == 'false') return;
    await _db
        .into(_db.analyticsQueue)
        .insert(AnalyticsQueueCompanion.insert(name: name, propsJson: jsonEncode(props), at: DateTime.now().toUtc()));
  }

  bool _sending = false;

  /// Sends the oldest events (one batch); they leave the queue once the server has them.
  Future<void> flush() async {
    if (_sending || ref.read(sessionProvider).user == null) return;
    _sending = true;
    try {
      final rows =
          await (_db.select(_db.analyticsQueue)
                ..orderBy([(e) => OrderingTerm.asc(e.id)])
                ..limit(analyticsBatchMax))
              .get();
      if (rows.isEmpty) return;
      final res = await ref
          .read(apiProvider)
          .analytics
          .sendAnalytics(
            body: AnalyticsBatch.fromJson({
              'events': [
                for (final r in rows) {'name': r.name, 'props': jsonDecode(r.propsJson), 'at': r.at.toUtc().toIso8601String()},
              ],
            }),
          );
      await (_db.delete(_db.analyticsQueue)..where((e) => e.id.isSmallerOrEqualValue(rows.last.id))).go();
      if (res.data?.share == false) {
        await _db.writeSetting(_shareKey, 'false');
        await _db.delete(_db.analyticsQueue).go();
      }
    } on DioException catch (_) {
      // Offline: they wait for the next batch.
    } finally {
      _sending = false;
    }
  }

  /// "Share usage data" (S-02 switch): saved on the server; off empties the queue.
  Future<void> setShare(bool share) async {
    await ref.read(apiProvider).analytics.setAnalyticsConsent(body: AnalyticsConsent(share: share));
    await _db.writeSetting(_shareKey, '$share');
    if (!share) await _db.delete(_db.analyticsQueue).go();
  }
}

/// push.opened's props: the push type, a campaign push's id so the server counts the open (H-04), and
/// a re-engagement push's id so the server knows it worked and eases off the ones that don't (R-01).
Map<String, Object?> pushOpenedProps(Map<String, String> data) => {
  'type': data['type'] ?? 'unknown',
  if (data['campaignId'] case final String id) 'campaignId': id,
  if (data['pushId'] case final String id) 'pushId': id,
};

final analyticsProvider = Provider<AnalyticsClient>(AnalyticsClient.new);

/// How often a batch goes while the app is open (tests: null, they flush by hand).
final analyticsIntervalProvider = Provider<Duration?>((_) => analyticsEvery);

/// Runs while Home is up: app.open when the app comes to the front, a batch every 60 s while it is
/// open, one more when it goes to the background; push.opened when a push opens the app.
final analyticsRunnerProvider = Provider<void>((ref) {
  final a = ref.read(analyticsProvider);
  Timer? timer;
  void start() {
    unawaited(a.track('app.open'));
    timer?.cancel();
    final every = ref.read(analyticsIntervalProvider);
    if (every != null) timer = Timer.periodic(every, (_) => unawaited(a.flush()));
  }

  void stop() {
    timer?.cancel();
    timer = null;
    unawaited(a.flush());
  }

  ref.listen(appForegroundProvider, (was, now) => now ? start() : stop());
  if (ref.read(appForegroundProvider)) start();
  final push = ref.read(pushServiceProvider);
  PushMessage? last = push.state.value.lastOpened;
  void onPush() {
    final m = push.state.value.lastOpened;
    if (m != null && !identical(m, last)) {
      last = m;
      unawaited(a.track('push.opened', pushOpenedProps(m.data)));
    }
  }

  push.state.addListener(onPush);
  ref.onDispose(() {
    timer?.cancel();
    push.state.removeListener(onPush);
  });
});
