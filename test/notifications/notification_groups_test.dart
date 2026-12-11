import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/features/notifications/notification_settings_screen.dart';

void main() {
  test('every notification switch sits in exactly one group', () {
    final grouped = [for (final (_, items) in notifyGroups) ...items];
    expect(grouped.toSet(), notifyTypes.toSet());
    expect(grouped.length, notifyTypes.length);
  });
}
