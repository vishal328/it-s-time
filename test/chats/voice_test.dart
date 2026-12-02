// G-04: voice notes. Done when: a 30-second note sends and plays on the other phone, a note in a
// request chat is refused (no mic there; the server refuses it too), and a second play does not
// download again.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/generated/vibra_api.dart';
import 'package:vibra_app/core/media/media_uploader.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/chats/data/conversation_controller.dart';
import 'package:vibra_app/features/chats/data/outbox.dart';
import 'package:vibra_app/features/chats/data/voice.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'chat_list_test.dart';
import 'conversation_test.dart' show chatId, msg;

class FakeRecorder implements VoiceRecorder {
  bool allowed = true;
  int asked = 0;
  String? recording;
  bool cancelled = false;
  final _levels = StreamController<double>.broadcast();

  @override
  Future<bool> permission() async {
    asked++;
    return allowed;
  }

  @override
  Future<void> start(String path) async {
    recording = path;
    cancelled = false;
  }

  @override
  Stream<double> levels() => _levels.stream;
  void level(double v) => _levels.add(v);

  @override
  Future<String?> stop() async => recording;

  @override
  Future<void> cancel() async => cancelled = true;
}

class FakeEngine implements VoiceEngine {
  static final loads = <String>[];
  static final calls = <String>[];
  final _pos = StreamController<Duration>.broadcast();
  final _done = StreamController<bool>.broadcast();

  @override
  Future<Duration?> load(String path) async {
    loads.add(path);
    return null;
  }

  @override
  Future<void> play() async => calls.add('play');
  @override
  Future<void> pause() async => calls.add('pause');
  @override
  Future<void> seek(Duration to) async => calls.add('seek ${to.inMilliseconds}');
  @override
  Future<void> setSpeed(double speed) async => calls.add('speed $speed');
  @override
  Stream<Duration> get position => _pos.stream;
  @override
  Stream<bool> get completed => _done.stream;
  @override
  Future<void> dispose() async {}
}

class FakeUploader implements MediaUploader {
  final types = <String>[];
  @override
  Future<Media> uploadBytes(
    Uint8List bytes, {
    required String contentType,
    void Function(double p)? onProgress,
    dynamic cancel,
    MediaUploadUrlBodyPurpose? purpose,
  }) async {
    types.add(contentType);
    return Media.fromJson({
      'id': 'voice-${types.length}',
      'status': 'ready',
      'contentType': contentType,
      'sizeBytes': bytes.length,
      'url': null,
      'urlExpiresAt': null,
      'rejectedReason': null,
      'createdAt': '2026-12-01T09:00:00.000Z',
    });
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<void> openVoice(
  WidgetTester tester, {
  required FakeChats server,
  required FakeRecorder recorder,
  FakeUploader? uploader,
  List<String>? downloads,
}) async {
  final app = await pumpVibraApp(
    tester,
    server: FakeProfile().call,
    chats: server.call,
    overrides: [
      voiceRecorderProvider.overrideWithValue(recorder),
      voiceEngineProvider.overrideWithValue(FakeEngine.new),
      recordingPathProvider.overrideWithValue(() async => '/tmp/rec.m4a'),
      fileReaderProvider.overrideWithValue((_) async => Uint8List.fromList(List.filled(2048, 1))),
      mediaUploaderProvider.overrideWithValue(uploader ?? FakeUploader()),
      voiceCacheProvider.overrideWithValue(
        VoiceCache(
          dir: () async => Directory.systemTemp.createTemp('voice'),
          download: (url, path) async {
            downloads?.add(url);
            await File(path).writeAsBytes([1, 2, 3]);
          },
        ),
      ),
    ],
  );
  await settle(tester);
  app.container.read(routerProvider).push('/chats/$chatId');
  await settle(tester);
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
    FakeEngine.loads.clear();
    FakeEngine.calls.clear();
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
    chatClock = DateTime.now;
  });

  testWidgets('hold the mic for 30 s and release: an m4a with its length and 40-bar waveform is sent', (tester) async {
    var now = DateTime.utc(2026, 12, 1, 9);
    chatClock = () => now;
    final server = FakeChats();
    final recorder = FakeRecorder();
    final uploader = FakeUploader();
    await openVoice(tester, server: server, recorder: recorder, uploader: uploader);
    final mic = tester.getCenter(find.byKey(const Key('record')));
    final gesture = await tester.startGesture(mic);
    await tester.pump(const Duration(milliseconds: 600)); // long press starts recording
    await tester.pump();
    expect(recorder.asked, 1);
    expect(find.byKey(const Key('recording')), findsOneWidget);
    for (var i = 0; i < 20; i++) {
      recorder.level(i.isEven ? .8 : .2);
    }
    now = now.add(const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await settle(tester);
    expect(uploader.types, ['audio/mp4']);
    final sent = server.messages[chatId]!.single;
    expect(sent['kind'], 'voice');
    expect((sent['voice']! as Map)['durationMs'], 30000);
    expect(((sent['voice']! as Map)['waveform'] as List), hasLength(40));
    expect(
      find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('voice-time-')),
      findsOneWidget,
    );
  });

