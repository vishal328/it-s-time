// S25 · Privacy (prototype `privacy`): a card of switches (show online status, show me in Discover,
// read receipts, show me as visitor, SOULMATE journey when its flag is on), "Sensitive tags" with a
// switch per private category, "Messages" with Who can message me (a sheet of four), and the note.
// Saved on the server (GET/PATCH /me/settings); a switch shows at once and rolls back if saving fails.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sheet.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/ui/vibra_toast.dart';
import '../../core/ui/vibra_toggle.dart';
import '../profile/data/me_controller.dart';
import '../tags/data/tag_catalog_repository.dart';
import '../home/live_sync.dart';

const privacyRoute = '/settings/privacy';

/// Who can message me, in the sheet's order.
const whoCanMessageOptions = ['requests', 'everyone', 'following', 'nobody'];

class PrivacySettingsController extends AsyncNotifier<Map<String, Object?>> {
  @override
  Future<Map<String, Object?>> build() async {
    try {
      return (await ref.read(apiProvider).settings.getPrivacySettings()).data!.toJson();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Saves [patch], showing it at once; rolls back when the server says no.
  Future<void> save(Map<String, Object?> patch) async {
    final before = state.value;
    if (before != null) state = AsyncData({...before, ...patch});
    try {
      final res = await ref.read(apiProvider).settings.updatePrivacySettings(body: PrivacySettingsPatch.fromJson(patch));
      ref.read(liveSyncProvider).afterProfileChange();
      state = AsyncData(res.data!.toJson());
    } on DioException catch (e) {
      if (before != null) state = AsyncData(before);
      throw ApiException.from(e);
    }
  }
}

final privacySettingsProvider = AsyncNotifierProvider.autoDispose<PrivacySettingsController, Map<String, Object?>>(
  PrivacySettingsController.new,
  retry: retryOnlyTransient,
);

class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  Future<void> _save(BuildContext context, WidgetRef ref, Map<String, Object?> patch) async {
    try {
      await ref.read(privacySettingsProvider.notifier).save(patch);
    } on ApiException catch (_) {
      if (context.mounted) VibraToast.show(context, context.t('privacy.saveError'));
    }
  }

  Future<void> _pickWho(BuildContext context, WidgetRef ref, String current) async {
    final c = context.colors;
    final picked = await showVibraSheet<String>(
      context,
      title: context.t('privacy.whoCanMessage'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final o in whoCanMessageOptions)
            VibraSheetOption(
              key: Key('who-$o'),
              label: context.t('privacy.who.$o'),
              trailing: o == current ? VIcon(VIcons.check, size: 20, color: c.primary) : null,
              onTap: () => Navigator.of(sheet).pop(o),
            ),
        ],
      ),
    );
    if (picked != null && picked != current && context.mounted) await _save(context, ref, {'whoCanMessage': picked});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(privacySettingsProvider);
    final s = async.value;
    final soulmateOn = ref.watch(configProvider).value?.config.features['soulmate'] ?? true;
    final privateCats = ref.watch(tagCatalogProvider).value?.categories.where((x) => x.isPrivate).toList() ?? const <CatalogCategory>[];
    final visible = ref.watch(meProvider).value?.me.privateTagsVisible ?? const <String, bool>{};

    Widget divider() => Divider(height: 1, thickness: 1, color: c.rowDivider);
    Widget texts(String title, String sub) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: VibraType.bodyStrong.copyWith(color: c.ink)),
        const SizedBox(height: 2),
        Text(
          sub,
          style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w600),
        ),
      ],
    );
    Widget toggle(String key, String title, String sub) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Expanded(child: texts(title, sub)),
          const SizedBox(width: 12),
          VibraToggle(key: Key('privacy-$key'), label: title, value: s?[key] != false, onChanged: (v) => _save(context, ref, {key: v})),
        ],
      ),
    );
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Text(text.toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
    );

    final switches = [
      toggle('showOnline', context.t('privacy.online'), context.t('privacy.onlineSub')),
      toggle('discoverable', context.t('privacy.discover'), context.t('privacy.discoverSub')),
      toggle('readReceipts', context.t('privacy.receipts'), context.t('privacy.receiptsSub')),
      toggle('showAsVisitor', context.t('privacy.visitor'), context.t('privacy.visitorSub')),
      if (soulmateOn) toggle('showSoulmate', context.t('privacy.soulmate'), context.t('privacy.soulmateSub')),
    ];
    final who = (s?['whoCanMessage'] as String?) ?? 'requests';

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('privacy.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: s == null
                  ? Center(
                      child: async.hasError
                          ? Text(context.t('privacy.loadError'), style: VibraType.body.copyWith(color: c.muted))
                          : const VibraLoader(),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                      children: [
                        VibraCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (final (i, w) in switches.indexed) ...[if (i > 0) divider(), w],
                            ],
                          ),
                        ),
                        if (privateCats.isNotEmpty) ...[
                          heading(context.t('privacy.sensitive')),
                          VibraCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (final (i, cat) in privateCats.indexed) ...[
                                  if (i > 0) divider(),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(color: c.privateNoteBg, borderRadius: BorderRadius.circular(11)),
                                          child: Text(cat.emoji, style: VibraType.headline),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: texts(
                                            context.t('privacy.showTag', {'name': cat.shortName}),
                                            context.t(visible[cat.key] == true ? 'privacy.tagOn' : 'privacy.tagOff'),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        VibraToggle(
                                          key: Key('privacy-tag-${cat.key}'),
                                          label: context.t('privacy.showTag', {'name': cat.shortName}),
                                          value: visible[cat.key] == true,
                                          onChanged: (v) => ref.read(meProvider.notifier).setVisibility(cat.key, v),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        heading(context.t('privacy.messages')),
                        VibraCard(
                          padding: EdgeInsets.zero,
                          child: InkWell(
                            key: const Key('privacy-who'),
                            borderRadius: BorderRadius.circular(22),
                            onTap: () => _pickWho(context, ref, who),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                              child: Row(
                                children: [
                                  Expanded(child: texts(context.t('privacy.whoCanMessage'), context.t('privacy.who.$who'))),
                                  VIcon(VIcons.chev, size: 18, color: c.subtle),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                          child: Text(context.t('privacy.note'), style: VibraType.caption.copyWith(color: c.muted)),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
