// Local database (Drift). config_cache keeps the last /config answer for offline launches;
// app_settings keeps small local settings (theme mode); cached_chats and cached_messages (C-03) keep
// the chat list and conversations so they open at once, offline too. Rows belong to the signed-in
// user (owner), so another account on the phone never sees them.
import 'dart:convert';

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

/// One row of S11 (the API's ChatListItem as JSON) for [owner].
@DataClassName('CachedChatRow')
class CachedChats extends Table {
  TextColumn get owner => text()();
  TextColumn get id => text()();
  TextColumn get json => text()();
  BoolColumn get pinned => boolean()();
  DateTimeColumn get sortAt => dateTime()();
  IntColumn get unread => integer()();

  @override
  Set<Column> get primaryKey => {owner, id};
}

/// A conversation's header and paging (the API's ChatDetail as JSON), so an opened chat shows at once,
/// before the server answers. [olderCursor] null with [reachedStart]: the first message is loaded.
@DataClassName('CachedChatDetailRow')
class CachedChatDetails extends Table {
  TextColumn get owner => text()();
  TextColumn get id => text()();
  TextColumn get json => text()();
  TextColumn get olderCursor => text().nullable()();
  BoolColumn get reachedStart => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {owner, id};
}

/// One message of a conversation (the API's ChatMessage as JSON). [seq] is the server's ID (ordering).
@DataClassName('CachedMessageRow')
class CachedMessages extends Table {
  TextColumn get owner => text()();
  TextColumn get chatId => text()();
  TextColumn get id => text()();
  IntColumn get seq => integer()();
  TextColumn get json => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {owner, chatId, id};
}

/// Messages typed but not yet stored by the server (C-04), sent in order. [failedCode] is set when the
/// server refused one for good (it then waits for Retry or Delete and does not hold up the rest).
@DataClassName('OutboxRow')
class Outbox extends Table {
  TextColumn get owner => text()();
  TextColumn get clientId => text()();
  TextColumn get chatId => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// Send order: increasing microseconds (dateTime columns keep whole seconds, which would tie).
  IntColumn get ordinal => integer()();
  TextColumn get failedCode => text().nullable()();

  /// A photo (C-05): the picked file until it is uploaded, then the media ID the server gave it.
  TextColumn get localPath => text().nullable()();
  TextColumn get mediaId => text().nullable()();

  /// A reply (E-11): the message it answers, and that message's preview (shown while it waits).
  TextColumn get replyToId => text().nullable()();
  TextColumn get replyJson => text().nullable()();

  /// A voice note (G-04): its length and 40-value waveform; [localPath] is the recorded m4a.
  IntColumn get voiceDurationMs => integer().nullable()();
  TextColumn get waveformJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {owner, clientId};
}

/// H-05: the app's analytics events waiting for the next batch (sent at most every 60 seconds).
@DataClassName('QueuedEvent')
class AnalyticsQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get propsJson => text()();
  DateTimeColumn get at => dateTime()();
}

