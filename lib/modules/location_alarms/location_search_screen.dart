import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/location_alarms/geocoding_service.dart';
import 'package:its_time/modules/location_alarms/location_draft.dart';
import 'package:its_time/modules/location_alarms/location_flow.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

/// Where the phone is: the latest fix, else the last known position.
Future<LatLng?> knownPosition(WidgetRef ref) async =>
    ref.read(locationTrackerProvider).fix?.point ??
    await ref.read(locationSourceProvider).lastKnown();

/// The app's language code, for place names.
String placeLanguage(BuildContext context, WidgetRef ref) =>
    ref.read(profileProvider).localeCode ??
    Localizations.localeOf(context).languageCode;

/// "Location is off" with Open settings.
void showLocationDenied(BuildContext context) {
  final l10n = context.l10n;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.locationDenied),
        action: SnackBarAction(
          label: l10n.openSettings,
          onPressed: openAppSettings,
        ),
      ),
    );
}

/// Design "LocationSearch": step 1 of 3. Search with results as you type,
/// Current location, Pick on map and Recent.
class LocationSearchScreen extends ConsumerStatefulWidget {
  const LocationSearchScreen({
    super.key,
    required this.draft,
    this.initialText = '',
    this.confirmBelow = false,
  });

  final LocationDraft draft;
  final String initialText;

  /// Opened from Confirm ("Change"): a pick goes back to it.
  final bool confirmBelow;

  @override
  ConsumerState<LocationSearchScreen> createState() =>
      _LocationSearchScreenState();
}

class _LocationSearchScreenState extends ConsumerState<LocationSearchScreen> {
  late final _text = TextEditingController(text: widget.initialText);
  final _focus = FocusNode();
  PlaceSearcher? _searcher;
  bool _locating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_searcher != null) return;
    _searcher = PlaceSearcher(
      ref.read(geocodingServiceProvider),
      language: placeLanguage(context, ref),
    )..addListener(_changed);
    unawaited(
      knownPosition(ref).then((p) {
        _searcher?.near = p;
        if (widget.initialText.isNotEmpty) _searcher?.update(_text.text);
      }),
    );
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searcher?.dispose();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onText(String v) {
    setState(() {});
    _searcher?.update(v);
  }

  Future<void> _pick(PlaceResult place) async {
    _focus.unfocus();
    widget.draft.setPlace(place);
    await _next();
  }

  Future<void> _next() async {
    if (!mounted) return;
    if (widget.confirmBelow) {
      Navigator.of(context).pop();
    } else {
      await LocationFlow.toConfirm(context, widget.draft);
    }
  }

  /// Your position, its address, then Confirm.
  Future<void> _useCurrent() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final source = ref.read(locationSourceProvider);
      var access = await source.access();
      if (access == LocationAccess.denied) {
        access = await source.requestWhenInUse();
      }
      if (!mounted) return;
      if (access == LocationAccess.denied) {
        showLocationDenied(context);
        return;
      }
      final here = await source.current() ?? await source.lastKnown();
      if (!mounted || here == null) return;
      final language = placeLanguage(context, ref);
      PlaceResult? place;
      try {
        place = await ref
            .read(geocodingServiceProvider)
            .reverse(here, language: language);
      } on Object {
        place = null;
      }
      if (place != null) {
        widget.draft.setPlace(
          PlaceResult(
            name: place.name,
            address: place.address,
            lat: here.latitude,
            lon: here.longitude,
            category: place.category,
          ),
        );
      } else {
        widget.draft.moveTo(here);
      }
      _focus.unfocus();
      await _next();
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// Confirm at your last known position; the address fills in there.
  Future<void> _pickOnMap() async {
    _focus.unfocus();
    final p = widget.draft.point ?? await knownPosition(ref);
    if (!mounted) return;
    widget.draft.moveTo(p ?? const LatLng(20, 0));
    await _next();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final searcher = _searcher!;
    final recent = ref.watch(recentPlacesProvider);
    final typing = _text.text.trim().length >= PlaceSearcher.minChars;
    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StepHeader(
              step: 1,
              title: l10n.stepFindPlace,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.whereShouldItRing,
                      style: ts(26, FontWeight.w800, t.text),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SearchField(
                    controller: _text,
                    focusNode: _focus,
                    onChanged: _onText,
                    onSubmitted: () {
                      if (searcher.results.isNotEmpty) {
                        _pick(searcher.results.first);
                      }
                    },
                    onClear: () {
                      _text.clear();
                      _onText('');
                      _focus.requestFocus();
                    },
                  ),
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        Expanded(
                          child: _ActionTile(
                            icon: 'locate',
                            title: l10n.currentLocation,
                            sub: l10n.useWhereIAm,
                            busy: _locating,
                            onTap: _useCurrent,
                          ),
                        ),
                        Expanded(
                          child: _ActionTile(
                            icon: 'pin',
                            title: l10n.pickOnMap,
                            sub: l10n.dropAPin,
                            onTap: _pickOnMap,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (typing) ...[
                    const SizedBox(height: 12),
                    ..._results(context, searcher),
                  ],
                  if (recent.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Label(l10n.recentPlaces),
                    const SizedBox(height: 12),
                    AppCard(
                      child: Column(
                        children: [
                          for (final (i, p) in recent.indexed) ...[
                            if (i > 0) const AppDivider(),
                            _RecentRow(place: p, onTap: () => _pick(p)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _results(BuildContext context, PlaceSearcher searcher) {
    final t = context.tokens;
    final l10n = context.l10n;
    switch (searcher.phase) {
      case SearchPhase.loading:
        return [
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const AppDivider(),
                  const _SkeletonRow(),
                ],
              ],
            ),
          ),
        ];
      case SearchPhase.error:
        return [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  l10n.cantSearchNow,
                  style: ts(14, FontWeight.w400, t.muted),
                ),
                TextLink(label: l10n.retry, onTap: searcher.retry),
              ],
            ),
          ),
        ];
      case SearchPhase.idle:
        return const [];
      case SearchPhase.done:
        if (searcher.results.isEmpty) {
          return [
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    l10n.noPlacesFoundHint,
                    style: ts(14, FontWeight.w400, t.muted),
                  ),
                  TextLink(label: l10n.pickOnMap, onTap: _pickOnMap),
                ],
              ),
            ),
          ];
        }
        return [
          _Label(l10n.resultsCount(searcher.results.length)),
          const SizedBox(height: 12),
          AppCard(
            clip: true,
            child: Column(
              children: [
                for (final (i, p) in searcher.results.indexed) ...[
                  if (i > 0) const AppDivider(),
                  _ResultRow(
                    place: p,
                    query: searcher.query,
                    top: i == 0,
                    onTap: () => _pick(p),
                  ),
                ],
              ],
            ),
          ),
        ];
    }
  }
}

