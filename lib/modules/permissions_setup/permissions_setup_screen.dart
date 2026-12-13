import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/services/permission_service.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:permission_handler/permission_handler.dart';

/// Design "Permissions". Both bottom buttons finish the first-run flow.
class PermissionsSetupScreen extends ConsumerStatefulWidget {
  const PermissionsSetupScreen({super.key});

  @override
  ConsumerState<PermissionsSetupScreen> createState() =>
      _PermissionsSetupScreenState();
}

class _PermissionsSetupScreenState extends ConsumerState<PermissionsSetupScreen>
    with WidgetsBindingObserver {
  bool _notifAllowed = false;
  bool _locAllowed = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The user may grant from the system Settings page and come back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final n = await PermissionService.isGranted(Permission.notification);
    final l = await PermissionService.isGranted(Permission.locationWhenInUse);
    if (!mounted) return;
    setState(() {
      _notifAllowed = n;
      _locAllowed = l;
    });
  }

  /// Notifications, then exact alarms on Android 12+: alarms cannot ring
  /// on time without it.
  Future<void> _allowNotifications() async {
    final ok = await PermissionService.request(Permission.notification);
    if (ok && Platform.isAndroid) {
      await PermissionService.request(Permission.scheduleExactAlarm);
    }
    await _refresh();
  }

  Future<void> _allowLocation() async {
    await PermissionService.request(Permission.locationWhenInUse);
    await _refresh();
  }

  /// Continue: asks for whatever isn't allowed yet, then goes Home.
  /// Permissions the phone blocks for good are skipped (no jump to the
  /// phone's Settings here; the card buttons do that).
  Future<void> _continue() async {
    if (_finishing) return;
    _finishing = true;
    if (!_notifAllowed &&
        await PermissionService.requestIfAskable(Permission.notification) &&
        Platform.isAndroid) {
      await PermissionService.requestIfAskable(Permission.scheduleExactAlarm);
    }
    if (!_locAllowed) {
      await PermissionService.requestIfAskable(Permission.locationWhenInUse);
    }
    await _finish();
  }

  Future<void> _finish() async {
    await ref.read(profileProvider.notifier).setFirstRunDone();
    if (mounted) AppNavigation.goToHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final padding = MediaQuery.paddingOf(context);

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(top: padding.top + 20, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const IconTile(icon: 'shield', size: 64, radius: 22),
                          const SizedBox(height: 10 + 10),
                          Text(
                            l10n.permTitle,
                            style: ts(28, FontWeight.w800, t.text, height: 1.2),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.permBody,
                            style: ts(
                              16,
                              FontWeight.w400,
                              t.muted,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                      child: Column(
                        children: [
                          _PermissionCard(
                            icon: 'bell',
                            title: l10n.permNotifTitle,
                            body: l10n.permNotifBody,
                            allowed: _notifAllowed,
                            button: AppButton.primary(
                              label: l10n.allow,
                              onTap: _allowNotifications,
                              height: 40,
                              radius: 12,
                              fontSize: 14,
                              expand: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _PermissionCard(
                            icon: 'pin',
                            title: l10n.permLocTitle,
                            body: l10n.permLocBody,
                            allowed: _locAllowed,
                            button: AppButton.secondary(
                              label: l10n.allowWhileInUse,
                              onTap: _allowLocation,
                              height: 40,
                              radius: 12,
                              fontSize: 14,
                              expand: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 12, 24, 40 + padding.bottom),
              child: Column(
                children: [
                  AppButton.primary(
                    label: l10n.continueLabel,
                    onTap: _continue,
                  ),
                  const SizedBox(height: 6),
                  AppButton.ghost(label: l10n.doLater, onTap: _finish),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.allowed,
    required this.button,
  });

  final String icon;
  final String title;
  final String body;
  final bool allowed;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: icon, size: 48, radius: 16),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ts(16, FontWeight.w700, t.text)),
                    const SizedBox(height: 2),
                    Text(
                      body,
                      style: ts(14, FontWeight.w400, t.muted, height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: allowed ? const _AllowedChip() : button,
          ),
        ],
      ),
    );
  }
}

/// Shown after a grant. Not drawn in the design (see plan, open question 2).
class _AllowedChip extends StatelessWidget {
  const _AllowedChip();

  static const _green = Color(0xFF16A34A);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = t.isDark ? const Color(0xFF4ADE80) : _green;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: t.isDark ? 0.15 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon('check', size: 16, strokeWidth: 3, color: fg),
          const SizedBox(width: 6),
          Text(context.l10n.allowed, style: ts(14, FontWeight.w700, fg)),
        ],
      ),
    );
  }
}
