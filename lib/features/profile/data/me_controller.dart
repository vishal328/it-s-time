// The signed-in user's profile, offline-first (P-04): GET /me is kept in Drift and shown at once.
// Edits (profile, tags, tag visibility, vibe) change the saved copy immediately and wait in a Drift
// outbox, which is sent in order when the API answers. An edit the server refuses (4xx) is dropped,
// the profile reloaded and the refusal kept for the screen to show.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/db/app_database.dart';
import '../../../core/l10n/language.dart';
import '../../../core/providers.dart';

class MeView {
  const MeView(this.me, {this.pending = 0, this.refused});
  final Me me;

  /// Edits not sent yet (offline).
  final int pending;

  /// The code of the last edit the server refused (shown once by the screen).
  final String? refused;
}

/// One waiting edit: {type: profile | tags | visibility | vibe, ...}.
typedef MeOp = Map<String, Object?>;

class MeController extends AsyncNotifier<MeView> {
  bool _syncing = false;

  AppDatabase get _db => ref.read(databaseProvider);
  String get _uid => ref.read(sessionProvider).user?.id ?? '';
  String get _cacheKey => 'me.$_uid';
  String get _outboxKey => 'me.outbox.$_uid';

  @override
  Future<MeView> build() async {
    // Another person signing in on this phone rebuilds this from their own copy: it used to keep the
    // last account's profile (the tab bar showed their avatar) until something refetched it.
    ref.watch(currentUserIdProvider);
    // A language switch (S-07) refetches in the background so server labels (vibe) follow it; the
    // first value at start-up is not a switch, so it adds no call.
    ref.listen(appLanguageProvider, (prev, next) {
      final was = prev?.value;
      if (was != null && next.value != null && next.value != was) unawaited(sync());
    });
    final cached = await _readCache();
    final outbox = await _readOutbox();
    if (cached != null) {
      // Saved copy first; refresh and send waiting edits in the background.
      unawaited(Future.microtask(sync));
      return MeView(Me.fromJson(_applyAll(cached, outbox)), pending: outbox.length);
    }
    final fresh = await _fetch();
    await _writeCache(fresh);
    // Just fetched: a sync only to send edits that wait (it would fetch /me again otherwise).
    if (outbox.isNotEmpty) unawaited(Future.microtask(sync));
    return MeView(Me.fromJson(_applyAll(fresh, outbox)), pending: outbox.length);
  }

  Future<Map<String, Object?>> _fetch() async => (await ref.read(apiProvider).profile.getMe()).data!.toJson();

  Future<Map<String, Object?>?> _readCache() async {
    final raw = await _db.readSetting(_cacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = (jsonDecode(raw) as Map).cast<String, Object?>();
      // A copy saved by an older app version may miss fields added since (e.g. newVisitors, E-07):
      // treat it as no copy and load from the API.
      Me.fromJson(json);
      return json;
    } on Object catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(Map<String, Object?> json) => _db.writeSetting(_cacheKey, jsonEncode(json));

  Future<List<MeOp>> _readOutbox() async {
    final raw = await _db.readSetting(_outboxKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List).cast<Map>().map((m) => m.cast<String, Object?>()).toList();
    } on FormatException catch (_) {
      return [];
    }
  }

  Future<void> _writeOutbox(List<MeOp> ops) => _db.writeSetting(_outboxKey, jsonEncode(ops));

  /// What the profile looks like with [ops] applied (optimistic).
  static Map<String, Object?> _applyAll(Map<String, Object?> json, List<MeOp> ops) {
    final out = jsonDecode(jsonEncode(json)) as Map<String, Object?>;
    for (final op in ops) {
      switch (op['type']) {
        case 'profile':
          final p = (op['patch']! as Map).cast<String, Object?>();
          for (final k in ['displayName', 'handle', 'bio']) {
            if (p.containsKey(k)) out[k] = k == 'bio' && (p[k] as String? ?? '').trim().isEmpty ? null : p[k];
          }
          if (op['country'] != null) out['country'] = op['country'];
        case 'tags':
          out['tagIds'] = op['tagIds'];
        case 'visibility':
          final v = Map<String, Object?>.from((out['privateTagsVisible'] as Map?) ?? const {});
          v.addAll((op['visible']! as Map).cast<String, Object?>());
          out['privateTagsVisible'] = v;
        case 'vibe':
          out['vibe'] = op['vibe'];
      }
    }
    return out;
  }

