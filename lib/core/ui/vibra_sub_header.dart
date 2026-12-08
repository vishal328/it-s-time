// Sub-page header (.sub): round back button (42 px .rb), title 20/800 and an optional text action on
// the right (.link, primary 15/800), e.g. Avatar Studio's Save. When the page's list scrolls under it,
// a hairline appears along its bottom edge (as an app bar's "scrolled under" state).
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'vibra_icons.dart';
import 'ui_state.dart';
import 'vibra_loader.dart';

class VibraSubHeader extends StatefulWidget {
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
  State<VibraSubHeader> createState() => _VibraSubHeaderState();
}

class _VibraSubHeaderState extends State<VibraSubHeader> with UiStateMixin {
  ScrollNotificationObserverState? _observer;
  bool _scrolled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context);
    _observer?.addListener(_onScroll);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    // The page's own vertical list (not chip rows or a list inside a card).
    if (n.depth != 0 || n.metrics.axis != Axis.vertical || n is! ScrollUpdateNotification) return;
    final scrolled = n.metrics.pixels > 0;
    if (scrolled != _scrolled) ui.update(() => _scrolled = scrolled);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = widget;
    final onBack = w.onBack, title = w.title, trailing = w.trailing, busy = w.busy, onAction = w.onAction;
    final actionLabel = w.actionLabel;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: _scrolled ? c.line : c.line.withValues(alpha: 0))),
      ),
      padding: EdgeInsets.fromLTRB(16, 4, 16, w.bottomPadding),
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
          Expanded(
            child: Text(title, style: VibraType.titleSmall.copyWith(color: c.ink)),
          ),
          ?trailing,
          if (actionLabel != null)
            busy
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: VibraDots(dotSize: 6, color: c.primary),
                  )
                : Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: onAction,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        child: Text(
                          actionLabel,
                          style: VibraType.bodyStrong.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
        ],
      ),
    );
  }
}
