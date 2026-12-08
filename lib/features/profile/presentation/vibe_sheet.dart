// The vibe sheet (prototype vibeSheet()): "Set your vibe", visible for N hours, the config's vibes
// in 2 columns, and Remove vibe when one is set.
import '../../../core/ui/vibe_icon.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/me_controller.dart';

Future<void> showVibeSheet(BuildContext context, WidgetRef ref, {String? current}) {
  final onboarding = ref.read(configProvider).value?.config.onboarding;
  final lang = Localizations.localeOf(context).languageCode;
  final hours = onboarding?.vibeHours ?? 24;
  final vibes = onboarding?.vibes ?? const [];
  return showVibraSheet<void>(
    context,
    title: context.t('profile.vibe.title'),
    builder: (sheet) {
      final c = sheet.colors;
      Future<void> pick(String? key, String? emoji, String? label) async {
        Navigator.of(sheet).pop();
        await ref
            .read(meProvider.notifier)
            .setVibe(
              key,
              vibe: key == null
                  ? null
                  : {
                      'key': key,
                      'emoji': emoji,
                      'label': label,
                      'expiresAt': DateTime.now().toUtc().add(Duration(hours: hours)).toIso8601String(),
                    },
            );
        if (context.mounted && label != null) VibraToast.show(context, context.t('profile.vibe.set', {'vibe': label}));
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.t('profile.vibe.body', {'hours': '$hours'}), style: VibraType.body.copyWith(color: c.muted)),
          const SizedBox(height: 16),
          for (var i = 0; i < vibes.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final j in [i, i + 1]) ...[
                      if (j == i + 1) const SizedBox(width: 10),
                      Expanded(
                        child: j >= vibes.length
                            ? const SizedBox()
                            : Builder(
                                builder: (_) {
                                  final v = vibes[j];
                                  final label = v.labelI18n[lang]?.trim().isNotEmpty == true ? v.labelI18n[lang]! : v.label;
                                  final on = v.key == current;
                                  return GestureDetector(
                                    key: Key('vibe-${v.key}'),
                                    onTap: () => pick(v.key, v.emoji, label),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: c.card,
                                        borderRadius: BorderRadius.circular(22),
                                        border: Border.all(color: on ? c.primary : c.line, width: 2),
                                      ),
                                      child: Row(
                                        children: [
                                          VibeGlyph(vibeKey: v.key, emoji: v.emoji, size: 22),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              label,
                                              style: VibraType.bodyStrong.copyWith(color: c.ink, fontWeight: FontWeight.w800),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (current != null) ...[
            const SizedBox(height: 6),
            VibraButton(
              key: const Key('vibe-remove'),
              label: context.t('profile.vibe.remove'),
              variant: VibraButtonVariant.white,
              onPressed: () => pick(null, null, null),
            ),
          ],
        ],
      );
    },
  );
}
