/// Compares dotted versions (1.2.3) numerically; missing parts count as 0. Ignores build suffixes (+5).
int compareVersions(String a, String b) {
  List<int> parts(String v) => v.split('+').first.split('-').first.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final x = parts(a);
  final y = parts(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0).compareTo(i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

bool isOlderThan(String installed, String minimum) => compareVersions(installed, minimum) < 0;
