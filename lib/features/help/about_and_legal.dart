// S-04: About Vibra (prototype aboutSheet: "Vibra {version}", What's new from the changelog) and the
// re-accept sheet: when a required page (Terms, Privacy) has a new version, Home asks once per launch
// to read and accept it before going on.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sheet.dart';
import '../../core/ui/vibra_toast.dart';
import 'help_screens.dart';

final changelogProvider = FutureProvider.autoDispose<Changelog>((ref) async {
  try {
    return (await ref.read(apiProvider).help.getChangelog()).data!;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

Future<void> showAboutVibra(BuildContext context) {
  final c = context.colors;
  return showVibraSheet<void>(
    context,
    builder: (sheet) => Consumer(
      builder: (sheet, ref, _) {
        final version = ref.watch(appVersionProvider).value ?? '';
        final log = ref.watch(changelogProvider);
        return Column(
          key: const Key('about-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(sheet.t('about.title', {'version': version}), style: VibraType.titleSmall.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(sheet.t('about.whatsNew'), style: VibraType.body.copyWith(color: c.muted)),
            const SizedBox(height: 6),
            ...switch (log) {
              AsyncData(:final value) => [
                for (final e in value.items)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.rowDivider)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: e.version,
                                style: VibraType.bodyStrong.copyWith(color: c.ink),
                              ),
                              TextSpan(
                                text: ' · ${MaterialLocalizations.of(sheet).formatCompactDate(DateTime.parse(e.date))}',
                                style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        for (final n in e.notes)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, left: 6),
                            child: Text('•  $n', style: VibraType.bodySmall.copyWith(color: c.chipText)),
                          ),
                      ],
                    ),
                  ),
              ],
              AsyncError() => [Text(sheet.t('help.loadError'), style: VibraType.body.copyWith(color: c.muted))],
              _ => [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: VibraLoader()),
                ),
              ],
            },
          ],
        );
      },
    ),
  );
}

/// Pages this person must (re-)accept; checked once per launch on Home.
final pendingAcceptancesProvider = FutureProvider<List<PendingAcceptancesItemsItem>>((ref) async {
  try {
    return (await ref.read(apiProvider).help.getPendingAcceptances()).data!.items;
  } on DioException catch (_) {
    return const []; // offline: ask next launch
  }
});

/// Wraps Home: shows the re-accept sheet when a required page changed.
class LegalGate extends ConsumerStatefulWidget {
  const LegalGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LegalGate> createState() => _LegalGateState();
}

class _LegalGateState extends ConsumerState<LegalGate> {
  bool _asked = false;

  @override
  Widget build(BuildContext context) {
    ref.listen(pendingAcceptancesProvider, (_, next) {
      final items = next.value ?? const [];
      if (items.isEmpty || _asked) return;
      _asked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_ask(items));
      });
    });
    ref.watch(pendingAcceptancesProvider);
    return widget.child;
  }

  Future<void> _ask(List<PendingAcceptancesItemsItem> items) async {
    final c = context.colors;
    final names = items.map((x) => x.title).join(context.t('legal.and'));
    final accepted = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheet) => PopScope(
        canPop: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              key: const Key('legal-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(sheet.t('legal.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
                const SizedBox(height: 8),
                Text(sheet.t('legal.body', {'pages': names}), style: VibraType.body.copyWith(color: c.muted)),
                const SizedBox(height: 14),
                for (final p in items)
                  TextButton(
                    key: Key('legal-read-${p.key.value}'),
                    onPressed: () => sheet.push(pageRoute(p.key.value)),
                    child: Text(sheet.t('legal.read', {'page': p.title}), style: VibraType.label.copyWith(color: c.primary)),
                  ),
                const SizedBox(height: 10),
                VibraButton(
                  key: const Key('legal-accept'),
                  label: sheet.t('legal.accept'),
                  variant: VibraButtonVariant.gradient,
                  onPressed: () => Navigator.of(sheet).pop(true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (accepted != true || !mounted) return;
    try {
      for (final p in items) {
        await ref
            .read(apiProvider)
            .help
            .acceptPage(
              body: AcceptPageBody(key: AcceptPageBodyKey.fromJson(p.key.value), version: p.version),
            );
      }
    } on DioException catch (_) {
      // The server still has it pending: asked again next launch.
      if (mounted) VibraToast.show(context, context.t('legal.error'));
    }
  }
}
