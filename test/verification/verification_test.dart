// G-03 in the app: the selfie flow (pose, front-camera selfie uploaded as private, then Checking), a
// rejection's reason with a new pose, and the badge on S07.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/generated/vibra_api.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/verification/verification_screen.dart';

import '../chats/photos_test.dart' show FakeUploader;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import '../profile/user_profile_test.dart' show omar, omarId;

class FakeVerification {
  FakeVerification(this.state);
  Map<String, Object?> state;
  final profile = FakeProfile();
  final sent = <Map>[];

  FakeResponse call(RequestOptions o) {
    if (o.path.endsWith('/verification')) {
      if (o.method == 'POST') {
        sent.add((o.data is String ? jsonDecode(o.data as String) : o.data) as Map);
        state = {'status': 'pending', 'verifiedAt': null, 'reason': null, 'pose': null};
      }
      return FakeResponse(200, state);
    }
    if (o.path.endsWith('/users/$omarId')) return FakeResponse(200, {...omar(), 'verified': true});
    return profile.call(o);
  }
}

class _PurposeUploader extends FakeUploader {
  _PurposeUploader() : super(['selfie-1']);
  MediaUploadUrlBodyPurpose? purpose;

  @override
  Future<Media> uploadFile(String path, {void Function(double progress)? onProgress, dynamic cancel, MediaUploadUrlBodyPurpose? purpose}) {
    this.purpose = purpose;
    return super.uploadFile(path, onProgress: onProgress, cancel: cancel, purpose: purpose);
  }
}

void main() {
  Future<dynamic> open(WidgetTester tester, FakeVerification server, _PurposeUploader uploader) async {
    final app = await pumpVibraApp(
      tester,
      server: server.call,
      overrides: [mediaUploaderProvider.overrideWithValue(uploader), selfiePickerProvider.overrideWithValue(() async => '/tmp/selfie.jpg')],
    );
    await settle(tester);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'my-tab-activity');
    await tester.scrollUntilVisible(find.byKey(const Key('profile-verification')), 300, scrollable: find.byType(Scrollable).last);
    await tapKey(tester, 'profile-verification');
    return app;
  }

  testWidgets('the pose, a front-camera selfie uploaded privately, then Checking', (tester) async {
    final server = FakeVerification({
      'status': 'none',
      'verifiedAt': null,
      'reason': null,
      'pose': {'key': 'peace', 'label': 'Show a peace sign'},
    });
    final uploader = _PurposeUploader();
    await open(tester, server, uploader);
    expect(find.text('Show a peace sign'), findsOneWidget);
    await tapKey(tester, 'verification-take');
    expect(uploader.uploaded, ['/tmp/selfie.jpg']);
    expect(uploader.purpose, MediaUploadUrlBodyPurpose.selfie);
    expect(server.sent.single, {'poseKey': 'peace', 'mediaId': 'selfie-1'});
    expect(find.text('We are checking your selfie'), findsOneWidget);
  });

  testWidgets('a rejection shows the reason and a new pose to retry', (tester) async {
    final server = FakeVerification({
      'status': 'rejected',
      'verifiedAt': null,
      'reason': 'Your pose was not visible',
      'pose': {'key': 'thumbs_up', 'label': 'Give a thumbs up next to your face'},
    });
    await open(tester, server, _PurposeUploader());
    expect(find.byKey(const Key('verification-rejected')), findsOneWidget);
    expect(find.text('Your pose was not visible'), findsOneWidget);
    expect(find.text('Give a thumbs up next to your face'), findsOneWidget);
  });

  testWidgets('S07 shows the Verified badge for a verified person', (tester) async {
    final server = FakeVerification({'status': 'none', 'verifiedAt': null, 'reason': null, 'pose': null});
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(find.byKey(const Key('verified-badge')), findsOneWidget);
  });
}
