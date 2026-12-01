// App state lives in Riverpod providers; a widget's own UI values refresh through UiState (a
// ChangeNotifier). setState is not used anywhere in lib/.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/ui/ui_state.dart';

class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> with UiStateMixin {
  int n = 0;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => ui.update(() => n++),
    child: Text('$n', textDirection: TextDirection.ltr),
  );
}

void main() {
  test('no setState in lib/', () {
    final offenders = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        if (!f.path.contains('/generated/') && f.readAsStringSync().contains('setState(')) f.path,
    ];
    expect(offenders, isEmpty);
  });

  testWidgets('UiState refreshes the widget; updates after dispose are ignored', (tester) async {
    await tester.pumpWidget(const _Counter());
    await tester.tap(find.text('0'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    final state = tester.state<_CounterState>(find.byType(_Counter));
    await tester.pumpWidget(const SizedBox());
    state.ui.update(() => state.n++);
  });
}
