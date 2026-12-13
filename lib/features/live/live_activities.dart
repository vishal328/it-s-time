// AN-01: what Vibra shows live outside the app while it is in the background. On Android that is a
// Live Update (Android 16: a chip in the status bar and a card at the top of the lock screen and the
// shade; Samsung shows it in the Now Bar; older phones an ongoing notification). On iPhone it is a Live
// Activity (the Dynamic Island and the lock screen, iOS 16.1+). Native side: LiveUpdates.kt and
// LiveActivityBridge.swift on the channel vibra/live.
//
// Two moments are live:
// - streak: a chat streak that breaks within [liveStreakWindow] (you have not written today), with a
//   countdown to the end of the chat's day; tapping opens the chat;
// - match: Vibe or Tag Match still open on a person you matched with; tapping comes back to them.
// On Android they start when the app goes to the background and end when it comes back (the app shows
// the same thing then). iOS only lets an app START a Live Activity while it is on screen (a request from
// the background is refused), so on iPhone they start as soon as the moment exists and keep going in the
// background; the Dynamic Island hides it while Vibra itself is open. Both end when the moment is over,
// or at the countdown's end (the phone removes it).
import '../../core/auth/session.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/language.dart';
import '../../core/providers.dart';
import '../../core/realtime/realtime_manager.dart';
import '../avatar/vibra_avatar.dart';
import '../chats/data/chats_controller.dart';
import '../chats/data/conversation_controller.dart';
import 'avatar_png.dart';

/// A streak shows live when it breaks within this time (the server's reminder comes in the same hours).
const liveStreakWindow = Duration(hours: 6);

/// What "Send a flame" sends to the streak's chat (content, not UI).
// emoji-ok: the message itself
const liveFlame = '🔥';

enum LiveKind { streak, match, chat }

class LiveActivity {
  const LiveActivity({
    required this.kind,
    required this.title,
    required this.body,
    required this.short,
    this.endsAt,
    this.endsLabel,
    this.route,
    this.avatar,
    this.chatId,
    this.startsAt,
    this.sendLabel,
    this.openLabel,
    this.sentLabel,
    this.lines = const [],
    this.messageId,
    this.searching = false,
  });

  final LiveKind kind;
  final String title;
  final String body;

  /// The few characters in the status-bar chip and the compact Dynamic Island.
  final String short;

  /// A countdown to this time, after which the phone removes it.
  final DateTime? endsAt;
  final String? endsLabel;

  /// The app route a tap opens; null: just the app.
  final String? route;
  final Uint8List? avatar;

  /// The streak's chat: the expanded island's buttons send a flame to it or open it.
  final String? chatId;

  /// Where the time-left bar starts (full), emptying until [endsAt].
  final DateTime? startsAt;

  /// The expanded island's buttons ("Send a flame", "Open chat") and the line after a flame went out.
  final String? sendLabel;
  final String? openLabel;
  final String? sentLabel;

  /// Chat: the last messages, oldest first ({t: text, m: mine}), for the card under the pill.
  final List<Map<String, Object?>> lines;

  /// Chat: their last message (the heart reacts to it).
  final String? messageId;

  /// Match: still looking (an indeterminate bar) rather than found.
  final bool searching;

  /// What decides whether the phone's copy must change (the avatar follows the person).
  String get key => '${kind.name}|$title|$body|$short|${endsAt?.millisecondsSinceEpoch}|$route|$chatId|${startsAt?.millisecondsSinceEpoch}|$sendLabel|$openLabel|$sentLabel|$lines|$messageId|$searching';

  Map<String, Object?> toMap() => {
    'kind': kind.name,
    'title': title,
    'body': body,
    'short': short,
    'endsAt': endsAt?.millisecondsSinceEpoch,
    'endsLabel': endsLabel,
    'route': route,
    'avatar': avatar,
    'chatId': chatId,
    'startsAt': startsAt?.millisecondsSinceEpoch,
    'sendLabel': sendLabel,
    'openLabel': openLabel,
    'sentLabel': sentLabel,
    'lines': lines,
    'messageId': messageId,
    'searching': searching,
  };
}

/// The phone's side; tests replace it.
class LiveActivityHost {
  const LiveActivityHost();
  static const _channel = MethodChannel('vibra/live');

  Future<void> show(LiveActivity a) => _call('show', a.toMap());
  Future<void> end(LiveKind kind) => _call('end', {'kind': kind.name});

  Future<void> _call(String method, Map<String, Object?> args) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // No native side (tests, desktop).
    } on PlatformException catch (e) {
      debugPrint('live: $method failed: ${e.message}');
    }
  }
}

final liveActivityHostProvider = Provider<LiveActivityHost>((_) => const LiveActivityHost());

/// Draws an avatar for the phone (tests skip the drawing).
final liveAvatarProvider = Provider<Future<Uint8List?> Function(AvatarConfig)>((_) => avatarPng);

/// The match on screen in Vibe or Tag Match (set by MatchScreen), or null.
class LiveMatch extends Notifier<MatchResultPerson?> {
  @override
  MatchResultPerson? build() {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    return null;
  }

  void show(MatchResultPerson? person) {
    if (!identical(state, person)) state = person;
  }
}

final liveMatchProvider = NotifierProvider<LiveMatch, MatchResultPerson?>(LiveMatch.new);

/// Vibe or Tag Match is still looking for someone (set by MatchScreen).
class LiveMatchSearching extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(currentUserIdProvider);
    return false;
  }

  void set(bool searching) {
    if (state != searching) state = searching;
  }
}

final liveMatchSearchingProvider = NotifierProvider<LiveMatchSearching, bool>(LiveMatchSearching.new);

