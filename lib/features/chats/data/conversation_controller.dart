// S13 data (C-04): one conversation. Opens from the Drift cache (and the outbox) at once, then loads
// the chat and the newest messages; follows message.new, message.delivered and message.read live;
// marks what you see as read; pages older messages on scroll.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/db/app_database.dart';
import '../../../core/media/crop_photo_screen.dart';
import '../../../core/providers.dart';
import '../../../core/push/chat_notifications.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/router/router.dart';
import 'outbox.dart';
import 'chats_controller.dart';

const conversationPageSize = 40;

enum BubbleState { pending, failed, sent, delivered, read }

/// What a reply quotes (E-11): stored with the reply, so it shows without another fetch.
class Quote {
  const Quote({required this.id, required this.senderId, required this.text, required this.kind});
  final String id;
  final String? senderId;
  final String? text;
  final String kind;

  Map<String, Object?> toJson() => {'id': id, 'senderId': senderId, 'text': text, 'kind': kind};
  static Quote? fromJson(Object? j) => j is Map
      ? Quote(id: '${j['id']}', senderId: j['senderId'] as String?, text: j['text'] as String?, kind: '${j['kind'] ?? 'text'}')
      : null;
}

typedef Reaction = ({String emoji, String userId});

/// One bubble: a stored message, or one still in the outbox.
class Bubble {
  const Bubble({
    required this.key,
    required this.mine,
    required this.text,
    required this.createdAt,
    required this.kind,
    this.serverId,
    this.state,
    this.failedCode,
    this.imageUrl,
    this.localPath,
    this.reply,
    this.reactions = const [],
    this.voiceMs,
    this.waveform = const [],
    this.mediaId,
    this.unsent = false,
  });

  /// Deleted for everyone by its sender: shown as "This message was deleted".
  final bool unsent;

  /// G-04: a voice note's length and waveform; its audio is [imageUrl]'s sibling [audioUrl] (stored)
  /// or [localPath] (still in the outbox). [mediaId] keys the disk cache.
  final int? voiceMs;
  final List<int> waveform;
  final String? mediaId;
  String? get audioUrl => kind == ChatMessageKind.voice ? imageUrl : null;

  /// E-11: what this replies to, and the reactions on it (one per person).
  final Quote? reply;
  final List<Reaction> reactions;

  /// A photo: the signed URL once stored, or the picked file while it waits in the outbox.
  final String? imageUrl;
  final String? localPath;

  /// The server ID, or the client ID while it waits in the outbox.
  final String key;
  final String? serverId;
  final bool mine;
  final String? text;
  final DateTime createdAt;
  final ChatMessageKind kind;

  /// Only on your own bubbles.
  final BubbleState? state;
  final String? failedCode;

  int get seq => int.tryParse(serverId ?? '') ?? 0;

  Bubble withState(BubbleState s) => _copy(state: s);
  Bubble withReactions(List<Reaction> r) => _copy(reactions: r);

  /// Deleted for everyone: nothing of it is left but the placeholder.
  Bubble asUnsent() =>
      Bubble(key: key, serverId: serverId, mine: mine, text: null, createdAt: createdAt, kind: kind, state: state, unsent: true);

  /// A reply whose quoted message was deleted for everyone.
  Bubble withDeletedQuote() => reply == null
      ? this
      : Bubble(
          key: key,
          serverId: serverId,
          mine: mine,
          text: text,
          createdAt: createdAt,
          kind: kind,
          state: state,
          failedCode: failedCode,
          imageUrl: imageUrl,
          localPath: localPath,
          reply: Quote(id: reply!.id, senderId: reply!.senderId, text: null, kind: 'deleted'),
          reactions: reactions,
          voiceMs: voiceMs,
          waveform: waveform,
          mediaId: mediaId,
        );

  Bubble _copy({BubbleState? state, List<Reaction>? reactions}) => Bubble(
    key: key,
    serverId: serverId,
    mine: mine,
    text: text,
    createdAt: createdAt,
    kind: kind,
    state: state ?? this.state,
    failedCode: failedCode,
    imageUrl: imageUrl,
    localPath: localPath,
    reply: reply,
    reactions: reactions ?? this.reactions,
    voiceMs: voiceMs,
    waveform: waveform,
    mediaId: mediaId,
    unsent: unsent,
  );

