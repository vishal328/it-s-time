// Debug builds only: push status for this device, the permission prompt (the real flow is A-04), and the
// last push that was tapped. An admin test push with route /dev/push opens this screen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/push/push_providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/ui_state.dart';

class PushTestScreen extends ConsumerStatefulWidget {
  const PushTestScreen({super.key});

  @override
  ConsumerState<PushTestScreen> createState() => _PushTestScreenState();
}

class _PushTestScreenState extends ConsumerState<PushTestScreen> with UiStateMixin {
  bool? _permission;
  String? _deviceId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final backend = ref.read(pushBackendProvider);
    final permission = backend.available ? await backend.hasPermission() : false;
    final id = await ref.read(secureStoreProvider).deviceId();
    if (mounted) {
      ui.update(() {
        _permission = permission;
        _deviceId = id;
      });
    }
  }

  Future<void> _allow() async {
    ui.update(() => _busy = true);
    final ok = await ref.read(pushBackendProvider).requestPermission();
    await ref.read(pushServiceProvider).register();
    if (mounted) {
      ui.update(() {
        _permission = ok;
        _busy = false;
      });
    }
  }

  Future<void> _registerAgain() async {
    ui.update(() => _busy = true);
    await ref.read(pushServiceProvider).register();
    if (mounted) ui.update(() => _busy = false);
  }

  Widget _row(String label, String value, {bool good = false}) {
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
              style: VibraType.bodyStrong.copyWith(color: good ? c.online : c.ink),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final service = ref.watch(pushServiceProvider);
    final available = ref.watch(pushBackendProvider).available;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: c.bg,
        title: Text(context.t('pushTest.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
        leading: IconButton(icon: const VIcon(VIcons.back), onPressed: () => Navigator.of(context).maybePop()),
      ),
      body: ValueListenableBuilder<PushState>(
        valueListenable: service.state,
        builder: (context, state, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(context.t('pushTest.body'), style: VibraType.bodySmall.copyWith(color: c.muted)),
            const SizedBox(height: 16),
            if (state.lastOpened != null) ...[
              VibraCard(
                key: const Key('opened-push'),
                child: Row(
                  children: [
                    VIcon(VIcons.bell, color: c.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('pushTest.opened'), style: VibraType.caption.copyWith(color: c.muted)),
                          Text(state.lastOpened!.title ?? '', style: VibraType.headline.copyWith(color: c.ink)),
                          if (state.lastOpened!.body != null)
                            Text(state.lastOpened!.body!, style: VibraType.bodySmall.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            VibraCard(
              child: Column(
                children: [
                  _row(context.t('pushTest.firebase'), context.t(available ? 'pushTest.on' : 'pushTest.off'), good: available),
                  _row(
                    context.t('pushTest.permission'),
                    context.t(_permission == true ? 'pushTest.allowed' : 'pushTest.notAllowed'),
                    good: _permission == true,
                  ),
                  _row(
                    context.t('pushTest.registration'),
                    context.t('pushTest.reg.${state.registration.name}', {'error': state.error ?? ''}),
                    good: state.registration == PushRegistration.registered,
                  ),
                  _row(context.t('pushTest.device'), _deviceId ?? '…'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (available && _permission != true)
              VibraButton(
                label: context.t('pushTest.allow'),
                variant: VibraButtonVariant.gradient,
                icon: const VIcon(VIcons.bell),
                loading: _busy,
                onPressed: _allow,
              ),
            if (available && _permission == true)
              VibraButton(
                label: context.t('pushTest.registerAgain'),
                variant: VibraButtonVariant.ghost,
                icon: const VIcon(VIcons.refresh),
                loading: _busy,
                onPressed: _registerAgain,
              ),
          ],
        ),
      ),
    );
  }
}
