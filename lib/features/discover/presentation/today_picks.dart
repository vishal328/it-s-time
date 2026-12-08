// R-02: "Today's picks" over the Discover list: a card with up to 5 people who share your tags (avatar
// with the live online dot, first name, shared tags), each opening their profile. Hidden while it
// loads, when there are none, and on an error: the list below is the screen; this is a bonus.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/picks_controller.dart';

class TodayPicks extends ConsumerWidget {
  const TodayPicks({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = ref.watch(dailyPicksProvider).value ?? const <DiscoverPerson>[];
    if (picks.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    return Container(
      key: const Key('today-picks'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
                child: VIcon(VIcons.sparkle, size: 16, color: c.onPrimary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('picks.title'), style: VibraType.button.copyWith(color: c.ink)),
                    Text(
                      context.t('picks.subtitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VibraType.caption.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              // Five fit across a phone; fewer spread out evenly, more never happen (server cap).
              final width = (box.maxWidth / 5).clamp(56.0, 84.0);
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final p in picks)
                      SizedBox(
                        width: width,
                        child: _Pick(person: p),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Pick extends ConsumerWidget {
  const _Pick({required this.person});
  final DiscoverPerson person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = person;
    final online = ref.watch(isOnlineProvider(p.id));
    final name = (p.displayName ?? p.handle ?? '').split(' ').first;
    final n = p.commonTagCount;
    return Semantics(
      button: true,
      label: name,
      child: InkWell(
        key: Key('pick-${p.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/users/${p.id}?via=discover'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            children: [
              VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 52, online: online),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VibraType.caption.copyWith(color: c.ink, fontWeight: FontWeight.w700),
              ),
              if (n > 0)
                Text(
                  n == 1 ? context.t('picks.tagOne') : context.t('picks.tags', {'n': '$n'}),
                  maxLines: 1,
                  style: VibraType.micro.copyWith(color: AppColors.commonCardText, fontWeight: FontWeight.w800),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
