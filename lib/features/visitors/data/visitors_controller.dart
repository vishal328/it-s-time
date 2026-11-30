// E-07: Viewed me and My views, cursor-paged (the next page only when the list nears its end).
// Visits are recorded by the profile API when a profile opens; the app never sends a separate call.
// Loading the first page of Viewed me clears the new-visitor badge on the server, and here at once.
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/providers.dart';
import '../../profile/data/me_controller.dart';

enum VisitsKind { viewedMe, myViews }

class VisitsState {
  const VisitsState({this.items = const [], this.nextCursor, this.loadingMore = false, this.moreError = false});
  final List<VisitItem> items;
  final String? nextCursor;
  final bool loadingMore;
  final bool moreError;
  bool get hasMore => nextCursor != null;
}

const visitsPageSize = 30;

class VisitsController extends AsyncNotifier<VisitsState> {
  VisitsController(this.kind);
  final VisitsKind kind;

  Future<VisitPage> _page(String? cursor) async {
    final api = ref.read(apiProvider).visitors;
    try {
      final res = kind == VisitsKind.viewedMe
          ? await api.getMyVisitors(cursor: cursor, limit: visitsPageSize)
          : await api.getMyViews(cursor: cursor, limit: visitsPageSize);
      return res.data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  @override
  Future<VisitsState> build() async {
    final p = await _page(null);
    if (kind == VisitsKind.viewedMe) await ref.read(meProvider.notifier).clearNewVisitors();
    return VisitsState(items: p.items, nextCursor: p.nextCursor);
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(VisitsState(items: s.items, nextCursor: s.nextCursor, loadingMore: true));
    try {
      final p = await _page(s.nextCursor);
      final seen = s.items.map((i) => i.id).toSet();
      state = AsyncData(VisitsState(items: [...s.items, ...p.items.where((i) => !seen.contains(i.id))], nextCursor: p.nextCursor));
    } on ApiException catch (_) {
      state = AsyncData(VisitsState(items: s.items, nextCursor: s.nextCursor, moreError: true));
    }
  }
}

final visitsProvider = AsyncNotifierProvider.autoDispose.family<VisitsController, VisitsState, VisitsKind>(
  VisitsController.new,
  retry: retryOnlyTransient,
);
