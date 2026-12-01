// "Allow location?" (prototype toggleNearby): a centered modal that explains why before the system
// prompt shows. Refused, blocked or not found: Worldwide stays and a toast says so. D-04's Nearby
// chip calls [askForNearby] and turns Nearby on only when it returns true.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/location_source.dart';
import '../data/nearby_location.dart';
import '../../../core/ui/vibra_icons.dart';

/// Shares the coarse location for Nearby, explaining first when the system has not said yes yet.
/// True when Nearby can be used.
Future<bool> askForNearby(BuildContext context, WidgetRef ref) async {
  final nearby = ref.read(nearbyLocationProvider);
  final lang = Localizations.localeOf(context).languageCode;
  final access = await nearby.access();
  if (!context.mounted) return false;

  if (access != LocationAccess.granted) {
    final allowed = await showVibraCenterModal<bool>(context, builder: (_) => _AllowLocation(access: access));
    if (!context.mounted) return false;
    if (access == LocationAccess.deniedForever || access == LocationAccess.serviceOff) {
      // Settings is the only way; the person comes back and taps Nearby again.
      if (allowed == true) await nearby.openSettings(service: access == LocationAccess.serviceOff);
      if (context.mounted) VibraToast.show(context, context.t('location.refused'));
      return false;
    }
    if (allowed != true) {
      VibraToast.show(context, context.t('location.refused'));
      return false;
    }
  }

  final outcome = await nearby.share(lang: lang);
  if (!context.mounted) return outcome == NearbyOutcome.on;
  final toast = switch (outcome) {
    NearbyOutcome.on => null,
    NearbyOutcome.failed => context.t('location.failed'),
    _ => context.t('location.refused'),
  };
  if (toast != null) VibraToast.show(context, toast);
  return outcome == NearbyOutcome.on;
}

class _AllowLocation extends StatelessWidget {
  const _AllowLocation({required this.access});
  final LocationAccess access;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = access == LocationAccess.deniedForever || access == LocationAccess.serviceOff;
    final body = switch (access) {
      LocationAccess.deniedForever => 'location.allow.blockedBody',
      LocationAccess.serviceOff => 'location.allow.serviceOffBody',
      _ => 'location.allow.body',
    };
    return Column(
      key: const Key('allow-location'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The prototype's 48 px pin (an icon, no emoji).
        Center(child: VIcon(VIcons.pin, size: 48, color: context.colors.primary)),
        Text(
          context.t('location.allow.title'),
          textAlign: TextAlign.center,
          style: VibraType.titleSmall.copyWith(color: c.ink),
        ),
        const SizedBox(height: 12),
        Text(
          context.t(body),
          textAlign: TextAlign.center,
          style: VibraType.note.copyWith(color: c.muted),
        ),
        const SizedBox(height: 18),
        VibraButton(
          key: const Key('allow-location-allow'),
          label: context.t(settings ? 'location.allow.openSettings' : 'location.allow.allow'),
          variant: VibraButtonVariant.gradient,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        VibraButton(
          key: const Key('allow-location-not-now'),
          label: context.t('location.allow.notNow'),
          variant: VibraButtonVariant.white,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
