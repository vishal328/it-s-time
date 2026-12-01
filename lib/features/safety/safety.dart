// S-01 in the app: the Report sheet (prototype reportSheet: "Report {name}", "Your report is
// anonymous.", the reasons from the server; "Something else" asks for an optional note) and Block
// (prototype blockUser: "{name} blocked", then the lists that showed them refresh). Used on S07, S12,
// S13 and the post menu.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sheet.dart';
import '../../core/ui/vibra_text_field.dart';
import '../../core/ui/vibra_toast.dart';
import '../chats/data/chats_controller.dart';
import '../discover/data/discover_controller.dart';
import '../notifications/notifications_controller.dart';

/// The reasons, in the phone's language; fetched once per session.
final reportReasonsProvider = FutureProvider<List<ReportReason>>((ref) async {
  try {
    return (await ref.read(apiProvider).reports.listReportReasons()).data!.items;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
});

/// Opens the Report sheet for [targetType] ([ReportBodyTargetType]) [targetId]; [title] is
/// "Report {name}" or "Report post".
Future<void> showReportSheet(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required ReportBodyTargetType targetType,
  required String targetId,
}) async {
  final c = context.colors;
  final reason = await showVibraSheet<String>(
    context,
    title: title,
    builder: (sheet) => Consumer(
      builder: (sheet, ref, _) {
        final reasons = ref.watch(reportReasonsProvider);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(sheet.t('report.anonymous'), style: VibraType.body.copyWith(color: c.muted)),
            ),
            ...switch (reasons) {
              AsyncData(:final value) => [
                for (final r in value)
                  VibraSheetOption(key: Key('report-${r.key}'), label: r.label, onTap: () => Navigator.of(sheet).pop(r.key)),
              ],
              AsyncError() => [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(sheet.t('report.loadError'), style: VibraType.body.copyWith(color: c.muted)),
                ),
              ],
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
  if (reason == null || !context.mounted) return;
  String? note;
  if (reason == 'other') {
    note = await showVibraSheet<String>(context, title: context.t('report.noteTitle'), builder: (sheet) => const _NoteForm());
    if (note == null || !context.mounted) return;
  }
  try {
    await ref
        .read(apiProvider)
        .reports
        .createReport(
          body: ReportBody(targetType: targetType, targetId: targetId, reason: reason, note: (note?.isEmpty ?? true) ? null : note),
        );
    if (context.mounted) VibraToast.show(context, context.t('report.thanks'), icon: VIcons.shield);
  } on DioException catch (_) {
    if (context.mounted) VibraToast.show(context, context.t('report.error'));
  }
}

class _NoteForm extends StatefulWidget {
  const _NoteForm();

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      VibraTextField(key: const Key('report-note'), controller: _note, hint: context.t('report.noteHint'), maxLength: 500, autofocus: true),
      const SizedBox(height: 12),
      VibraButton(
        key: const Key('report-send'),
        label: context.t('report.send'),
        onPressed: () => Navigator.of(context).pop(_note.text.trim()),
      ),
    ],
  );
}

/// Blocks [userId] ([name] for the toast). True when it worked; the lists that may show them refresh.
Future<bool> blockUser(BuildContext context, WidgetRef ref, {required String userId, required String name}) async {
  try {
    await ref.read(apiProvider).blocks.blockUser(body: BlockBody(userId: userId));
  } on DioException catch (_) {
    if (context.mounted) VibraToast.show(context, context.t('block.error'));
    return false;
  }
  if (context.mounted) VibraToast.show(context, context.t('block.done', {'name': name}));
  ref.invalidate(discoverProvider);
  ref.invalidate(notificationsProvider);
  unawaited(ref.read(chatListProvider.notifier).refresh().catchError((Object _) {}));
  unawaited(ref.read(requestsProvider.notifier).refresh().catchError((Object _) {}));
  return true;
}
