import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/profile_avatar.dart';
import 'package:its_time/modules/avatar_setup/buddies.dart';
import 'package:its_time/services/profile_service.dart';

/// Picture pickers shared by the first-run Avatar step (launch T7) and
/// Edit profile.

/// 120 avatar with a primary ring and the camera badge.
class BigAvatar extends StatelessWidget {
  const BigAvatar({super.key, required this.onCamera, this.profile});

  final VoidCallback onCamera;

  /// Shows this instead of the saved profile (Edit profile's draft).
  final ProfileState? profile;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // Ring: 0 0 0 5 surface, 0 0 0 7 primary, shadow 0 12 30 glow.
    // Drawn outside the 120 box like the design's box-shadow.
    return SizedBox.square(
      dimension: 120,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -7,
            top: -7,
            right: -7,
            bottom: -7,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.primary,
                boxShadow: [
                  BoxShadow(
                    color: t.glow,
                    offset: const Offset(0, 12),
                    blurRadius: 30,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: -5,
            top: -5,
            right: -5,
            bottom: -5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.surface,
              ),
            ),
          ),
          ProfileAvatar(size: 120, profile: profile),
          Positioned(
            right: -2,
            bottom: -2,
            child: Semantics(
              button: true,
              label: context.l10n.addPhoto,
              child: GestureDetector(
                onTap: onCamera,
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.bg, width: 3),
                  ),
                  child: const AppIcon(
                    'camera',
                    size: 18,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo cell and the 11 buddies, 4 columns, gap 14; the selected one
/// ringed and ticked.
class BuddyGrid extends StatelessWidget {
  const BuddyGrid({
    super.key,
    required this.selectedId,
    required this.onPhoto,
    required this.onBuddy,
  });

  final String? selectedId;
  final VoidCallback onPhoto;
  final ValueChanged<String> onBuddy;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return GridView.count(
      crossAxisCount: 4,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.none,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        Semantics(
          button: true,
          label: l10n.addPhoto,
          child: GestureDetector(
            onTap: onPhoto,
            child: CustomPaint(
              foregroundPainter: _DashedCirclePainter(color: t.primary),
              child: Container(
                decoration: BoxDecoration(
                  color: t.tint,
                  shape: BoxShape.circle,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon('camera', size: 24, color: t.tintText),
                    const SizedBox(height: 2),
                    Text(
                      l10n.photo,
                      style: ts(11, FontWeight.w800, t.tintText),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (final b in buddies)
          _BuddyCell(
            buddy: b,
            selected: b.id == selectedId,
            onTap: () => onBuddy(b.id),
          ),
      ],
    );
  }
}

class _BuddyCell extends StatelessWidget {
  const _BuddyCell({
    required this.buddy,
    required this.selected,
    required this.onTap,
  });

  final Buddy buddy;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      label: buddy.label(context.l10n),
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: buddy.background(t.isDark),
                  shape: BoxShape.circle,
                  // Ring: 0 0 0 3 bg, 0 0 0 5 primary.
                  boxShadow: selected
                      ? [
                          BoxShadow(color: t.primary, spreadRadius: 5),
                          BoxShadow(color: t.bg, spreadRadius: 3),
                        ]
                      : const [],
                ),
                child: Center(
                  child: Image.asset(
                    AppAssets.avatar(buddy.id),
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
            if (selected)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.bg, width: 2),
                  ),
                  child: const AppIcon(
                    'check',
                    size: 13,
                    strokeWidth: 3,
                    color: AppColors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 2px dashed circle border for the "Photo" cell.
class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final circumference = rect.width * 3.141592653589793;
    const dash = 5.0, gap = 4.0;
    final count = (circumference / (dash + gap)).floor();
    final sweep = 2 * 3.141592653589793 / count;
    final dashSweep = sweep * dash / (dash + gap);
    for (var i = 0; i < count; i++) {
      canvas.drawArc(rect, i * sweep, dashSweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}
