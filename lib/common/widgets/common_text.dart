import 'package:flutter/material.dart';
import 'package:its_time/utils/app_textstyle.dart';

Widget commonText({
  required String text,
  int? mxLine,
  TextOverflow? textOverFlow,
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
}) {
  return Text(
    text,
    maxLines: mxLine,
    overflow: textOverFlow ?? TextOverflow.ellipsis,
    style: AppTextStyle.appTextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      overflow: textOverFlow,
    ),
  );
}
