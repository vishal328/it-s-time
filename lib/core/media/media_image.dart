// Photos from the server (E-04 posts): each is downloaded once to disk, keyed by its media ID (the
// signed URL changes; the photo does not), and decoded at the size it is shown (a thumbnail decodes
// small). Loading starts only when the widget is built, so a long feed loads what is on screen.
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_motion.dart';

class MediaImageCache {
  MediaImageCache({required this.dir, required this.download});
  final Future<Directory> Function() dir;
  final Future<void> Function(String url, String path) download;

  final _inflight = <String, Future<File>>{};

  /// S-04 Clear cache: every downloaded photo (they download again when shown).
  Future<void> clear() async {
    final d = Directory('${(await dir()).path}/img');
    if (await d.exists()) await d.delete(recursive: true);
  }

  /// The file for [mediaId], downloading it from [url] the first time.
  Future<File> fileFor(String mediaId, String url) => _inflight.putIfAbsent(mediaId, () async {
    try {
      final d = Directory('${(await dir()).path}/img');
      final file = File('${d.path}/$mediaId.webp');
      if (await file.exists()) return file;
      await d.create(recursive: true);
      final part = '${file.path}.part';
      await download(url, part);
      return await File(part).rename(file.path);
    } finally {
      unawaited(Future.microtask(() => _inflight.remove(mediaId)));
    }
  });
}

final mediaImageCacheProvider = Provider<MediaImageCache>(
  (_) => MediaImageCache(
    dir: getApplicationCacheDirectory,
    // A plain client: the signed URL needs no token (and must not get one).
    download: (url, path) => Dio().download(url, path),
  ),
);

/// One server photo, cached on disk by [mediaId] and decoded at its shown width.
class MediaImage extends ConsumerStatefulWidget {
  const MediaImage({super.key, required this.mediaId, required this.url, this.fit = BoxFit.cover, this.width, this.height});
  final String mediaId;
  final String url;
  final BoxFit fit;
  final double? width, height;

  @override
  ConsumerState<MediaImage> createState() => _MediaImageState();
}

class _MediaImageState extends ConsumerState<MediaImage> {
  late Future<File> _file = _load();

  Future<File> _load() => ref.read(mediaImageCacheProvider).fileFor(widget.mediaId, widget.url);

  @override
  void didUpdateWidget(MediaImage old) {
    super.didUpdateWidget(old);
    if (old.mediaId != widget.mediaId) _file = _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final placeholder = Container(width: widget.width, height: widget.height, color: c.cardAlt);
    return LayoutBuilder(
      builder: (context, box) {
        // Decode no larger than shown (device pixels): thumbnails stay small in memory.
        final w = widget.width ?? (box.hasBoundedWidth ? box.maxWidth : null);
        final px = w == null ? null : (w * MediaQuery.devicePixelRatioOf(context)).round();
        return FutureBuilder<File>(
          future: _file,
          builder: (context, snap) {
            final f = snap.data;
            if (f == null) return placeholder;
            return Image.file(
              f,
              key: ValueKey('img-${widget.mediaId}'),
              width: widget.width,
              height: widget.height,
              fit: widget.fit,
              cacheWidth: px,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => placeholder,
              // Decoded from disk the first time: fades in over the placeholder instead of popping in.
              frameBuilder: (_, child, frame, sync) => sync || VibraMotion.reduced(context)
                  ? child
                  : Stack(
                      fit: StackFit.passthrough,
                      children: [
                        Positioned.fill(child: placeholder),
                        AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: VibraMotion.medium,
                          curve: VibraMotion.enter,
                          child: child,
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}
