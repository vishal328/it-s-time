// Settings > Appearance (not in the prototype: built like S27 Language): System default, Light or Dark,
// a tick on the current one. A tap switches the whole app at once and is saved on the phone.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_sub_header.dart';

const appearanceRoute = '/settings/appearance';

/// The translation key for a theme choice (also used for the Settings row's trailing text).
String themeModeKey(ThemeMode mode) => 'appearance.${mode.name}';

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final current = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('appearance.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                children: [
                  VibraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, mode) in ThemeMode.values.indexed) ...[
                          if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                          InkWell(
                            key: Key('appearance-${mode.name}'),
                            onTap: () => ref.read(themeModeProvider.notifier).set(mode),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(context.t(themeModeKey(mode)), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                                        const SizedBox(height: 2),
                                        Text(
                                          context.t('${themeModeKey(mode)}Hint'),
                                          style: VibraType.label.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (mode == current) VIcon(VIcons.check, size: 20, color: c.primary),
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
