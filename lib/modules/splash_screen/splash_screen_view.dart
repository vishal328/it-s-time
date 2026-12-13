import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/splash_screen/splash_screen_controller.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

/// Brand splash (design "SplashBrand"), shown on first run only.
class SplashScreenView extends ConsumerStatefulWidget {
  const SplashScreenView({super.key});

  @override
  ConsumerState<SplashScreenView> createState() => _SplashScreenViewState();
}

class _SplashScreenViewState extends ConsumerState<SplashScreenView> {
  bool _left = false;

  @override
  void initState() {
    super.initState();
    // The first route ('/') isn't named after a screen: log it here.
    Telemetry.screen('splash_screen');
  }

  void _continue() {
    if (_left || !mounted) return;
    _left = true;
    AppNavigation.goToLanguage(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(splashScreenControllerProvider, (_, next) {
      if (next.hasValue) _continue();
    });
    final t = context.tokens;
    final l10n = context.l10n;

    return StatusBarStyle(
      lightIcons: true,
      child: Scaffold(
        backgroundColor: t.isDark ? t.hero : AppColors.primary,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _continue,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _ring(520, 0.12),
              _ring(380, 0.16),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 200x200 logo box; the mark itself is 130 wide inside it.
                  SizedBox.square(
                    dimension: 200,
                    child: Center(
                      child: SvgPicture.asset(
                        AppAssets.splashMark,
                        width: 130,
                        colorFilter: const ColorFilter.mode(
                          AppColors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.appName,
                    style: ts(44, FontWeight.w700, AppColors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tagline,
                    textAlign: TextAlign.center,
                    style: ts(16, FontWeight.w400, AppColors.lightBlue),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ring(double size, double opacity) => IgnorePointer(
    child: OverflowBox(
      maxWidth: size,
      maxHeight: size,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white.withValues(alpha: opacity)),
        ),
      ),
    ),
  );
}
