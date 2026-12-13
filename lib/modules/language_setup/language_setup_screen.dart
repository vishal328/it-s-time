import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/common/widgets/language_widgets.dart';
import 'package:its_time/services/profile_service.dart';

/// Design "LanguageSetup". Tapping a row switches the app language at once.
class LanguageSetupScreen extends ConsumerStatefulWidget {
  const LanguageSetupScreen({super.key});

  @override
  ConsumerState<LanguageSetupScreen> createState() =>
      _LanguageSetupScreenState();
}

class _LanguageSetupScreenState extends ConsumerState<LanguageSetupScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Onboarding is next: decode its pictures now so pages never pop in.
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    for (final image in AppAssets.onboardingIllustrations) {
      precacheImage(AssetImage(image), context, onError: (_, _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    // Effective language: saved choice, or the resolved phone language.
    final selected =
        ref.watch(profileProvider).localeCode ??
        Localizations.localeOf(context).languageCode;
    final top = MediaQuery.paddingOf(context).top;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        resizeToAvoidBottomInset: false,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(icon: 'globe', size: 48, radius: 16, iconSize: 26),
                  const SizedBox(height: 14),
                  Text(
                    l10n.chooseLanguageTitle,
                    style: ts(26, FontWeight.w800, t.text, height: 1.25),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.chooseLanguageBody,
                    style: ts(14, FontWeight.w400, t.muted, height: 1.4),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LanguageSearchField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: LanguageList(
                    query: _query,
                    selected: selected,
                    onSelect: (code) =>
                        ref.read(profileProvider.notifier).setLocale(code),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                26 + MediaQuery.paddingOf(context).bottom,
              ),
              child: AppButton.primary(
                label: l10n.continueLabel,
                trailingChevron: true,
                onTap: () async {
                  // Save the shown language even if the user never tapped
                  // a row, so it stays fixed if the phone language changes.
                  await ref.read(profileProvider.notifier).setLocale(selected);
                  if (context.mounted) AppNavigation.goToOnboarding(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
