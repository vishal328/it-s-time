// S30 · Account (prototype `account`): Login method and Date of birth from the server, Download my
// data (the ZIP link is emailed), and Delete account (prototype deleteSheet; 30 days to change your
// mind by signing in again; signs this phone out).
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/auth/session.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/time_ago.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sheet.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/ui/vibra_toast.dart';
import '../../core/ui/pressable.dart';

const accountRoute = '/settings/account';

final accountInfoProvider = FutureProvider.autoDispose<AccountInfo>((ref) async {
  try {
    return (await ref.read(apiProvider).account.getAccount()).data!;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      final e = (await ref.read(apiProvider).account.requestDataExport()).data!;
      if (context.mounted) {
        VibraToast.show(context, context.t(e.status == DataExportStatus.ready ? 'account.exportReady' : 'account.exportRequested'));
      }
    } on DioException catch (_) {
      if (context.mounted) VibraToast.show(context, context.t('account.error'));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final c = context.colors;
    final sure = await showVibraSheet<bool>(
      context,
      title: context.t('account.deleteTitle'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 18),
            child: Text(sheet.t('account.deleteBody'), style: VibraType.body.copyWith(color: c.muted)),
          ),
          VibraButton(
            key: const Key('account-delete-confirm'),
            label: sheet.t('account.delete'),
            variant: VibraButtonVariant.danger,
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
          const SizedBox(height: 8),
          VibraButton(label: sheet.t('common.cancel'), variant: VibraButtonVariant.white, onPressed: () => Navigator.of(sheet).pop(false)),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    try {
      await ref.read(apiProvider).account.deleteAccount();
    } on DioException catch (_) {
      if (context.mounted) VibraToast.show(context, context.t('account.error'));
      return;
    }
    // The server already signed every device out; this phone follows.
    await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(accountInfoProvider);
    final info = async.value;
    String methods(AccountInfo a) => a.loginMethods.map((m) => context.t('account.method.${m.provider}')).toSet().join(', ');
    String dob(AccountInfo a) {
      final d = a.dateOfBirth;
      return d == null ? '' : fullDate(L10nScope.of(context), DateTime.parse(d));
    }

    Widget row(String label, Widget trailing, {Key? key, VoidCallback? onTap, Color? color}) => Pressable.row(
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: VibraType.bodyStrong.copyWith(color: color ?? c.ink)),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
    Widget value(String text) => Text(text, style: VibraType.body.copyWith(color: c.muted));

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('account.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: info == null
                  ? Center(
                      child: async.hasError
                          ? Text(context.t('account.loadError'), style: VibraType.body.copyWith(color: c.muted))
                          : const VibraLoader(),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                      children: [
                        VibraCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              row(context.t('account.loginMethod'), value(methods(info)), key: const Key('account-method')),
                              Divider(height: 1, thickness: 1, color: c.rowDivider),
                              row(context.t('account.dob'), value(dob(info)), key: const Key('account-dob')),
                              Divider(height: 1, thickness: 1, color: c.rowDivider),
                              row(
                                context.t('account.export'),
                                VIcon(VIcons.chev, size: 18, color: c.subtle),
                                key: const Key('account-export'),
                                onTap: () => _export(context, ref),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        VibraCard(
                          padding: EdgeInsets.zero,
                          child: row(
                            context.t('account.delete'),
                            const SizedBox.shrink(),
                            key: const Key('account-delete'),
                            color: c.danger,
                            onTap: () => _delete(context, ref),
                          ),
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
