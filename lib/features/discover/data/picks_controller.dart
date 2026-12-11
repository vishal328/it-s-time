// R-02: today's picks (GET /me/picks): up to 5 people who share your tags, the same all day. The
// server makes and keeps the day's set; the app shows it over the Discover list and refreshes it with
// Discover (pull, tab shown, app back to the front).
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/providers.dart';

class DailyPicksController extends AsyncNotifier<List<DiscoverPerson>> {
  @override
  Future<List<DiscoverPerson>> build() async {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    try {
      return (await ref.read(apiProvider).discover.getDailyPicks()).data!.items;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final dailyPicksProvider = AsyncNotifierProvider<DailyPicksController, List<DiscoverPerson>>(DailyPicksController.new);
