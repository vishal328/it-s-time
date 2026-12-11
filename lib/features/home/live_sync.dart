// Keeps what Home shows fresh without a manual pull. Home's tabs stay alive (IndexedStack) and their
// providers live as long as the app, so a screen that loaded once would otherwise show the same data
// until pulled. LiveSync refreshes, in the background and over what is shown:
// - the tab that becomes visible (Discover, Explore's segment, Chats, My profile);
// - Home's data when the app comes back to the front or the socket reconnects (events sent while it
//   was closed are missed);
// - what a push received in the foreground is about (follow, visitor, like, achievement, chat...);
// - your profile after changes made elsewhere (avatar, posts, blocks, verification, privacy).
// Each item refreshes at most once per [LiveSync.minGap] unless forced, so switching tabs back and forth
// never repeats calls. Nothing is polled; nothing runs while the app is in the background.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session.dart';
import '../../core/realtime/realtime_manager.dart';
import '../achievements/achievements_screen.dart';
import '../chats/data/chats_controller.dart';
import '../chats/data/conversation_controller.dart';
import '../discover/data/discover_controller.dart';
import '../discover/data/picks_controller.dart';
import '../explore/data/posts_controller.dart';
import '../explore/presentation/explore_screen.dart';
import '../follows/data/follows_controller.dart';
import '../help/help_screens.dart';
import '../notifications/notifications_controller.dart';
import '../profile/data/me_controller.dart';
import '../verification/verification_screen.dart';
import '../visitors/data/visitors_controller.dart';

/// Home's tabs, by what they show (their order depends on feature flags).
enum HomeSection { discover, explore, chat, profile }

class LiveSync {
  LiveSync(this.ref);
  final Ref ref;

  /// The shortest time between two background refreshes of the same thing.
  static const minGap = Duration(seconds: 20);

  /// Discover's ranking changes little minute to minute; a refresh reorders the list under you.
  static const discoverGap = Duration(minutes: 2);

  /// The clock (tests replace it).
  @visibleForTesting
  DateTime Function() clock = DateTime.now;

  final _last = <String, DateTime>{};
  HomeSection? _section;

  /// The Home tab shown last.
  HomeSection? get section => _section;

  bool get _signedIn => ref.read(sessionProvider).user?.onboarded == true;
  bool get _foreground => ref.read(appForegroundProvider);

  /// When Home came up: every tab loads its data then (IndexedStack builds them all), so nothing is
  /// due again until [minGap] after it.
  DateTime? _started;

  /// True (and noted) when [key] has not refreshed for [gap]; always true when [force].
  bool _due(String key, {Duration gap = minGap, bool force = false}) {
    final now = clock();
    final last = _last[key] ?? (_started ??= now);
    if (!force && now.difference(last) < gap) return false;
    _last[key] = now;
    return true;
  }

  void _quiet(Future<void> f) => unawaited(f.catchError((Object _) {}));

  // ---- what can be refreshed ----

  /// Your profile: counters, new visitors, avatar, verified badge, announcements.
  void me({bool force = false}) {
    if (!_signedIn || !_due('me', force: force)) return;
    _quiet(ref.read(meProvider.notifier).sync());
  }

  void chats({bool force = false}) {
    if (!_signedIn || !_due('chats', force: force)) return;
    if (ref.read(chatListProvider.exists)) _quiet(ref.read(chatListProvider.notifier).refresh());
    if (ref.read(requestsProvider.exists)) _quiet(ref.read(requestsProvider.notifier).refresh());
  }

  void discover({bool force = false}) {
    if (!_signedIn || !ref.read(discoverProvider.exists)) return;
    if (!_due('discover', gap: discoverGap, force: force)) return;
    ref.invalidate(discoverActiveNowProvider);
    ref.invalidate(discoverProvider);
    // R-02: today's picks (a new day may have started since the last look).
    if (ref.read(dailyPicksProvider.exists)) ref.invalidate(dailyPicksProvider);
  }

  /// A list of posts, when it is loaded.
  void posts(PostSource source, {bool force = false}) {
    if (!_signedIn || !ref.read(postListProvider(source).exists)) return;
    if (!_due('posts.${source.runtimeType}.${_sourceKey(source)}', force: force)) return;
    _quiet(ref.read(postListProvider(source).notifier).refresh());
  }

  static String _sourceKey(PostSource s) => switch (s) {
    FeedSource(:final tab) => tab.name,
    UserPostsSource(:final userId) => userId,
    HashtagSource(:final tag) => tag,
    SavedSource() => 'saved',
  };

  void myPosts({bool force = false}) {
    final id = ref.read(sessionProvider).user?.id;
    if (id != null) posts(UserPostsSource(id), force: force);
  }

  void achievements({bool force = false}) {
    if (!_signedIn || !ref.read(achievementsProvider.exists) || !_due('achievements', force: force)) return;
    ref.invalidate(achievementsProvider);
  }

