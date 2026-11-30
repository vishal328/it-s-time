// Text input (.input): 52 px tall, radius 16, card background, 1.5 px line border (primary when
// focused), 16 px side padding, 15 px text. Optional label above (label.lb: 13/800 uppercase muted).
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

class VibraFieldLabel extends StatelessWidget {
  const VibraFieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(text.toUpperCase(), style: VibraType.fieldLabel.copyWith(color: context.colors.muted)),
  );
}

class VibraTextField extends StatelessWidget {
  const VibraTextField({
    super.key,
    this.controller,
    this.hint,
    this.onChanged,
    this.maxLength,
    this.textInputAction,
    this.onSubmitted,
    this.keyboardType,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    return SizedBox(
      height: 52,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        autofocus: autofocus,
        maxLength: maxLength,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        keyboardType: keyboardType,
        style: VibraType.body.copyWith(color: c.ink, fontWeight: FontWeight.w400),
        cursorColor: c.primary,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: VibraType.body.copyWith(color: c.muted, fontWeight: FontWeight.w400),
          filled: true,
          fillColor: c.card,
          counterText: '',
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          enabledBorder: border(c.line),
          focusedBorder: border(c.primary),
          border: border(c.line),
        ),
      ),
    );
  }
}

/// A field that opens a picker (date of birth): looks like VibraTextField, shows [value] or [hint].
class VibraPickerField extends StatelessWidget {
  const VibraPickerField({super.key, required this.value, required this.hint, required this.onTap});
  final String? value;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: value ?? hint,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.line, width: 1.5),
          ),
          child: Text(
            value ?? hint,
            style: VibraType.body.copyWith(color: value == null ? c.muted : c.ink, fontWeight: FontWeight.w400),
          ),
        ),
      ),
    );
  }
}

/// Multi-line input (.input textarea, 3 rows) with a character counter.
class VibraTextArea extends StatelessWidget {
  const VibraTextArea({super.key, required this.controller, this.maxLength, this.hint});
  final TextEditingController controller;
  final int? maxLength;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    return TextField(
      controller: controller,
      minLines: 3,
      maxLines: 6,
      maxLength: maxLength,
      style: VibraType.body.copyWith(color: c.ink, fontWeight: FontWeight.w400),
      cursorColor: c.primary,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: c.card,
        counterStyle: VibraType.caption.copyWith(color: c.muted),
        contentPadding: const EdgeInsets.all(16),
        enabledBorder: border(c.line),
        focusedBorder: border(c.primary),
        border: border(c.line),
      ),
    );
  }
}