  static Bubble fromMessage(ChatMessage m, String me) => Bubble(
    key: m.id,
    serverId: m.id,
    mine: m.senderId == me,
    text: m.text,
    createdAt: m.createdAt,
    kind: m.kind,
    imageUrl: m.media?.url,
    mediaId: m.media?.id,
    voiceMs: m.voice?.durationMs,
    waveform: m.voice?.waveform ?? const [],
    reply: m.replyTo == null ? null : Quote(id: m.replyTo!.id, senderId: m.replyTo!.senderId, text: m.replyTo!.text, kind: m.replyTo!.kind),
    reactions: [for (final r in m.reactions) (emoji: r.emoji, userId: r.userId)],
    unsent: m.unsent ?? false,
    state: m.senderId != me
        ? null
        : switch (m.state) {
            ChatMessageState.read => BubbleState.read,
            ChatMessageState.delivered => BubbleState.delivered,
            _ => BubbleState.sent,
          },
  );

  static Bubble fromOutbox(OutboxRow o) => Bubble(
    key: o.clientId,
    mine: true,
    text: o.localPath != null ? null : o.body,
    createdAt: o.createdAt,
    kind: o.voiceDurationMs != null
        ? ChatMessageKind.voice
        : o.localPath != null
        ? ChatMessageKind.image
        : ChatMessageKind.text,
    localPath: o.localPath,
    voiceMs: o.voiceDurationMs,
    waveform: o.waveformJson == null ? const [] : (jsonDecode(o.waveformJson!) as List).cast<int>(),
    reply: o.replyJson == null ? null : Quote.fromJson(jsonDecode(o.replyJson!)),
    state: o.failedCode == null ? BubbleState.pending : BubbleState.failed,
    failedCode: o.failedCode,
  );
}

class ConversationState {
  const ConversationState({
    this.detail,
    this.stored = const [],
    this.pending = const [],
    this.olderCursor,
    this.loadingOlder = false,
    this.reachedStart = false,
    this.typingUntil,
    this.soulLetters,
    this.preview,
  });

  final ChatDetail? detail;

  /// The person from the cached chat list, for the header until [detail] is known (a chat opened for
  /// the first time on this phone).
  final ChatListItemOther? preview;

  /// E-09: letters unlocked since [detail] loaded (soulmate.letter).
  final int? soulLetters;

  /// SOULMATE letters to show (0 to 8), or null when the feature is off or you hid it.
  int? get letters {
    final d = detail?.soulmateLetters;
    if (d == null) return null;
    final live = soulLetters ?? 0;
    return live > d ? live : d;
  }

  /// E-11: the other person typed recently; "typing…" shows until then.
  final DateTime? typingUntil;

  /// Messages the server has, newest first.
  final List<Bubble> stored;

  /// Waiting in the outbox, oldest first (they show after everything stored).
  final List<Bubble> pending;
  final String? olderCursor;
  final bool loadingOlder;
  final bool reachedStart;

  /// Newest first, as the list shows them (bottom up).
  List<Bubble> get bubbles => [...pending.reversed, ...stored];

  ConversationState copyWith({
    ChatDetail? detail,
    List<Bubble>? stored,
    List<Bubble>? pending,
    String? olderCursor,
    bool clearCursor = false,
    bool? loadingOlder,
    bool? reachedStart,
    DateTime? typingUntil,
    bool clearTyping = false,
    int? soulLetters,
    ChatListItemOther? preview,
  }) => ConversationState(
    detail: detail ?? this.detail,
    stored: stored ?? this.stored,
    pending: pending ?? this.pending,
    olderCursor: clearCursor ? null : (olderCursor ?? this.olderCursor),
    loadingOlder: loadingOlder ?? this.loadingOlder,
    reachedStart: reachedStart ?? this.reachedStart,
    typingUntil: clearTyping ? null : (typingUntil ?? this.typingUntil),
    soulLetters: soulLetters ?? this.soulLetters,
    preview: preview ?? this.preview,
  );
}

/// The clock for the typing throttle and voice recording lengths (tests replace it).
DateTime Function() chatClock = DateTime.now;

/// How long "typing…" stays after the last typing event, and how often the app sends one.
const typingShowFor = Duration(seconds: 5);
const typingEvery = Duration(seconds: 3);

