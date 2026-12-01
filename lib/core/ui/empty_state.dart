// EmptyState(id): the brand illustration (assets/empty/empty-<id>.svg) at 160x140 with the title and
// body from the strings (empty.<id>.title / empty.<id>.body).
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

abstract final class EmptyStateIds {
  static const all = [
    'discover-none',
    'match-none',
    'feed-none',
    'myposts-none',
    'chats-none',
    'requests-none',
    'followers-none',
    'notifications-none',
    'gifts-none',
    'blocked-none',
  ];
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.id, {super.key, this.action, this.onDark = false, this.textId});

  final String id;

  /// Other words under the same picture (`empty.<textId>.title` and `.body`).
  final String? textId;

  /// Optional button under the text (e.g. "Clear filter").
  final Widget? action;

  /// For dark backgrounds (match-none sits on the dark Match screen).
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset('assets/empty/empty-$id.svg', width: 160, height: 140, excludeFromSemantics: true),
          const SizedBox(height: 16),
          Text(
            context.t('empty.${textId ?? id}.title'),
            textAlign: TextAlign.center,
            style: VibraType.headline.copyWith(color: onDark ? c.onPrimary : c.ink),
          ),
          const SizedBox(height: 6),
          Text(
            context.t('empty.${textId ?? id}.body'),
            textAlign: TextAlign.center,
            style: VibraType.bodySmall.copyWith(color: onDark ? c.onPrimary.withValues(alpha: .75) : c.muted),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
