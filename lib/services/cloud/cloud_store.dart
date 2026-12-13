import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The collections under `users/{uid}` that the app backs up.
abstract final class CloudCollections {
  static const alarms = 'alarms';
  static const locationAlarms = 'locationAlarms';
  static const reminders = 'reminders';
  static const tasks = 'tasks';
  static const notes = 'notes';
  static const goals = 'goals';

  static const all = [alarms, locationAlarms, reminders, tasks, notes, goals];
}

/// The cloud copy of the user's data: `users/{uid}` in Firestore and the
/// profile picture in Storage. Tests and a phone without Firebase use
/// [NoCloudStore].
abstract interface class CloudStore {
  /// False until the phone's cloud key is known: nothing is sent.
  bool get available;

  /// Writes the user document (merged with what's there).
  Future<void> putUser(Map<String, Object?> data);

  /// Adds or replaces item [id] of [collection].
  Future<void> putItem(String collection, String id, Map<String, Object?> data);

  /// Marks item [id] deleted (kept 30 days so other copies see it).
  Future<void> deleteItem(String collection, String id);

  /// Items of [collection] that aren't deleted, for restoring a phone.
  Future<List<Map<String, Object?>>> items(String collection);

  /// Uploads the profile picture; returns its download URL.
  Future<String> uploadAvatar(File file);

  Future<void> deleteAvatar();

  /// Removes everything: items, the user document and the picture.
  Future<void> deleteAll();
}

final cloudStoreProvider = Provider<CloudStore>((ref) => const NoCloudStore());

class NoCloudStore implements CloudStore {
  const NoCloudStore();

  @override
  bool get available => false;

  @override
  Future<void> putUser(Map<String, Object?> data) async {}

  @override
  Future<void> putItem(
    String collection,
    String id,
    Map<String, Object?> data,
  ) async {}

  @override
  Future<void> deleteItem(String collection, String id) async {}

  @override
  Future<List<Map<String, Object?>>> items(String collection) async => const [];

  @override
  Future<String> uploadAvatar(File file) async => '';

  @override
  Future<void> deleteAvatar() async {}

  @override
  Future<void> deleteAll() async {}
}

/// `users/{deviceId}`: no accounts, the phone's [DeviceId] is the key.
class FirebaseCloudStore implements CloudStore {
  FirebaseCloudStore();

  final _db = FirebaseFirestore.instance;

  /// Set at startup once [DeviceId] is resolved.
  String? deviceId;

  String? get _uid => deviceId;

  @override
  bool get available => _uid != null;

  DocumentReference<Map<String, dynamic>> get _user =>
      _db.collection('users').doc(_uid);

  Reference get _avatar =>
      FirebaseStorage.instance.ref('users/$_uid/avatar.jpg');

  @override
  Future<void> putUser(Map<String, Object?> data) => _user.set({
    ...data,
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));

  @override
  Future<void> putItem(
    String collection,
    String id,
    Map<String, Object?> data,
  ) => _user.collection(collection).doc(id).set({
    ...data,
    // Not `updatedAt`: notes already have their own.
    'syncedAt': FieldValue.serverTimestamp(),
    'deletedAt': null,
  });

  @override
  Future<void> deleteItem(String collection, String id) =>
      _user.collection(collection).doc(id).set({
        'deletedAt': FieldValue.serverTimestamp(),
        'syncedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<List<Map<String, Object?>>> items(String collection) async {
    final snap = await _user
        .collection(collection)
        .where('deletedAt', isNull: true)
        .get();
    return [for (final d in snap.docs) d.data()];
  }

  @override
  Future<String> uploadAvatar(File file) async {
    await _avatar.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return _avatar.getDownloadURL();
  }

  @override
  Future<void> deleteAvatar() async {
    try {
      await _avatar.delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }

  @override
  Future<void> deleteAll() async {
    for (final c in CloudCollections.all) {
      while (true) {
        final page = await _user.collection(c).limit(400).get();
        if (page.docs.isEmpty) break;
        final batch = _db.batch();
        for (final d in page.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await deleteAvatar();
    await _user.delete();
  }
}