class ConversationController extends AsyncNotifier<ConversationState> {
  ConversationController(this.chatId);
  final String chatId;

  AppDatabase get _db => ref.read(databaseProvider);
  String get _me => ref.read(sessionProvider).user?.id ?? '';
  bool _visible = true;

  @override
  Future<ConversationState> build() async {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    // The outbox changed (sent, failed, retried): refresh the pending bubbles and what was stored.
    ref.listen(outboxVersionProvider, (_, _) => unawaited(_reloadLocal()));
    final sub = ref.read(realtimeEventsProvider).stream.listen(_onEvent);
    ref.onDispose(sub.cancel);
    // Back in front or the socket is back: messages sent meanwhile (no event reached us) come in.
    ref.listen<bool>(appForegroundProvider, (was, now) {
      if (now && was == false) unawaited(refresh().catchError((Object _) {}));
    });
    ref.listen<RealtimeStatus>(realtimeProvider, (was, now) {
      if (now == RealtimeStatus.online && was != null && was != RealtimeStatus.online) {
        unawaited(refresh().catchError((Object _) {}));
      }
    });
    ref.onDispose(() => _typingTimer?.cancel());
    // The header and paging go to the local database whenever they change, so the chat opens from it.
    listenSelf((prev, next) {
      final s = next.value;
      final was = prev?.value;
      if (s?.detail == null) return;
      if (identical(s!.detail, was?.detail) && s.olderCursor == was?.olderCursor && s.reachedStart == was?.reachedStart) return;
      unawaited(_saveDetail(s).catchError((Object _) {}));
    });

    final local = await _local();
    unawaited(Future.microtask(() => refresh().catchError((Object _) {})));
    return local;
  }

  Future<ConversationState> _local([ConversationState? base]) async {
    final (cached, pending) = (await _db.readMessages(_me, chatId, limit: conversationPageSize), await _db.outboxFor(_me, chatId));
    // A row saved by an older app version may not parse: skip it (the server's answer replaces it).
    final stored = [
      for (final r in cached)
        if (_parse(r.json) case final m?) Bubble.fromMessage(m, _me),
    ];
    var next = (base ?? const ConversationState()).copyWith(
      stored: _merge(base?.stored ?? const [], stored),
      pending: [for (final o in pending) Bubble.fromOutbox(o)],
    );
    if (base == null) {
      final row = await _db.readChatDetail(_me, chatId);
      final detail = row == null ? null : _decode(row.json, ChatDetail.fromJson);
      if (row != null && detail != null) {
        next = next.copyWith(detail: detail, olderCursor: row.olderCursor, reachedStart: row.reachedStart);
      } else {
        final chat = await _db.readChat(_me, chatId);
        final item = chat == null ? null : _decode(chat.json, ChatListItem.fromJson);
        if (item != null) next = next.copyWith(preview: item.other);
      }
    }
    return next;
  }

  Future<void> _saveDetail(ConversationState s) => _db.saveChatDetail(
    CachedChatDetailsCompanion.insert(
      owner: _me,
      id: chatId,
      json: jsonEncode(s.detail!.toJson()),
      olderCursor: Value(s.olderCursor),
      reachedStart: Value(s.reachedStart),
    ),
  );

  static T? _decode<T>(String json, T Function(Map<String, Object?>) from) {
    try {
      return from((jsonDecode(json) as Map).cast<String, Object?>());
    } on Object catch (_) {
      return null;
    }
  }

  static ChatMessage? _parse(String json) {
    try {
      return ChatMessage.fromJson((jsonDecode(json) as Map).cast<String, Object?>());
    } on Object catch (_) {
      return null;
    }
  }

  Future<void> _reloadLocal() async {
    final s = state.value;
    final next = await _local(s);
    if (ref.mounted) state = AsyncData(next);
  }

  /// Newest first, one bubble per server ID; [fresh] wins over [old].
  static List<Bubble> _merge(List<Bubble> old, List<Bubble> fresh) {
    final byKey = {for (final b in old) b.key: b, for (final b in fresh) b.key: b};
    return byKey.values.toList()..sort((a, b) => b.seq.compareTo(a.seq));
  }

