import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/l10n/compact_count.dart';

void main() {
  test('counts fit a small space and never round up', () {
    expect(compactCount(0), '0');
    expect(compactCount(999), '999');
    expect(compactCount(1000), '1K');
    expect(compactCount(1234), '1.2K');
    expect(compactCount(1999), '1.9K');
    expect(compactCount(12345), '12K');
    expect(compactCount(999999), '999K');
    expect(compactCount(1000000), '1M');
    expect(compactCount(3456789), '3.4M');
    expect(compactCount(34000000), '34M');
  });
}
