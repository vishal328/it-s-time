import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';

/// Whether this phone has shown the one-time SOULMATE tip next to the header's word. Once it shows, it
/// is marked seen, so it appears in one chat only.
class SoulTipSeen extends AsyncNotifier<bool> {
  static const _key = 'soulmate-tip-seen';

  @override
  Future<bool> build() async => await ref.read(databaseProvider).readSetting(_key) == '1';

  Future<void> markSeen() async {
    state = const AsyncData(true);
    await ref.read(databaseProvider).writeSetting(_key, '1');
  }
}

final soulTipSeenProvider = AsyncNotifierProvider<SoulTipSeen, bool>(SoulTipSeen.new);
