import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/language_setup/language_options.dart';

/// Shared by "LanguageSetup" (first run) and "Language" (drawer).

/// Search box: height 48, radius 16, surface, 1px border, `search` 20.
class LanguageSearchField extends StatelessWidget {
  const LanguageSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => AppSearchField(
    controller: controller,
    hint: context.l10n.searchLanguages,
    onChanged: onChanged,
    height: 48,
  );
}

/// Clipped card with one row per language matching [query], or
/// "No languages found" when none match.
class LanguageList extends StatelessWidget {
  const LanguageList({
    super.key,
    required this.query,
    required this.selected,
    required this.onSelect,
  });

  final String query;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = languageOptions.where((o) => o.matches(query)).toList();
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            context.l10n.noLanguagesFound,
            textAlign: TextAlign.center,
            style: ts(14, FontWeight.w400, context.tokens.muted),
          ),
        ),
      );
    }
    return AppCard(
      clip: true,
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: items.length,
        separatorBuilder: (_, _) => const AppDivider(),
        itemBuilder: (context, i) {
          final o = items[i];
          return LanguageRow(
            option: o,
            selected: o.code == selected,
            onTap: () => onSelect(o.code),
          );
        },
      ),
    );
  }
}

/// Row height 50, padding 0 14, gap 12: badge, native name, English name,
/// selected tick.
class LanguageRow extends StatelessWidget {
  const LanguageRow({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final LanguageOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? t.tint : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? t.primary : t.surface2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      option.badge,
                      style: ts(
                        11,
                        FontWeight.w800,
                        selected ? AppColors.white : t.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option.nativeName,
                      // Picks the right glyphs and fallback font per script.
                      locale: Locale(option.code),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        16,
                        selected ? FontWeight.w800 : FontWeight.w600,
                        selected ? t.tintText : t.text,
                      ),
                    ),
                  ),
                  if (option.englishName != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      option.englishName!,
                      style: ts(13, FontWeight.w400, t.muted),
                    ),
                  ],
                  const SizedBox(width: 12),
                  SizedBox.square(
                    dimension: 22,
                    child: selected
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: t.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: AppIcon(
                                'check',
                                size: 13,
                                strokeWidth: 3,
                                color: AppColors.white,
                              ),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
