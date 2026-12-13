import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/language_widgets.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/language_setup/language_options.dart';
import 'package:its_time/services/locale_service.dart';
import 'package:its_time/services/profile_service.dart';

/// Design "Language", opened from the drawer pill (and Settings → App
/// language once Settings exists). Tapping a row only selects; Save applies
/// and goes back. Back without saving keeps the old language.
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key, this.phoneLanguageCode});

  /// For tests; defaults to the phone's first language.
  final String? phoneLanguageCode;

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _selected;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _save(String code) async {
    await ref.read(profileProvider.notifier).setLocale(code);
    if (mounted) AppNavigation.goBack(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final current =
        ref.watch(profileProvider).localeCode ??
        Localizations.localeOf(context).languageCode;
    final selected = _selected ?? current;
    final phone = widget.phoneLanguageCode ?? AppLocales.phoneLanguageRaw();

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.language,
              subtitle: l10n.phoneLanguage(localizedLanguageName(l10n, phone)),
              onBack: () => AppNavigation.goBack(context),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Column(
                  children: [
                    LanguageSearchField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: 10),
                    Flexible(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: LanguageList(
                          query: _query,
                          selected: selected,
                          onSelect: (code) => setState(() => _selected = code),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: 26 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: AppButton.primary(
                        label: l10n.save,
                        leadingIcon: 'check',
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        onTap: () => _save(selected),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
