// Explore search as you type (GET /search): hashtags starting with the text and people by handle or
// name. One request after a short pause in typing; an answer for older text is dropped.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/providers.dart';

class ExploreSearchState {
  const ExploreSearchState({this.query = '', this.results, this.loading = false, this.failed = false});
  final String query;

  /// Null until the first answer for [query].
  final SearchResults? results;
  final bool loading;
  final bool failed;
}

class ExploreSearch extends Notifier<ExploreSearchState> {
  /// The pause in typing before asking the server.
  static const debounce = Duration(milliseconds: 300);

  Timer? _timer;

  @override
  ExploreSearchState build() {
    ref.onDispose(() => _timer?.cancel());
    return const ExploreSearchState();
  }

  void type(String text) {
    final q = text.trim();
    _timer?.cancel();
    if (q.isEmpty || q == '#' || q == '@') {
      state = ExploreSearchState(query: q);
      return;
    }
    state = ExploreSearchState(query: q, results: state.query == q ? state.results : null, loading: true);
    _timer = Timer(debounce, () => unawaited(_run(q)));
  }

  Future<void> retry() => _run(state.query);

  Future<void> _run(String q) async {
    try {
      final r = (await ref.read(apiProvider).posts.search(q: q, limit: 8)).data!;
      if (!ref.mounted || state.query != q) return;
      state = ExploreSearchState(query: q, results: r);
    } on DioException {
      if (!ref.mounted || state.query != q) return;
      state = ExploreSearchState(query: q, failed: true);
    }
  }
}

final exploreSearchProvider = NotifierProvider.autoDispose<ExploreSearch, ExploreSearchState>(ExploreSearch.new);