/// The chat on screen (set by ConversationScreen), or null. Leaving the app with a chat open puts that
/// chat in the phone's pill.
class LiveOpenChat extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(currentUserIdProvider);
    return null;
  }

  void open(String chatId) => state = chatId;

  /// Only if [chatId] is still the open one (a newer chat screen may have opened meanwhile).
  void close(String chatId) {
    if (state == chatId) state = null;
  }
}

final liveOpenChatProvider = NotifierProvider<LiveOpenChat, String?>(LiveOpenChat.new);

/// Decides what is live and keeps the phone's copy the same. Watched by Home while signed in.
class LiveActivities {
  LiveActivities(this.ref, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final Ref ref;
  final DateTime Function() _clock;

  final _shown = <LiveKind, String>{};
  int _run = 0;

  L10n get _l10n {
    final lang = currentLanguage(ref);
    return L10n.of(lang, ref.read(stringsTableProvider(lang)).value ?? const {});
  }

  void start() {
    // Read now: a provider may not be read while this one is being disposed (sign-out ends what shows).
    final host = ref.read(liveActivityHostProvider);
    ref
      ..listen(appForegroundProvider, (_, _) => sync())
      ..listen(chatListProvider, (_, _) => sync())
      ..listen(liveMatchProvider, (_, _) => sync())
      ..listen(liveMatchSearchingProvider, (_, _) => sync())
      ..listen(liveOpenChatProvider, (_, _) => sync())
      ..onDispose(() {
        for (final k in _shown.keys.toList()) {
          unawaited(host.end(k));
        }
      });
    sync();
  }

  /// The streak to show: at risk, breaking soonest, within [liveStreakWindow].
  @visibleForTesting
  ChatListItem? dueStreak() {
    final now = _clock();
    final chats = ref.read(chatListProvider).value?.items ?? const <ChatListItem>[];
    ChatListItem? best;
    for (final c in chats) {
      final s = c.streak;
      final ends = s?.endsAt;
      if (s == null || !s.atRisk || ends == null || c.status != ChatListItemStatus.active) continue;
      final left = ends.difference(now);
      if (left <= const Duration(minutes: 1) || left > liveStreakWindow) continue;
      if (c.mutedUntil != null && c.mutedUntil!.isAfter(now)) continue;
      if (best == null || ends.isBefore(best.streak!.endsAt!)) best = c;
    }
    return best;
  }

  /// Brings the phone's copy in line with what should be live now.
  Future<void> sync() async {
    final run = ++_run;
    final want = <LiveKind, LiveActivity>{};
    final iPhone = ref.read(platformProvider) == TargetPlatform.iOS;
    if (iPhone || !ref.read(appForegroundProvider)) {
      final t = _l10n;
      // The chat on screen when you left the app: in the pill, so the conversation is one tap away.
      // (Streaks no longer go live: the pill is for what is happening now.)
      // Everything read before the first await (the avatar): the provider may be gone after it.
      final match = ref.read(liveMatchProvider);
      final searching = ref.read(liveMatchSearchingProvider);
      final chatId = ref.read(liveOpenChatProvider);
      final conv = chatId == null ? null : ref.read(conversationProvider(chatId)).value;
      final other = conv?.detail?.other;
      if (chatId != null && conv != null && other != null && conv.detail?.status == ChatDetailStatus.active) {
        final name = other.displayName ?? other.handle ?? '';
        String text(Bubble b) => switch (b.kind) {
          ChatMessageKind.image => t.t('chats.photo'),
          ChatMessageKind.voice => t.t('chats.voice'),
          _ => b.text ?? '',
        };
        final recent = conv.bubbles.where((b) => b.kind != ChatMessageKind.system).take(4).toList().reversed.toList();
        final lastTheirs = conv.stored.where((b) => !b.mine && b.serverId != null).firstOrNull;
        want[LiveKind.chat] = LiveActivity(
          kind: LiveKind.chat,
          title: name,
          body: recent.isEmpty ? '' : text(recent.last),
          short: name.split(' ').first,
          route: '/chats/$chatId',
          chatId: chatId,
          lines: [
            for (final b in recent) {'t': text(b), 'm': b.mine},
          ],
          messageId: lastTheirs?.serverId,
          avatar: await ref.read(liveAvatarProvider)(AvatarConfig.fromJson(other.avatar.toJson())),
        );
      }
      if (!ref.mounted) return;
      if (match == null && searching) {
        want[LiveKind.match] = LiveActivity(
          kind: LiveKind.match,
          title: t.t('live.matchSearching'),
          body: t.t('live.matchSearchingBody'),
          short: t.t('live.match'),
          searching: true,
        );
      } else if (match != null) {
        want[LiveKind.match] = LiveActivity(
          kind: LiveKind.match,
          title: t.t('live.matchFound', {'name': match.displayName ?? match.handle ?? ''}),
          body: t.t('live.matchFoundBody', {'n': '${match.commonTagCount}'}),
          short: t.t('live.match'),
          openLabel: t.t('live.sayHi'),
          avatar: await ref.read(liveAvatarProvider)(AvatarConfig.fromJson(match.avatar.toJson())),
        );
      }
    }
    if (!ref.mounted || run != _run) return; // gone, or a newer sync took over while the avatars were drawn
    final host = ref.read(liveActivityHostProvider);
    for (final kind in LiveKind.values) {
      final a = want[kind];
      if (a == null) {
        if (_shown.remove(kind) != null) await host.end(kind);
      } else if (_shown[kind] != a.key) {
        _shown[kind] = a.key;
        await host.show(a);
      }
    }
  }
}

final liveActivitiesProvider = Provider<LiveActivities>((ref) => LiveActivities(ref)..start());
