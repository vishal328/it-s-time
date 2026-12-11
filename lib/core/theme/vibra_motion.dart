// The app's motion: one set of durations and curves, so every press, entrance and switch moves alike.
// Everything that animates checks [VibraMotion.reduced] and simply shows under "remove animations".
import 'package:flutter/widgets.dart';

abstract final class VibraMotion {
  /// A finger going down on something tappable.
  static const press = Duration(milliseconds: 110);

  /// Letting go: a little longer, with a soft overshoot.
  static const release = Duration(milliseconds: 260);

  /// Small changes: a badge, an icon swap, a fade between states.
  static const fast = Duration(milliseconds: 180);

  /// Content arriving: a list after loading, a section switching.
  static const medium = Duration(milliseconds: 300);

  /// Bigger moves: a sheet, a hero card.
  static const slow = Duration(milliseconds: 420);

  /// Things arriving: fast start, gentle stop (Material's emphasized decelerate).
  static const enter = Cubic(0.05, 0.7, 0.1, 1);

  /// Things leaving: quick and quiet.
  static const exit = Cubic(0.3, 0, 0.8, 0.15);

  /// Springing back after a press.
  static const springBack = Curves.easeOutBack;

  /// Between two items of a staggered entrance.
  static const stagger = Duration(milliseconds: 45);

  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);
}
