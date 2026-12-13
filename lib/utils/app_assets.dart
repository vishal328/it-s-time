class AppAssets {
  /// Logo mark only, without the wordmark (brand splash).
  static const splashMark = "assets/icons/splash_mark.svg";

  /// Design line icons (24 viewBox, stroke 2). Use with `AppIcon('name')`.
  static const uiIcons = "assets/icons/ui";
  static String uiIcon(String name) => "$uiIcons/$name.svg";

  static const onboardingDir = "assets/onboarding";
  static const onboardingIllustrations = [
    "$onboardingDir/onboarding_1.png",
    "$onboardingDir/onboarding_2.png",
    "$onboardingDir/onboarding_3.png",
  ];

  static const avatarsDir = "assets/avatars";
  static String avatar(String id) => "$avatarsDir/$id.png";
}
