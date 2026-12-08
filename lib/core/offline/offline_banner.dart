// "You're offline": a slim strip under the status bar while the API cannot be reached (signed in only).
// It pushes every screen down by its height (the top inset grows), so it never covers a title or a
// button.
// Saved chats, feeds, Discover and notifications still show; messages wait in the outbox.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session.dart';
import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import '../ui/icon_text.dart';
import '../ui/vibra_icons.dart';
import 'network_status.dart';

class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key, required this.child});
  final Widget child;

  static const height = 30.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = !ref.watch(networkStatusProvider) && ref.watch(sessionProvider.select((s) => s.user != null));
    final c = context.colors;
    final mq = MediaQuery.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: offline ? 1 : 0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final extra = height * t;
        return Stack(
          children: [
            MediaQuery(
              data: mq.copyWith(
                padding: mq.padding.copyWith(top: mq.padding.top + extra),
                viewPadding: mq.viewPadding.copyWith(top: mq.viewPadding.top + extra),
              ),
              child: child,
            ),
            if (t > 0)
              Positioned(
                top: mq.padding.top,
                left: 0,
                right: 0,
                height: extra,
                child: IgnorePointer(
                  child: ClipRect(
                    child: Material(
                      color: c.toast,
                      child: Semantics(
                        liveRegion: true,
                        child: OverflowBox(
                          key: const Key('offline-banner'),
                          minHeight: height,
                          maxHeight: height,
                          alignment: Alignment.bottomCenter,
                          child: Center(
                            child: Opacity(
                              opacity: t,
                              child: IconText(
                                VIcons.cloudOff,
                                context.t('offline.banner'),
                                style: VibraType.caption.copyWith(color: c.onPrimary, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
