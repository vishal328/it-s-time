import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/l10n/app_localizations.dart';

class OnboardingModel {
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) description;
  final String image;

  const OnboardingModel({
    required this.title,
    required this.description,
    required this.image,
  });
}

String _t1(AppLocalizations l) => l.onb1Title;
String _b1(AppLocalizations l) => l.onb1Body;
String _t2(AppLocalizations l) => l.onb2Title;
String _b2(AppLocalizations l) => l.onb2Body;
String _t3(AppLocalizations l) => l.onb3Title;
String _b3(AppLocalizations l) => l.onb3Body;

final List<OnboardingModel> onboardingList = [
  OnboardingModel(
    title: _t1,
    description: _b1,
    image: AppAssets.onboardingIllustrations[0],
  ),
  OnboardingModel(
    title: _t2,
    description: _b2,
    image: AppAssets.onboardingIllustrations[1],
  ),
  OnboardingModel(
    title: _t3,
    description: _b3,
    image: AppAssets.onboardingIllustrations[2],
  ),
];
