// S-07: writes the app's bundled English strings to the server's seed file, so translators and the
// admin editor see every key. Run after adding strings, then bump textStringsSeeder's version:
//   dart run tool/export_strings.dart
import 'dart:convert';
import 'dart:io';

import 'package:vibra_app/core/l10n/strings_en.dart';

void main() {
  final out = File('../Vibra_Backend/api/src/db/seeders/data/app-strings.en.json');
  final sorted = Map.fromEntries(stringsEn.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  out.writeAsStringSync('${const JsonEncoder.withIndent(' ').convert(sorted)}\n');
  stdout.writeln('${sorted.length} strings -> ${out.path}');
}
