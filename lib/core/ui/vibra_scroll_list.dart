// VibraScrollList: a list screen's scroll body (always scrollable, so pull-to-refresh works). When [empty]
// is set it fills the space left under [children] and sits in its middle, so an EmptyState is centred on
// the screen instead of hugging the header.
import 'package:flutter/material.dart';

class VibraScrollList extends StatelessWidget {
  const VibraScrollList({super.key, this.children = const [], this.empty, this.bottom = 0});

  /// The header rows and items, top to bottom.
  final List<Widget> children;

  /// Shown centred in the remaining space (usually an EmptyState).
  final Widget? empty;

  /// Room kept clear at the bottom (e.g. a floating button), on top of the bottom inset (the floating
  /// tab bar on Home, or the system gesture area).
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final bottom = this.bottom + MediaQuery.paddingOf(context).bottom;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverList.list(children: children),
        if (empty case final empty?)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: Center(child: empty),
            ),
          )
        else
          SliverPadding(padding: EdgeInsets.only(bottom: bottom)),
      ],
    );
  }
}
