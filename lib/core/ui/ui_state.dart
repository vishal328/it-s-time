// A widget's own UI values (busy flags, the chip picked, a drag offset) refresh it through a
// ChangeNotifier instead of setState: change them inside ui.update(() => ...). App data still lives
// in Riverpod providers; new screens keep their state in Riverpod notifiers.
import 'package:flutter/widgets.dart';

/// Notifies when the UI values it guards change.
class UiState extends ChangeNotifier {
  bool _disposed = false;

  /// Runs [change] (if any) and refreshes the listening widget. Ignored once disposed.
  void update([VoidCallback? change]) {
    if (_disposed) return;
    change?.call();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Gives a State a [ui] notifier that rebuilds it when its values change.
mixin UiStateMixin<T extends StatefulWidget> on State<T> {
  final ui = UiState();

  @override
  void initState() {
    super.initState();
    ui.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) (context as Element).markNeedsBuild();
  }

  @override
  void dispose() {
    ui
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }
}
