// S20 · Achievements (prototype `achievements`): the gradient card "N of 8 unlocked" with its bar,
// then the badges two by two: the badge (ach-<code>.svg when earned, ach-<code>-locked.svg until
// then), the name, and "✅ Unlocked" or what to do (with progress when it takes more than one).
// Unlocks live on the server (they survive a reinstall); the app only shows them.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/ui/icon_text.dart';
import '../../core/ui/vibra_icons.dart';

const achievementsRoute = '/profile/achievements';

/// Your badges, loaded each time S20 or the profile row shows.
final achievementsProvider = FutureProvider.autoDispose<MyAchievements>((ref) async {
  try {
    return (await ref.read(apiProvider).achievements.getMyAchievements()).data!;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(achievementsProvider);
    final s = async.value;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('achievements.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: s == null
                  ? Center(
                      child: async.hasError
                          ? Text(context.t('achievements.loadError'), style: VibraType.body.copyWith(color: c.muted))
                          : const VibraLoader(),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.refresh(achievementsProvider.future),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                        children: [
                          // The gradient summary card.
                          Container(
                            key: const Key('achievements-summary'),
                            padding: const EdgeInsets.all(18),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(kVibraRadius)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.t('achievements.count', {'n': '${s.unlocked}', 'total': '${s.total}'}),
                                  style: VibraType.headline.copyWith(color: c.onPrimary),
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    height: 8,
                                    color: AppColors.achievementTrack,
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: s.total == 0 ? 0 : s.unlocked / s.total,
                                      child: Container(color: c.onPrimary),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GridView.count(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: .95,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [for (final a in s.items) _Badge(a)],
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One badge. Unlocked: its art in colour, name, what earned it, and a green "Unlocked" at the foot.
/// Locked: grey art on a softer card, but the words stay fully readable (the old 50% fade made them
/// hard to read), with progress as "3/20" and a bar when the badge counts something.
class _Badge extends StatelessWidget {
  const _Badge(this.a);
  final MyAchievementsItemsItem a;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final counting = !a.unlocked && a.threshold > 1;
    return VibraCard(
      key: Key('badge-${a.code}'),
      color: a.unlocked ? null : c.cardAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            'assets/achievements/ach-${a.code}${a.unlocked ? '' : '-locked'}.svg',
            key: Key('badge-art-${a.code}-${a.unlocked ? 'on' : 'off'}'),
            width: 44,
            height: 44,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 8),
          Text(
            a.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VibraType.label.copyWith(color: a.unlocked ? c.ink : c.muted),
          ),
          const SizedBox(height: 2),
          Text(
            a.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: VibraType.caption.copyWith(color: c.muted),
          ),
          const Spacer(),
          if (a.unlocked)
            IconText(
              VIcons.check,
              context.t('achievements.unlocked'),
              style: VibraType.caption.copyWith(color: AppColors.onlineText, fontWeight: FontWeight.w800),
              iconColor: AppColors.onlineText,
            )
          else if (counting) ...[
            Text(
              '${a.progress}/${a.threshold}',
              key: Key('badge-progress-${a.code}'),
              style: VibraType.caption.copyWith(color: c.primary, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            // Drawn like the summary bar above (no Material progress widgets in the app).
            ClipRRect(
              key: Key('badge-bar-${a.code}'),
              borderRadius: BorderRadius.circular(3),
              child: Container(
                height: 5,
                color: c.line,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: a.threshold == 0 ? 0 : (a.progress / a.threshold).clamp(0.0, 1.0),
                  child: Container(color: c.primary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
