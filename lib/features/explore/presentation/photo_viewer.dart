// A post's photos full screen: the whole photo (never cropped) on black, pinch or double-tap to zoom,
// swipe sideways between photos, and swipe down (or the close button) to go back. Opened by tapping a
// photo on a post card.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/media/media_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/vibra_icons.dart';

/// Opens [media] full screen at photo [index], fading in over the page.
Future<void> openPhotoViewer(BuildContext context, List<PostMediaItem> media, int index) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.transparent,
    transitionDuration: VibraMotion.medium,
    reverseTransitionDuration: VibraMotion.fast,
    pageBuilder: (_, _, _) => PhotoViewer(media: media, initial: index),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
  ),
);

class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.media, this.initial = 0});
  final List<PostMediaItem> media;
  final int initial;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> with UiStateMixin {
  late final _pages = PageController(initialPage: widget.initial);
  late int _page = widget.initial;

  /// How far the photo is being dragged down to close; the black fades with it.
  double _drag = 0;

  /// Zoomed in: sideways swipes pan the photo instead of changing it, and a drag down does not close.
  bool _zoomed = false;

  static const _closeAt = 120.0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fade = (1 - _drag / (_closeAt * 3)).clamp(0.3, 1.0);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const Key('post-photo-viewer'),
        backgroundColor: AppColors.photoViewerBg.withValues(alpha: fade),
        body: Stack(
          children: [
            GestureDetector(
              onVerticalDragUpdate: _zoomed ? null : (d) => ui.update(() => _drag = (_drag + d.delta.dy).clamp(0, 600)),
              onVerticalDragEnd: _zoomed
                  ? null
                  : (d) {
                      if (_drag > _closeAt || (d.primaryVelocity ?? 0) > 900) {
                        _close();
                      } else {
                        ui.update(() => _drag = 0);
                      }
                    },
              child: AnimatedContainer(
                duration: _drag == 0 ? VibraMotion.fast : Duration.zero,
                curve: VibraMotion.enter,
                transform: Matrix4.translationValues(0, _drag, 0),
                child: PageView.builder(
                  controller: _pages,
                  physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                  itemCount: widget.media.length,
                  onPageChanged: (i) => ui.update(() => _page = i),
                  itemBuilder: (context, i) => _ZoomablePhoto(
                    key: Key('viewer-photo-${widget.media[i].id}'),
                    media: widget.media[i],
                    onZoomed: (z) {
                      if (z != _zoomed) ui.update(() => _zoomed = z);
                    },
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: context.t('common.close'),
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: const Key('photo-viewer-close'),
                        onTap: _close,
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: AppColors.photoCounterBg, shape: BoxShape.circle),
                          child: VIcon(VIcons.close, size: 20, color: c.onPrimary),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (widget.media.length > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.photoCounterBg, borderRadius: BorderRadius.circular(12)),
                        child: Text('${_page + 1}/${widget.media.length}', style: VibraType.badge.copyWith(color: c.onPrimary)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One photo, whole, with pinch and double-tap zoom.
class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({super.key, required this.media, required this.onZoomed});
  final PostMediaItem media;
  final ValueChanged<bool> onZoomed;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> with SingleTickerProviderStateMixin {
  final _zoom = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this, duration: VibraMotion.medium);
  Animation<Matrix4>? _to;
  TapDownDetails? _tap;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() => widget.onZoomed(_zoom.value.getMaxScaleOnAxis() > 1.01));
    _anim.addListener(() {
      if (_to != null) _zoom.value = _to!.value;
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _zoom.dispose();
    super.dispose();
  }

  /// Double-tap: zoom to 2.5x where tapped, or back out.
  void _toggleZoom() {
    final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    final p = _tap?.localPosition ?? Offset.zero;
    final end = zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(-p.dx * 1.5, -p.dy * 1.5, 0, 1)
            ..scaleByDouble(2.5, 2.5, 1, 1));
    _to = Matrix4Tween(begin: _zoom.value, end: end).animate(CurvedAnimation(parent: _anim, curve: VibraMotion.enter));
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: (d) => _tap = d,
    onDoubleTap: _toggleZoom,
    child: InteractiveViewer(
      transformationController: _zoom,
      minScale: 1,
      maxScale: 4,
      child: Center(
        child: MediaImage(mediaId: widget.media.id, url: widget.media.url, fit: BoxFit.contain),
      ),
    ),
  );
}
