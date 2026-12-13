import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/setup_widgets.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/photo_sheet.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/profile_avatar.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/avatar_picker.dart';
import 'package:its_time/services/profile_service.dart';

/// Designs "AvatarEmpty", "AvatarPicked" and "AvatarPhoto" (step 2 of 3).
class AvatarSetupScreen extends ConsumerWidget {
  const AvatarSetupScreen({super.key});

  Future<void> _openPhotoSheet(BuildContext context, WidgetRef ref) =>
      changeProfilePhoto(context, ref);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final p = ref.watch(profileProvider);
    final picked = p.avatarKind != AvatarKind.initial;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            SetupTopBar(
              step: 2,
              total: 3,
              onBack: () => AppNavigation.goToName(context),
              onSkip: () => AppNavigation.goToPermissions(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
                child: Column(
                  children: [
                    BigAvatar(onCamera: () => _openPhotoSheet(context, ref)),
                    const SizedBox(height: 14 + 7),
                    const StepLabel(step: 2, total: 3),
                    const SizedBox(height: 6),
                    Text(
                      l10n.avatarTitle,
                      textAlign: TextAlign.center,
                      style: ts(26, FontWeight.w800, t.text, height: 1.25),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.avatarBody,
                      textAlign: TextAlign.center,
                      style: ts(15, FontWeight.w400, t.muted, height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    if (picked)
                      HomePreviewCard(
                        name: p.userName,
                        leading: const ProfileAvatar(size: 40),
                      )
                    else
                      _NameCard(
                        name: p.userName,
                        onEdit: () => AppNavigation.goToName(context),
                      ),
                    const SizedBox(height: 14),
                    BuddyGrid(
                      selectedId: p.avatarKind == AvatarKind.buddy
                          ? p.avatarBuddy
                          : null,
                      onPhoto: () => _openPhotoSheet(context, ref),
                      onBuddy: (id) =>
                          ref.read(profileProvider.notifier).selectBuddy(id),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                12,
                24,
                28 + MediaQuery.paddingOf(context).bottom,
              ),
              // Works with nothing picked: the initial is used.
              child: AppButton.primary(
                label: l10n.continueLabel,
                trailingChevron: true,
                onTap: () => AppNavigation.goToPermissions(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NameCard extends StatelessWidget {
  const _NameCard({required this.name, required this.onEdit});

  final String name;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.yourName, style: ts(12, FontWeight.w400, t.muted)),
                Text(
                  name.isEmpty ? '—' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(17, FontWeight.w800, t.text),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: l10n.yourName,
            child: GestureDetector(
              onTap: onEdit,
              child: IconTile(icon: 'edit', size: 36, radius: 12, iconSize: 18),
            ),
          ),
        ],
      ),
    );
  }
}
