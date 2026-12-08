// Crop a picked photo before it is uploaded: choose the shape (the photo as it is, square, portrait
// 4:5 or wide 16:9), then pinch to zoom and drag to place it in the frame. Done writes the framed part
// to a temporary PNG (at most [kCropMaxSide] on its longest side); the upload then makes it WebP as
// usual. Close returns null (the photo is left out).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as dui;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import '../ui/ui_state.dart';
import '../ui/vibra_button.dart';
import '../ui/vibra_chips.dart';
import '../ui/vibra_icons.dart';
import '../ui/vibra_loader.dart';
import '../ui/vibra_round_button.dart';

/// The cropped file never needs to be bigger than the upload's own limit (the server's
/// imageMaxDimension is 1600); a little more keeps the WebP step sharp.
const kCropMaxSide = 2048;

/// The shapes offered. null = the photo's own shape.
enum CropRatio {
  original(null, 'crop.original'),
  square(1, 'crop.square'),
  portrait(4 / 5, 'crop.portrait'),
  wide(16 / 9, 'crop.wide');

  const CropRatio(this.value, this.label);
  final double? value;
  final String label;
}

/// Opens the crop screen for [path]; the cropped file's path, or null when closed.
Future<String?> cropPhoto(NavigatorState navigator, String path, {({int n, int total})? step}) => navigator.push<String>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => CropPhotoScreen(path: path, step: step),
  ),
);

/// The part of an image of [imageSize] that a frame of [frame] shows, when the image is laid out to
/// [laid] (covering the frame) and moved by [matrix] (InteractiveViewer's pan and zoom).
Rect cropRect({required Size imageSize, required Size laid, required Size frame, required Matrix4 matrix}) {
  final scale = matrix.getMaxScaleOnAxis();
  final t = matrix.getTranslation();
  final k = imageSize.width / laid.width;
  final r = Rect.fromLTWH(-t.x / scale * k, -t.y / scale * k, frame.width / scale * k, frame.height / scale * k);
  return r.intersect(Offset.zero & imageSize);
}

class CropPhotoScreen extends StatefulWidget {
  const CropPhotoScreen({super.key, required this.path, this.step});
  final String path;

  /// Photo n of total, when several are cropped in a row.
  final ({int n, int total})? step;

  @override
  State<CropPhotoScreen> createState() => _CropPhotoScreenState();
}

class _CropPhotoScreenState extends State<CropPhotoScreen> with UiStateMixin {
  dui.Image? _image;
  bool _failed = false;
  bool _busy = false;
  CropRatio _ratio = CropRatio.original;
  final _matrix = TransformationController();

  // Set on every layout: what Done reads.
  Size _frame = Size.zero;
  Size _laid = Size.zero;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final codec = await dui.instantiateImageCodec(await File(widget.path).readAsBytes());
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      ui.update(() => _image = frame.image);
    } catch (_) {
      if (mounted) ui.update(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    _matrix.dispose();
    super.dispose();
  }

  void _pick(CropRatio r) {
    if (r == _ratio) return;
    _matrix.value = Matrix4.identity();
    ui.update(() => _ratio = r);
  }

  Future<void> _done() async {
    final image = _image;
    if (image == null || _busy) return;
    ui.update(() => _busy = true);
    try {
      final size = Size(image.width.toDouble(), image.height.toDouble());
      final src = cropRect(imageSize: size, laid: _laid, frame: _frame, matrix: _matrix.value);
      final shrink = math.min(1.0, kCropMaxSide / math.max(src.width, src.height));
      final w = math.max(1, (src.width * shrink).round());
      final h = math.max(1, (src.height * shrink).round());
      final recorder = dui.PictureRecorder();
      Canvas(recorder)
          .drawImageRect(image, src, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..filterQuality = FilterQuality.high);
      final picture = recorder.endRecording();
      final out = await picture.toImage(w, h);
      picture.dispose();
      final png = await out.toByteData(format: dui.ImageByteFormat.png);
      out.dispose();
      final file = File('${Directory.systemTemp.path}/vibra-crop-${DateTime.now().microsecondsSinceEpoch}.png');
      await file.writeAsBytes(png!.buffer.asUint8List(), flush: true);
      if (mounted) Navigator.of(context).pop(file.path);
    } catch (_) {
      if (mounted) ui.update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final image = _image;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  VibraRoundButton(
                    key: const Key('crop-close'),
                    icon: VIcons.close,
                    iconSize: 22,
                    label: context.t('common.close'),
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('crop.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
                        if (widget.step != null)
                          Text(
                            context.t('crop.step', {'n': '${widget.step!.n}', 'total': '${widget.step!.total}'}),
                            style: VibraType.caption.copyWith(color: c.muted),
                          ),
                      ],
                    ),
                  ),
                  VibraButton(
                    key: const Key('crop-done'),
                    label: context.t('crop.done'),
                    variant: VibraButtonVariant.gradient,
                    small: true,
                    expand: false,
                    loading: _busy,
                    onPressed: image == null ? null : _done,
                  ),
                ],
              ),
            ),
            Expanded(
              child: image == null
                  ? Center(
                      child: _failed ? Text(context.t('crop.failed'), style: VibraType.body.copyWith(color: c.muted)) : const VibraLoader(),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: LayoutBuilder(builder: (context, box) => _frameFor(image, box, c)),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text(context.t('crop.hint'), style: VibraType.caption.copyWith(color: c.muted)),
            ),
            VibraChipRow(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                for (final r in CropRatio.values)
                  VibraChip(key: Key('crop-${r.name}'), label: context.t(r.label), selected: r == _ratio, onTap: () => _pick(r)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _frameFor(dui.Image image, BoxConstraints box, AppColors c) {
    final imageRatio = image.width / image.height;
    final ratio = _ratio.value ?? imageRatio;
    // The biggest frame of that shape that fits.
    var fw = box.maxWidth;
    var fh = fw / ratio;
    if (fh > box.maxHeight) {
      fh = box.maxHeight;
      fw = fh * ratio;
    }
    // The photo laid out to cover the frame (no empty edges at zoom 1).
    final laid = imageRatio > ratio ? Size(fh * imageRatio, fh) : Size(fw, fw / imageRatio);
    _frame = Size(fw, fh);
    _laid = laid;
    return Center(
      child: Container(
        key: const Key('crop-frame'),
        width: fw,
        height: fh,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: c.cardAlt, borderRadius: BorderRadius.circular(4)),
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: c.card, width: 2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: InteractiveViewer(
          key: ValueKey(_ratio),
          transformationController: _matrix,
          constrained: false,
          minScale: 1,
          maxScale: 5,
          boundaryMargin: EdgeInsets.zero,
          child: SizedBox(
            width: laid.width,
            height: laid.height,
            child: RawImage(image: image, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}
