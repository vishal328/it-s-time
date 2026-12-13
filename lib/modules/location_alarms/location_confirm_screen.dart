import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/location_alarms/geocoding_service.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_draft.dart';
import 'package:its_time/modules/location_alarms/location_flow.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_search_screen.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/map_config.dart';
import 'package:its_time/modules/location_alarms/map_type_sheet.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:latlong2/latlong.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Other places on the map: small pins, and their rings when on.
List<Widget> otherPlaceLayers(
  MapSettings settings,
  List<LocationAlarm> alarms, {
  String? except,
}) {
  final others = [
    for (final a in alarms)
      if (a.id != except) a,
  ];
  if (!settings.showPlaces || others.isEmpty) return const [];
  return [
    if (settings.showRings)
      RingLayer(
        rings: [
          for (final a in others)
            Ring(a.point, a.radius.toDouble(), fillOpacity: .08),
        ],
      ),
    MarkerLayer(
      markers: [
        for (final a in others)
          pinMarker(a.point, scale: .6, color: a.placeType.color),
      ],
    ),
  ];
}

/// Design "LocationConfirm": step 2 of 3. The map fills the screen; drag
/// it under the fixed pin, and the card shows the address there.
class LocationConfirmScreen extends ConsumerStatefulWidget {
  const LocationConfirmScreen({
    super.key,
    required this.draft,
    this.searchBelow = true,
    this.detailsBelow = false,
  });

  final LocationDraft draft;

  /// Find the place is under this screen (a new place): Change goes back.
  final bool searchBelow;

  /// Opened from Details: Confirm place goes back to it.
  final bool detailsBelow;

  @override
  ConsumerState<LocationConfirmScreen> createState() =>
      _LocationConfirmScreenState();
}

