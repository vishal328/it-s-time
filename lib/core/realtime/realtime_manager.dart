// One Socket.IO connection for the whole app (D-01): open while signed in (onboarded) and in the
// foreground, closed in the background. Reconnects with backoff (1 s doubling to 30 s, with jitter),
// renews the access token once when the server says UNAUTHORIZED, and subscribes again to everyone
// on screen after each reconnect. Presence for chat and Discover goes through [isOnlineProvider].
import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../auth/session.dart';
import '../offline/network_status.dart';
import '../providers.dart';
import 'realtime_transport.dart';

enum RealtimeStatus { offline, connecting, online }

/// Chat events from the server (C-02): a new message, delivered up to, read up to.
const chatEventNames = [
  'message.new',
  'message.delivered',
  'message.read',
  'message.reaction',
  'message.unsent',
  'typing',
  'soulmate.letter',
  'chat.closed',
];

class RealtimeEvent {
  const RealtimeEvent(this.name, this.data);
  final String name;
  final Map<String, Object?> data;
}

/// Server events for screens to listen to (chat list, conversation). Lives as long as the app.
class RealtimeEvents {
  final _controller = StreamController<RealtimeEvent>.broadcast();
  Stream<RealtimeEvent> get stream => _controller.stream;
  void add(RealtimeEvent e) => _controller.add(e);
  Future<void> close() => _controller.close();
}

final realtimeEventsProvider = Provider<RealtimeEvents>((ref) {
  final events = RealtimeEvents();
  ref.onDispose(events.close);
  return events;
});

final realtimeTransportProvider = Provider<RealtimeTransport>((_) => const SocketIoTransport());

/// True while the app is on screen (resumed or briefly inactive); false when backgrounded.
class AppForeground extends Notifier<bool> {
  @override
  bool build() {
    final listener = AppLifecycleListener(onStateChange: (s) => state = _foreground(s));
    ref.onDispose(listener.dispose);
    final now = WidgetsBinding.instance.lifecycleState;
    return now == null || _foreground(now);
  }

  static bool _foreground(AppLifecycleState s) => s == AppLifecycleState.resumed || s == AppLifecycleState.inactive;

  /// Tests set it directly.
  @visibleForTesting
  set value(bool v) => state = v;
}

final appForegroundProvider = NotifierProvider<AppForeground, bool>(AppForeground.new);

const _maxBackoff = Duration(seconds: 30);
const subscribeChunk = 100;

class RealtimeManager extends Notifier<RealtimeStatus> {
  RealtimeConnection? _conn;
  Timer? _retry;
  int _attempt = 0;
  int _gen = 0;
  bool _renewed = false;
  final _sub = <String>{};
  final _unsub = <String>{};
  bool _flushing = false;
  final _random = Random();

  /// The delay before reconnect attempt [attempt] (0-based), before jitter.
  @visibleForTesting
  static Duration backoff(int attempt) {
    final ms = 1000 * pow(2, attempt.clamp(0, 10));
    return Duration(milliseconds: min(ms.toInt(), _maxBackoff.inMilliseconds));
  }

  @override
  RealtimeStatus build() {
    final user = ref.watch(sessionProvider.select((s) => s.user?.onboarded == true ? s.user!.id : null));
    final foreground = ref.watch(appForegroundProvider);
    ref.onDispose(_close);
    if (user == null || !foreground) return RealtimeStatus.offline;
    final gen = ++_gen;
    scheduleMicrotask(() => _open(gen));
    return RealtimeStatus.connecting;
  }

  void _close() {
    _gen++;
    _retry?.cancel();
    _retry = null;
    _conn?.close();
    _conn = null;
    _attempt = 0;
    _renewed = false;
  }

