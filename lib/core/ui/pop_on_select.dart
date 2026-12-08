// A small spring "pop" when something becomes selected (chips, vibe cards): it dips to 92 % and springs
// back. Nothing moves under "reduce motion".
import 'package:flutter/widgets.dart';

class PopOnSelect extends StatelessWidget {
  const PopOnSelect({super.key, required this.selected, required this.child});
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      // A new key each time the selection changes restarts the spring.
      key: ValueKey(selected),
      tween: Tween(begin: selected ? .92 : .97, end: 1),
      duration: const Duration(milliseconds: 480),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: child,
    );
  }
}
