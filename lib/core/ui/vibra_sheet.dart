// Bottom sheet (.sheet): 28 px top radius, grab handle 40x5, 20 px side padding, title 20/800; option
// rows (.opt-row) with a hairline divider. Scrim rgba(20,10,40,.45). On iPhone the sheet is Liquid Glass
// (frosted, the screen behind faintly showing through), mostly opaque so its text stays easy to read.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'liquid_glass.dart';
import '../theme/vibra_motion.dart';

/// [scrollable] false: [builder] scrolls its own content (e.g. a pinned footer, S06's filter sheet);
/// it gets the space left under the grab handle and title.
Future<T?> showVibraSheet<T>(BuildContext context, {String? title, required WidgetBuilder builder, bool scrollable = true}) {
  final c = context.colors;
  final glass = isApple(context);
  const top = BorderRadius.vertical(top: Radius.circular(28));
  Widget surface(Widget child) =>
      glass ? LiquidGlass(borderRadius: top, tint: .84, blur: 30, fallback: const BoxDecoration(), child: child) : child;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: glass ? Colors.transparent : c.card,
    elevation: glass ? 0 : null,
    barrierColor: c.scrim,
    // Rises with a gentle stop and drops away quickly (the app's enter and exit curves).
    sheetAnimationStyle: VibraMotion.reduced(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: VibraMotion.slow,
            reverseDuration: Duration(milliseconds: 220),
            curve: VibraMotion.enter,
            reverseCurve: VibraMotion.exit,
          ),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .86),
    builder: (ctx) {
      final head = [
        Center(
          child: Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(color: c.grab, borderRadius: BorderRadius.circular(3)),
          ),
        ),
        if (title != null) ...[Text(title, style: VibraType.titleSmall.copyWith(color: c.ink)), const SizedBox(height: 4)],
      ];
      if (!scrollable) {
        return surface(
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...head,
                  Flexible(child: builder(ctx)),
                ],
              ),
            ),
          ),
        );
      }
      return surface(
        SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...head, builder(ctx)],
            ),
          ),
        ),
      );
    },
  );
}

/// Centered modal (.center-modal .sheet): 26 px radius, 30 px from the screen edges, no grab handle,
/// pops in. Tapping the scrim closes it.
Future<T?> showVibraCenterModal<T>(BuildContext context, {required WidgetBuilder builder}) {
  final c = context.colors;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: c.scrim,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, _, _) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Material(
            color: c.card,
            borderRadius: BorderRadius.circular(26),
            child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 30), child: builder(ctx)),
          ),
        ),
      ),
    ),
    transitionBuilder: (_, a, _, child) {
      final curve = CurvedAnimation(parent: a, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curve,
        child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(curve), child: child),
      );
    },
  );
}

class VibraSheetOption extends StatelessWidget {
  const VibraSheetOption({super.key, required this.label, this.trailing, this.danger = false, required this.onTap});
  final String label;
  final Widget? trailing;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.cardAlt)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: VibraType.bodyStrong.copyWith(color: danger ? c.danger : c.ink)),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
