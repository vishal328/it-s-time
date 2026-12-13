// The socket under the connection manager: socket_io_client in the app, a fake in tests.
import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

/// Why a connection attempt failed: [code] is the server's error (UNAUTHORIZED, ACCOUNT_RESTRICTED)
/// or null for network problems.
class RealtimeConnectError {
  const RealtimeConnectError(this.code);
  final String? code;
}

abstract interface class RealtimeConnection {
  /// Called once connected.
  set onConnect(void Function() f);

  /// Called when the server refuses the connection or it cannot be reached.
  set onConnectError(void Function(RealtimeConnectError e) f);

  /// Called when an open connection drops (not after [close]).
  set onDisconnect(void Function() f);

  void on(String event, void Function(Object? data) handler);
  void emit(String event, Object? data);
  Future<Object?> emitWithAck(String event, Object? data);

  /// Closes for good (the manager opens a new one to reconnect).
  void close();
}

/// WSS only; plain ws:// only to a local server in a dev build (emulator host included).
bool realtimeUrlAllowed(String url, {required bool dev}) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return false;
  if (uri.scheme == 'wss') return true;
  return dev && uri.scheme == 'ws' && const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(uri.host);
}

abstract interface class RealtimeTransport {
  /// Opens a connection to [url] with the app access [token].
  RealtimeConnection open(String url, String token);
}

class SocketIoTransport implements RealtimeTransport {
  const SocketIoTransport();

  @override
  RealtimeConnection open(String url, String token) => _SocketIoConnection(url, token);
}

class _SocketIoConnection implements RealtimeConnection {
  _SocketIoConnection(String url, String token)
    : _socket = io.io(
        url,
        io.OptionBuilder()
            .setTransports(['websocket'])
            // acks: this app confirms each message.new (message.received), so the server pushes a
            // message nobody confirmed instead of trusting a connection the phone already lost.
            .setAuth({'token': token, 'acks': true})
            // The manager reconnects (with a fresh token and its own backoff).
            .disableReconnection()
            .disableAutoConnect()
            .enableForceNew()
            .build(),
      ) {
    _socket.onConnect((_) => _onConnect?.call());
    _socket.onConnectError((data) => _onConnectError?.call(RealtimeConnectError(_codeOf(data))));
    _socket.onDisconnect((_) {
      if (!_closed) _onDisconnect?.call();
    });
    _socket.connect();
  }

  final io.Socket _socket;
  bool _closed = false;
  void Function()? _onConnect;
  void Function(RealtimeConnectError e)? _onConnectError;
  void Function()? _onDisconnect;

  static String? _codeOf(Object? data) {
    // Server middleware errors arrive as {message, data: {code}}; network errors as other objects.
    if (data is Map) {
      final inner = data['data'];
      if (inner is Map && inner['code'] is String) return inner['code'] as String;
      if (data['message'] is String) return data['message'] as String;
    }
    return null;
  }

  @override
  set onConnect(void Function() f) => _onConnect = f;
  @override
  set onConnectError(void Function(RealtimeConnectError e) f) => _onConnectError = f;
  @override
  set onDisconnect(void Function() f) => _onDisconnect = f;

  @override
  void on(String event, void Function(Object? data) handler) => _socket.on(event, handler);

  @override
  void emit(String event, Object? data) => _socket.emit(event, data);

  @override
  Future<Object?> emitWithAck(String event, Object? data) {
    final done = Completer<Object?>();
    _socket.emitWithAck(
      event,
      data,
      ack: (Object? reply) {
        if (!done.isCompleted) done.complete(reply);
      },
    );
    return done.future.timeout(const Duration(seconds: 10));
  }

  @override
  void close() {
    _closed = true;
    _socket
      ..clearListeners()
      ..dispose();
  }
}
