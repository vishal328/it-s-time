import 'package:flutter/material.dart';
import 'package:its_time/utils/app_colors.dart';

class CardShadows {}

class CardBorder {
  static Border buttonBorder({Color? color}) {
    return Border.all(color: color ?? AppColors.primary);
  }
}

class CardBorderRadius {
  static BorderRadius buttonBorderRadius (){
    return BorderRadius.circular(12);
  }
}