  Future<void> _enqueue(MeOp op) async {
    final ops = [...await _readOutbox(), op];
    await _writeOutbox(ops);
    final cached = await _readCache();
    if (cached != null) state = AsyncData(MeView(Me.fromJson(_applyAll(cached, ops)), pending: ops.length));
    unawaited(sync());
  }

  /// Name, username, bio, country (only the changed fields). [country] is shown until the server answers.
  Future<void> updateProfile(MePatch patch, {Map<String, Object?>? country}) =>
      _enqueue({'type': 'profile', 'patch': patch.toJson(), 'country': country});

  Future<void> setTags(List<int> tagIds) => _enqueue({'type': 'tags', 'tagIds': tagIds});

  Future<void> setVisibility(String category, bool visible) => _enqueue({
    'type': 'visibility',
    'visible': {category: visible},
  });

  /// [vibe]: {key, emoji, label, expiresAt} to show at once, or null to remove.
  Future<void> setVibe(String? key, {Map<String, Object?>? vibe}) => _enqueue({'type': 'vibe', 'key': key, 'vibe': vibe});

  Future<Map<String, Object?>> _send(MeOp op) async {
    final p = ref.read(apiProvider).profile;
    final Response<Me> res = switch (op['type']) {
      'profile' => await p.updateMe(body: MePatch.fromJson((op['patch']! as Map).cast<String, Object?>())),
      'tags' => await p.setMyTags(body: MyTagsBody(tagIds: (op['tagIds']! as List).cast<int>())),
      'visibility' => await p.setTagVisibility(body: TagVisibilityBody((op['visible']! as Map).cast<String, bool>())),
      _ => await p.setMyVibe(body: MyVibeBody(vibeKey: op['key'] as String?)),
    };
    return res.data!.toJson();
  }

  /// Sends waiting edits in order, then refreshes. Stops (keeping them) when the API is unreachable.
  Future<void> sync() async {
    if (_syncing || _uid.isEmpty) return;
    _syncing = true;
    String? refused;
    try {
      var ops = await _readOutbox();
      Map<String, Object?>? server;
      while (ops.isNotEmpty) {
        try {
          server = await _send(ops.first);
        } on DioException catch (e) {
          final status = e.response?.statusCode;
          if (status == null || status >= 500 || status == 429 || status == 401) return;
          // Refused for good: drop it.
          refused = ApiException.from(e).code;
        }
        ops = ops.sublist(1);
        await _writeOutbox(ops);
      }
      server = refused != null || server == null ? await _fetch() : server;
      await _writeCache(server);
      state = AsyncData(MeView(Me.fromJson(server), refused: refused));
    } on DioException catch (_) {
      // Offline: the saved copy stays.
    } finally {
      _syncing = false;
    }
  }

  /// After you follow (+1) or unfollow (-1) someone: your Following count changes without a reload.
  Future<void> adjustFollowing(int delta) async {
    final cached = await _readCache();
    if (cached == null) return;
    final counters = (cached['counters']! as Map).cast<String, Object?>();
    final next = ((counters['following'] as num?) ?? 0).toInt() + delta;
    cached['counters'] = {...counters, 'following': next < 0 ? 0 : next};
    await _writeCache(cached);
    final ops = await _readOutbox();
    state = AsyncData(MeView(Me.fromJson(_applyAll(cached, ops)), pending: ops.length));
  }

  /// After Viewed me loads (the server cleared the badge): the badge goes at once.
  Future<void> clearNewVisitors() async {
    final cached = await _readCache();
    if (cached == null || cached['newVisitors'] == 0) return;
    cached['newVisitors'] = 0;
    await _writeCache(cached);
    final ops = await _readOutbox();
    state = AsyncData(MeView(Me.fromJson(_applyAll(cached, ops)), pending: ops.length));
  }

  /// A profile the server just sent (e.g. after PUT /me/location): saved and shown, with waiting
  /// edits still applied on top.
  Future<void> applyServer(Me me) async {
    final json = jsonDecode(jsonEncode(me.toJson())) as Map<String, Object?>;
    await _writeCache(json);
    final ops = await _readOutbox();
    state = AsyncData(MeView(Me.fromJson(_applyAll(json, ops)), pending: ops.length));
  }

  void clearRefused() {
    final v = state.value;
    if (v?.refused != null) state = AsyncData(MeView(v!.me, pending: v.pending));
  }
}

final meProvider = AsyncNotifierProvider<MeController, MeView>(MeController.new);
