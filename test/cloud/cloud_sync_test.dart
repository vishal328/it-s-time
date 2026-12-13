import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/services/cloud/cloud_store.dart';
import 'package:its_time/services/cloud/cloud_sync.dart';
import 'package:its_time/services/cloud/device_id.dart';
import 'package:its_time/services/cloud/support_id.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';

import '../test_helpers.dart';

/// In-memory `users/{uid}`.
class FakeCloudStore implements CloudStore {
  final docs = <String, Map<String, Map<String, Object?>>>{};
  final deleted = <String>[];
  var puts = 0;
  var wiped = false;
  Map<String, Object?>? user;

  @override
  bool available = true;

  @override
  Future<void> putUser(Map<String, Object?> data) async => user = data;

  @override
  Future<void> putItem(String c, String id, Map<String, Object?> data) async {
    puts++;
    (docs[c] ??= {})[id] = data;
  }

  @override
  Future<void> deleteItem(String c, String id) async {
    deleted.add('$c/$id');
    docs[c]?.remove(id);
  }

  @override
  Future<List<Map<String, Object?>>> items(String c) async => [
    ...?docs[c]?.values,
  ];

  @override
  Future<String> uploadAvatar(File file) async => 'https://example/avatar';

  @override
  Future<void> deleteAvatar() async {}

  @override
  Future<void> deleteAll() async {
    wiped = true;
    docs.clear();
  }
}

Note _note(String id, {String title = 'Milk'}) => Note(
  id: id,
  title: title,
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
);

Future<(ProviderContainer, FakeCloudStore)> _setup([
  Map<String, Object> prefs = const {},
]) async {
  final p = await fakePrefs(prefs);
  final store = FakeCloudStore();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      cloudStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(c.dispose);
  return (c, store);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('toCloud / fromCloud', () {
    test('drops phone-only keys at any depth', () {
      final out = toCloud({
        'id': 'a',
        'filePath': '/x.mp3',
        'snoozedUntil': 'now',
        'sound': {'kind': 'file', 'filePath': '/y', 'fileName': 'Song'},
      });
      expect(out, {
        'id': 'a',
        'sound': {'kind': 'file', 'fileName': 'Song'},
      });
    });

    test('a song becomes the default tone; sync fields are removed', () {
      final out = fromCloud({
        'id': 'a',
        'soundKind': 'file',
        'fileName': 'Song',
        'syncedAt': 1,
        'deletedAt': null,
        'sound': {'kind': 'file', 'fileName': 'Song'},
      });
      expect(out, {
        'id': 'a',
        'soundKind': 'tone',
        'sound': {'kind': 'tone'},
      });
    });

    test('fingerprint is stable and tells changes apart', () {
      expect(fingerprint({'a': 1}), fingerprint({'a': 1}));
      expect(fingerprint({'a': 1}), isNot(fingerprint({'a': 2})));
    });
  });

  group('CloudSync', () {
    test('uploads only what changed and marks deletions', () async {
      final (c, store) = await _setup();
      final notes = c.read(notesProvider.notifier);
      await notes.save(_note('n1'));
      await c.read(cloudSyncProvider).syncNow();
      expect(store.docs['notes']!.keys, ['n1']);
      expect(store.puts, 1);

      await c.read(cloudSyncProvider).syncNow();
      expect(store.puts, 1, reason: 'unchanged: nothing sent');

      await notes.save(_note('n1', title: 'Eggs'));
      await c.read(cloudSyncProvider).syncNow();
      expect(store.puts, 2);
      expect(store.docs['notes']!['n1']!['title'], 'Eggs');

      await notes.delete('n1');
      await c.read(cloudSyncProvider).syncNow();
      expect(store.deleted, ['notes/n1']);
    });

    test('sends nothing without a signed-in user', () async {
      final (c, store) = await _setup();
      store.available = false;
      await c.read(notesProvider.notifier).save(_note('n1'));
      await c.read(cloudSyncProvider).syncNow();
      expect(store.puts, 0);
    });

    test('an empty phone gets the cloud copy back, once', () async {
      final (c, store) = await _setup();
      store.docs['notes'] = {'n9': toCloud(_note('n9').toJson())};
      await c.read(cloudSyncProvider).start();
      expect(c.read(notesProvider).map((n) => n.id), ['n9']);
      expect(store.puts, 0, reason: 'restored items are not sent back');
      expect(
        c.read(sharedPreferencesProvider).getBool(
          AppPrefKeys.cloudRestoreChecked,
        ),
        isTrue,
      );
    });

    test('turning backup off deletes the cloud copy and stops sync', () async {
      final (c, store) = await _setup();
      final sync = c.read(cloudSyncProvider);
      await c.read(notesProvider.notifier).save(_note('n1'));
      await sync.syncNow();
      await sync.setEnabled(false);
      expect(store.wiped, isTrue);
      expect(sync.enabled, isFalse);
      await c.read(notesProvider.notifier).save(_note('n2'));
      await sync.syncNow();
      expect(store.docs, isEmpty);
    });
  });

  test('support id looks like ITS-XXXX-XXXX and is kept', () async {
    final prefs = await fakePrefs();
    final id = SupportId.of(prefs);
    expect(id, matches(RegExp(r'^ITS-[2-9A-HJKMNP-Z]{4}-[2-9A-HJKMNP-Z]{4}$')));
    expect(SupportId.of(prefs), id);
  });

  test('device id: 32 hex, stable, and never the raw id', () async {
    final id = DeviceId.hash('abc123');
    expect(id, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(DeviceId.hash('abc123'), id);
    expect(id.contains('abc123'), isFalse);
    expect(DeviceId.random(Random(1)), matches(RegExp(r'^[0-9a-f]{32}$')));
    final prefs = await fakePrefs({AppPrefKeys.cloudDeviceId: id});
    expect(await DeviceId.of(prefs), id);
  });
}
