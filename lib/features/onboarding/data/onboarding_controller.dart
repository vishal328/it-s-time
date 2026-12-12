// Onboarding on the server (A-03): the state is loaded once, every step is saved with
// PATCH /me/onboarding, and the session follows the new step so a relaunch opens the right screen.
// The S03 avatar is rolled once on this phone and kept in Drift until the avatar step is saved, so
// Back or a relaunch never re-rolls it.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/providers.dart';
import '../../avatar/data/avatar_providers.dart';
import '../../avatar/vibra_avatar.dart';
import '../../discover/data/discover_controller.dart';

const onboardingSteps = ['details', 'avatar', 'tags', 'vibe', 'done'];

class OnboardingController extends AsyncNotifier<OnboardingState> {
  @override
  Future<OnboardingState> build() async => (await ref.read(apiProvider).onboarding.getOnboarding()).data!;

  Future<OnboardingState> _save(OnboardingPatch body) async {
    final OnboardingState next;
    try {
      next = (await ref.read(apiProvider).onboarding.saveOnboardingStep(body: body)).data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    state = AsyncData(next);
    await ref.read(sessionProvider.notifier).setOnboardingStep(next.step.toJson());
    return next;
  }

  Future<OnboardingState> saveDetails({
    required String displayName,
    required String dateOfBirth,
    required OnboardingDetailsStepGender gender,
    required List<String> showMe,
  }) async {
    final next = await _save(
      OnboardingDetailsStep(
        displayName: displayName,
        dateOfBirth: dateOfBirth,
        gender: gender,
        showMe: showMe.map(OnboardingDetailsStepShowMeItem.fromJson).toList(),
      ),
    );
    // "Interested in" is where Discover's "Show me" starts (Home, Match and today's picks).
    final filters = ref.read(discoverFiltersProvider.notifier);
    await filters.apply((await ref.read(discoverFiltersProvider.future)).copyWith(genders: showMe));
    return next;
  }

  Future<OnboardingState> saveAvatar(AvatarConfig avatar) async {
    final next = await _save(OnboardingAvatarStep(avatar: Avatar.fromJson(avatar.toJson())));
    await ref.read(databaseProvider).writeSetting(_draftKey, '');
    ref.invalidate(myAvatarProvider);
    return next;
  }

  Future<OnboardingState> saveTags(List<int> tagIds) => _save(OnboardingTagsStep(tagIds: tagIds));

  Future<OnboardingState> saveVibe(String? vibeKey) => _save(OnboardingVibeStep(vibeKey: vibeKey));

  String get _draftKey => 'onboarding.avatar.${ref.read(sessionProvider).user?.id ?? ''}';

  /// The S03 avatar: the saved draft, else a new random one from the shown, free parts (saved at once).
  Future<AvatarConfig> avatarDraft() async {
    final db = ref.read(databaseProvider);
    final raw = await db.readSetting(_draftKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        return AvatarConfig.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
      } on FormatException catch (_) {
        // A broken draft: roll a new one below.
      }
    }
    final parts = await ref.read(avatarPartsProvider.future);
    final fresh = AvatarConfig.randomFrom(parts.free);
    await db.writeSetting(_draftKey, jsonEncode(fresh.toJson()));
    return fresh;
  }

  /// Shuffle or Customize changed the draft.
  Future<void> setAvatarDraft(AvatarConfig avatar) =>
      ref.read(databaseProvider).writeSetting(_draftKey, jsonEncode(avatar.toJson()));
}

final onboardingProvider = AsyncNotifierProvider<OnboardingController, OnboardingState>(OnboardingController.new);
