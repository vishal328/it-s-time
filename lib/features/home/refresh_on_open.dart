// A screen whose data outlives it (kept in a provider for the session) refreshes that data each time
// it opens, behind what is already shown. [onOpen] runs once per open, after the first frame.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RefreshOnOpen extends ConsumerStatefulWidget {
  const RefreshOnOpen({super.key, required this.onOpen, required this.child});

  /// Refreshes what the screen shows (throttled by LiveSync where it calls it).
  final void Function(WidgetRef ref) onOpen;
  final Widget child;

  @override
  ConsumerState<RefreshOnOpen> createState() => _RefreshOnOpenState();
}

class _RefreshOnOpenState extends ConsumerState<RefreshOnOpen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onOpen(ref);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
