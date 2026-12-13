import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/modules/onboarding/onboarding_model.dart';

/// Argument is the page to open on (Back from Name opens page 3).
final onboardingControllerProvider = NotifierProvider.autoDispose
    .family<OnboardingController, int, int>(OnboardingController.new);

/// State is the index of the page currently shown.
class OnboardingController extends Notifier<int> {
  OnboardingController(this.initialPage);

  final int initialPage;
  late final PageController pageController;

  static const _duration = Duration(milliseconds: 300);

  @override
  int build() {
    pageController = PageController(initialPage: initialPage);
    ref.onDispose(pageController.dispose);
    return initialPage;
  }

  bool get isFirstPage => state == 0;
  bool get isLastPage => state == onboardingList.length - 1;

  void onPageChanged(int index) => state = index;

  void onNext(BuildContext context) {
    if (isLastPage) {
      _finish(context);
      return;
    }
    pageController.nextPage(duration: _duration, curve: Curves.easeInOut);
  }

  void onBack() =>
      pageController.previousPage(duration: _duration, curve: Curves.easeInOut);

  /// Skip and "Let's start" both go to the Name step.
  void onSkip(BuildContext context) => _finish(context);

  void _finish(BuildContext context) => AppNavigation.goToName(context);
}
