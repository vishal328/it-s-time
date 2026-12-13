// C-05: photo messages. A photo shows at once, is uploaded (F-09) and then sent; a photo the server's
// moderation blocks shows a notice; photos are offered in active chats only; tap to view.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/generated/vibra_api.dart';
import 'package:vibra_app/core/media/image_encoder.dart';
import 'package:vibra_app/core/media/media_uploader.dart';
import 'package:vibra_app/core/media/photo_actions.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/chats/data/conversation_controller.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'chat_list_test.dart';
import 'conversation_test.dart' show chatId;

class FakeUploader implements MediaUploader {
  FakeUploader(this.ids);
  final List<String> ids;
  final uploaded = <String>[];
  bool offline = false;

  @override
  Future<Media> uploadFile(
    String path, {
    void Function(double progress)? onProgress,
    dynamic cancel,
    MediaUploadUrlBodyPurpose? purpose,
  }) async {
    if (offline) throw const MediaUploadException('OFFLINE', 'no network');
    uploaded.add(path);
    return Media.fromJson({
      'id': ids.removeAt(0),
      'status': 'ready',
      'contentType': 'image/webp',
      'sizeBytes': 2048,
      'url': null,
      'urlExpiresAt': null,
      'rejectedReason': null,
      'createdAt': '2026-12-01T09:00:00.000Z',
    });
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakePhotoActions implements PhotoActions {
  final saved = <String>[];
  final shared = <String>[];
  String? failWith;

  @override
  Future<String> file({required String key, String? localPath, String? url}) async => '/cache/shared/vibra-$key.webp';

  @override
  Future<void> save(String path) async {
    if (failWith != null) throw PhotoActionException(failWith!);
    saved.add(path);
  }

  @override
  Future<void> share(String path) async => shared.add(path);
}

Future<FakeChats> openWithPhotos(WidgetTester tester, FakeUploader uploader, {FakeChats? server, FakePhotoActions? actions}) async {
  final s = server ?? FakeChats();
  final app = await pumpVibraApp(
    tester,
    server: FakeProfile().call,
    chats: s.call,
    overrides: [
      mediaUploaderProvider.overrideWithValue(uploader),
      photoPickerProvider.overrideWithValue(() async => '/tmp/picked-${uploader.uploaded.length}.jpg'),
      photoActionsProvider.overrideWithValue(actions ?? FakePhotoActions()),
    ],
  );
  await settle(tester);
  app.container.read(routerProvider).push('/chats/$chatId');
  await settle(tester);
  return s;
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('a photo shows at once, uploads, then sends with its media ID; tap to view', (tester) async {
    final uploader = FakeUploader(['media-1']);
    final server = await openWithPhotos(tester, uploader);
    await tapKey(tester, 'add-photo');
    expect(uploader.uploaded, hasLength(1));
    expect(server.sent, ['photo:media-1']);
    final photo = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('photo-'));
    expect(photo, findsOneWidget);
    await tester.tap(photo);
    await settle(tester);
    expect(find.byKey(const Key('photo-viewer')), findsOneWidget);
    await tapKey(tester, 'photo-close');
    expect(find.byKey(const Key('photo-viewer')), findsNothing);
  });

  Future<void> openViewer(WidgetTester tester) async {
    final photo = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('photo-'));
    await tester.tap(photo.first);
    await settle(tester);
    expect(find.byKey(const Key('photo-viewer')), findsOneWidget);
  }

  testWidgets('the photo viewer: who sent it, Save to photos and Share', (tester) async {
    final actions = FakePhotoActions();
    await openWithPhotos(tester, FakeUploader(['media-1']), actions: actions);
    await tapKey(tester, 'add-photo');
    await openViewer(tester);
    expect(tester.widget<Text>(find.byKey(const Key('photo-sender'))).data, 'You');
    for (final k in ['photo-reply', 'photo-save', 'photo-share', 'photo-delete']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }

    await tapKey(tester, 'photo-save');
    expect(actions.saved, hasLength(1));
    expect(find.text('Saved to your photos'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));

    await tapKey(tester, 'photo-share');
    expect(actions.shared, hasLength(1));
    // The viewer stays open after both.
    expect(find.byKey(const Key('photo-viewer')), findsOneWidget);
  });

  testWidgets('Save without photo access says how to allow it', (tester) async {
    final actions = FakePhotoActions()..failWith = 'NO_ACCESS';
    await openWithPhotos(tester, FakeUploader(['media-1']), actions: actions);
    await tapKey(tester, 'add-photo');
    await openViewer(tester);
    await tapKey(tester, 'photo-save');
    expect(find.text('Allow Vibra to add photos in Settings'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Reply from the viewer closes it and quotes the photo; Delete for me removes it', (tester) async {
    final server = await openWithPhotos(tester, FakeUploader(['media-1']));
    await tapKey(tester, 'add-photo');
    await openViewer(tester);
    await tapKey(tester, 'photo-reply');
    expect(find.byKey(const Key('photo-viewer')), findsNothing);
    expect(find.textContaining('Replying to'), findsOneWidget);

    await openViewer(tester);
    await tapKey(tester, 'photo-delete');
    expect(find.byKey(const Key('photo-viewer')), findsNothing);
    await tapKey(tester, 'delete-me');
    expect(server.calls.any((c) => c.contains('hide') || c.contains('DELETE')), isTrue, reason: server.calls.join('\n'));
  });

  testWidgets('offline: the photo waits (clock); it uploads once and sends once when back', (tester) async {
    final uploader = FakeUploader(['media-2'])..offline = true;
    final server = await openWithPhotos(tester, uploader);
    await tapKey(tester, 'add-photo');
    expect(
      find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('pending-')),
      findsOneWidget,
    );
    expect(server.sent, isEmpty);
    // The upload works, but sending fails (the API is down): the media ID is kept for the retry.
    uploader.offline = false;
    server.offline = true;
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(uploader.uploaded, hasLength(1));
    server.offline = false;
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(uploader.uploaded, hasLength(1));
    expect(server.sent, ['photo:media-2']);
    await tester.pump(const Duration(seconds: 40));
  });

  testWidgets('a photo the moderation blocks shows a notice to the sender', (tester) async {
    final uploader = FakeUploader(['blocked-photo']);
    await openWithPhotos(tester, uploader);
    await tapKey(tester, 'add-photo');
    await settle(tester);
    expect(find.text('Not sent: this photo breaks our rules'), findsOneWidget);
  });

  testWidgets('no photo button in a request', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'status': 'request', 'canSend': true};
    await openWithPhotos(tester, FakeUploader([]), server: server);
    expect(find.byKey(const Key('add-photo')), findsNothing);
  });
}
