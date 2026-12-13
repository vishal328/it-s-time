// S06 filter sheet (prototype filterSheet()), with the prototype's filter bugs fixed: it edits a draft,
// so nothing changes until "Show N people"; closing it any other way throws the draft away. The
// number refreshes (debounced) after every change, the age slider included, and comes from the same
// server list as the results. Nearby asks for location first (D-02); refused keeps Worldwide.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ads/ad_placement.dart';
import '../../ads/ads_controller.dart';
import '../../../core/api/api_client.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/verified_badge.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_text_field.dart';
import '../../../core/ui/vibra_toggle.dart';
import '../../location/presentation/nearby_permission.dart';
import '../../profile/data/countries_repository.dart';
import '../../tags/data/tag_catalog_repository.dart';
import '../data/discover_controller.dart';
import '../data/discover_filters.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';

const _countDelay = Duration(milliseconds: 300);

/// Another screen asks Discover to open its filter sheet (S32's "Change filters").
class FilterSheetRequest extends Notifier<int> {
  @override
  int build() => 0;
  void request() => state++;
}

final filterSheetRequestProvider = NotifierProvider<FilterSheetRequest, int>(FilterSheetRequest.new);

/// The filter sheet. Ads: once the filters changed, an interstitial (its spot on, cooldown and readiness
/// permitting; never waits for one).
Future<void> showDiscoverFilterSheet(BuildContext context, WidgetRef ref) async {
  final ads = ref.read(adsControllerProvider.notifier);
  unawaited(ads.preload(AdPlacement.interstitialFilterChange));
  final before = ref.read(discoverFiltersProvider).value;
  await showVibraSheet<void>(
    context,
    title: context.t('filter.title'),
    scrollable: false,
    builder: (_) {
      final f = ref.read(discoverFiltersProvider).value ?? DiscoverFilters.initial;
      final offered = ref.read(configProvider).value?.config.discover;
      // A choice the admin no longer offers is dropped from the draft (the server ignores it anyway).
      return DiscoverFilterSheet(
        initial: offered == null
            ? f
            : f.copyWith(
                genders: f.genders.where(offered.genderOptions.contains).toList(),
                orientations: f.orientations.where(offered.orientationOptions.contains).toList(),
              ),
      );
    },
  );
  if (!context.mounted) return;
  if (ref.read(discoverFiltersProvider).value != before) {
    unawaited(ads.showInterstitial(AdPlacement.interstitialFilterChange));
  }
}

/// The applied filters as chip labels (prototype filterSummary()).
List<String> filterSummary(BuildContext context, WidgetRef ref, DiscoverFilters f) {
  final countries = ref.watch(countriesProvider).value;
  return [
    if (f.nearby) context.t('filter.nearby'),
    for (final code in f.countries)
      switch (countries?.where((x) => x.code == code).firstOrNull) {
        final x? => '${x.flag} ${x.name}',
        null => code,
      },
    for (final g in f.genders) context.t('filter.gender.$g'),
    for (final o in f.orientations) orientationLabel(ref, o),
    if (f.minAge != discoverMinAge || f.maxAge != discoverDefaultMaxAge)
      context.t('filter.ageRangeChip', {'min': '${f.minAge}', 'max': ageLabel(f.maxAge)}),
    if (f.verified) context.t('filter.verified'),
  ];
}

/// "60+" at the slider's top.
String ageLabel(int max) => max >= discoverAgeCap ? '$discoverAgeCap+' : '$max';

/// The sexuality tag's name in the app's language (from the tag catalog).
String orientationLabel(WidgetRef ref, String key) {
  final catalog = ref.watch(tagCatalogProvider).value;
  final tag = catalog?.categories.where((c) => c.key == 'sexuality').expand((c) => c.tags).where((t) => t.key == key).firstOrNull;
  // Before the catalog loads: the prototype's English name.
  return tag?.label ?? '${key[0].toUpperCase()}${key.substring(1)}';
}

class DiscoverFilterSheet extends ConsumerStatefulWidget {
  const DiscoverFilterSheet({super.key, required this.initial});
  final DiscoverFilters initial;

  @override
  ConsumerState<DiscoverFilterSheet> createState() => _DiscoverFilterSheetState();
}

