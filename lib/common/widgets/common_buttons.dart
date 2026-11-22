import 'package:flutter/material.dart';
import 'package:its_time/utils/app_box_decoration.dart';

Widget commonBackButton() {
  return Container(
    decoration: BoxDecoration(
      border: CardBorder.buttonBorder(),
      borderRadius: CardBorderRadius.buttonBorderRadius(),
    ),
  );
}
