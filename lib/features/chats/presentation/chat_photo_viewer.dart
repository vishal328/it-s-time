// A chat photo full screen (C-05), sent or received: who sent it and when, pinch or double-tap to
// zoom, swipe down or Close to go back, and Reply, Save (to the phone's photos), Share and Delete (for me or for everyone).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sound/vibra_sound.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/time_ago.dart';
import '../../../core/media/photo_actions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/conversation_controller.dart';

/// Opens [bubble]'s photo full screen. [onReply] null: the chat can't be answered; [onDelete] null:
/// not stored by the server yet (nothing to delete for you).
Future<void> openChatPhoto(
  BuildContext context,
  Bubble bubble, {
  required String senderName,
  VoidCallback? onReply,
  Future<void> Function()? onDelete,
}) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.transparent,
    transitionDuration: VibraMotion.medium,
    reverseTransitionDuration: VibraMotion.fast,
    pageBuilder: (_, _, _) => ChatPhotoViewer(bubble: bubble, senderName: senderName, onReply: onReply, onDelete: onDelete),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
  ),
);

class ChatPhotoViewer extends ConsumerStatefulWidget {
  const ChatPhotoViewer({super.key, required this.bubble, required this.senderName, this.onReply, this.onDelete});
  final Bubble bubble;
  final String senderName;
  final VoidCallback? onReply;
  final Future<void> Function()? onDelete;

  @override
  ConsumerState<ChatPhotoViewer> createState() => _ChatPhotoViewerState();
}