  /// The chat and the newest page from the server.
  Future<void> refresh() async {
    try {
      final api = ref.read(apiProvider).chats;
      // Both at once: the header and the newest messages.
      final (detailRes, pageRes) = await (api.getChat(id: chatId), api.getChatMessages(id: chatId, limit: conversationPageSize)).wait;
      final detail = detailRes.data!;
      final page = pageRes.data!;
      await _db.upsertMessages([for (final m in page.items) cachedMessage(_me, m)]);
      final s = state.value ?? const ConversationState();
      final fresh = [for (final m in page.items) Bubble.fromMessage(m, _me)];
      if (!ref.mounted) return;
      state = AsyncData(
        s.copyWith(
          detail: detail,
          stored: _merge(s.stored, fresh),
          olderCursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          reachedStart: page.nextCursor == null,
        ),
      );
      await markRead();
    } on DioException catch (e) {
      // Offline: what is cached stays on screen.
      if (state.value?.detail == null && state.value?.stored.isEmpty != false) {
        state = AsyncError(ApiException.from(e), StackTrace.current);
      }
    }
  }

  Future<void> loadOlder() async {
    final s = state.value;
    if (s == null || s.loadingOlder || s.reachedStart || s.olderCursor == null) return;
    state = AsyncData(s.copyWith(loadingOlder: true));
    try {
      final page =
          (await ref.read(apiProvider).chats.getChatMessages(id: chatId, before: s.olderCursor, limit: conversationPageSize)).data!;
      await _db.upsertMessages([for (final m in page.items) cachedMessage(_me, m)]);
      state = AsyncData(
        s.copyWith(
          stored: _merge(s.stored, [for (final m in page.items) Bubble.fromMessage(m, _me)]),
          olderCursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          loadingOlder: false,
          reachedStart: page.nextCursor == null,
        ),
      );
    } on DioException catch (_) {
      state = AsyncData(s.copyWith(loadingOlder: false));
    }
  }

  /// The screen is shown (true) or covered / backgrounded (false): only a shown chat marks read.
  void setVisible(bool v) {
    _visible = v;
    if (v) unawaited(markRead());
  }

  /// A read call is on its way / another is due when it lands (a burst of messages sends two calls,
  /// not one per message).
  bool _reading = false;
  bool _readAgain = false;

  Future<void> markRead() async {
    if (_reading) {
      _readAgain = true;
      return;
    }
    final s = state.value;
    if (!_visible || s == null) return;
    final theirs = s.stored.where((b) => !b.mine);
    if (theirs.isEmpty) return;
    _reading = true;
    try {
      await ref.read(apiProvider).chats.readChat(id: chatId, body: const ReadChatBody());
      // AN-03: read here, so its notification on the phone goes.
      if (ref.mounted) unawaited(ref.read(chatNotificationsProvider).clear(chatId));
      if (ref.mounted && ref.read(chatListProvider.exists)) await ref.read(chatListProvider.notifier).markReadLocally(chatId);
    } on DioException catch (_) {
      // Next time.
    } finally {
      _reading = false;
    }
    if (_readAgain && ref.mounted) {
      _readAgain = false;
      await markRead();
    }
  }

  void _onEvent(RealtimeEvent e) {
    if (e.data['chatId'] != chatId) return;
    final s = state.value;
    if (s == null) return;
    switch (e.name) {
      case 'message.new':
        final m = ChatMessage.fromJson(e.data);
        unawaited(_db.upsertMessages([cachedMessage(_me, m)]));
        // Their message arrived: they stopped typing.
        final theirs = m.senderId != _me;
        state = AsyncData(s.copyWith(stored: _merge(s.stored, [Bubble.fromMessage(m, _me)]), clearTyping: theirs));
        if (theirs) unawaited(markRead());
      case 'typing':
        if (e.data['userId'] == _me) return;
        final until = DateTime.now().add(typingShowFor);
        state = AsyncData(s.copyWith(typingUntil: until));
        _typingTimer?.cancel();
        _typingTimer = Timer(typingShowFor, () {
          final now = state.value;
          if (ref.mounted && now != null) state = AsyncData(now.copyWith(clearTyping: true));
        });
      case 'soulmate.letter':
        final n = int.tryParse('${e.data['letters']}');
        if (n != null) state = AsyncData(s.copyWith(soulLetters: n));
      case 'message.reaction':
        _applyReactions('${e.data['messageId']}', e.data['reactions']);
      case 'message.unsent':
        _applyUnsent('${e.data['messageId']}');
      case 'message.delivered' || 'message.read':
        final upTo = int.tryParse('${e.data['upTo']}') ?? 0;
        // Your own read events (other devices) carry your userId: they don't change your ticks.
        if (e.name == 'message.read' && e.data['userId'] == _me) return;
        final to = e.name == 'message.read' ? BubbleState.read : BubbleState.delivered;
        state = AsyncData(
          s.copyWith(
            stored: [
              for (final b in s.stored)
                if (b.mine &&
                    b.seq <= upTo &&
                    (b.state == BubbleState.sent || (to == BubbleState.read && b.state == BubbleState.delivered)))
                  b.withState(to)
                else
                  b,
            ],
          ),
        );
    }
  }

