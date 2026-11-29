import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/config/app_version.dart';

void main() {
  test('compares versions numerically, ignoring build numbers', () {
    expect(compareVersions('1.2.0', '1.10.0'), lessThan(0));
    expect(compareVersions('2.0', '1.9.9'), greaterThan(0));
    expect(compareVersions('1.0.0+7', '1.0.0'), 0);
    expect(isOlderThan('1.0.0', '1.0.1'), isTrue);
    expect(isOlderThan('1.0.1', '1.0.1'), isFalse);
    expect(isOlderThan('1.1.0', '1.0.9'), isFalse);
  });
}
