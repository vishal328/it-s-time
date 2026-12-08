// Buttons from the prototype (.btn): 52 px tall, 16 px radius, 800 weight; .sm is 38 px / 12 px radius.
// Variants: primary, gradient (.grad), ghost (lavender), white (outlined), dark, glass (white 20 % on
// the gradient, as Welcome's email button), danger (Delete account) and whiteDanger (Log out). Pressed: scale .98.
// Disabled: 40 % opacity. While loading, VibraDots replace the label.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'vibra_loader.dart';
import 'ui_state.dart';

enum VibraButtonVariant { primary, gradient, ghost, white, dark, glass, danger, whiteDanger }

class VibraButton extends StatefulWidget {
  const VibraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = VibraButtonVariant.primary,
    this.small = false,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final VibraButtonVariant variant;
  final bool small;
  final Widget? icon;
  final bool loading;

  /// Full width (the prototype's default); small buttons hug their content.
  final bool expand;

  @override
  State<VibraButton> createState() => _VibraButtonState();
}

class _VibraButtonState extends State<VibraButton> with UiStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = widget.onPressed != null && !widget.loading;
    final (Color? bg, Gradient? gradient, Color fg, Border? border) = switch (widget.variant) {
      VibraButtonVariant.primary => (c.primary, null, c.onPrimary, null),
      VibraButtonVariant.gradient => (null, AppColors.gradient, c.onPrimary, null),
      VibraButtonVariant.ghost => (c.lav2, null, c.primary, null),
      VibraButtonVariant.white => (c.card, null, c.ink, Border.all(color: c.line, width: 1.5)),
      VibraButtonVariant.dark => (c.toast, null, c.onPrimary, null),
      VibraButtonVariant.glass => (c.onPrimary.withValues(alpha: .2), null, c.onPrimary, null),
      VibraButtonVariant.danger => (c.danger, null, c.onPrimary, null),
      VibraButtonVariant.whiteDanger => (c.card, null, c.danger, Border.all(color: c.line, width: 1.5)),
    };
    final height = widget.small ? 38.0 : 52.0;
    final radius = BorderRadius.circular(widget.small ? 12 : 16);
    final style = (widget.small ? VibraType.label.copyWith(fontWeight: FontWeight.w800) : VibraType.button).copyWith(color: fg);

    final content = widget.loading
        ? VibraDots(dotSize: 7, color: fg)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                IconTheme(
                  data: IconThemeData(color: fg, size: 20),
                  child: widget.icon!,
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(widget.label, style: style, overflow: TextOverflow.ellipsis),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.loading ? widget.label : null,
      child: Opacity(
        opacity: widget.onPressed == null ? .4 : 1,
        child: AnimatedScale(
          scale: _pressed ? .98 : 1,
          duration: const Duration(milliseconds: 150),
          child: GestureDetector(
            onTapDown: enabled ? (_) => ui.update(() => _pressed = true) : null,
            onTapUp: enabled ? (_) => ui.update(() => _pressed = false) : null,
            onTapCancel: enabled ? () => ui.update(() => _pressed = false) : null,
            onTap: enabled ? widget.onPressed : null,
            child: Container(
              height: height,
              width: widget.expand && !widget.small ? double.infinity : null,
              padding: EdgeInsets.symmetric(horizontal: widget.small ? 16 : 20),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: bg, gradient: gradient, borderRadius: radius, border: border),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
