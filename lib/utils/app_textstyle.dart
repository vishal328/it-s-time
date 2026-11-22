
import 'package:flutter/material.dart';
import 'package:its_time/constant/constant.dart';
import 'package:its_time/utils/app_colors.dart';
import 'package:its_time/utils/app_size.dart';

class AppTextStyle {
  static TextStyle appTextStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    TextOverflow? overflow,
  }) {
    return TextStyle(
      fontSize: fontSize ?? FontSize.f15,
      fontWeight: fontWeight ?? FontWeight.w500,
      color: color ?? AppColors.black,
      overflow: overflow ?? TextOverflow.ellipsis,
      fontFamily: Constant.fontFamily,
    );
  }
}
