// Whether the API can be reached, learned from what already happens (no polling, no extra package):
// every API answer says "online", a request that could not connect says "offline", and the realtime
// socket connecting says "online" again. Screens showing saved data refresh when it comes back.
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NetworkStatus extends Notifier<bool> {
  @override
  bool build() => true;

  /// [reachable]: an API answer (true) or a request that could not connect (false).
  void report(bool reachable) {
    if (state != reachable) state = reachable;
  }
}

/// True while the API answers; false after a request could not connect, until the next answer.
final networkStatusProvider = NotifierProvider<NetworkStatus, bool>(NetworkStatus.new);
