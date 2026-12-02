// S27 · Language (prototype `language`): the seven languages by their own names, a tick on the current
// one; a tap switches the whole app at once (no restart) and saves it for pushes and emails.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/l10n/language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_sub_header.dart';

const languageRoute = '/settings/language';

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final current = ref.watch(appLanguageProvider).value ?? deviceLanguage();
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('language.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                children: [
                  VibraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, code) in appLanguages.indexed) ...[
                          if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                          InkWell(
                            key: Key('language-$code'),
                            onTap: () => ref.read(appLanguageProvider.notifier).set(code),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(context.t('language.name.$code'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                                  ),
                                  if (code == current) VIcon(VIcons.check, size: 20, color: c.primary),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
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
