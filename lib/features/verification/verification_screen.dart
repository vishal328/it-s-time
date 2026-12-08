// G-03 Get verified (new screen, built from the onboarding styles): the status from the server, the
// pose to do, and "Take selfie" (front camera only, a live photo: no gallery). The selfie uploads to
// the private folder (F-09, purpose selfie) and is sent for review; the screen then shows Checking,
// Verified, or the reason it was not approved with a new pose to retry.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/media/image_encoder.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/verified_badge.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/ui/vibra_toast.dart';
import '../home/live_sync.dart';

const verificationRoute = '/verification';

/// A live selfie from the front camera (a path), or null when cancelled. Tests replace it.
final selfiePickerProvider = Provider<Future<String?> Function()>(
  (ref) =>
      () async => (await ImagePicker().pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front))?.path,
);

class VerificationController extends AsyncNotifier<MyVerification> {
  @override
  Future<MyVerification> build() async {
    try {
      return (await ref.read(apiProvider).verification.getVerification()).data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Takes the selfie, uploads it privately and sends it for the current pose. False when cancelled.
  Future<bool> takeAndSend() async {
    final pose = state.value?.pose;
    if (pose == null) return false;
    final path = await ref.read(selfiePickerProvider)();
    if (path == null) return false;
    final media = await ref.read(mediaUploaderProvider).uploadFile(path, purpose: MediaUploadUrlBodyPurpose.selfie);
    try {
      final res = await ref
          .read(apiProvider)
          .verification
          .submitVerification(
            body: VerificationSubmitBody(poseKey: pose.key, mediaId: media.id),
          );
      state = AsyncData(res.data!);
      ref.read(liveSyncProvider).afterProfileChange();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    return true;
  }
}

final verificationProvider = AsyncNotifierProvider.autoDispose<VerificationController, MyVerification>(
  VerificationController.new,
  retry: retryOnlyTransient,
);

class VerificationScreen extends ConsumerWidget {
  const VerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(verificationProvider);
    final v = async.value;
    final sending = ref.watch(_sendingProvider);

    Future<void> send() async {
      ref.read(_sendingProvider.notifier).set(true);
      try {
        await ref.read(verificationProvider.notifier).takeAndSend();
      } on Object catch (e) {
        if (e is ApiException || e is MediaUploadException) {
          if (context.mounted) VibraToast.show(context, context.t('verification.error'));
        } else {
          rethrow;
        }
      } finally {
        ref.read(_sendingProvider.notifier).set(false);
      }
    }

    Widget hero(Widget icon, String title, String body) => Column(
      children: [
        const SizedBox(height: 24),
        icon,
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: VibraType.titleSmall.copyWith(color: c.ink),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          textAlign: TextAlign.center,
          style: VibraType.body.copyWith(color: c.muted),
        ),
      ],
    );
    Widget roundIcon(VIconData icon) => Container(
      width: 84,
      height: 84,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.lav2, shape: BoxShape.circle),
      child: VIcon(icon, size: 38, color: c.primary),
    );

    final List<Widget> content;
    if (v == null) {
      content = [
        Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: async.hasError
                ? Text(context.t('verification.loadError'), style: VibraType.body.copyWith(color: c.muted))
                : const VibraLoader(),
          ),
        ),
      ];
    } else {
      content = switch (v.status) {
        MyVerificationStatus.approved => [
          hero(const VerifiedBadge(size: 84), context.t('verification.approvedTitle'), context.t('verification.approvedBody')),
        ],
        MyVerificationStatus.pending => [
          hero(roundIcon(VIcons.clock), context.t('verification.pendingTitle'), context.t('verification.pendingBody')),
        ],
        _ => [
          if (v.status == MyVerificationStatus.rejected)
            Container(
              key: const Key('verification-rejected'),
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.privateNoteBg, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('verification.rejectedTitle'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                  if (v.reason != null) ...[const SizedBox(height: 4), Text(v.reason!, style: VibraType.body.copyWith(color: c.muted))],
                ],
              ),
            ),
          Text(context.t('verification.intro'), style: VibraType.body.copyWith(color: c.muted)),
          const SizedBox(height: 18),
          if (v.pose != null)
            VibraCard(
              key: const Key('verification-pose'),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  roundIcon(VIcons.camera),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('verification.poseTitle').toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
                        const SizedBox(height: 4),
                        Text(v.pose!.label, style: VibraType.headline.copyWith(color: c.ink)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          VibraButton(
            key: const Key('verification-take'),
            label: context.t(sending ? 'verification.sending' : 'verification.take'),
            variant: VibraButtonVariant.gradient,
            loading: sending,
            icon: VIcon(VIcons.camera, size: 20, color: c.onPrimary),
            onPressed: sending || v.pose == null ? null : send,
          ),
        ],
      };
    }

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('verification.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(verificationProvider.future),
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 30), children: content),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sending extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

final _sendingProvider = NotifierProvider.autoDispose<_Sending, bool>(_Sending.new);
