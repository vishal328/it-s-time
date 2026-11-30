// Sub-page header (.sub): round back button (42 px .rb), title 20/800 and an optional text action on
// the right (.link, primary 15/800), e.g. Avatar Studio's Save.
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'vibra_icons.dart';
import 'vibra_loader.dart';

class VibraSubHeader extends StatelessWidget {
  const VibraSubHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.actionLabel,
    this.onAction,
    this.busy = false,
    this.trailing,
    this.bottomPadding = 12,
  });

  final String title;
  final VoidCallback onBack;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Shows VibraDots in place of the action while it runs.
  final bool busy;

  /// Anything else on the right (onboarding's "2/4").
  final Widget? trailing;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPadding),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.t('common.back'),
            child: GestureDetector(
              onTap: onBack,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: c.card,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: c.shadow.withValues(alpha: .08), blurRadius: 10, offset: const Offset(0, 2))],
                ),
                alignment: Alignment.center,
                child: VIcon(VIcons.back, color: c.ink, size: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: VibraType.titleSmall.copyWith(color: c.ink))),
          ?trailing,
          if (actionLabel != null)
            busy
                ? Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: VibraDots(dotSize: 6, color: c.primary))
                : Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: onAction,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        child: Text(actionLabel!, style: VibraType.bodyStrong.copyWith(color: c.primary, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
        ],
      ),
    );
  }
}