  Timer? _typingTimer;

  /// Saves [text] in the outbox; it shows at once and goes when it can. [replyTo] quotes a message.
  Future<void> send(String text, {Bubble? replyTo}) async {
    final t = text.trim();
    if (t.isEmpty) return;
    final q = replyTo == null || replyTo.serverId == null
        ? null
        : Quote(
            id: replyTo.serverId!,
            senderId: replyTo.mine ? _me : state.value?.detail?.other.id,
            text: replyTo.text,
            kind: replyTo.kind.value,
          );
    await ref.read(outboxProvider).enqueue(chatId, t, replyToId: q?.id, replyJson: q == null ? null : jsonEncode(q.toJson()));
  }

  /// E-11: the reactions of [messageId] now (from the server's answer or a live event), on screen and
  /// in Drift (so they are there after a restart).
  void _applyReactions(String messageId, Object? list) {
    final reactions = [
      if (list is List)
        for (final r in list.whereType<Map>()) (emoji: '${r['emoji']}', userId: '${r['userId']}'),
    ];
    final s = state.value;
    if (s != null) {
      state = AsyncData(s.copyWith(stored: [for (final b in s.stored) b.serverId == messageId ? b.withReactions(reactions) : b]));
    }
    unawaited(
      _db.editCachedMessage(
        _me,
        chatId,
        messageId,
        (j) => {
          ...j,
          'reactions': [
            for (final r in reactions) {'emoji': r.emoji, 'userId': r.userId},
          ],
        },
      ),
    );
  }

  /// E-11: your reaction on [b] ([emoji] null removes it). Shown at once; the server's answer wins.
  Future<void> react(Bubble b, String? emoji) async {
    final id = b.serverId;
    if (id == null) return;
    final before = b.reactions;
    _applyReactions(id, [
      for (final r in before)
        if (r.userId != _me) {'emoji': r.emoji, 'userId': r.userId},
      if (emoji != null) {'emoji': emoji, 'userId': _me},
    ]);
    try {
      final api = ref.read(apiProvider).chats;
      final res = emoji == null
          ? await api.removeReaction(id: chatId, messageId: id)
          : await api.reactToMessage(
              id: chatId,
              messageId: id,
              body: ReactionBody(emoji: emoji),
            );
      _applyReactions(id, [
        for (final r in res.data!.reactions) {'emoji': r.emoji, 'userId': r.userId},
      ]);
    } on DioException catch (e) {
      _applyReactions(id, [
        for (final r in before) {'emoji': r.emoji, 'userId': r.userId},
      ]);
      throw ApiException.from(e);
    }
  }