  void bell() {
    if (!_signedIn) return;
    ref.invalidate(unreadNotificationsProvider);
    // An open notifications list shows the new row too.
    ref.invalidate(notificationsProvider);
  }

  // ---- triggers ----

  /// [section] became the visible tab.
  void onSection(HomeSection section) {
    _section = section;
    if (!_foreground) return;
    switch (section) {
      case HomeSection.discover:
        discover();
      case HomeSection.explore:
        posts(FeedSource(ref.read(exploreTabProvider)));
      case HomeSection.chat:
        chats();
      case HomeSection.profile:
        me();
        myPosts();
        achievements();
    }
  }

  /// Back in front, or the socket is back: what may have changed while away.
  void onResume() {
    if (!_signedIn) return;
    me();
    chats();
    if (_section case final s?) onSection(s);
    // Screens open over Home (lists kept only while shown) catch up too, at most once per gap.
    if (_due('resume.open')) _openScreens();
  }

  /// The lists of screens on the stack now; providers no screen shows are not loaded, so nothing else
  /// is fetched.
  void _openScreens() {
    ref.invalidate(notificationsProvider);
    ref.invalidate(visitsProvider);
    ref.invalidate(followListProvider);
    ref.invalidate(commentsProvider);
    ref.invalidate(verificationProvider);
    ref.invalidate(myTicketsProvider);
    ref.invalidate(ticketProvider);
    achievements(force: true);
  }

  /// A push that arrived while the app is open ([data] is the push's data: type is the notification's
  /// kind, as in the Notifications list, e.g. social.follow; chat pushes carry chatId).
  void onPush(Map<String, String> data) {
    if (!_signedIn) return;
    bell();
    final chatId = data['chatId'];
    switch (data['type']) {
      case 'social.follow' || 'follow':
        me(force: true);
        ref.invalidate(followListProvider);
      case 'profile.visitor' || 'visitor':
        me(force: true);
        ref.invalidate(visitsProvider);
      case 'post.like' || 'post.comment' || 'post.reply' || 'like' || 'comment' || 'reply':
        myPosts(force: true);
        ref.invalidate(commentsProvider);
      case 'achievement.unlocked' || 'achievement':
        achievements(force: true);
        me(force: true);
      case 'verification.approved' || 'verification.rejected':
        ref.invalidate(verificationProvider);
        me(force: true);
      case 'chat.message' || 'chat.request' || 'request.received' || 'request.accepted' || 'soulmate.letter':
        chats(force: true);
        // A request you sent was accepted: the open conversation turns into a chat.
        if (chatId != null && ref.read(conversationProvider(chatId).exists)) {
          _quiet(ref.read(conversationProvider(chatId).notifier).refresh());
        }
      case 'support.reply':
        ref.invalidate(myTicketsProvider);
        ref.invalidate(ticketProvider);
    }
  }

  // ---- after your own changes ----

  /// Avatar saved, post published or deleted, verification sent, privacy changed: the profile and its
  /// counters follow.
  void afterProfileChange() => me(force: true);

  /// You followed or unfollowed someone: Following feed and your Following list follow.
  void afterFollow() {
    final id = ref.read(sessionProvider).user?.id;
    if (id != null) ref.invalidate(followListProvider((userId: id, kind: FollowListKind.following)));
    posts(const FeedSource(FeedTab.following), force: true);
  }

  /// You blocked or unblocked someone: everything that may show them.
  void afterBlock() {
    me(force: true);
    discover(force: true);
    chats(force: true);
    for (final t in FeedTab.values) {
      posts(FeedSource(t), force: true);
    }
    ref.invalidate(followListProvider);
    ref.invalidate(notificationsProvider);
  }
}

/// Lives with the app. Home starts listening through [liveSyncRunnerProvider].
final liveSyncProvider = Provider<LiveSync>(LiveSync.new);

/// Watched by Home: refreshes on return to the front and on socket reconnect.
final liveSyncRunnerProvider = Provider<void>((ref) {
  final sync = ref.read(liveSyncProvider);
  sync._started ??= sync.clock();
  var connects = 0;
  ref.listen<bool>(appForegroundProvider, (was, now) {
    if (now && was == false) sync.onResume();
  });
  ref.listen<RealtimeStatus>(realtimeProvider, (was, now) {
    // A reconnect (not the first connect after start-up, which the screens' own loads cover).
    if (now == RealtimeStatus.online && was != RealtimeStatus.online && connects++ > 0) {
      sync.chats();
    }
  });
  // Discover ranks by your tags, vibe and place: once the server has your change (nothing waiting in
  // the outbox), the list and its "N tags in common" follow.
  String? confirmed;
  ref.listen<AsyncValue<MeView>>(meProvider, (_, next) {
    final v = next.value;
    if (v == null || v.pending > 0) return;
    final me = v.me;
    final key = '${[...me.tagIds]..sort()}|${me.vibe?.key}|${me.location?.city}|${me.country?.code}';
    final was = confirmed;
    confirmed = key;
    if (was != null && was != key) sync.discover(force: true);
  });
});
