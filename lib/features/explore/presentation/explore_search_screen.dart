// Explore search (from the search button on Explore): type to find hashtags (with or without "#") and
// people (by @handle or name). Before typing, the trending hashtags. A hashtag opens its posts; a
// person opens their profile.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/verified_badge.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_round_button.dart';
import '../../../core/ui/vibra_search_field.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/posts_controller.dart';
import '../data/search_controller.dart';
import 'post_card.dart';

const exploreSearchRoute = '/search';

/// "12 posts" / "1 post".
String postsCount(BuildContext context, int n) => n == 1 ? context.t('search.postOne') : context.t('search.posts', {'n': '$n'});

class ExploreSearchScreen extends ConsumerWidget {
  const ExploreSearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = ref.watch(exploreSearchProvider);
    final Widget body;
    if (s.query.isEmpty || s.query == '#' || s.query == '@') {
      body = const _Trending();
    } else if (s.failed) {
      body = Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Text(
              context.t('search.error'),
              textAlign: TextAlign.center,
              style: VibraType.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: 12),
            VibraButton(
              key: const Key('search-retry'),
              label: context.t('common.retry'),
              variant: VibraButtonVariant.ghost,
              expand: false,
              onPressed: () => ref.read(exploreSearchProvider.notifier).retry(),
            ),
          ],
        ),
      );
    } else if (s.results == null) {
      body = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: VibraLoader()),
      );
    } else if (s.results!.hashtags.isEmpty && s.results!.people.isEmpty) {
      body = const EmptyState('discover-none', key: Key('search-empty'), textId: 'search-none');
    } else {
      body = _Results(results: s.results!);
    }
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
              child: Row(
                children: [
                  VibraRoundButton(icon: VIcons.back, label: context.t('common.back'), onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 10),
                  Expanded(
                    child: VibraSearchField(
                      key: const Key('explore-search-field'),
                      hint: context.t('search.hint'),
                      autofocus: true,
                      onChanged: ref.read(exploreSearchProvider.notifier).type,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: 32),
                children: [body],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
    child: Text(title, style: VibraType.label.copyWith(color: context.colors.muted)),
  );
}

/// Before typing: the trending hashtags as chips.
class _Trending extends ConsumerWidget {
  const _Trending();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(trendingHashtagsProvider).value ?? const <HashtagCount>[];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Section(context.t('search.trending')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in items)
                VibraChip(key: Key('search-trending-${t.tag}'), label: '#${t.tag}', onTap: () => context.push(hashtagRoute(t.tag))),
            ],
          ),
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.results});
  final SearchResults results;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (results.hashtags.isNotEmpty) ...[
          _Section(context.t('search.hashtags')),
          for (final t in results.hashtags)
            InkWell(
              key: Key('search-tag-${t.tag}'),
              onTap: () => context.push(hashtagRoute(t.tag)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.lav, borderRadius: BorderRadius.circular(14)),
                      child: Text('#', style: VibraType.headline.copyWith(color: c.primary)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#${t.tag}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: VibraType.button.copyWith(color: c.ink),
                          ),
                          Text(postsCount(context, t.posts), style: VibraType.bodySmall.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (results.people.isNotEmpty) ...[
          _Section(context.t('search.people')),
          for (final p in results.people)
            InkWell(
              key: Key('search-person-${p.id}'),
              onTap: () => context.push('/users/${p.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 44),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  p.displayName ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: VibraType.button.copyWith(color: c.ink),
                                ),
                              ),
                              if (p.verified) ...[const SizedBox(width: 5), const VerifiedBadge(size: 15)],
                              if (p.flag != null) ...[const SizedBox(width: 6), Text(p.flag!, style: VibraType.bodySmall)],
                            ],
                          ),
                          if (p.handle != null) Text('@${p.handle}', style: VibraType.bodySmall.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                    if (p.following) Text(context.t('search.following'), style: VibraType.caption.copyWith(color: c.muted)),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
