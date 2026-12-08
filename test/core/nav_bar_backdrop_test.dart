// Android with the 3-button navigation bar: every page paints a solid band behind the buttons, so
// lists never show through them; gesture navigation (a thin handle) keeps the page edge to edge, and
// the gradient welcome screen runs under the bar.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/theme/app_colors.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile;

void main() {
  void phone(double navBar) {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
    view.padding = FakeViewPadding(top: 141, bottom: navBar * 3);
    view.viewPadding = FakeViewPadding(top: 141, bottom: navBar * 3);
  }

  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.reset();
  });

  final band = find.byKey(const Key('nav-bar-backdrop'));

  testWidgets('3-button bar: Home has a solid band behind the buttons, in the page background', (tester) async {
    phone(48);
    await pumpVibraApp(tester, server: FakeProfile().call);
    expect(band, findsOneWidget);
    expect(tester.getSize(band).height, 48);
    expect(tester.getBottomLeft(band).dy, 844);
    expect(tester.widget<ColoredBox>(band).color, AppColors.light.bg);
    // Dark buttons on the light band, and no system contrast layer over it.
    final style = tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.ancestor(of: band, matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)).first,
        )
        .value;
    expect(style.systemNavigationBarIconBrightness, Brightness.dark);
    expect(style.systemNavigationBarContrastEnforced, false);
  });

  testWidgets('gesture navigation: no band, the page stays edge to edge', (tester) async {
    phone(24);
    await pumpVibraApp(tester, server: FakeProfile().call);
    expect(band, findsNothing);
  });

  testWidgets('the welcome screen\'s gradient runs under the 3-button bar', (tester) async {
    phone(48);
    await pumpVibraApp(tester, server: FakeProfile().call, signedInAs: null);
    await settle(tester);
    expect(find.byKey(const Key('welcome-email')), findsOneWidget);
    expect(tester.widget<ColoredBox>(band).color, Colors.transparent);
  });
}
