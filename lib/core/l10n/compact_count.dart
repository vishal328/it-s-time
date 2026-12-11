// Counts that fit a small space: 999, 1.2K, 12K, 999K, 1.2M, 34M. Truncated, never rounded up, so a
// count never claims more than it is (999 999 is 999K, not 1000K or 1M).

/// [n] in at most four characters plus a K or M.
String compactCount(int n) {
  if (n < 0) return '-${compactCount(-n)}';
  if (n < 1000) return '$n';
  if (n < 1000000) return _scaled(n, 1000, 'K');
  return _scaled(n, 1000000, 'M');
}

String _scaled(int n, int unit, String suffix) {
  final whole = n ~/ unit;
  // One decimal under 10 (1.2K), none above (12K); a trailing .0 is dropped (1K, not 1.0K).
  if (whole >= 10) return '$whole$suffix';
  final tenth = (n % unit) * 10 ~/ unit;
  return tenth == 0 ? '$whole$suffix' : '$whole.$tenth$suffix';
}