  Future<void> _open(int gen) async {
    if (gen != _gen) return;
    // The launch renewal may still be running: connect with its new token.
    await authInterceptorOf(ref.read(dioProvider)).settled();
    if (gen != _gen) return;
    final tokens = await ref.read(secureStoreProvider).readTokens();
    if (gen != _gen) return;
    if (tokens == null) {
      state = RealtimeStatus.offline;
      return;
    }
    final env = ref.read(envProvider);
    if (!realtimeUrlAllowed(env.wsUrl, dev: env.isDev)) {
      state = RealtimeStatus.offline;
      return;
    }
    final c = ref.read(realtimeTransportProvider).open(env.wsUrl, tokens.accessToken);
    _conn = c;
    c.onConnect = () {
      if (gen != _gen) return;
      _attempt = 0;
      _renewed = false;
      state = RealtimeStatus.online;
      ref.read(networkStatusProvider.notifier).report(true);
      final watched = ref.read(presenceProvider.notifier).watched;
      if (watched.isNotEmpty) unawaited(_subscribe(c, gen, watched));
    };
    c.onConnectError = (e) {
      if (gen != _gen) return;
      _drop(c);
      if (e.code == 'ACCOUNT_RESTRICTED') {
        state = RealtimeStatus.offline;
      } else if (e.code == 'UNAUTHORIZED' && !_renewed) {
        _renewed = true;
        unawaited(_renewThenOpen(gen));
      } else {
        _scheduleRetry(gen);
      }
    };
    c.onDisconnect = () {
      if (gen != _gen) return;
      _drop(c);
      _scheduleRetry(gen);
    };
    c.on('presence', (data) {
      if (gen != _gen || data is! Map) return;
      final id = data['userId'], online = data['online'];
      if (id is String && online is bool) ref.read(presenceProvider.notifier).apply(id, online);
    });
    for (final name in chatEventNames) {
      c.on(name, (data) {
        if (gen != _gen || data is! Map) return;
        // Got it: the server marks it delivered and does not push it (see transport's acks).
        if (name == 'message.new' &&
            data['senderId'] != ref.read(sessionProvider).user?.id &&
            data['chatId'] is String &&
            data['id'] != null) {
          c.emit('message.received', {'chatId': data['chatId'], 'messageId': '${data['id']}'});
        }
        ref.read(realtimeEventsProvider).add(RealtimeEvent(name, data.cast<String, Object?>()));
      });
    }
  }

  void _drop(RealtimeConnection c) {
    c.close();
    if (identical(_conn, c)) _conn = null;
    // States may be stale while disconnected: show everyone offline until the next subscribe.
    ref.read(presenceProvider.notifier).clear();
  }

  Future<void> _renewThenOpen(int gen) async {
    try {
      final tokens = await authInterceptorOf(ref.read(dioProvider)).refreshNow();
      if (gen != _gen) return;
      // A null refresh means the session ended; the session notifier signs out and this rebuilds.
      if (tokens == null) {
        state = RealtimeStatus.offline;
        return;
      }
      await _open(gen);
    } on Object catch (_) {
      if (gen == _gen) _scheduleRetry(gen);
    }
  }

  void _scheduleRetry(int gen) {
    state = RealtimeStatus.connecting;
    final base = backoff(_attempt++);
    final delay = base * (0.5 + _random.nextDouble() * 0.5);
    _retry?.cancel();
    _retry = Timer(delay, () => _open(gen));
  }

  /// E-11: tells the other person you are typing in [chatId]. Callers send it at most every 3 s;
  /// nothing goes out while offline (it would be stale by the time it arrives).
  void sendTyping(String chatId) {
    final c = _conn;
    if (c == null || state != RealtimeStatus.online) return;
    c.emit('typing', {'chatId': chatId});
  }

  /// Start receiving presence for [ids] (batched with other calls in the same frame).
  void subscribe(Iterable<String> ids) {
    _sub.addAll(ids);
    _unsub.removeAll(ids);
    _scheduleFlush();
  }

  void unsubscribe(Iterable<String> ids) {
    _unsub.addAll(ids);
    _sub.removeAll(ids);
    _scheduleFlush();
  }

