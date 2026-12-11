// Search bar (.search): 48 px, white, 16 px radius, 1.5 px line border, a search icon and the field.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'vibra_icons.dart';

class VibraSearchField extends StatelessWidget {
  const VibraSearchField({super.key, required this.hint, required this.onChanged, this.controller, this.autofocus = false});
  final String hint;

  /// Opens the keyboard when shown (a search screen).
  final bool autofocus;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line, width: 1.5),
      ),
      child: Row(
        children: [
          VIcon(VIcons.search, size: 18, color: c.muted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: VibraType.body.copyWith(color: c.ink),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: VibraType.body.copyWith(color: c.subtle),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
