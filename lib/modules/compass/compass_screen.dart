import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/compass/compass_dial.dart';
import 'package:its_time/modules/compass/compass_math.dart';
import 'package:its_time/modules/compass/compass_sources.dart';

/// Design "Compass": heading, direction, a turning dial, and location and
/// accuracy cards. Magnetic north.
class CompassScreen extends ConsumerStatefulWidget {
  const CompassScreen({super.key});

  /// Heading text updates at most this often.
  static const textInterval = Duration(milliseconds: 100);

  @override
  ConsumerState<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends ConsumerState<CompassScreen> {
  StreamSubscription<CompassReading>? _sub;

  /// Smoothed heading, 0–360; null until the first reading.
  double? _heading;

  /// Heading shown as text (throttled).
  double? _shown;

  /// Unwrapped heading in degrees, for the dial's short-way rotation.
  double _unwrapped = 0;
  double? _accuracy;
  DateTime? _lastText;

  LatLng? _position;
  bool? _locationAllowed;

  @override
  void initState() {
    super.initState();
    _sub = ref.read(compassStreamProvider)?.listen(_onReading);
    _loadLocation();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onReading(CompassReading r) {
    final raw = r.heading;
    if (raw == null) {
      setState(() {
        _heading = null;
        _shown = null;
        _accuracy = r.accuracy;
      });
      return;
    }
    final prev = _heading;
    final next = prev == null
        ? CompassMath.normalize(raw)
        : CompassMath.smooth(prev, raw);
    final before = _unwrapped;
    _unwrapped = prev == null
        ? next
        : _unwrapped + CompassMath.delta(prev, next);
    // Light click when passing N, E, S or W.
    if (prev != null && (before / 90).floor() != (_unwrapped / 90).floor()) {
      HapticFeedback.selectionClick();
    }
    final now = AppUtils.now();
    final showText =
        _lastText == null ||
        now.difference(_lastText!) >= CompassScreen.textInterval;
    setState(() {
      _heading = next;
      _accuracy = r.accuracy;
      if (showText) {
        _shown = next;
        _lastText = now;
      }
    });
  }

  Future<void> _loadLocation() async {
    final loc = ref.read(compassLocationProvider);
    try {
      final allowed = await loc.hasPermission();
      if (!mounted) return;
      setState(() => _locationAllowed = allowed);
      if (!allowed) return;
      final last = await loc.lastKnown();
      if (mounted && last != null) setState(() => _position = last);
      final now = await loc.current();
      if (mounted && now != null) setState(() => _position = now);
    } catch (_) {
      // Location off or unavailable: keep what we have.
    }
  }

  Future<void> _askLocation() async {
    final granted = await ref.read(compassLocationProvider).requestPermission();
    if (granted) await _loadLocation();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final hasSensor = ref.watch(compassStreamProvider) != null;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.compass,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(child: hasSensor ? _compass(context) : const _NoCompass()),
          ],
        ),
      ),
    );
  }

  Widget _compass(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final shown = _shown;
    final degrees = shown == null ? null : CompassMath.degrees(shown);
    final direction = shown == null ? '' : CompassMath.direction(l10n, shown);
    const tabular = [FontFeature.tabularFigures()];

    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              28 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              children: [
                Text(
                  degrees == null ? '—°' : '$degrees°',
                  style: ts(
                    56,
                    FontWeight.w800,
                    t.text,
                    height: 1.1,
                  ).copyWith(fontFeatures: tabular),
                ),
                const SizedBox(height: 4),
                Text(direction, style: ts(18, FontWeight.w700, t.tintText)),
                const SizedBox(height: 4 + 18),
                const CompassPointer(),
                const SizedBox(height: 4),
                CompassDial(
                  turns: _unwrapped / 360,
                  semanticLabel: degrees == null
                      ? l10n.compass
                      : l10n.compassDialLabel(direction, degrees),
                ),
                const Spacer(),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _locationCard(context)),
                    const SizedBox(width: 10),
                    Expanded(child: _accuracyCard(context)),
                  ],
                ),
                const SizedBox(height: 4 + 8),
                Text(
                  l10n.compassTip,
                  textAlign: TextAlign.center,
                  style: ts(13, FontWeight.w400, t.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _locationCard(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final p = _position;
    final denied = _locationAllowed == false;
    final value = Text(
      denied
          ? l10n.allowLocation
          : p == null
          ? '—'
          : CompassMath.coordinates(p.latitude, p.longitude),
      style: ts(15, FontWeight.w700, denied ? t.tintText : t.text),
    );
    return _InfoCard(
      label: l10n.location,
      value: value,
      onTap: denied ? _askLocation : null,
    );
  }

  Widget _accuracyCard(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final level = accuracyLevel(_accuracy, hasHeading: _heading != null);
    final (String text, Color color) = switch (level) {
      CompassAccuracy.high => (l10n.accuracyHigh, const Color(0xFF16A34A)),
      CompassAccuracy.medium => (l10n.accuracyMedium, const Color(0xFFF97316)),
      CompassAccuracy.low => (l10n.accuracyLow, t.danger),
      null => ('—', t.text),
    };
    return _InfoCard(
      label: l10n.accuracy,
      value: Text(text, style: ts(15, FontWeight.w700, color)),
    );
  }
}

/// `AppCard`, padding 12 14: label 12/600 muted over a 15/700 value.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.label, required this.value, this.onTap});

  final String label;
  final Widget value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = AppCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: ts(12, FontWeight.w600, context.tokens.muted)),
            value,
          ],
        ),
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: card,
      ),
    );
  }
}

class _NoCompass extends StatelessWidget {
  const _NoCompass();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const IconTile(icon: 'compass', size: 64, radius: 20),
            const SizedBox(height: 16),
            Text(
              l10n.noCompassTitle,
              textAlign: TextAlign.center,
              style: ts(18, FontWeight.w700, t.text),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.noCompassBody,
              textAlign: TextAlign.center,
              style: ts(14, FontWeight.w400, t.muted),
            ),
          ],
        ),
      ),
    );
  }
}
