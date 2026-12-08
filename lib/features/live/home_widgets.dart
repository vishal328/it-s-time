// AN-02: Vibra's home-screen widgets on Android (PicksWidget, ChatsWidget) and iPhone (WidgetKit,
// VibraWidgets). The app hands the phone a small snapshot whenever what they show changes: today's
// picks (up to 5 people, each opens their profile) and the chats (unread first, with streaks; names
// and counts only, never message text). Words come in the person's language; avatars as PNGs. Signing
// out clears them. Native side: HomeWidgets.kt and HomeWidgetsBridge.swift on vibra/widgets.
//
// AN-04: the same snapshot carries the app shortcuts (long-press the icon): Vibe Match, New post (when
// Explore is on) and the two most recent chats, with their faces (AppShortcuts.kt, iPhone quick actions).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/generated/vibra_api.dart';
import '../../core/auth/session.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/language.dart';
import '../../core/providers.dart';
import '../avatar/vibra_avatar.dart';
import '../chats/data/chats_controller.dart';
import '../discover/data/picks_controller.dart';
import '../explore/presentation/explore_screen.dart' show createPostRoute;
import 'live_activities.dart' show liveAvatarProvider;

/// Rows the Chats widget shows; unread chats come first.
const widgetChatRows = 3;

/// The phone's side; tests replace it.
class HomeWidgetsHost {
  const HomeWidgetsHost();
  static const _channel = MethodChannel('vibra/widgets');

  Future<void> update(Map<String, Object?> snapshot) => _call('update', snapshot);
  Future<void> clear() => _call('clear', const {});

  Future<void> _call(String method, Map<String, Object?> args) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // No native side (tests, desktop).
    } on PlatformException catch (e) {
      debugPrint('widgets: $method failed: ${e.message}');
    }
  }
}

final homeWidgetsHostProvider = Provider<HomeWidgetsHost>((_) => const HomeWidgetsHost());

class HomeWidgets {
  HomeWidgets(this.ref);
  final Ref ref;

  bool _queued = false;
  String? _last;

  void start({required bool chatOn}) {
    // Changes arrive in bursts (a refresh updates several things): one snapshot after each burst,
    // and nothing at all when it equals the last one.
    void later() {
      if (_queued) return;
      _queued = true;
      scheduleMicrotask(() {
        _queued = false;
        if (ref.mounted) unawaited(push(chatOn: chatOn));
      });
    }

    ref
      ..listen(dailyPicksProvider, (_, _) => later())
      ..listen(appLanguageProvider, (_, _) => later());
    if (chatOn) ref.listen(chatListProvider, (_, _) => later());
    later();
  }

  L10n get _l10n {
    final lang = currentLanguage(ref);
    return L10n.of(lang, ref.read(stringsTableProvider(lang)).value ?? const {});
  }

  static String _name(String? displayName, String? handle) => displayName ?? handle ?? '';

  /// Builds the snapshot and sends it when it differs from the last one.
  @visibleForTesting
  Future<void> push({required bool chatOn}) async {
    final picks = ref.read(dailyPicksProvider).value;
    final chats = chatOn ? ref.read(chatListProvider).value?.items : const <ChatListItem>[];
    // Nothing loaded yet (offline start): keep what the widgets show.
    if (picks == null && chats == null) return;
    final t = _l10n;
    final draw = ref.read(liveAvatarProvider);
    // Everything from providers is read before the first await (Home may go meanwhile).
    final exploreOn = ref.read(configProvider).value?.config.features['explore'] ?? true;
    final avatars = <String, Uint8List>{};
    Future<void> avatar(String id, Avatar a) async {
      if (avatars.containsKey(id)) return;
      final png = await draw(AvatarConfig.fromJson(a.toJson()));
      if (png != null) avatars[id] = png;
    }

    final pickRows = <Map<String, Object?>>[];
    for (final p in (picks ?? const <DiscoverPerson>[]).take(5)) {
      await avatar(p.id, p.avatar);
      pickRows.add({
        'id': p.id,
        'name': _name(p.displayName, p.handle),
        'online': p.online,
        'route': '/users/${p.id}?via=widget',
      });
    }
    final open = chats?.where((c) => c.status == ChatListItemStatus.active) ?? const <ChatListItem>[];
    // Unread first, otherwise in the chat list's order.
    final active = [...open.where((c) => c.unreadCount > 0), ...open.where((c) => c.unreadCount == 0)];
    final chatRows = <Map<String, Object?>>[];
    for (final c in active.take(widgetChatRows)) {
      await avatar(c.other.id, c.other.avatar);
      chatRows.add({
        'id': c.other.id,
        'name': _name(c.other.displayName, c.other.handle),
        'unread': c.unreadCount,
        'streak': c.streak?.days ?? 0,
        'atRisk': c.streak?.atRisk ?? false,
        'route': '/chats/${c.id}',
      });
    }
    final unreadChats = chats?.where((c) => c.unreadCount > 0).length ?? 0;
    final shortcuts = <Map<String, Object?>>[
      {'id': 'match', 'label': t.t('match.vibe'), 'route': '/match/vibe', 'icon': 'match'},
      if (exploreOn) {'id': 'post', 'label': t.t('compose.title'), 'route': createPostRoute, 'icon': 'post'},
      for (final c in open.take(2))
        {
          'id': 'chat-${c.id}',
          'label': _name(c.other.displayName, c.other.handle),
          'route': '/chats/${c.id}',
          'icon': 'chat',
          'person': c.other.id,
        },
    ];
    for (final c in open.take(2)) {
      await avatar(c.other.id, c.other.avatar);
    }
    final snapshot = <String, Object?>{
      'picks': pickRows,
      'chats': chatRows,
      'unreadChats': unreadChats,
      'chatOn': chatOn,
      'shortcuts': shortcuts,
      'strings': {
        'picksTitle': t.t('picks.title'),
        'picksEmpty': t.t('widget.picksEmpty'),
        'chatsTitle': t.t('chats.title'),
        'chatsEmpty': t.t('widget.chatsEmpty'),
        'unread': t.t('widget.unread', {'n': '$unreadChats'}),
      },
    };
    if (!ref.mounted) return; // Home went away while the avatars were drawn
    final key = '$snapshot';
    if (key == _last) return;
    _last = key;
    await ref.read(homeWidgetsHostProvider).update({...snapshot, 'avatars': avatars});
  }
}

final homeWidgetsProvider = Provider.family<HomeWidgets, bool>((ref, chatOn) => HomeWidgets(ref)..start(chatOn: chatOn));

/// Signing out empties the widgets (they show "Open Vibra" until the next sign-in). Watched by the app.
final homeWidgetsSignOutProvider = Provider<void>((ref) {
  ref.listen(sessionProvider.select((s) => s.user?.id), (before, now) {
    if (before != null && now == null) unawaited(ref.read(homeWidgetsHostProvider).clear());
  });
});
