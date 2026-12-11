// R-02: "Today's picks" over the Discover list: one slim row (the title, up to 5 faces in a small stack,
// a chevron) that opens a sheet of the people who share your tags (face with the live online dot, name,
// tags in common), each opening their profile. Hidden while it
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
import '../../../core/ui/pressable.dart';
import '../../../core/ui/vibra_sheet.dart';

class TodayPicks extends ConsumerWidget {
  const TodayPicks({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = ref.watch(dailyPicksProvider).value ?? const <DiscoverPerson>[];
    if (picks.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    // One slim row: the title, their faces in a small stack, and a chevron; the people open in a sheet.
    const face = 34.0, step = 22.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Semantics(
        button: true,
        label: '${context.t('picks.title')}, ${picks.length}',
        excludeSemantics: true,
        child: Pressable.row(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
            ),
            child: Material(
              color: c.card,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                key: const Key('today-picks'),
                borderRadius: BorderRadius.circular(18),
                onTap: () => _open(context, picks),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
                        child: VIcon(VIcons.sparkle, size: 17, color: c.onPrimary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.t('picks.title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VibraType.button.copyWith(color: c.ink),
                        ),
                      ),
                      SizedBox(
                        width: face + step * (picks.length - 1),
                        height: face,
                        child: Stack(
                          children: [
                            for (final (i, p) in picks.indexed)
                              PositionedDirectional(
                                start: step * i,
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: c.card, width: 2),
                                  ),
                                  child: VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: face - 4),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      VIcon(VIcons.chev, size: 22, color: c.subtle),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The picks, one row each (face with the online dot, name, tags in common); a row opens the profile.
  static Future<void> _open(BuildContext context, List<DiscoverPerson> picks) {
    final c = context.colors;
    return showVibraSheet<void>(
      context,
      title: context.t('picks.title'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(sheet.t('picks.subtitle'), style: VibraType.bodySmall.copyWith(color: c.muted)),
          ),
          for (final p in picks) _Pick(person: p),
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
    final name = p.displayName ?? p.handle ?? '';
    final n = p.commonTagCount;
    return Semantics(
      button: true,
      label: name,
      child: Pressable.row(
        child: InkWell(
          key: Key('pick-${p.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push('/users/${p.id}?via=discover');
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 48, online: online),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VibraType.bodyStrong.copyWith(color: c.ink),
                      ),
                      if (n > 0)
                        Text(
                          n == 1 ? context.t('picks.tagOne') : context.t('picks.tags', {'n': '$n'}),
                          maxLines: 1,
                          style: VibraType.caption.copyWith(color: AppColors.commonCardText, fontWeight: FontWeight.w800),
                        ),
                    ],
                  ),
                ),
                VIcon(VIcons.chev, size: 22, color: c.subtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