class _DiscoverFilterSheetState extends ConsumerState<DiscoverFilterSheet> with UiStateMixin {
  late DiscoverFilters _draft = widget.initial;
  int? _count;
  bool _counting = true;
  bool _countFailed = false;
  Timer? _debounce;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_recount());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _set(DiscoverFilters f) {
    ui.update(() {
      _draft = f;
      _counting = true;
    });
    _debounce?.cancel();
    _debounce = Timer(_countDelay, _recount);
  }

  Future<void> _recount() async {
    final id = ++_request;
    final f = _draft;
    try {
      final n = await ref.read(discoverApiProvider).count(f);
      if (!mounted || id != _request) return;
      ui.update(() {
        _count = n;
        _counting = false;
        _countFailed = false;
      });
    } on ApiException catch (_) {
      if (!mounted || id != _request) return;
      ui.update(() {
        _counting = false;
        _countFailed = true;
      });
    }
  }

  Future<void> _nearby() async {
    if (_draft.nearby) return _set(_draft.withNearby(false));
    final on = await askForNearby(context, ref);
    if (on && mounted) _set(_draft.withNearby(true));
  }

  Future<void> _pickCountries() async {
    final picked = await showVibraSheet<List<String>>(
      context,
      title: context.t('filter.countries'),
      builder: (_) => _CountryPicker(selected: _draft.countries),
    );
    if (picked != null && mounted) _set(_draft.copyWith(nearby: picked.isEmpty ? _draft.nearby : false, countries: picked));
  }

  void _show() {
    ref.read(discoverFiltersProvider.notifier).apply(_draft);
    Navigator.of(context).pop();
  }

  Widget _label(String key, {Key? labelKey}) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        context.t(key).toUpperCase(),
        key: labelKey,
        style: VibraType.fieldLabel.copyWith(color: c.muted),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = _draft;
    // The options the admin offers (System → Discover); the built-in lists until the config loads.
    final offered = ref.watch(configProvider).value?.config.discover;
    final genders = offered?.genderOptions ?? showMeOptions;
    final orientations = offered?.orientationOptions ?? orientationOptions;
    final countries = ref.watch(countriesProvider).value;
    final n = _count;
    final showLabel = n == null
        ? context.t('filter.show', {'n': '…'})
        : n == 1
        ? context.t('filter.showOne')
        : context.t('filter.show', {'n': '$n'});

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('filter.location'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    VibraChip(
                      key: const Key('filter-worldwide'),
                      label: context.t('filter.worldwide'),
                      icon: const VIcon(VIcons.globe, size: 16),
                      selected: !d.nearby && d.countries.isEmpty,
                      onTap: () => _set(d.worldwide()),
                    ),
                    VibraChip(
                      key: const Key('filter-nearby'),
                      label: context.t('filter.nearby'),
                      icon: const VIcon(VIcons.pin, size: 16),
                      selected: d.nearby,
                      onTap: _nearby,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final code in d.countries)
                      VibraChip(
                        key: Key('filter-country-$code'),
                        label: switch (countries?.where((x) => x.code == code).firstOrNull) {
                          final x? => '${x.flag} ${x.name}',
                          null => code,
                        },
                        selected: true,
                        onTap: () => _set(d.toggleCountry(code)),
                      ),
                    VibraChip(key: const Key('filter-add-country'), label: context.t('filter.addCountry'), onTap: _pickCountries),
                  ],
                ),
                _label('filter.showMe'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    VibraChip(
                      key: const Key('filter-everyone'),
                      label: context.t('filter.everyone'),
                      selected: d.genders.isEmpty,
                      onTap: () => _set(d.copyWith(genders: const [])),
                    ),
                    for (final g in genders)
                      VibraChip(
                        key: Key('filter-gender-$g'),
                        label: context.t('filter.gender.$g'),
                        selected: d.genders.contains(g),
                        onTap: () => _set(d.toggleGender(g)),
                      ),
                  ],
                ),
                _label('filter.orientation'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    VibraChip(
                      key: const Key('filter-any'),
                      label: context.t('filter.any'),
                      selected: d.orientations.isEmpty,
                      onTap: () => _set(d.copyWith(orientations: const [])),
                    ),
                    for (final o in orientations)
                      VibraChip(
                        key: Key('filter-orientation-$o'),
                        label: orientationLabel(ref, o),
                        selected: d.orientations.contains(o),
                        onTap: () => _set(d.toggleOrientation(o)),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: IconText(
                    VIcons.lock,
                    context.t('filter.orientationNote'),
                    style: VibraType.micro.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 8),
                  child: Text(
                    context.t('filter.ageRange', {'min': '${d.minAge}', 'max': ageLabel(d.maxAge)}).toUpperCase(),
                    key: const Key('filter-age-label'),
                    style: VibraType.fieldLabel.copyWith(color: c.muted),
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: c.primary,
                    thumbColor: c.primary,
                    inactiveTrackColor: c.lav2,
                    overlayColor: c.lav2,
                    // A plain range (prototype input[type=range]): no dot for every year.
                    tickMarkShape: SliderTickMarkShape.noTickMark,
                    rangeTickMarkShape: const RoundRangeSliderTickMarkShape(tickMarkRadius: 0),
                  ),
                  // Two ends: the youngest and the oldest shown (it was the oldest only, so 25–35 was
                  // impossible).
                  child: RangeSlider(
                    key: const Key('filter-age'),
                    min: discoverMinAge.toDouble(),
                    max: discoverAgeCap.toDouble(),
                    divisions: discoverAgeCap - discoverMinAge,
                    values: RangeValues(d.minAge.toDouble(), d.maxAge.toDouble()),
                    onChanged: (v) => _set(d.copyWith(minAge: v.start.round(), maxAge: v.end.round())),
                  ),
                ),
                // G-03: Verified only (hidden while verification is off).
                if (ref.watch(configProvider).value?.config.features['verification'] ?? true)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        const VerifiedBadge(size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(context.t('filter.verified'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                        ),
                        VibraToggle(
                          key: const Key('filter-verified'),
                          label: context.t('filter.verified'),
                          value: d.verified,
                          onChanged: (v) => _set(d.copyWith(verified: v)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        // The footer stays put while the options scroll (prototype: sticky bottom row).
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_countFailed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(context.t('filter.countError'), style: VibraType.caption.copyWith(color: c.danger)),
                ),
              Row(
                children: [
                  Expanded(
                    child: VibraButton(
                      key: const Key('filter-reset'),
                      label: context.t('filter.reset'),
                      variant: VibraButtonVariant.white,
                      onPressed: () => _set(DiscoverFilters.initial),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: VibraButton(
                      key: const Key('filter-show'),
                      label: showLabel,
                      variant: VibraButtonVariant.gradient,
                      loading: _counting,
                      // Only a fresh count: the number on the button is the list you get.
                      onPressed: _counting || _countFailed ? null : _show,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Every country, with search; several can be ticked. Done returns them.
class _CountryPicker extends ConsumerStatefulWidget {
  const _CountryPicker({required this.selected});
  final List<String> selected;

  @override
  ConsumerState<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends ConsumerState<_CountryPicker> with UiStateMixin {
  late final Set<String> _on = {...widget.selected};
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = ref.watch(countriesProvider).value;
    if (all == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: VibraLoader()),
      );
    }
    final q = _q.toLowerCase();
    final list = q.isEmpty ? all : all.where((x) => x.name.toLowerCase().contains(q) || x.code.toLowerCase() == q).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        VibraTextField(
          key: const Key('filter-country-search'),
          hint: context.t('profile.countrySearch'),
          onChanged: (v) => ui.update(() => _q = v.trim()),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: MediaQuery.sizeOf(context).height * .45,
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final x = list[i];
              final on = _on.contains(x.code);
              return VibraSheetOption(
                key: Key('pick-country-${x.code}'),
                label: '${x.flag}  ${x.name}',
                trailing: on ? VIcon(VIcons.check, size: 20, color: c.primary) : null,
                onTap: () => ui.update(() => on ? _on.remove(x.code) : _on.add(x.code)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        VibraButton(
          key: const Key('filter-countries-done'),
          label: context.t('filter.done'),
          variant: VibraButtonVariant.gradient,
          onPressed: () => Navigator.of(context).pop([
            for (final x in all)
              if (_on.contains(x.code)) x.code,
          ]),
        ),
      ],
    );
  }
}