class _ChatPhotoViewerState extends ConsumerState<ChatPhotoViewer> with SingleTickerProviderStateMixin, UiStateMixin {
  final _zoom = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this, duration: VibraMotion.medium);
  Animation<Matrix4>? _to;
  TapDownDetails? _tap;

  /// How far the photo is dragged down to close; the black fades with it.
  double _drag = 0;
  bool _zoomed = false;

  /// Tap the photo: the bars hide for a clean view, tap again to bring them back.
  bool _bars = true;

  /// Save or Share running (its button shows the loader).
  String? _busy;

  /// Bumped by "Try again" so a failed network photo loads again.
  int _attempt = 0;

  static const _closeAt = 120.0;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      final z = _zoom.value.getMaxScaleOnAxis() > 1.01;
      if (z != _zoomed) ui.update(() => _zoomed = z);
    });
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

  void _close() => Navigator.of(context).maybePop();

  /// Double-tap: zoom to 2.5x where tapped, or back out.
  void _toggleZoom() {
    final p = _tap?.localPosition ?? Offset.zero;
    final end = _zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(-p.dx * 1.5, -p.dy * 1.5, 0, 1)
            ..scaleByDouble(2.5, 2.5, 1, 1));
    _to = Matrix4Tween(begin: _zoom.value, end: end).animate(CurvedAnimation(parent: _anim, curve: VibraMotion.enter));
    _anim.forward(from: 0);
  }

  Future<void> _run(String action) async {
    if (_busy != null) return;
    final b = widget.bubble;
    final actions = ref.read(photoActionsProvider);
    final l = context;
    final saved = l.t('conversation.photo.saved');
    String failed(String code) => l.t(code == 'NO_ACCESS' ? 'conversation.photo.noAccess' : 'conversation.photo.failed');
    ui.update(() => _busy = action);
    try {
      final path = await actions.file(key: b.key, localPath: b.localPath, url: b.imageUrl);
      if (action == 'save') {
        await actions.save(path);
        Feel.success();
        if (mounted) VibraToast.show(context, saved);
      } else {
        await actions.share(path);
      }
    } on PhotoActionException catch (e) {
      if (mounted) VibraToast.show(context, failed(e.code));
    } finally {
      if (mounted) ui.update(() => _busy = null);
    }
  }

  Future<void> _delete() async {
    Navigator.of(context).pop();
    await widget.onDelete!();
  }

  void _reply() {
    Navigator.of(context).pop();
    widget.onReply!();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final b = widget.bubble;
    final fade = (1 - _drag / (_closeAt * 3)).clamp(0.3, 1.0);
    final when = '${fullDate(L10nScope.of(context), b.createdAt.toLocal())} · ${clockTime(context, b.createdAt.toLocal())}';
    final photo = _photo(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const Key('photo-viewer'),
        backgroundColor: AppColors.photoViewerBg.withValues(alpha: fade),
        body: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => ui.update(() => _bars = !_bars),
                onDoubleTapDown: (d) => _tap = d,
                onDoubleTap: _toggleZoom,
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
                  child: InteractiveViewer(
                    transformationController: _zoom,
                    minScale: 1,
                    maxScale: 4,
                    child: Center(child: photo),
                  ),
                ),
              ),
            ),
            // Top: close, who sent it and when.
            _Bar(
              visible: _bars && _drag == 0,
              top: true,
              child: Row(
                children: [
                  _RoundButton(
                    key: const Key('photo-close'),
                    icon: VIcons.close,
                    label: context.t('conversation.closePhoto'),
                    onTap: _close,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          b.mine ? context.t('conversation.you') : widget.senderName,
                          key: const Key('photo-sender'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VibraType.bodyStrong.copyWith(color: c.onPrimary),
                        ),
                        Text(
                          when,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VibraType.caption.copyWith(color: c.onPrimary.withValues(alpha: .75)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Bottom: what you can do with it.
            _Bar(
              visible: _bars && _drag == 0,
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (widget.onReply != null)
                    _Action(key: const Key('photo-reply'), icon: VIcons.reply, label: context.t('conversation.reply'), onTap: _reply),
                  _Action(
                    key: const Key('photo-save'),
                    icon: VIcons.download,
                    label: context.t('conversation.photo.save'),
                    busy: _busy == 'save',
                    onTap: () => _run('save'),
                  ),
                  _Action(
                    key: const Key('photo-share'),
                    icon: VIcons.share,
                    label: context.t('conversation.photo.share'),
                    busy: _busy == 'share',
                    onTap: () => _run('share'),
                  ),
                  if (widget.onDelete != null)
                    _Action(key: const Key('photo-delete'), icon: VIcons.trash, label: context.t('conversation.deleteMessage'), onTap: _delete),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The whole photo: the file just sent, or the network copy with a loader and a retry.
  Widget _photo(BuildContext context) {
    final b = widget.bubble;
    final px = (MediaQuery.sizeOf(context).width * 2 * MediaQuery.devicePixelRatioOf(context)).round();
    if (b.localPath case final path?) {
      return Image.file(File(path), fit: BoxFit.contain, cacheWidth: px, errorBuilder: (_, _, _) => _broken(context));
    }
    final url = b.imageUrl;
    if (url == null) return _broken(context);
    return Image.network(
      url,
      key: ValueKey('photo-$_attempt'),
      fit: BoxFit.contain,
      cacheWidth: px,
      loadingBuilder: (_, child, progress) => progress == null ? child : const VibraLoader(onBrand: true),
      errorBuilder: (_, _, _) => _broken(context, retry: true),
    );
  }

  Widget _broken(BuildContext context, {bool retry = false}) {
    final c = context.colors;
    return Column(
      key: const Key('photo-broken'),
      mainAxisSize: MainAxisSize.min,
      children: [
        VIcon(VIcons.image, size: 40, color: c.onPrimary.withValues(alpha: .6)),
        const SizedBox(height: 10),
        Text(context.t('conversation.photo.loadError'), style: VibraType.body.copyWith(color: c.onPrimary)),
        if (retry) ...[
          const SizedBox(height: 12),
          GestureDetector(
            key: const Key('photo-retry'),
            onTap: () {
              PaintingBinding.instance.imageCache.evict(NetworkImage(b.imageUrl!));
              ui.update(() => _attempt++);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(color: AppColors.photoCounterBg, borderRadius: BorderRadius.circular(20)),
              child: Text(context.t('common.retry'), style: VibraType.bodyStrong.copyWith(color: c.onPrimary)),
            ),
          ),
        ],
      ],
    );
  }

  Bubble get b => widget.bubble;
}

/// A bar over the photo, faded with a soft shade so white text reads on any photo.
class _Bar extends StatelessWidget {
  const _Bar({required this.visible, required this.top, required this.child});
  final bool visible;
  final bool top;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shade = AppColors.photoViewerBg.withValues(alpha: .55);
    return Positioned(
      left: 0,
      right: 0,
      top: top ? 0 : null,
      bottom: top ? null : 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: VibraMotion.fast,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: top ? Alignment.topCenter : Alignment.bottomCenter,
                end: top ? Alignment.bottomCenter : Alignment.topCenter,
                colors: [shade, shade.withValues(alpha: 0)],
              ),
            ),
            child: SafeArea(
              top: top,
              bottom: !top,
              child: Padding(padding: EdgeInsets.fromLTRB(12, top ? 8 : 18, 12, top ? 18 : 10), child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.label, required this.onTap});
  final VIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.photoCounterBg, shape: BoxShape.circle),
        child: VIcon(icon, size: 20, color: context.colors.onPrimary),
      ),
    ),
  );
}

/// An icon with its name under it.
class _Action extends StatelessWidget {
  const _Action({super.key, required this.icon, required this.label, required this.onTap, this.busy = false});
  final VIconData icon;
  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: busy ? null : onTap,
        child: SizedBox(
          width: 72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.photoCounterBg, shape: BoxShape.circle),
                child: busy ? const VibraLoader(size: 20, onBrand: true) : VIcon(icon, size: 22, color: c.onPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VibraType.caption.copyWith(color: c.onPrimary, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
