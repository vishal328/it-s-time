// Crop before upload: the ratio chips reshape the frame, the framed part is what gets written, and
// Close leaves the photo out.
import 'dart:io';
import 'dart:ui' as dui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/app.dart';
import 'package:vibra_app/core/media/crop_photo_screen.dart';

Future<String> _png(int w, int h) async {
  final r = dui.PictureRecorder();
  Canvas(r).drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xFF3366FF));
  final img = await r.endRecording().toImage(w, h);
  final bytes = await img.toByteData(format: dui.ImageByteFormat.png);
  final f = File('${Directory.systemTemp.createTempSync('crop').path}/p.png');
  await f.writeAsBytes(bytes!.buffer.asUint8List());
  return f.path;
}

Future<String?> _open(WidgetTester tester, String path, {required Future<void> Function() act}) async {
  String? result = 'unset';
  await tester.pumpWidget(
    MaterialApp(
      theme: vibraThemeFor(Brightness.light),
      home: Builder(
        builder: (context) =>
            TextButton(onPressed: () async => result = await cropPhoto(Navigator.of(context), path), child: const Text('open')),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  for (var i = 0; i < 20 && find.byKey(const Key('crop-frame')).evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
  await act();
  return result;
}

void main() {
  test('the frame at zoom 1 crops the middle of a wide photo to a square', () {
    final r = cropRect(
      imageSize: const Size(2000, 1000),
      laid: const Size(600, 300),
      frame: const Size(300, 300),
      matrix: Matrix4.identity()..translateByDouble(-150, 0, 0, 1),
    );
    expect(r, const Rect.fromLTWH(500, 0, 1000, 1000));
  });

  test('zooming in 2x crops half as much', () {
    final m = Matrix4.identity()
      ..translateByDouble(-300, -150, 0, 1)
      ..scaleByDouble(2, 2, 1, 1);
    final r = cropRect(imageSize: const Size(2000, 1000), laid: const Size(600, 300), frame: const Size(300, 300), matrix: m);
    expect(r, const Rect.fromLTWH(500, 250, 500, 500));
  });

  testWidgets('Square makes the frame square and Done writes a square photo', (tester) async {
    final path = (await tester.runAsync(() => _png(400, 200)))!;
    final out = await _open(
      tester,
      path,
      act: () async {
        final wide = tester.getSize(find.byKey(const Key('crop-frame')));
        expect(wide.width / wide.height, closeTo(2, .01));
        await tester.tap(find.byKey(const Key('crop-square')));
        await tester.pump();
        final sq = tester.getSize(find.byKey(const Key('crop-frame')));
        expect(sq.width, closeTo(sq.height, .01));
        await tester.tap(find.byKey(const Key('crop-done')));
        for (var i = 0; i < 100 && find.byKey(const Key('crop-frame')).evaluate().isNotEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pumpAndSettle();
      },
    );
    expect(out, isNot('unset'));
    expect(out, isNotNull);
    final img = (await tester.runAsync(() async {
      final codec = await dui.instantiateImageCodec(await File(out!).readAsBytes());
      return (await codec.getNextFrame()).image;
    }))!;
    expect(img.width, 200);
    expect(img.height, 200);
  });

  testWidgets('Close leaves the photo out', (tester) async {
    final path = (await tester.runAsync(() => _png(100, 100)))!;
    final out = await _open(
      tester,
      path,
      act: () async {
        await tester.tap(find.byKey(const Key('crop-close')));
        await tester.pumpAndSettle();
      },
    );
    expect(out, isNull);
  });
}
