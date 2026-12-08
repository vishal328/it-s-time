// Debug builds only: pick a photo, upload it with progress, show it back from its URL. Also tries an
// oversized and a wrong-type upload to show the server refusing them.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/media/image_encoder.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_progress_bar.dart';
import '../../core/ui/vibra_sheet.dart';
import '../../core/ui/ui_state.dart';

/// Picks an image file; replaced in tests.
typedef PickImage = Future<String?> Function(ImageSource source);

final pickImageProvider = Provider<PickImage>((_) {
  final picker = ImagePicker();
  return (source) async => (await picker.pickImage(source: source, requestFullMetadata: false))?.path;
});

class MediaUploadTestScreen extends ConsumerStatefulWidget {
  const MediaUploadTestScreen({super.key});

  @override
  ConsumerState<MediaUploadTestScreen> createState() => _MediaUploadTestScreenState();
}

class _MediaUploadTestScreenState extends ConsumerState<MediaUploadTestScreen> with UiStateMixin {
  bool _busy = false;

  /// null while the photo is being prepared; 0..1 while uploading.
  double? _progress;
  Media? _media;
  String? _error;
  (int, int)? _dims;

  String _errorText(MediaUploadException e) {
    final key = 'mediaError.${e.code}';
    final text = L10nScope.of(context).has(key) ? context.t(key) : context.t('mediaError.other');
    return context.t('mediaTest.refused', {'message': text, 'code': e.code});
  }

  Future<void> _run(Future<Media> Function() upload) async {
    ui.update(() {
      _error = null;
      _media = null;
    });
    try {
      final media = await upload();
      ui.update(() => _media = media);
    } on MediaUploadException catch (e) {
      ui.update(() => _error = _errorText(e));
    } finally {
      if (mounted) {
        ui.update(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _pick() async {
    final source = await showVibraSheet<ImageSource>(
      context,
      title: context.t('mediaTest.pick'),
      builder: (ctx) => Column(
        children: [
          VibraSheetOption(
            label: ctx.t('mediaTest.gallery'),
            trailing: const VIcon(VIcons.image),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          VibraSheetOption(
            label: ctx.t('mediaTest.camera'),
            trailing: const VIcon(VIcons.camera),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
        ],
      ),
    );
    if (source == null || !mounted) return;
    final path = await ref.read(pickImageProvider)(source);
    if (path == null || !mounted) return;
    final uploader = ref.read(mediaUploaderProvider);
    ui.update(() => _busy = true);
    await _run(() async {
      final image = await uploader.encoder.toWebp(path, maxSide: 1080, maxBytes: uploader.maxBytes);
      if (mounted) ui.update(() => _dims = (image.width, image.height));
      return uploader.uploadBytes(
        image.bytes,
        contentType: 'image/webp',
        onProgress: (p) {
          if (mounted) ui.update(() => _progress = p);
        },
      );
    });
  }

  /// Asks the server for an upload it must refuse.
  Future<void> _tryRefused({required bool oversized}) async {
    final uploader = ref.read(mediaUploaderProvider);
    ui.update(() {
      _busy = true;
      _progress = 0;
    });
    await _run(
      () =>
          uploader.uploadBytes(Uint8List(oversized ? uploader.maxBytes + 1024 : 1024), contentType: oversized ? 'image/webp' : 'image/png'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = _media;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: c.bg,
        title: Text(context.t('mediaTest.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
        leading: IconButton(icon: const VIcon(VIcons.back), onPressed: () => Navigator.of(context).maybePop()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(context.t('mediaTest.body'), style: VibraType.bodySmall.copyWith(color: c.muted)),
          const SizedBox(height: 20),
          VibraButton(
            label: context.t('mediaTest.pick'),
            variant: VibraButtonVariant.gradient,
            icon: const VIcon(VIcons.image),
            loading: _busy,
            onPressed: _pick,
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            VibraProgressBar(value: _progress ?? 0),
            const SizedBox(height: 8),
            Text(
              _progress == null
                  ? context.t('mediaTest.encoding')
                  : context.t('mediaTest.uploading', {'percent': '${(_progress! * 100).round()}'}),
              style: VibraType.caption.copyWith(color: c.muted),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              key: const Key('media-error'),
              style: VibraType.bodySmall.copyWith(color: c.danger),
            ),
          ],
          if (media?.url != null) ...[
            const SizedBox(height: 20),
            VibraCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(kVibraRadius)),
                    child: Image.network(
                      media!.url!,
                      key: const Key('uploaded-image'),
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) =>
                          progress == null ? child : const SizedBox(height: 240, child: Center(child: VibraLoader())),
                      // A URL that can't be loaded (offline, expired signed link) shows a placeholder.
                      errorBuilder: (_, _, _) => Container(
                        height: 240,
                        color: c.lav,
                        alignment: Alignment.center,
                        child: VIcon(VIcons.image, size: 40, color: c.subtle),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      context.t('mediaTest.done', {
                        'size': (media.sizeBytes / 1024).toStringAsFixed(0),
                        'width': '${_dims?.$1 ?? '?'}',
                        'height': '${_dims?.$2 ?? '?'}',
                      }),
                      style: VibraType.caption.copyWith(color: c.muted),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          VibraButton(
            label: context.t('mediaTest.oversized'),
            variant: VibraButtonVariant.white,
            onPressed: _busy ? null : () => _tryRefused(oversized: true),
          ),
          const SizedBox(height: 10),
          VibraButton(
            label: context.t('mediaTest.wrongType'),
            variant: VibraButtonVariant.white,
            onPressed: _busy ? null : () => _tryRefused(oversized: false),
          ),
        ],
      ),
    );
  }
}