  void _scheduleFlush() {
    if (_flushing) return;
    _flushing = true;
    scheduleMicrotask(() {
      _flushing = false;
      final c = _conn;
      final gen = _gen;
      final sub = [..._sub], unsub = [..._unsub];
      _sub.clear();
      _unsub.clear();
      // Not connected: the next connect subscribes to everyone still watched.
      if (c == null || state != RealtimeStatus.online) return;
      if (unsub.isNotEmpty) c.emit('presence:unsubscribe', {'userIds': unsub});
      if (sub.isNotEmpty) unawaited(_subscribe(c, gen, sub));
    });
  }

  Future<void> _subscribe(RealtimeConnection c, int gen, List<String> ids) async {
    for (var i = 0; i < ids.length; i += subscribeChunk) {
      final chunk = ids.sublist(i, min(i + subscribeChunk, ids.length));
      try {
        final reply = await c.emitWithAck('presence:subscribe', {'userIds': chunk});
        if (gen != _gen || reply is! Map || reply['states'] is! List) continue;
        for (final s in reply['states'] as List) {
          if (s is Map && s['userId'] is String && s['online'] is bool) {
            ref.read(presenceProvider.notifier).apply(s['userId'] as String, s['online'] as bool);
          }
        }
      } on TimeoutException catch (_) {
        // The next reconnect subscribes again.
      }
    }
  }
}

final realtimeProvider = NotifierProvider<RealtimeManager, RealtimeStatus>(RealtimeManager.new);

/// Who is online among the people on screen ({userId: online}); everyone else reads as offline.
class PresenceController extends Notifier<Map<String, bool>> {
  final _counts = <String, int>{};

  /// Subscribed on the server (as far as this side knows).
  final _live = <String>{};
  bool _syncQueued = false;

  @override
  Map<String, bool> build() {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    _counts.clear();
    _live.clear();
    return const {};
  }

  List<String> get watched => _counts.keys.toList();

  /// Called from widget providers (also from their dispose), so it only counts; the server is told
  /// the net change in a microtask (a widget that rebuilds and watches again sends nothing).
  void watch(String id) {
    _counts[id] = (_counts[id] ?? 0) + 1;
    _queueSync();
  }

  void unwatch(String id) {
    final n = (_counts[id] ?? 0) - 1;
    if (n > 0) {
      _counts[id] = n;
    } else {
      _counts.remove(id);
    }
    _queueSync();
  }

  void _queueSync() {
    if (_syncQueued) return;
    _syncQueued = true;
    scheduleMicrotask(() {
      _syncQueued = false;
      if (!ref.mounted) return;
      final add = _counts.keys.where((id) => !_live.contains(id)).toList();
      final remove = _live.where((id) => !_counts.containsKey(id)).toList();
      _live
        ..addAll(add)
        ..removeAll(remove);
      final realtime = ref.read(realtimeProvider.notifier);
      if (remove.isNotEmpty) {
        realtime.unsubscribe(remove);
        state = {...state}..removeWhere((id, _) => remove.contains(id));
      }
      if (add.isNotEmpty) realtime.subscribe(add);
    });
  }

  void apply(String id, bool online) {
    if (_counts.containsKey(id) && state[id] != online) state = {...state, id: online};
  }

  void clear() {
    if (state.isNotEmpty) state = const {};
  }
}

final presenceProvider = NotifierProvider<PresenceController, Map<String, bool>>(PresenceController.new);

/// Holds one watch on [userId]'s presence while something listens. Kept apart from
/// [isOnlineProvider] so that a presence change (which rebuilds that one) doesn't unwatch and watch
/// again: that would unsubscribe, subscribe, get the state back and rebuild, without end.
final _presenceWatchProvider = Provider.autoDispose.family<void, String>((ref, userId) {
  final presence = ref.read(presenceProvider.notifier)..watch(userId);
  ref.onDispose(() => presence.unwatch(userId));
});

/// Whether [userId] is online. Watching it subscribes to their presence while the widget is shown.
final isOnlineProvider = Provider.autoDispose.family<bool, String>((ref, userId) {
  ref.watch(_presenceWatchProvider(userId));
  return ref.watch(presenceProvider.select((m) => m[userId] ?? false));
});
