// E-09 SOULMATE: the sheet's data (each step, a suggested question, the confirm step) and the three
// things a person can do: ask the question, confirm, or hide the letters. The server checks every
// milestone itself; nothing here unlocks a letter.
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/providers.dart';
import '../../../core/realtime/realtime_manager.dart';
import 'chats_controller.dart';
import 'outbox.dart';

const soulmateLetters = 'SOULMATE';

/// The letter for the [n]th unlock (1 to 8).
String soulmateLetter(int n) => soulmateLetters[(n - 1).clamp(0, 7)];

/// A system message's SOULMATE unlock ("soulmate:3" → 3), or null for any other text.
int? soulmateUnlock(String? text) {
  final m = RegExp(r'^soulmate:([1-8])$').firstMatch(text ?? '');
  return m == null ? null : int.parse(m.group(1)!);
}

typedef SoulmateKey = ({String chatId, int offset});

/// The sheet for one chat; [SoulmateKey.offset] asks for another question. Reloads on soulmate.letter.
final soulmateProvider = FutureProvider.autoDispose.family<SoulmateState, SoulmateKey>((ref, k) async {
  final sub = ref.read(realtimeEventsProvider).stream.listen((e) {
    if (e.name == 'soulmate.letter' && e.data['chatId'] == k.chatId) ref.invalidateSelf();
  });
  ref.onDispose(sub.cancel);
  try {
    return (await ref.read(apiProvider).chats.getSoulmate(id: k.chatId, offset: k.offset)).data!;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

class SoulmateActions {
  SoulmateActions(this.ref);
  final Ref ref;

  /// Sends the suggested question; its text (in your language) comes from the server.
  Future<void> ask(String chatId, String promptId) async {
    try {
      await ref
          .read(apiProvider)
          .chats
          .sendChatMessage(
            id: chatId,
            body: SendMessageBody(promptId: promptId, clientId: newClientId()),
          );
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// "Both confirm to continue" (only offered when it is the next step).
  Future<SoulmateState> confirm(String chatId) async {
    try {
      return (await ref.read(apiProvider).chats.confirmSoulmate(id: chatId)).data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// "Hide SOULMATE": your chats stop showing letters (Settings turns them back on, S-02).
  Future<void> setShown(bool show) async {
    try {
      await ref.read(apiProvider).chats.setSoulmateShown(body: SoulmateShowBody(show2: show));
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    await ref.read(chatListProvider.notifier).refresh().catchError((Object _) {});
  }
}

final soulmateActionsProvider = Provider<SoulmateActions>(SoulmateActions.new);
