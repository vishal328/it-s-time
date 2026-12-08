// A fake Socket.IO server for widget tests (D-01): records connections and emits, answers presence
// subscribes from [online], and lets a test push events or drop the connection.
import 'dart:async';

import 'package:vibra_app/core/realtime/realtime_transport.dart';

class FakeRealtimeTransport implements RealtimeTransport {
  final opened = <FakeConnection>[];

  /// Who presence:subscribe reports as online.
  final online = <String>{};

  /// When set, every connection attempt is refused with this code (UNAUTHORIZED, ...).
  String? refuse;

  /// False: connections stay pending (no connect, no error), as with no network.
  bool reachable = true;

  @override
  RealtimeConnection open(String url, String token) {
    final c = FakeConnection(this, token);
    opened.add(c);
    scheduleMicrotask(() {
      if (c.closed) return;
      if (refuse != null) {
        c._onConnectError?.call(RealtimeConnectError(refuse));
      } else if (reachable) {
        c._onConnect?.call();
      }
    });
    return c;
  }

  /// The open connection, if any.
  FakeConnection? get current {
    for (final c in opened.reversed) {
      if (!c.closed) return c;
    }
    return null;
  }
}

class FakeConnection implements RealtimeConnection {
  FakeConnection(this._server, this.token);
  final FakeRealtimeTransport _server;
  final String token;
  final emitted = <(String, Object?)>[];
  final _handlers = <String, void Function(Object?)>{};
  bool closed = false;
  void Function()? _onConnect;
  void Function(RealtimeConnectError e)? _onConnectError;
  void Function()? _onDisconnect;

  @override
  set onConnect(void Function() f) => _onConnect = f;
  @override
  set onConnectError(void Function(RealtimeConnectError e) f) => _onConnectError = f;
  @override
  set onDisconnect(void Function() f) => _onDisconnect = f;

  @override
  void on(String event, void Function(Object? data) handler) => _handlers[event] = handler;

  @override
  void emit(String event, Object? data) => emitted.add((event, data));

  @override
  Future<Object?> emitWithAck(String event, Object? data) async {
    emitted.add((event, data));
    if (event == 'presence:subscribe') {
      final ids = ((data! as Map)['userIds'] as List).cast<String>();
      return {
        'states': [
          for (final id in ids) {'userId': id, 'online': _server.online.contains(id)},
        ],
      };
    }
    return null;
  }

  @override
  void close() => closed = true;

  /// The server sends [event].
  void push(String event, Object? data) => _handlers[event]?.call(data);

  /// The connection drops (network lost).
  void drop() => _onDisconnect?.call();

  /// IDs sent in presence:subscribe calls, in order.
  List<String> get subscribed => [
    for (final (e, d) in emitted)
      if (e == 'presence:subscribe') ...((d! as Map)['userIds'] as List).cast<String>(),
  ];
}
