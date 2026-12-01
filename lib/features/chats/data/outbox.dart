// The message outbox (C-04): a typed message is saved in Drift first (it shows at once with a clock)
// and sent from here in the order it was typed, one at a time, whenever the API answers. The server
// keeps one message per client ID, so a retry after a lost answer never makes a duplicate.
//
// No network, a server error or a rate limit: stop and try again later (backoff, and as soon as the
// realtime connection is back). A refusal for good (blocked words, a request already used): that
// message is marked failed and waits for Retry or Delete; the ones after it still go.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/media/image_encoder.dart';
import '../../../core/db/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/realtime/realtime_manager.dart';

/// Bumped whenever the outbox changes (screens re-read their pending messages).
class OutboxVersion extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final outboxVersionProvider = NotifierProvider<OutboxVersion, int>(OutboxVersion.new);

/// 32 hex characters, random: the client message ID.
String newClientId([Random? random]) {
  final r = random ?? Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

/// A message the server stored, saved in the conversation cache.
CachedMessagesCompanion cachedMessage(String owner, ChatMessage m) => CachedMessagesCompanion.insert(
  owner: owner,
  chatId: m.chatId,
  id: m.id,
  seq: int.tryParse(m.id) ?? 0,
  json: jsonEncode(m.toJson()),
  createdAt: m.createdAt,
);

class OutboxSender {
  OutboxSender(this.ref) {
    // Back online: send what waited.
    ref.listen(realtimeProvider, (_, s) {
      if (s == RealtimeStatus.online) unawaited(kick());
    });
  }

  final Ref ref;
  bool _running = false;
  bool _again = false;
  Timer? _retry;
  int _attempt = 0;
  int _lastOrdinal = 0;

  AppDatabase get _db => ref.read(databaseProvider);
  String get _owner => ref.read(sessionProvider).user?.id ?? '';

  void _changed() => ref.read(outboxVersionProvider.notifier).bump();

  /// Saves [text] for [chatId] and starts sending. Returns its client ID.
  Future<String> enqueue(String chatId, String text, {DateTime? now, String? replyToId, String? replyJson}) async {
    final id = newClientId();
    final at = (now ?? DateTime.now()).toUtc();
    // Strictly increasing, even for two messages in the same microsecond.
    _lastOrdinal = max(_lastOrdinal + 1, at.microsecondsSinceEpoch);
    await _db.addOutbox(
      OutboxCompanion.insert(
        owner: _owner,
        clientId: id,
        chatId: chatId,
        body: text,
        createdAt: at,
        ordinal: _lastOrdinal,
        replyToId: Value(replyToId),
        replyJson: Value(replyJson),
      ),
    );
    _changed();
    unawaited(kick());
    return id;
  }

  /// Saves the photo at [path] for [chatId]: it shows at once and is uploaded (F-09) then sent.
  Future<String> enqueuePhoto(String chatId, String path, {DateTime? now}) async {
    final id = newClientId();
    final at = (now ?? DateTime.now()).toUtc();
    _lastOrdinal = max(_lastOrdinal + 1, at.microsecondsSinceEpoch);
    await _db.addOutbox(
      OutboxCompanion.insert(
        owner: _owner,
        clientId: id,
        chatId: chatId,
        body: '',
        createdAt: at,
        ordinal: _lastOrdinal,
        localPath: Value(path),
      ),
    );
    _changed();
    unawaited(kick());
    return id;
  }

  /// G-04: saves the voice note at [path] (m4a) for [chatId]; uploaded as is, then sent.
  Future<String> enqueueVoice(String chatId, String path, {required int durationMs, required List<int> waveform, DateTime? now}) async {
    final id = newClientId();
    final at = (now ?? DateTime.now()).toUtc();
    _lastOrdinal = max(_lastOrdinal + 1, at.microsecondsSinceEpoch);
    await _db.addOutbox(
      OutboxCompanion.insert(
        owner: _owner,
        clientId: id,
        chatId: chatId,
        body: '',
        createdAt: at,
        ordinal: _lastOrdinal,
        localPath: Value(path),
        voiceDurationMs: Value(durationMs),
        waveformJson: Value(jsonEncode(waveform)),
      ),
    );
    _changed();
    unawaited(kick());
    return id;
  }

  /// A failed message goes back in the queue.
  Future<void> retry(String clientId) async {
    await _db.setOutboxFailed(_owner, clientId, null);
    _changed();
    unawaited(kick());
  }

  Future<void> discard(String clientId) async {
    await _db.removeOutbox(_owner, clientId);
    _changed();
  }

  /// Sends everything waiting, oldest first. Safe to call any time (one run at a time).
  Future<void> kick() async {
    if (_owner.isEmpty) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    _retry?.cancel();
    try {
      do {
        _again = false;
        while (true) {
          final next = await _db.nextOutbox(_owner);
          if (next == null) break;
          try {
            var mediaId = next.mediaId;
            if (next.localPath != null && mediaId == null) {
              // A photo: upload it first (once; the media ID is kept for the retries).
              try {
                final uploader = ref.read(mediaUploaderProvider);
                mediaId = next.voiceDurationMs != null
                    // A voice note goes up as recorded (photos are resized to WebP first).
                    ? (await uploader.uploadBytes(await ref.read(fileReaderProvider)(next.localPath!), contentType: voiceMime)).id
                    : (await uploader.uploadFile(next.localPath!)).id;
              } on MediaUploadException catch (e) {
                if (_transient.contains(e.code)) {
                  _scheduleRetry();
                  return;
                }
                await _db.setOutboxFailed(next.owner, next.clientId, e.code);
                _changed();
                continue;
              }
              await _db.setOutboxMedia(next.owner, next.clientId, mediaId);
            }
            final res = await ref
                .read(apiProvider)
                .chats
                .sendChatMessage(
                  id: next.chatId,
                  body: next.voiceDurationMs != null && mediaId != null
                      ? SendMessageBody(
                          voice: SendMessageBodyVoice(
                            mediaId: mediaId,
                            durationMs: next.voiceDurationMs!,
                            waveform: (jsonDecode(next.waveformJson ?? '[]') as List).cast<int>(),
                          ),
                          clientId: next.clientId,
                        )
                      : mediaId != null
                      ? SendMessageBody(mediaId: mediaId, clientId: next.clientId)
                      : SendMessageBody(text: next.body, clientId: next.clientId, replyToId: next.replyToId),
                );
            await _db.upsertMessages([cachedMessage(next.owner, res.data!)]);
            await _db.removeOutbox(next.owner, next.clientId);
            _attempt = 0;
            _changed();
          } on DioException catch (e) {
            final status = e.response?.statusCode;
            if (status == null || status >= 500 || status == 429 || status == 401 || status == 408) {
              _scheduleRetry();
              return;
            }
            await _db.setOutboxFailed(next.owner, next.clientId, ApiException.from(e).code);
            _changed();
          }
        }
      } while (_again);
    } finally {
      _running = false;
    }
  }

  /// Upload errors that only need another try later.
  static const _transient = {'OFFLINE', 'NETWORK', 'TIMEOUT', 'SERVER_ERROR', 'UNKNOWN'};

  void _scheduleRetry() {
    final seconds = min(30, 1 << min(_attempt, 5));
    _attempt++;
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds), () => unawaited(kick()));
  }

  void dispose() => _retry?.cancel();
}

final outboxProvider = Provider<OutboxSender>((ref) {
  final o = OutboxSender(ref);
  ref.onDispose(o.dispose);
  // What waited from a previous run goes out when the app starts.
  unawaited(Future.microtask(o.kick));
  return o;
});

/// G-04: the voice note content type (AAC in MP4, .m4a).
const voiceMime = 'audio/mp4';

/// Reads a recorded file (tests replace it).
final fileReaderProvider = Provider<Future<Uint8List> Function(String path)>(
  (_) =>
      (path) => File(path).readAsBytes(),
);
