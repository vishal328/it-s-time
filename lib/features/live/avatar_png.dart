// A person's avatar as a round PNG, for what the phone draws outside the app: the Live Update and
// Live Activity (AN-01), home-screen widgets (AN-02) and conversation notifications (AN-03). Drawn
// from the same SVG as VibraAvatar, so it looks the same everywhere.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../avatar/vibra_avatar.dart';

final _cache = <String, Uint8List>{};

/// The avatar at [size] pixels, clipped to a circle; null when it cannot be drawn (tests, no engine).
Future<Uint8List?> avatarPng(AvatarConfig a, {int size = 192}) async {
  final key = '${a.toJson().values.join('.')}@$size';
  final hit = _cache[key];
  if (hit != null) return hit;
  try {
    final info = await vg.loadPicture(SvgStringLoader(VibraAvatarKit.svg(a)), null);
    final recorder = ui.PictureRecorder();
    final side = size.toDouble();
    Canvas(recorder)
      ..clipPath(Path()..addOval(Rect.fromLTWH(0, 0, side, side)))
      ..scale(side / info.size.width, side / info.size.height)
      ..drawPicture(info.picture);
    info.picture.dispose();
    final image = await recorder.endRecording().toImage(size, size);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return null;
    if (_cache.length > 64) _cache.clear();
    return _cache[key] = data.buffer.asUint8List();
  } on Object catch (_) {
    return null;
  }
}