@DriftDatabase(tables: [ConfigCache, AppSettings, CachedChats, CachedMessages, Outbox, AnalyticsQueue, CachedChatDetails])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'vibra'));

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(cachedChats);
        await m.createTable(cachedMessages);
      }
      if (from < 3) await m.createTable(outbox);
      if (from == 3) {
        await m.addColumn(outbox, outbox.localPath);
        await m.addColumn(outbox, outbox.mediaId);
      }
      if (from >= 3 && from < 5) {
        await m.addColumn(outbox, outbox.replyToId);
        await m.addColumn(outbox, outbox.replyJson);
      }
      if (from >= 3 && from < 6) {
        await m.addColumn(outbox, outbox.voiceDurationMs);
        await m.addColumn(outbox, outbox.waveformJson);
      }
      if (from < 7) await m.createTable(analyticsQueue);
      if (from < 8) await m.createTable(cachedChatDetails);
    },
  );

  /// [owner]'s cached chat list: pinned first, then the latest.
  Future<List<CachedChatRow>> readChats(String owner) =>
      (select(cachedChats)
            ..where((c) => c.owner.equals(owner))
            ..orderBy([(c) => OrderingTerm.desc(c.pinned), (c) => OrderingTerm.desc(c.sortAt), (c) => OrderingTerm.desc(c.id)]))
          .get();

  /// Replaces [owner]'s cached list with [rows] (a full first page from the server).
  Future<void> replaceChats(String owner, List<CachedChatsCompanion> rows) => transaction(() async {
    await (delete(cachedChats)..where((c) => c.owner.equals(owner))).go();
    await batch((b) => b.insertAll(cachedChats, rows));
  });

  Future<void> upsertChats(List<CachedChatsCompanion> rows) => batch((b) => b.insertAllOnConflictUpdate(cachedChats, rows));

  Future<void> deleteChat(String owner, String id) => transaction(() async {
    await (delete(cachedChats)..where((c) => c.owner.equals(owner) & c.id.equals(id))).go();
    await (delete(cachedChatDetails)..where((c) => c.owner.equals(owner) & c.id.equals(id))).go();
    // Deleting clears your history on the server: the saved copy goes too.
    await (delete(cachedMessages)..where((m) => m.owner.equals(owner) & m.chatId.equals(id))).go();
  });

  /// [owner]'s cached row of S11 for chat [id] (the header before the chat's own details are cached).
  Future<CachedChatRow?> readChat(String owner, String id) =>
      (select(cachedChats)..where((c) => c.owner.equals(owner) & c.id.equals(id))).getSingleOrNull();

  Future<CachedChatDetailRow?> readChatDetail(String owner, String id) =>
      (select(cachedChatDetails)..where((c) => c.owner.equals(owner) & c.id.equals(id))).getSingleOrNull();

  Future<void> saveChatDetail(CachedChatDetailsCompanion row) => into(cachedChatDetails).insertOnConflictUpdate(row);

  /// The newest [limit] cached messages of [chatId], newest first.
  Future<List<CachedMessageRow>> readMessages(String owner, String chatId, {int limit = 50}) =>
      (select(cachedMessages)
            ..where((m) => m.owner.equals(owner) & m.chatId.equals(chatId))
            ..orderBy([(m) => OrderingTerm.desc(m.seq), (m) => OrderingTerm.desc(m.createdAt)])
            ..limit(limit))
          .get();

  Future<void> upsertMessages(List<CachedMessagesCompanion> rows) => batch((b) => b.insertAllOnConflictUpdate(cachedMessages, rows));

  static const _configKey = 'public';

  Future<ConfigCacheRow?> readConfig() => (select(configCache)..where((c) => c.key.equals(_configKey))).getSingleOrNull();

  Future<void> saveConfig({required String body, String? etag, required DateTime fetchedAt}) =>
      into(configCache)
          .insertOnConflictUpdate(ConfigCacheCompanion.insert(key: _configKey, body: body, etag: Value(etag), fetchedAt: fetchedAt));

  Future<String?> readSetting(String key) async => (await (select(appSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeSetting(String key, String value) =>
      into(appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));

  /// S-04 Clear cache: cached chats and messages, feeds, requests and catalogs. The outbox (messages
  /// still to send), the profile outbox, settings and the session stay.
  Future<void> clearCaches() => transaction(() async {
    await delete(cachedChats).go();
    await delete(cachedMessages).go();
    await delete(cachedChatDetails).go();
    await (delete(
      appSettings,
    )..where((s) => s.key.like('feed.%') | s.key.like('requests.%') | s.key.like('catalog.%') | s.key.like('cache.%'))).go();
  });

  Future<void> addOutbox(OutboxCompanion row) => into(outbox).insert(row);

  /// The oldest message still to send (failed ones wait for Retry).
  Future<OutboxRow?> nextOutbox(String owner) =>
      (select(outbox)
            ..where((o) => o.owner.equals(owner) & o.failedCode.isNull())
            ..orderBy([(o) => OrderingTerm.asc(o.ordinal)])
            ..limit(1))
          .getSingleOrNull();

  Future<List<OutboxRow>> outboxFor(String owner, String chatId) =>
      (select(outbox)
            ..where((o) => o.owner.equals(owner) & o.chatId.equals(chatId))
            ..orderBy([(o) => OrderingTerm.asc(o.ordinal)]))
          .get();

  Future<void> removeOutbox(String owner, String clientId) =>
      (delete(outbox)..where((o) => o.owner.equals(owner) & o.clientId.equals(clientId))).go();

  Future<void> setOutboxFailed(String owner, String clientId, String? code) =>
      (update(outbox)..where((o) => o.owner.equals(owner) & o.clientId.equals(clientId))).write(OutboxCompanion(failedCode: Value(code)));

  Future<void> setOutboxMedia(String owner, String clientId, String mediaId) =>
      (update(outbox)..where((o) => o.owner.equals(owner) & o.clientId.equals(clientId))).write(OutboxCompanion(mediaId: Value(mediaId)));

  /// Rewrites one cached message (E-11: its reactions changed).
  Future<void> editCachedMessage(String owner, String chatId, String id, Map<String, Object?> Function(Map<String, Object?>) edit) async {
    final row = await (select(
      cachedMessages,
    )..where((m) => m.owner.equals(owner) & m.chatId.equals(chatId) & m.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final json = edit((jsonDecode(row.json) as Map).cast<String, Object?>());
    await (update(cachedMessages)..where((m) => m.owner.equals(owner) & m.chatId.equals(chatId) & m.id.equals(id))).write(
      CachedMessagesCompanion(json: Value(jsonEncode(json))),
    );
  }

  /// Clear chat: [owner]'s saved messages of [chatId] go; the chat itself stays.
  Future<void> clearCachedMessages(String owner, String chatId) =>
      (delete(cachedMessages)..where((m) => m.owner.equals(owner) & m.chatId.equals(chatId))).go();

  Future<void> deleteCachedMessage(String owner, String chatId, String id) =>
      (delete(cachedMessages)..where((m) => m.owner.equals(owner) & m.chatId.equals(chatId) & m.id.equals(id))).go();
}
