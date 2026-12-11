// H-06 announcements in the app. They arrive inside GET /me (no extra request). The top banner per slot
// shows at the top of Discover, Explore and the Chat list; the top launch popup opens once Home is up.
// Dismissals and "already shown" (for show-once items) are remembered in Drift per person; seen and
// tapped go through the H-05 batch (banner.seen / banner.tapped with announcementId).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/analytics/analytics.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/auth/session.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../profile/data/me_controller.dart';

typedef Announcement = MeAnnouncementsItem;

class AnnouncementsState {
  const AnnouncementsState({this.dismissed = const {}, this.shownBefore = const {}, this.shownNow = const {}});

  /// Dismissed for good.
  final Set<String> dismissed;

  /// Shown on an earlier launch (show-once items stay hidden).
  final Set<String> shownBefore;

  /// Shown this launch (they stay until the app restarts).
  final Set<String> shownNow;

  bool visible(Announcement a) =>
      !dismissed.contains(a.id) &&
      (a.frequency == MeAnnouncementsItemFrequency.everyLaunch || !shownBefore.contains(a.id) || shownNow.contains(a.id));

  AnnouncementsState copyWith({Set<String>? dismissed, Set<String>? shownBefore, Set<String>? shownNow}) => AnnouncementsState(
    dismissed: dismissed ?? this.dismissed,
    shownBefore: shownBefore ?? this.shownBefore,
    shownNow: shownNow ?? this.shownNow,
  );
}

class AnnouncementsController extends AsyncNotifier<AnnouncementsState> {
  String get _uid => ref.read(sessionProvider).user?.id ?? '';
  String get _dismissedKey => 'announce.dismissed.$_uid';
  String get _shownKey => 'announce.shown.$_uid';

  @override
  Future<AnnouncementsState> build() async {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    final db = ref.read(databaseProvider);
    Set<String> read(String? raw) => raw == null || raw.isEmpty ? {} : (jsonDecode(raw) as List).cast<String>().toSet();
    return AnnouncementsState(dismissed: read(await db.readSetting(_dismissedKey)), shownBefore: read(await db.readSetting(_shownKey)));
  }

  /// [a] came on screen: counted once per launch, remembered for show-once items.
  Future<void> seen(Announcement a) async {
    final s = state.value;
    if (s == null || s.shownNow.contains(a.id)) return;
    state = AsyncData(s.copyWith(shownNow: {...s.shownNow, a.id}));
    unawaited(ref.read(analyticsProvider).track('banner.seen', {'announcementId': a.id}));
    if (!s.shownBefore.contains(a.id)) {
      await ref.read(databaseProvider).writeSetting(_shownKey, jsonEncode([...s.shownBefore, a.id]));
    }
  }

  void tapped(Announcement a) => unawaited(ref.read(analyticsProvider).track('banner.tapped', {'announcementId': a.id}));

  Future<void> dismiss(Announcement a) async {
    final s = state.value;
    if (s == null) return;
    final dismissed = {...s.dismissed, a.id};
    state = AsyncData(s.copyWith(dismissed: dismissed));
    await ref.read(databaseProvider).writeSetting(_dismissedKey, jsonEncode(dismissed.toList()));
  }
}

final announcementsStateProvider = AsyncNotifierProvider<AnnouncementsController, AnnouncementsState>(AnnouncementsController.new);

/// The top visible announcement for [slot] (or the launch popup when [slot] is null).
final topAnnouncementProvider = Provider.family<Announcement?, MeAnnouncementsItemSlot?>((ref, slot) {
  final items = ref.watch(meProvider.select((m) => m.value?.me.announcements)) ?? const [];
  final state = ref.watch(announcementsStateProvider).value;
  if (state == null) return null;
  for (final a in items) {
    final matches = slot == null ? a.kind == MeAnnouncementsItemKind.popup : (a.kind == MeAnnouncementsItemKind.banner && a.slot == slot);
    if (matches && state.visible(a)) return a;
  }
  return null;
});

/// The card used by both the banner and the popup (prototype .card styles).
class _AnnouncementCard extends ConsumerWidget {
  const _AnnouncementCard({required this.a, this.onClose, this.onAction});
  final Announcement a;
  final VoidCallback? onClose;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (a.imageUrl != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                a.imageUrl!,
                height: 120,
                fit: BoxFit.cover,
                cacheHeight: (120 * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.title, style: VibraType.headline.copyWith(color: c.ink)),
                  const SizedBox(height: 2),
                  Text(a.body, style: VibraType.bodySmall.copyWith(color: c.muted)),
                ],
              ),
            ),
            if (onClose != null)
              Semantics(
                button: true,
                label: context.t('announcement.close'),
                child: GestureDetector(
                  key: Key('announcement-close-${a.id}'),
                  onTap: onClose,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: VIcon(VIcons.close, size: 18, color: c.subtle),
                  ),
                ),
              ),
          ],
        ),
        if (a.button != null && a.route != null) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: VibraButton(
              key: Key('announcement-action-${a.id}'),
              label: a.button!,
              variant: VibraButtonVariant.gradient,
              small: true,
              expand: false,
              onPressed: onAction,
            ),
          ),
        ],
      ],
    );
  }
}

/// The banner slot on Discover, Explore or the Chat list; nothing when there is none.
class AnnouncementBanner extends ConsumerWidget {
  const AnnouncementBanner(this.slot, {super.key});
  final MeAnnouncementsItemSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(topAnnouncementProvider(slot));
    if (a == null) return const SizedBox.shrink();
    final n = ref.read(announcementsStateProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(n.seen(a)));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: VibraCard(
        key: Key('announcement-${a.id}'),
        padding: const EdgeInsets.all(14),
        child: _AnnouncementCard(
          a: a,
          onClose: a.dismissible ? () => unawaited(n.dismiss(a)) : null,
          onAction: () {
            n.tapped(a);
            context.push(a.route!);
          },
        ),
      ),
    );
  }
}

/// Wraps Home: opens the top launch popup once per launch.
class AnnouncementPopupGate extends ConsumerStatefulWidget {
  const AnnouncementPopupGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AnnouncementPopupGate> createState() => _AnnouncementPopupGateState();
}

class _AnnouncementPopupGateState extends ConsumerState<AnnouncementPopupGate> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(topAnnouncementProvider(null));
    if (a != null && !_shown) {
      _shown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_show(a));
      });
    }
    return widget.child;
  }

  Future<void> _show(Announcement a) async {
    final c = context.colors;
    final n = ref.read(announcementsStateProvider.notifier);
    unawaited(n.seen(a));
    final tapped = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: a.dismissible,
      enableDrag: a.dismissible,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            key: const Key('announcement-popup'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AnnouncementCard(
                a: a,
                onClose: a.dismissible ? () => Navigator.of(sheet).pop(false) : null,
                onAction: () => Navigator.of(sheet).pop(true),
              ),
              if (!a.dismissible && (a.button == null || a.route == null)) ...[
                const SizedBox(height: 14),
                VibraButton(label: sheet.t('announcement.ok'), onPressed: () => Navigator.of(sheet).pop(false)),
              ],
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (tapped == true) {
      n.tapped(a);
      if (a.route != null) await context.push(a.route!);
    }
    // A popup closed (or acted on) does not come back.
    if (a.dismissible || tapped == true) unawaited(n.dismiss(a));
  }
}
