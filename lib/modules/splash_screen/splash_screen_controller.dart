import 'package:flutter_riverpod/flutter_riverpod.dart';

final splashScreenControllerProvider =
    AsyncNotifierProvider.autoDispose<SplashScreenController, void>(
      SplashScreenController.new,
    );

/// Brand splash, first run only: about 1.2 s, or tap to continue.
class SplashScreenController extends AsyncNotifier<void> {
  static const Duration splashDuration = Duration(milliseconds: 1200);

  @override
  Future<void> build() async {
    await Future<void>.delayed(splashDuration);
  }
}
