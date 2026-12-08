// tagsSection() from the prototype: the person's tags grouped by category (.tcat: 13/800 muted
// header, tags 6 px apart). On your own profile a private category that is not shown says
// "🔒 Only you"; on someone else's, tags you share are filled (common).
import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../tags/data/tag_catalog_repository.dart';

class TagsSection extends StatelessWidget {
  const TagsSection({
    super.key,
    required this.catalog,
    required this.tagIds,
    this.isMe = false,
    this.privateVisible = const {},
    this.common = const {},
  });

  final TagCatalogData catalog;
  final List<int> tagIds;
  final bool isMe;

  /// Own profile: which private categories are shown to others.
  final Map<String, bool> privateVisible;

  /// Someone else's profile: tags you both have.
  final Set<int> common;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final mine = tagIds.toSet();
    final blocks = <Widget>[];
    for (final cat in catalog.categories) {
      final tags = cat.tags.where((t) => mine.contains(t.id)).toList();
      if (tags.isEmpty) continue;
      final onlyYou = isMe && cat.isPrivate && privateVisible[cat.key] != true;
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${cat.emoji} ${cat.name}',
                    style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w800),
                  ),
                  if (onlyYou) ...[
                    const SizedBox(width: 6),
                    VIcon(VIcons.lock, size: 12, color: c.privateLock),
                    const SizedBox(width: 3),
                    Text(
                      context.t('profile.onlyYou'),
                      style: VibraType.bodySmall.copyWith(color: c.privateLock, fontWeight: FontWeight.w800),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final t in tags) VibraTag(label: t.label, common: common.contains(t.id))],
              ),
            ],
          ),
        ),
      );
    }
    if (blocks.isEmpty) return Text(context.t('profile.noTags'), style: VibraType.body.copyWith(color: c.muted));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: blocks);
  }
}
