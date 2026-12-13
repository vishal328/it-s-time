import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/export/app_utils_exports.dart';

/// Form pieces shared by New reminder, New task and later editors.

/// Header "Save": height 44, padding 0 16, radius 14, primary, 15/700.
/// Disabled: surface2 with faint text.
class SaveTextButton extends StatelessWidget {
  const SaveTextButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onTap != null;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? t.primary : t.surface2,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(
              label,
              style: ts(15, FontWeight.w700, enabled ? t.onPrimary : t.faint),
            ),
          ),
        ),
      ),
    );
  }
}

/// Field label 14/700 above [child].
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.gap = 8,
  });

  final String label;
  final Widget child;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: [
      Text(label, style: ts(14, FontWeight.w700, context.tokens.text)),
      child,
    ],
  );
}

/// Text box, radius 14, inputBg: one line is 52 high with 16/500 text and
/// a 2px primary border while focused; [lines] > 1 is a 16/400 text area
/// (padding 12 14, line height 1.5).
class FormInput extends StatelessWidget {
  const FormInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.lines = 1,
    this.autofocus = false,
    this.maxLength,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final int lines;
  final bool autofocus;

  /// Characters allowed (no counter shown).
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final single = lines == 1;
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      onChanged: onChanged,
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
      ],
      minLines: lines,
      maxLines: single ? 1 : lines + 2,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: single ? TextInputAction.next : TextInputAction.newline,
      style: single
          ? ts(16, FontWeight.w500, t.text)
          : ts(16, FontWeight.w400, t.text, height: 1.5),
      decoration: InputDecoration(
        filled: true,
        fillColor: t.inputBg,
        isDense: true,
        contentPadding: single
            ? const EdgeInsets.symmetric(horizontal: 14, vertical: 14)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: border(t.border, 1),
        focusedBorder: border(t.primary, 2),
      ),
    );
    return single ? SizedBox(height: 52, child: field) : field;
  }
}

/// Date or time card: padding 12, IconTile 40 (radius 13), gap 12, label
/// 12/600 muted, value 16/700.
class PickerCard extends StatelessWidget {
  const PickerCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AppCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconTile(icon: icon, size: 40, radius: 13),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: ts(12, FontWeight.w600, t.muted)),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(16, FontWeight.w700, t.text),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Delete reminder" / "Delete task": `trash` and danger text, height 48.
class DangerTextButton extends StatelessWidget {
  const DangerTextButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon('trash', size: 20, color: t.danger),
                const SizedBox(width: 8),
                Text(label, style: ts(16, FontWeight.w700, t.danger)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Settings row in an [AppCard]: padding 12 16, min height 56, IconTile 36
/// (radius 11), gap 14, label 16/600, value 15 muted, `chev` 18 faint.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.trailing,
  });

  final String icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  /// In place of the value and chevron, e.g. an [AppSwitch].
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 14,
        children: [
          IconTile(icon: icon, size: 36, radius: 11, iconSize: 18),
          if (trailing != null) ...[
            Expanded(
              child: Text(label, style: ts(16, FontWeight.w600, t.text)),
            ),
            trailing!,
          ] else ...[
            // The label keeps its width; a long value (a song name) gets
            // what's left and ends in "…".
            Text(label, style: ts(16, FontWeight.w600, t.text)),
            Expanded(
              child: Row(
                spacing: 4,
                children: [
                  Expanded(
                    child: Text(
                      value ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: ts(15, FontWeight.w400, t.muted),
                    ),
                  ),
                  AppIcon('chev', size: 18, color: t.faint),
                ],
              ),
            ),
          ],
        ],
      ),
    );
    if (trailing != null) return row;
    return Semantics(
      button: true,
      label: value == null ? label : '$label, $value',
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// Bottom sheet with one row per option; returns the chosen index.
Future<int?> showOptionsSheet(
  BuildContext context, {
  required String title,
  required List<String> options,
  int? selected,
}) {
  final t = context.tokens;
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: t.surface,
    barrierColor: t.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(title, style: ts(18, FontWeight.w700, t.text)),
            ),
            for (var i = 0; i < options.length; i++)
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.pop(context, i),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          options[i],
                          style: ts(16, FontWeight.w600, t.text),
                        ),
                      ),
                      if (i == selected)
                        AppIcon('check', size: 20, color: t.primary),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Switch: 50x30, radius 15, primary when on (switchOff otherwise), white
/// 24 knob with a soft shadow, 3 px inset.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;

  /// Null disables the switch.
  final ValueChanged<bool>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final onChanged = this.onChanged;
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 50,
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? t.primary : t.switchOff,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x40000000),
                  offset: Offset(0, 1),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