  /// E-11: delete [b] for yourself (the other person keeps it).
  Future<void> hide(Bubble b) async {
    final id = b.serverId;
    if (id == null) return;
    try {
      await ref.read(apiProvider).chats.hideMessage(id: chatId, messageId: id);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    await _db.deleteCachedMessage(_me, chatId, id);
    // The chat list's preview may have been this message.
    _refreshList();
    final s = state.value;
    if (s != null && ref.mounted) {
      state = AsyncData(
        s.copyWith(
          stored: [
            for (final x in s.stored)
              if (x.serverId != id) x,
          ],
        ),
      );
    }
  }

  /// Delete for everyone: your own [b] is taken back for both people (within the admin's window).
  Future<void> unsend(Bubble b) async {
    final id = b.serverId;
    if (id == null) return;
    try {
      await ref.read(apiProvider).chats.unsendMessage(id: chatId, messageId: id);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    _applyUnsent(id);
    _refreshList();
  }

  /// [messageId] was deleted for everyone (your call or a live event): its bubble becomes the
  /// placeholder and replies quoting it lose the quote, on screen and in Drift.
  void _applyUnsent(String messageId) {
    final s = state.value;
    if (s != null && ref.mounted) {
      state = AsyncData(
        s.copyWith(
          stored: [
            for (final b in s.stored)
              if (b.serverId == messageId) b.asUnsent() else if (b.reply?.id == messageId) b.withDeletedQuote() else b,
          ],
        ),
      );
    }
    unawaited(
      _db.editCachedMessage(
        _me,
        chatId,
        messageId,
        (j) => {...j, 'text': null, 'media': null, 'voice': null, 'replyTo': null, 'reactions': const <Object>[], 'unsent': true},
      ),
    );
    for (final b in s?.stored ?? const <Bubble>[]) {
      if (b.reply?.id != messageId || b.serverId == null) continue;
      unawaited(
        _db.editCachedMessage(
          _me,
          chatId,
          b.serverId!,
          (j) => {
            ...j,
            'replyTo': {...?(j['replyTo'] as Map?)?.cast<String, Object?>(), 'text': null, 'kind': 'deleted'},
          },
        ),
      );
    }
  }

  /// Delete for everyone is offered on your own stored messages younger than config chat.unsendHours.
  bool canUnsend(Bubble b) {
    if (!b.mine || b.unsent || b.serverId == null || b.kind == ChatMessageKind.system) return false;
    final hours = ref.read(configProvider).value?.config.chat.unsendHours ?? 0;
    return hours > 0 && DateTime.now().difference(b.createdAt) < Duration(hours: hours);
  }

  /// E-11: the composer changed: tell the other person, at most every 3 s (nothing when idle).
  DateTime _lastTyping = DateTime.fromMillisecondsSinceEpoch(0);
  void typing() {
    final now = chatClock();
    if (now.difference(_lastTyping) < typingEvery) return;
    _lastTyping = now;
    ref.read(realtimeProvider.notifier).sendTyping(chatId);
  }

  /// G-04: a recorded voice note goes to the outbox (uploaded as is, then sent). Active chats only.
  Future<void> sendVoice(String path, {required int durationMs, required List<int> waveform}) =>
      ref.read(outboxProvider).enqueueVoice(chatId, path, durationMs: durationMs, waveform: waveform);

  /// Picks a photo and puts it in the outbox (uploaded, then sent). Active chats only.
  Future<void> sendPhoto() async {
    final path = await ref.read(photoPickerProvider)();
    if (path == null) return;
    await ref.read(outboxProvider).enqueuePhoto(chatId, path);
  }

  Future<void> patch(ChatPatch patch) async {
    try {
      await ref.read(apiProvider).chats.updateChat(id: chatId, body: patch);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    // Deleted: your history is cleared on the server, so the phone's copy goes too.
    if (patch.deleted == true) await _db.deleteChat(_me, chatId);
    // Cleared: the history goes here and on the server; the chat stays open and listed.
    if (patch.cleared == true) {
      await _db.clearCachedMessages(_me, chatId);
      final s = state.value;
      if (s != null && ref.mounted) state = AsyncData(s.copyWith(stored: const [], clearCursor: true, reachedStart: true));
    }
    // Pinned, muted or deleted: the chat list shows it when you go back.
    _refreshList();
    final d = (await ref.read(apiProvider).chats.getChat(id: chatId)).data!;
    final s = state.value;
    if (s != null && ref.mounted) state = AsyncData(s.copyWith(detail: d));
  }

  void _refreshList() {
    if (ref.read(chatListProvider.exists)) unawaited(ref.read(chatListProvider.notifier).refresh().catchError((Object _) {}));
  }
}

final conversationProvider = AsyncNotifierProvider.autoDispose.family<ConversationController, ConversationState, String>(
  ConversationController.new,
);

/// Picks one photo from the gallery and crops it (its file path), or null when cancelled. Tests replace it.
final photoPickerProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    final path = (await ImagePicker().pickImage(source: ImageSource.gallery))?.path;
    final nav = ref.read(routerProvider).routerDelegate.navigatorKey.currentState;
    if (path == null || nav == null) return path;
    return cropPhoto(nav, path);
  },
);