/// "4 results", "Recent": 13/800 muted, 2 above.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Semantics(
      header: true,
      child: Text(text, style: ts(13, FontWeight.w800, context.tokens.muted)),
    ),
  );
}

/// Height 54, radius 18, inputBg, 2 primary border with a 4 glow:
/// `search` 21 tintText, text 16/600 and a 28 clear button.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Container(
      height: 54,
      padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
      decoration: BoxDecoration(
        color: t.inputBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.primary, width: 2),
        boxShadow: [BoxShadow(color: t.glow, spreadRadius: 4)],
      ),
      child: Row(
        spacing: 10,
        children: [
          AppIcon('search', size: 21, color: t.tintText),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
              onChanged: onChanged,
              onSubmitted: (_) => onSubmitted(),
              textInputAction: TextInputAction.search,
              style: ts(16, FontWeight.w600, t.text),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: l10n.searchPlaceOrAddress,
                hintStyle: ts(16, FontWeight.w600, t.faint),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            Semantics(
              button: true,
              label: l10n.clearSearch,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onClear,
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.surface2,
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon('x', size: 15, color: t.muted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Current location / Pick on map: padding 12, radius 18, tile 36, title
/// 14/800 and sub 12 muted.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.sub,
    required this.onTap,
    this.busy = false,
  });

  final String icon;
  final String title;
  final String sub;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: t.border),
    );
    return Semantics(
      button: true,
      label: '$title, $sub',
      excludeSemantics: true,
      child: Material(
        color: t.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                busy
                    ? Container(
                        width: 36,
                        height: 36,
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: t.tint,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: t.tintText,
                        ),
                      )
                    : IconTile(icon: icon, size: 36, radius: 11, iconSize: 18),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ts(14, FontWeight.w800, t.text)),
                    Text(sub, style: ts(12, FontWeight.w400, t.muted)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Result row: tile 40 (tint for the top match), the name with the typed
/// part bold, the address and the distance.
class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.place,
    required this.query,
    required this.top,
    required this.onTap,
  });

  final PlaceResult place;
  final String query;
  final bool top;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final base = ts(15, FontWeight.w600, t.muted);
    final parts = matchParts(place.name, query);
    final d = place.distanceMeters;
    return Semantics(
      button: true,
      label: [
        place.name,
        place.address,
        if (d != null) LocaleFormats.distanceOf(context, d),
      ].where((s) => s.isNotEmpty).join(', '),
      excludeSemantics: true,
      child: Material(
        color: top ? t.tint : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              spacing: 12,
              children: [
                IconTile(
                  icon: place.category.icon,
                  size: 40,
                  radius: 13,
                  iconSize: 20,
                  background: top ? t.tint : t.surface2,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text.rich(
                        parts == null
                            ? TextSpan(text: place.name)
                            : TextSpan(
                                children: [
                                  TextSpan(text: parts.$1),
                                  TextSpan(
                                    text: parts.$2,
                                    style: ts(15, FontWeight.w800, t.text),
                                  ),
                                  TextSpan(text: parts.$3),
                                ],
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: base,
                      ),
                      if (place.address.isNotEmpty)
                        Text(
                          place.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(12, FontWeight.w400, t.muted),
                        ),
                    ],
                  ),
                ),
                if (d != null)
                  Text(
                    LocaleFormats.distanceOf(context, d),
                    style: ts(12, FontWeight.w700, t.faint),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grey placeholder row while searching.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.surface2;
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(h / 2),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [bar(160, 12), bar(110, 10)],
            ),
          ),
        ],
      ),
    );
  }
}

/// Recent row: `clock` tile 36 (surface2, muted), name 15/600, address 12
/// muted and `chev` 18 faint.
class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.place, required this.onTap});

  final PlaceResult place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: [place.name, place.address].where((s) => s.isNotEmpty).join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            spacing: 12,
            children: [
              IconTile(
                icon: 'clock',
                size: 36,
                radius: 11,
                iconSize: 18,
                background: t.surface2,
                iconColor: t.muted,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(15, FontWeight.w600, t.text),
                    ),
                    if (place.address.isNotEmpty)
                      Text(
                        place.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(12, FontWeight.w400, t.muted),
                      ),
                  ],
                ),
              ),
              AppIcon('chev', size: 18, color: t.faint),
            ],
          ),
        ),
      ),
    );
  }
}
