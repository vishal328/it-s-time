import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/common_buttons.dart';
import 'package:its_time/common/widgets/common_text.dart';
import 'package:its_time/utils/app_size.dart';
import 'package:its_time/utils/app_strings.dart';

class SplashScreenView extends StatelessWidget {
  const SplashScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: commonText(
          text: AppStrings.login,
          fontSize: FontSize.f20,
          fontWeight: FontWeight.w700,
        ),
        centerTitle: true,
        leadingWidth: AppSize.s100,
        leading: commonBackButton(),
      ),
    );
  }
}
