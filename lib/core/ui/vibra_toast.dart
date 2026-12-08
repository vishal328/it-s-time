// Toast (#toast): dark pill near the top (56 px), 14/700 white text, slides and fades in, gone after
// 1.8 s. One at a time: a new toast replaces the current one.
import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'icon_text.dart';
import 'vibra_icons.dart';

abstract final class VibraToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static const duration = Duration(milliseconds: 1800);

  /// [icon]: shown before the text (where the prototype had an emoji).
  static void show(BuildContext context, String message, {VIconData? icon}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    hide();
    _entry = OverlayEntry(
      builder: (_) => _ToastView(message: message, icon: icon),
    );
    overlay.insert(_entry!);
    _timer = Timer(duration, hide);
  }

  static void hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

class _ToastView extends StatelessWidget {
  const _ToastView({required this.message, this.icon});
  final String message;
  final VIconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = MediaQuery.paddingOf(context).top + 12;
    return Positioned(
      top: top,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 250),
          builder: (_, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, -20 * (1 - t)), child: child),
          ),
          // The root overlay has no Material above it: without this the text gets Flutter's fallback
          // style (yellow, double underline).
          child: Material(
            type: MaterialType.transparency,
            child: Center(
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(color: c.toast, borderRadius: BorderRadius.circular(14)),
                  child: icon == null
                      ? Text(message, style: VibraType.label.copyWith(color: c.onPrimary))
                      : IconText(icon!, message, style: VibraType.label.copyWith(color: c.onPrimary)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
