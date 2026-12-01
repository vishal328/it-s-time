// S10 · Post (prototype `post`): the sub-header and the post. Comments come with E-05.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../data/posts_controller.dart';
import 'post_card.dart';

class PostDetailScreen extends ConsumerWidget {
  const PostDetailScreen({super.key, required this.postId});
  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(postProvider(postId));
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('post.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: switch (async) {
                AsyncData(:final value) => ListView(
                  padding: const EdgeInsets.only(bottom: 20),
                  children: [PostCard(post: value, openable: false, onDeleted: () => Navigator.of(context).maybePop())],
                ),
                AsyncError() => Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    context.t('post.gone'),
                    key: const Key('post-gone'),
                    textAlign: TextAlign.center,
                    style: VibraType.body.copyWith(color: c.muted),
                  ),
                ),
                _ => const Center(child: VibraLoader()),
              },
            ),
          ],
        ),
      ),
    );
  }
}
