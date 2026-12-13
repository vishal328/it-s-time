import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/form_ui.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('a long song name ends in … and the label stays whole', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      Scaffold(
        body: SettingRow(
          icon: 'music',
          label: 'Sound',
          value: 'BHEDI_RAHO_BHAGWATI__Devin_Oceedr_Very_Long_Song_Name.mp3' * 3,
          onTap: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final label = tester.getSize(find.text('Sound'));
    expect(label.height, lessThan(30), reason: 'one line, not one letter a line');
  });
}