class _LocationConfirmScreenState extends ConsumerState<LocationConfirmScreen>
    with TickerProviderStateMixin {
  static const _fallback = LatLng(20, 0);
  static const _zoom = 17.0;

  final _map = MapController();
  late LatLng _center = widget.draft.point ?? _fallback;
  LatLng? _me;
  Timer? _idle;
  bool _moving = false;
  bool _resolving = false;
  bool _dragged = false;
  int _lookup = 0;
  AnimationController? _fly;

  LocationDraft get _draft => widget.draft;

  @override
  void initState() {
    super.initState();
    _draft.addListener(_draftChanged);
    _me = ref.read(locationTrackerProvider).fix?.point;
    if (_me == null) {
      unawaited(
        ref.read(locationSourceProvider).lastKnown().then((p) {
          if (mounted && p != null) setState(() => _me = p);
        }),
      );
    }
    if (_draft.placeName.isEmpty) {
      _resolving = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _resolve());
    }
  }

  @override
  void dispose() {
    _draft.removeListener(_draftChanged);
    _idle?.cancel();
    _fly?.dispose();
    _map.dispose();
    super.dispose();
  }

  /// Search picked another place (Change): go there.
  void _draftChanged() {
    final p = _draft.point;
    if (!mounted) return;
    if (p != null && p != _center) {
      _center = p;
      _map.move(p, _map.camera.zoom);
    }
    setState(() {});
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _onPosition(MapCamera camera, bool gesture) {
    _center = camera.center;
    if (gesture && !_dragged) setState(() => _dragged = true);
    if (!gesture && _fly == null) return;
    if (!_moving) setState(() => _moving = true);
    _idle?.cancel();
    _idle = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() => _moving = false);
      _draft.moveTo(_center, clearAddress: false);
      _resolve();
    });
  }

  /// The address at the pin.
  Future<void> _resolve() async {
    final at = _center;
    final n = ++_lookup;
    setState(() => _resolving = true);
    PlaceResult? place;
    try {
      place = await ref
          .read(geocodingServiceProvider)
          .reverse(at, language: placeLanguage(context, ref));
    } on Object {
      place = null;
    }
    if (!mounted || n != _lookup) return;
    _draft.removeListener(_draftChanged);
    _draft.setPlace(
      PlaceResult(
        name: place?.name ?? '',
        address: place?.address ?? '',
        lat: at.latitude,
        lon: at.longitude,
        category: place?.category ?? PlaceCategory.pin,
      ),
    );
    _draft.addListener(_draftChanged);
    setState(() => _resolving = false);
  }

  /// Animates the map to your position (asks for location first).
  Future<void> _locate() async {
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
    setState(() => _me = here);
    _flyTo(here);
  }

  void _flyTo(LatLng to) {
    _fly?.dispose();
    final from = _center;
    final zoom = _map.camera.zoom;
    if (_still) {
      _fly = null;
      _map.move(to, zoom);
      _center = to;
      _draft.moveTo(to, clearAddress: false);
      _resolve();
      return;
    }
    final c = _fly = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    final curve = CurvedAnimation(parent: c, curve: Curves.easeInOut);
    c.addListener(() {
      final v = curve.value;
      _map.move(
        LatLng(
          from.latitude + (to.latitude - from.latitude) * v,
          from.longitude + (to.longitude - from.longitude) * v,
        ),
        zoom,
      );
    });
    c.forward();
  }

  void _change() {
    if (widget.searchBelow) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).push(
        appRoute<void>(
          LocationSearchScreen(
            draft: _draft,
            initialText: _draft.placeName,
            confirmBelow: true,
          ),
        ),
      );
    }
  }

  void _confirm() {
    _draft.moveTo(_center, clearAddress: false);
    if (widget.detailsBelow) {
      Navigator.of(context).pop();
    } else {
      LocationFlow.toDetails(context, _draft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final pad = MediaQuery.paddingOf(context);
    final settings = ref.watch(mapSettingsProvider);
    final me =
        ref.watch(locationTrackerProvider.select((s) => s.fix?.point)) ?? _me;
    final alarms = ref.watch(locationAlarmsProvider);
    final lift = _moving && !_still;
    return StatusBarStyle(
      lightIcons: settings.type == MapType.satellite ? true : null,
      child: Scaffold(
        backgroundColor: t.bg,
        resizeToAvoidBottomInset: false,
        body: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  label: l10n.dragMapTip,
                  child: PlaceMap(
                    controller: _map,
                    center: _center,
                    zoom: _zoom,
                    type: settings.type,
                    interactive: true,
                    onPositionChanged: _onPosition,
                    children: [
                      ...otherPlaceLayers(
                        settings,
                        alarms,
                        except: _draft.editingId,
                      ),
                      if (me != null) MarkerLayer(markers: [meMarker(me)]),
                    ],
                  ),
                ),
              ),
              // The pin: its tip on the map's centre; lifts 8 while moving.
              Positioned(
                left: 0,
                right: 0,
                top: box.maxHeight / 2 - 4,
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 150),
                      scale: lift ? .7 : 1,
                      child: const PinShadow(),
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: Duration(milliseconds: _still ? 0 : 150),
                left: 0,
                right: 0,
                top:
                    box.maxHeight / 2 -
                    PlacePin.sizeAt(1.25).height +
                    1.5 -
                    (lift ? 8 : 0),
                child: IgnorePointer(
                  child: Center(child: PlacePin(scale: 1.25, color: t.primary)),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: pad.top + 4,
                child: Row(
                  spacing: 10,
                  children: [
                    MapRoundButton(
                      icon: 'back',
                      label: l10n.back,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: MapSurface(
                        label: l10n.searchPlaceOrAddress,
                        onTap: _change,
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            spacing: 10,
                            children: [
                              AppIcon('search', size: 20, color: t.muted),
                              Expanded(
                                child: Text(
                                  _draft.placeName.isEmpty
                                      ? l10n.searchPlaceOrAddress
                                      : _draft.placeName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ts(
                                    15,
                                    FontWeight.w600,
                                    _draft.placeName.isEmpty ? t.muted : t.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!_dragged)
                Positioned(
                  left: 0,
                  right: 0,
                  top: pad.top + 72,
                  child: IgnorePointer(
                    child: Center(
                      child: MapLabel(text: l10n.dragMapTip, icon: 'pin'),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          MapAttribution(type: settings.type),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              spacing: 10,
                              children: [
                                MapTypeButton(
                                  type: settings.type,
                                  onTap: () => showMapTypeSheet(context),
                                ),
                                MapRoundButton(
                                  icon: 'locate',
                                  label: l10n.useMyLocation,
                                  iconColor: t.tintText,
                                  onTap: _locate,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: EdgeInsets.fromLTRB(12, 0, 12, 24 + pad.bottom),
                      child: _AddressCard(
                        draft: _draft,
                        center: _center,
                        me: me,
                        resolving: _resolving || _moving,
                        onChange: _change,
                        onConfirm: _confirm,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom card: step 2 label, type tile, name, address (or "Finding the
/// address…"), coordinates and distance, Change and Confirm place.
class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.draft,
    required this.center,
    required this.me,
    required this.resolving,
    required this.onChange,
    required this.onConfirm,
  });

  final LocationDraft draft;
  final LatLng center;
  final LatLng? me;
  final bool resolving;
  final VoidCallback onChange;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final name = draft.placeName.isEmpty ? l10n.pinnedPlace : draft.placeName;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x400F172A),
            offset: Offset(0, 16),
            blurRadius: 40,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            stepTitle(l10n, 2, l10n.stepConfirmAddress),
            style: ts(12, FontWeight.w800, t.tintText),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              TypeTile(type: draft.placeType),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      resolving && draft.placeName.isEmpty
                          ? l10n.findingAddress
                          : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(18, FontWeight.w800, t.text),
                    ),
                    if (resolving)
                      const _Shimmer()
                    else if (draft.address.isNotEmpty)
                      Text(
                        draft.address,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13, FontWeight.w400, t.muted, height: 1.45),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: [
                        Text(
                          coordinatesText(center),
                          style: ts(12, FontWeight.w700, t.muted),
                        ),
                        if (me != null) ...[
                          Text('·', style: ts(12, FontWeight.w700, t.muted)),
                          Text(
                            l10n.distanceAway(
                              LocaleFormats.distanceOf(
                                context,
                                metresBetween(me!, center),
                              ),
                            ),
                            style: ts(12, FontWeight.w700, t.muted),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: OutlineButton(label: l10n.change, onTap: onChange),
              ),
              Expanded(
                flex: 2,
                child: AppButton.primary(
                  label: l10n.confirmPlace,
                  leadingIcon: 'check',
                  height: 52,
                  onTap: onConfirm,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Height 52, radius 16, 1.5 border, text 16/700.
class OutlineButton extends StatelessWidget {
  const OutlineButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: t.border, width: 1.5),
    );
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(label, style: ts(16, FontWeight.w700, t.text)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two grey lines standing in for the address while it's found.
class _Shimmer extends StatefulWidget {
  const _Shimmer();

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.surface2;
    return Semantics(
      label: context.l10n.findingAddress,
      child: FadeTransition(
        opacity: Tween(begin: 1.0, end: .5).animate(_c),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              FractionallySizedBox(widthFactor: .9, child: _bar(c)),
              FractionallySizedBox(widthFactor: .6, child: _bar(c)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(Color c) => Container(
    height: 11,
    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
  );
}
