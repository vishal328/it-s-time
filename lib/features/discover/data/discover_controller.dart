// S06 data (D-04): the saved filters, the ranked list (20 a page from GET /discover, the next page
// when the list nears its end) and the counts. The server ranks and caches; the app only shows it.
import '../../../core/offline/offline_page_cache.dart';

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/providers.dart';
import '../../../core/realtime/realtime_manager.dart';
import 'discover_filters.dart';

/// The applied filters (what the list shows), saved per user. Changed only by "Show N people", Clear
/// and Reset; read from Drift once per user.
class DiscoverFiltersController extends AsyncNotifier<DiscoverFilters> {
  String get _key => 'discover.filters.${ref.read(sessionProvider).user?.id ?? ''}';

  @override
  Future<DiscoverFilters> build() async {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    final raw = await ref.read(databaseProvider).readSetting(_key);
    if (raw == null || raw.isEmpty) return _fromServer();
    try {
      return DiscoverFilters.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
    } on Object catch (_) {
      return DiscoverFilters.initial;
    }
  }

  /// Nothing saved on this phone (new phone, reinstall): start from the "Show me" the server keeps
  /// (chosen at onboarding as "Interested in"), so it is not reset to everyone. Once per user.
  Future<DiscoverFilters> _fromServer() async {
    if (ref.read(sessionProvider).user == null) return DiscoverFilters.initial;
    try {
      final showMe = (await ref.read(apiProvider).onboarding.getOnboarding()).data?.details.showMe;
      if (showMe == null) return DiscoverFilters.initial;
      final f = DiscoverFilters.fromJson({'genders': showMe.map((g) => g.toJson()).toList()});
      await ref.read(databaseProvider).writeSetting(_key, jsonEncode(f.toJson()));
      return f;
    } on Object catch (_) {
      // Offline or refused: everyone, as before; the next launch tries again.
      return DiscoverFilters.initial;
    }
  }

  Future<void> apply(DiscoverFilters f) async {
    state = AsyncData(f);
    await ref.read(databaseProvider).writeSetting(_key, jsonEncode(f.toJson()));
  }
}

final discoverFiltersProvider = AsyncNotifierProvider<DiscoverFiltersController, DiscoverFilters>(DiscoverFiltersController.new);

class DiscoverState {
  const DiscoverState({
    this.items = const [],
    this.nextCursor,
    this.count = 0,
    this.loadingMore = false,
    this.moreError = false,
    this.fromCache = false,
  });

  /// Offline: the last list saved on this phone (refreshes when the connection is back).
  final bool fromCache;
  final List<DiscoverPerson> items;
  final String? nextCursor;

  /// Everyone these filters give (the server's count, same as the button).
  final int count;
  final bool loadingMore;
  final bool moreError;
  bool get hasMore => nextCursor != null;

  DiscoverState copyWith({bool? loadingMore, bool? moreError}) => DiscoverState(
    items: items,
    nextCursor: nextCursor,
    count: count,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: moreError ?? this.moreError,
    fromCache: fromCache,
  );
}

/// The API call for one page (or a count with [online]).
class DiscoverApi {
  DiscoverApi(this.ref);
  final Ref ref;

  List<GetDiscoverGendersItem>? _genders(DiscoverFilters f) =>
      f.genders.isEmpty ? null : f.genders.map(GetDiscoverGendersItem.fromJson).toList();

  Future<DiscoverPage> page(DiscoverFilters f, String? cursor) async {
    try {
      final res = await ref
          .read(apiProvider)
          .discover
          .getDiscover(
            nearby: f.nearby ? true : null,
            countries: f.countries.isEmpty ? null : f.countries,
            genders: _genders(f),
            orientations: f.orientations.isEmpty ? null : f.orientations,
            minAge: f.minAgeQuery,
            maxAge: f.maxAgeQuery,
            verified: f.verified ? true : null,
            cursor: cursor,
          );
      return res.data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// How many people [f] gives ("Show N people"); [online] counts only people online now.
  Future<int> count(DiscoverFilters f, {bool online = false}) async {
    try {
      final res = await ref
          .read(apiProvider)
          .discover
          .getDiscoverCount(
            nearby: f.nearby ? true : null,
            countries: f.countries.isEmpty ? null : f.countries,
            genders: f.genders.isEmpty ? null : f.genders.map(GetDiscoverCountGendersItem.fromJson).toList(),
            orientations: f.orientations.isEmpty ? null : f.orientations,
            minAge: f.minAgeQuery,
            maxAge: f.maxAgeQuery,
            online: online ? true : null,
            verified: f.verified ? true : null,
          );
      return res.data!.count;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final discoverApiProvider = Provider<DiscoverApi>(DiscoverApi.new);

class DiscoverController extends AsyncNotifier<DiscoverState> {
  @override
  Future<DiscoverState> build() async {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    // The saved filters first, so the first request uses them (one request, not two).
    final f = await ref.watch(discoverFiltersProvider.future);
    final r = await fetchOrCached(
      ref,
      'discover',
      fetch: () => ref.read(discoverApiProvider).page(f, null),
      toJson: (p) => p.toJson(),
      fromJson: DiscoverPage.fromJson,
      onBack: ref.invalidateSelf,
    );
    final p = r.value;
    // Offline the saved page has no next page: its cursor would be stale.
    return DiscoverState(items: p.items, nextCursor: r.fromCache ? null : p.nextCursor, count: p.count, fromCache: r.fromCache);
  }

  /// The next page; nothing while one loads or when there is none.
  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, moreError: false));
    try {
      final p = await ref.read(discoverApiProvider).page(await ref.read(discoverFiltersProvider.future), s.nextCursor);
      final seen = s.items.map((i) => i.id).toSet();
      state = AsyncData(
        DiscoverState(items: [...s.items, ...p.items.where((i) => !seen.contains(i.id))], nextCursor: p.nextCursor, count: p.count),
      );
    } on ApiException catch (_) {
      state = AsyncData(s.copyWith(loadingMore: false, moreError: true));
    }
  }
}

final discoverProvider = AsyncNotifierProvider<DiscoverController, DiscoverState>(DiscoverController.new, retry: retryOnlyTransient);

/// "N active now" as shown: the server's count, moved by presence changes of the people in the list
/// since the server answered (each row's `online` is what the server counted). A person who comes
/// online or goes offline changes the number at once, with no extra request.
final discoverActiveNowLiveProvider = Provider<int?>((ref) {
  final server = ref.watch(discoverActiveNowProvider).value;
  if (server == null) return null;
  final items = ref.watch(discoverProvider).value?.items ?? const <DiscoverPerson>[];
  final live = ref.watch(presenceProvider);
  var n = server;
  for (final p in items) {
    final now = live[p.id];
    if (now == null || now == p.online) continue;
    n += now ? 1 : -1;
  }
  return n < 0 ? 0 : n;
});

/// "N active now": everyone online now among these filters.
final discoverActiveNowProvider = FutureProvider<int>((ref) async {
  final f = await ref.watch(discoverFiltersProvider.future);
  // Refreshed with the list (pull to refresh invalidates both).
  return ref.read(discoverApiProvider).count(f, online: true);
});