  testWidgets('slide left to cancel: nothing is sent; too short: nothing is sent', (tester) async {
    var now = DateTime.utc(2026, 12, 1, 9);
    chatClock = () => now;
    final server = FakeChats();
    final recorder = FakeRecorder();
    await openVoice(tester, server: server, recorder: recorder);
    final mic = tester.getCenter(find.byKey(const Key('record')));
    var g = await tester.startGesture(mic);
    await tester.pump(const Duration(milliseconds: 600));
    await g.moveBy(const Offset(-150, 0));
    await tester.pump();
    expect(find.text('Release to cancel'), findsOneWidget);
    now = now.add(const Duration(seconds: 5));
    await g.up();
    await settle(tester);
    expect(recorder.cancelled, isTrue);
    expect(server.sent, isEmpty);

    g = await tester.startGesture(mic);
    await tester.pump(const Duration(milliseconds: 600));
    now = now.add(const Duration(milliseconds: 400));
    await g.up();
    await settle(tester);
    expect(find.text('Hold the mic to record a voice message.'), findsOneWidget);
    expect(server.sent, isEmpty);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the microphone is asked for on first use; refused: it says so and nothing records', (tester) async {
    final recorder = FakeRecorder()..allowed = false;
    await openVoice(tester, server: FakeChats(), recorder: recorder);
    expect(recorder.asked, 0);
    final g = await tester.startGesture(tester.getCenter(find.byKey(const Key('record'))));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await g.up();
    await settle(tester);
    expect(recorder.asked, 1);
    expect(recorder.recording, isNull);
    expect(find.text('Allow the microphone to send voice messages.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('no mic in a request chat', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'status': 'request', 'canSend': true};
    await openVoice(tester, server: server, recorder: FakeRecorder());
    expect(find.byKey(const Key('record')), findsNothing);
  });

  testWidgets('play downloads once; pause, play again, speed and seek use the cached file', (tester) async {
    final server = FakeChats();
    server.messages[chatId] = [
      {
        ...msg('11', ''),
        'kind': 'voice',
        'text': null,
        'media': {'id': 'vm-1', 'url': 'https://r2.test/vm-1.m4a', 'urlExpiresAt': null},
        'voice': {'durationMs': 30000, 'waveform': List.filled(40, 50)},
      },
    ];
    final downloads = <String>[];
    await openVoice(tester, server: server, recorder: FakeRecorder(), downloads: downloads);
    expect(find.text('0:30'), findsOneWidget);
    // The cache writes a real file: let real I/O run for the first play.
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('voice-play-11')));
      for (var i = 0; i < 20 && !FakeEngine.calls.contains('play'); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await settle(tester);
    expect(downloads, ['https://r2.test/vm-1.m4a']);
    expect(FakeEngine.calls, contains('play'));
    await tapKey(tester, 'voice-play-11');
    await tapKey(tester, 'voice-play-11');
    expect(downloads, hasLength(1));
    expect(FakeEngine.loads, hasLength(1));
    await tapKey(tester, 'voice-speed-11');
    expect(FakeEngine.calls, contains('speed 1.5'));
    final wave = find.byKey(const Key('voice-wave-11'));
    await tester.tapAt(tester.getCenter(wave));
    await settle(tester);
    expect(FakeEngine.calls.where((c) => c.startsWith('seek ')), isNotEmpty);
  });

  test('the disk cache downloads a note once', () async {
    var n = 0;
    final dir = await Directory.systemTemp.createTemp('vc');
    final cache = VoiceCache(
      dir: () async => dir,
      download: (url, path) async {
        n++;
        await File(path).writeAsBytes([1]);
      },
    );
    final a = await cache.fileFor('m1', 'https://x/m1');
    final b = await cache.fileFor('m1', 'https://x/m1');
    expect(a, b);
    expect(n, 1);
  });

  test('the waveform has 40 bars from 0 to 100', () {
    expect(waveformOf([]), List.filled(40, 0));
    final w = waveformOf([for (var i = 0; i < 300; i++) (i % 10) / 10]);
    expect(w, hasLength(40));
    expect(w.every((v) => v >= 0 && v <= 100), isTrue);
  });
}
