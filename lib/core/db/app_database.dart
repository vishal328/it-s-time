// Local database (Drift). config_cache keeps the last /config answer for offline launches;
// app_settings keeps small local settings (theme mode).
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('ConfigCacheRow')
class ConfigCache extends Table {
  TextColumn get key => text()();
  TextColumn get etag => text().nullable()();

  /// The JSON body of GET /config.
  TextColumn get body => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [ConfigCache, AppSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'vibra'));

  @override
  int get schemaVersion => 1;

  static const _configKey = 'public';

  Future<ConfigCacheRow?> readConfig() =>
      (select(configCache)..where((c) => c.key.equals(_configKey))).getSingleOrNull();

  Future<void> saveConfig({required String body, String? etag, required DateTime fetchedAt}) =>
      into(configCache).insertOnConflictUpdate(
        ConfigCacheCompanion.insert(key: _configKey, body: body, etag: Value(etag), fetchedAt: fetchedAt),
      );

  Future<String?> readSetting(String key) async =>
      (await (select(appSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeSetting(String key, String value) =>
      into(appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));
}
