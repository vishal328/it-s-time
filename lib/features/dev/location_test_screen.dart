// Debug builds only (D-02): what the server holds for your location, and the Nearby flow as the S06
// chip will run it (D-04). Open with vibra://app/dev/location.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_toast.dart';
import '../location/data/nearby_location.dart';
import '../location/presentation/nearby_permission.dart';
import '../profile/data/me_controller.dart';
import '../../core/ui/ui_state.dart';

class LocationTestScreen extends ConsumerStatefulWidget {
  const LocationTestScreen({super.key});

  @override
  ConsumerState<LocationTestScreen> createState() => _LocationTestScreenState();
}

class _LocationTestScreenState extends ConsumerState<LocationTestScreen> with UiStateMixin {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    ui.update(() => _busy = true);
    await action();
    if (mounted) ui.update(() => _busy = false);
  }

  Widget _row(String label, String value) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: VibraType.bodySmall.copyWith(color: c.muted)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: VibraType.bodyStrong.copyWith(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final location = ref.watch(meProvider).value?.me.location;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: c.bg,
        title: Text(context.t('dev.location.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
        leading: IconButton(icon: const VIcon(VIcons.back), onPressed: () => Navigator.of(context).maybePop()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          VibraCard(
            child: Column(
              children: [
                _row(context.t('dev.location.saved'), location == null ? context.t('dev.location.none') : '✓'),
                if (location != null) ...[
                  _row(context.t('dev.location.geohash'), location.geohash),
                  _row(context.t('dev.location.city'), location.city ?? '—'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          VibraButton(
            key: const Key('dev-location-share'),
            label: context.t('dev.location.share'),
            variant: VibraButtonVariant.gradient,
            loading: _busy,
            onPressed: () => _run(() async {
              final on = await askForNearby(context, ref);
              if (!on || !context.mounted) return;
              final city = ref.read(meProvider).value?.me.location?.city;
              VibraToast.show(context, city == null ? context.t('location.onNoCity') : context.t('location.on', {'city': city}));
            }),
          ),
          const SizedBox(height: 8),
          VibraButton(
            key: const Key('dev-location-stop'),
            label: context.t('dev.location.stop'),
            variant: VibraButtonVariant.white,
            onPressed: location == null || _busy ? null : () => _run(() => ref.read(nearbyLocationProvider).stop()),
          ),
        ],
      ),
    );
  }
}
