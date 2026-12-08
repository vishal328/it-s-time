// Shown instead of the app when the remote config says so: maintenance, or this version is too old.
// "Try again" refetches the config; the router moves on by itself when the config allows it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_icons.dart';

class _GateScreen extends ConsumerWidget {
  const _GateScreen({required this.icon, required this.title, required this.body, this.detail});
  final VIconData icon;
  final String title;
  final String body;
  final String? detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final loading = ref.watch(configProvider).isLoading;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
                child: Center(child: VIcon(icon, size: 44, color: c.onPrimary)),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: VibraType.titleMedium.copyWith(color: c.ink),
              ),
              const SizedBox(height: 10),
              Text(
                body,
                textAlign: TextAlign.center,
                style: VibraType.body.copyWith(color: c.muted),
              ),
              if (detail != null) ...[
                const SizedBox(height: 14),
                Text(
                  detail!,
                  textAlign: TextAlign.center,
                  style: VibraType.caption.copyWith(color: c.subtle),
                ),
              ],
              const Spacer(),
              VibraButton(
                label: context.t('common.retry'),
                variant: VibraButtonVariant.ghost,
                loading: loading,
                icon: const VIcon(VIcons.refresh),
                onPressed: () => ref.invalidate(configProvider),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = ref.watch(launchStateProvider).config?.config.maintenance.message ?? '';
    return _GateScreen(
      icon: VIcons.gear,
      title: context.t('maintenance.title'),
      // The admin's message when there is one.
      body: message.isNotEmpty ? message : context.t('maintenance.body'),
    );
  }
}

class ForceUpdateScreen extends ConsumerWidget {
  const ForceUpdateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(launchStateProvider);
    final ios = ref.watch(platformProvider) == TargetPlatform.iOS;
    return _GateScreen(
      icon: VIcons.download,
      title: context.t('update.title'),
      body: '${context.t('update.body')}\n\n${context.t(ios ? 'update.ios' : 'update.android')}',
      detail: context.t('update.versions', {'current': state.installedVersion ?? '?', 'minimum': state.minimumVersion ?? '?'}),
    );
  }
}
