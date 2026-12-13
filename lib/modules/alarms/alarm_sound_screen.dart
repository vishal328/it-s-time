import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/custom_pointer/dashed_rrect_painter.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_preview.dart';
import 'package:its_time/modules/alarms/alarm_sound_library.dart';
import 'package:its_time/modules/alarms/device_music_screen.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Design "AlarmSound": what's selected (with play, start point and
/// volume), your music, built-in tones and "Get louder slowly". Done
/// returns the chosen [AlarmSound]; Back keeps the old one.
class AlarmSoundScreen extends ConsumerStatefulWidget {
  const AlarmSoundScreen({super.key, required this.initial});

  final AlarmSound initial;

  @override
  ConsumerState<AlarmSoundScreen> createState() => _AlarmSoundScreenState();
}

class _AlarmSoundScreenState extends ConsumerState<AlarmSoundScreen> {
  late AlarmSound _sound = widget.initial;
  bool _saving = false;
  AlarmPreview? _preview;

  @override
  void initState() {
    super.initState();
    _preview = ref.read(alarmPreviewProvider.notifier);
  }

  @override
  void dispose() {
    // Leaving the screen stops the preview (after this frame: providers
    // can't change while the tree is being torn down).
    final preview = _preview;
    if (preview != null) Future.microtask(preview.stop);
    super.dispose();
  }

  bool get _isSong =>
      _sound.kind == AlarmSoundKind.file && _sound.filePath != null;

  RecentSong? get _song => _isSong
      ? RecentSong(
          path: _sound.filePath!,
          name: _sound.fileName ?? '',
          durationMs: _sound.durationMs,
          startMs: _sound.startMs,
          trimmedPath: _sound.trimmedPath,
        )
      : null;

  /// What the preview plays for the selected sound.
  String get _selectedKey => _isSong
      ? _sound.filePath!
      : (BuiltInTone.byId(_sound.toneId) ?? BuiltInTone.morningBreeze).id;

  void _togglePlay() {
    if (_isSong) {
      _preview?.toggleSong(
        _sound.filePath!,
        from: Duration(milliseconds: _sound.startMs),
        volume: _sound.volume,
      );
    } else {
      _preview?.toggleTone(
        BuiltInTone.byId(_sound.toneId) ?? BuiltInTone.morningBreeze,
        volume: _sound.volume,
      );
    }
  }

  void _selectTone(BuiltInTone tone) {
    HapticFeedback.selectionClick();
    setState(() => _sound = _sound.withTone(tone));
  }

  void _selectSong(RecentSong song) {
    HapticFeedback.selectionClick();
    setState(() => _sound = _sound.withSong(song));
  }

  /// Opens the in-app list of the phone's songs.
  Future<void> _choose() async {
    await _preview?.stop();
    if (!mounted) return;
    final song = await Navigator.of(context)
        .push<RecentSong>(appRoute(const DeviceMusicScreen()));
    if (song == null || !mounted) return;
    await ref.read(recentSongsProvider.notifier).add(song);
    _selectSong(song);
  }

  void _setStart(int ms) {
    if (ms == _sound.startMs) return;
    setState(
      () => _sound = _sound.copyWith(startMs: ms, trimmedPath: () => null),
    );
  }

  void _previewFromStart() {
    if (!_isSong) return;
    _preview?.playSong(
      _sound.filePath!,
      from: Duration(milliseconds: _sound.startMs),
      volume: _sound.volume,
    );
  }

  void _setVolume(double v) {
    setState(() => _sound = _sound.copyWith(volume: v));
    _preview?.setVolume(v);
  }

  /// Done: a song with a start point gets its trimmed copy now, so the
  /// alarm rings from there.
  Future<void> _done() async {
    if (_saving) return;
    setState(() => _saving = true);
    var sound = _sound;
    final song = _song;
    try {
      await _preview?.stop();
      if (song != null && sound.startMs > 0 && sound.trimmedPath == null) {
        final trimmed = await ref
            .read(audioTrimmerProvider)
            .trim(song.path, sound.startMs)
            .timeout(const Duration(seconds: 30), onTimeout: () => null);
        sound = sound.copyWith(trimmedPath: () => trimmed);
      }
      if (song != null) {
        await ref
            .read(recentSongsProvider.notifier)
            .add(
              song.copyWith(
                startMs: sound.startMs,
                trimmedPath: () => sound.trimmedPath,
              ),
            );
      }
    } on Object catch (e) {
      // The alarm then rings from the song's start: still a valid choice.
      debugPrint('Alarm sound extras failed: $e');
    }
    if (mounted) Navigator.of(context).pop(sound);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final playing = ref.watch(alarmPreviewProvider);
    final recents = ref.watch(recentSongsProvider);
    final song = _song;
    final songs = [
      if (song != null && !recents.any((s) => s.path == song.path)) song,
      ...recents,
    ];

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        header: true,
        child: Text(text, style: ts(17, FontWeight.w700, t.text)),
      ),
    );

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.alarmSound,
              onBack: () => Navigator.of(context).pop(),
              trailing: SaveTextButton(
                label: l10n.doneAction,
                onTap: _saving ? null : _done,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    NowPlayingCard(
                      sound: _sound,
                      song: song,
                      playing: playing == _selectedKey,
                      onPlay: _togglePlay,
                      onStart: _setStart,
                      onStartDone: _previewFromStart,
                      onVolume: _setVolume,
                    ),
                    heading(l10n.yourMusic),
                    ChooseMusicButton(onTap: _choose),
                    if (songs.isNotEmpty)
                      AppCard(
                        clip: true,
                        child: Column(
                          children: [
                            for (final (i, s) in songs.indexed) ...[
                              if (i > 0) const AppDivider(inset: 14),
                              SoundRow(
                                icon: 'music',
                                title: AlarmFormat.songTitle(s.name),
                                subtitle: _songLine(
                                  l10n,
                                  _isSong && _sound.filePath == s.path
                                      ? song!
                                      : s,
                                ),
                                selected: _isSong && _sound.filePath == s.path,
                                playing: playing == s.path,
                                onTap: () => _selectSong(
                                  _isSong && _sound.filePath == s.path
                                      ? song!
                                      : s,
                                ),
                                onPlay: () => _preview?.toggleSong(
                                  s.path,
                                  from: Duration(milliseconds: s.startMs),
                                  volume: _sound.volume,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    heading(l10n.builtInTones),
                    AppCard(
                      clip: true,
                      child: Column(
                        children: [
                          for (final (i, tone) in BuiltInTone.all.indexed) ...[
                            if (i > 0) const AppDivider(inset: 14),
                            SoundRow(
                              icon: tone.icon,
                              title: AlarmFormat.toneName(l10n, tone),
                              subtitle: AlarmFormat.toneTag(l10n, tone),
                              selected:
                                  _sound.kind == AlarmSoundKind.tone &&
                                  _sound.toneId == tone.id,
                              playing: playing == tone.id,
                              onTap: () => _selectTone(tone),
                              onPlay: () => _preview?.toggleTone(
                                tone,
                                volume: _sound.volume,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    AppCard(
                      clip: true,
                      child: SettingRow(
                        icon: 'volumeUp',
                        label: l10n.getLouderSlowly,
                        trailing: AppSwitch(
                          value: _sound.fadeIn,
                          label: l10n.getLouderSlowly,
                          onChanged: (v) => setState(
                            () => _sound = _sound.copyWith(fadeIn: v),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "3:42 · Starts at 0:45" or "2:10 · Recently used".
  static String _songLine(AppLocalizations l10n, RecentSong s) {
    final length = s.durationMs;
    if (length == null) return l10n.recentlyUsed;
    final len = AlarmFormat.clock(length);
    return s.startMs > 0
        ? l10n.songStartsAt(len, AlarmFormat.clock(s.startMs))
        : l10n.songRecentlyUsed(len);
  }
}

/// The selected sound: art with an equaliser, its name, play/pause, the
/// start point (songs only) and the volume.
class NowPlayingCard extends ConsumerWidget {
  const NowPlayingCard({
    super.key,
    required this.sound,
    required this.song,
    required this.playing,
    required this.onPlay,
    required this.onStart,
    required this.onStartDone,
    required this.onVolume,
  });

  final AlarmSound sound;

  /// The selected song; null for a tone.
  final RecentSong? song;
  final bool playing;
  final VoidCallback onPlay;
  final ValueChanged<int> onStart;
  final VoidCallback onStartDone;
  final ValueChanged<double> onVolume;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final s = song;
    final tone = BuiltInTone.byId(sound.toneId) ?? BuiltInTone.morningBreeze;
    final String subtitle;
    if (s != null) {
      subtitle = s.durationMs == null
          ? l10n.fromYourPhonePlain
          : l10n.fromYourPhone(AlarmFormat.clock(s.durationMs!));
    } else if (sound.kind == AlarmSoundKind.tone) {
      subtitle = AlarmFormat.toneTag(l10n, tone);
    } else {
      subtitle = '';
    }
    final volume = (sound.volume * 100).round();

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 14,
            children: [
              SoundArt(playing: playing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s != null
                          ? l10n.yourMusicSelected
                          : l10n.builtInToneSelected,
                      style: ts(12, FontWeight.w700, t.tintText),
                    ),
                    Text(
                      AlarmFormat.soundName(l10n, sound),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(17, FontWeight.w800, t.text, height: 1.35),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, style: ts(13, FontWeight.w400, t.muted)),
                  ],
                ),
              ),
              RoundPlayButton(
                size: 48,
                iconSize: 22,
                playing: playing,
                background: t.primary,
                iconColor: t.onPrimary,
                onTap: onPlay,
              ),
            ],
          ),
          if (s != null && s.durationMs != null && s.durationMs! > 0) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.startFromBestPart,
                    style: ts(12, FontWeight.w700, t.muted),
                  ),
                ),
                Text(
                  AlarmFormat.clock(sound.startMs),
                  style: ts(12, FontWeight.w700, t.tintText),
                ),
              ],
            ),
            StartPointWaveform(
              bars:
                  ref.watch(songWaveformProvider(s)).value ??
                  seededBars(s.name),
              durationMs: s.durationMs!,
              startMs: sound.startMs,
              onChanged: onStart,
              onChangeEnd: onStartDone,
            ),
          ],
          Row(
            spacing: 10,
            children: [
              AppIcon('volume', size: 18, color: t.muted),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    activeTrackColor: t.primary,
                    inactiveTrackColor: t.surface2,
                    thumbShape: const _WhiteThumb(),
                    overlayShape: SliderComponentShape.noOverlay,
                    trackShape: const RoundedRectSliderTrackShape(),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Slider(
                    value: sound.volume.clamp(0.0, 1.0),
                    onChanged: onVolume,
                    semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                  ),
                ),
              ),
              SizedBox(
                width: 34,
                child: ExcludeSemantics(
                  child: Text(
                    '$volume%',
                    textAlign: TextAlign.right,
                    style: ts(13, FontWeight.w700, t.text),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 20 px white thumb with a soft shadow.
class _WhiteThumb extends SliderComponentShape {
  const _WhiteThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final path = Path()..addOval(Rect.fromCircle(center: center, radius: 10));
    canvas
      ..drawShadow(
        path.shift(const Offset(0, 1)),
        const Color(0x59000000),
        2,
        false,
      )
      ..drawCircle(center, 10, Paint()..color = Colors.white);
  }
}

/// 60×60 art, radius 18, sky → primary → navy, with four equaliser bars
/// that bounce while playing (still when paused or animations are off).
class SoundArt extends StatefulWidget {
  const SoundArt({super.key, required this.playing});

  final bool playing;

  @override
  State<SoundArt> createState() => _SoundArtState();
}

class _SoundArtState extends State<SoundArt>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SoundArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final run = widget.playing && !MediaQuery.disableAnimationsOf(context);
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ExcludeSemantics(
      child: Container(
        width: 60,
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF38BDF8),
              t.primary.withValues(alpha: .6),
              const Color(0xFF1E3A8A),
            ],
          ),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              for (var i = 0; i < 4; i++)
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(1, _scale(i), 1),
                  child: Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 0.3 ↔ 1, each bar a quarter-cycle behind the last. Paused: a still
  /// equaliser at mixed heights.
  double _scale(int i) {
    if (!widget.playing) return const [0.55, 0.9, 0.4, 0.7][i];
    final phase = (_c.value + i * 0.23) % 1.0;
    return 0.3 + 0.7 * (0.5 - 0.5 * math.cos(2 * math.pi * phase));
  }
}

/// Play/pause circle: [size] with the `play` or `pause` icon.
class RoundPlayButton extends StatelessWidget {
  const RoundPlayButton({
    super.key,
    required this.size,
    required this.iconSize,
    required this.playing,
    required this.background,
    required this.iconColor,
    required this.onTap,
  });

  final double size;
  final double iconSize;
  final bool playing;
  final Color background;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: playing ? l10n.pause : l10n.play,
      excludeSemantics: true,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: AppIcon(
                playing ? 'pause' : 'play',
                size: iconSize,
                color: iconColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 46 bars, 34 high: primary from the start point to a minute later,
/// border colour elsewhere, and a 4 px marker to drag.
class StartPointWaveform extends StatelessWidget {
  const StartPointWaveform({
    super.key,
    required this.bars,
    required this.durationMs,
    required this.startMs,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final List<double> bars;
  final int durationMs;
  final int startMs;
  final ValueChanged<int> onChanged;
  final VoidCallback onChangeEnd;

  /// Latest start that still leaves a second to ring.
  int get _maxStart => math.max(0, durationMs - 1000);

  void _at(double x, double width) {
    final f = (x / width).clamp(0.0, 1.0);
    final ms = (f * durationMs / 1000).round() * 1000;
    onChanged(ms.clamp(0, _maxStart));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final step = math.max(1000, durationMs ~/ 20);
    return Semantics(
      slider: true,
      label: l10n.startFromBestPart,
      value: l10n.startPointAt(AlarmFormat.clock(startMs)),
      increasedValue: l10n.startPointAt(
        AlarmFormat.clock(math.min(_maxStart, startMs + step)),
      ),
      decreasedValue: l10n.startPointAt(
        AlarmFormat.clock(math.max(0, startMs - step)),
      ),
      onIncrease: () {
        onChanged(math.min(_maxStart, startMs + step));
        onChangeEnd();
      },
      onDecrease: () {
        onChanged(math.max(0, startMs - step));
        onChangeEnd();
      },
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (e) => _at(e.localPosition.dx, w),
            onHorizontalDragUpdate: (e) => _at(e.localPosition.dx, w),
            onHorizontalDragEnd: (_) => onChangeEnd(),
            onTapUp: (e) {
              _at(e.localPosition.dx, w);
              onChangeEnd();
            },
            child: SizedBox(
              height: 34,
              child: CustomPaint(
                size: Size(w, 34),
                painter: _WavePainter(
                  bars: bars,
                  start: startMs / durationMs,
                  end: (startMs + startWindow.inMilliseconds) / durationMs,
                  on: t.primary,
                  off: t.border,
                  marker: t.text,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.bars,
    required this.start,
    required this.end,
    required this.on,
    required this.off,
    required this.marker,
  });

  final List<double> bars;
  final double start;
  final double end;
  final Color on;
  final Color off;
  final Color marker;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2.0;
    final n = bars.length;
    final w = (size.width - gap * (n - 1)) / n;
    for (var i = 0; i < n; i++) {
      final x = i * (w + gap);
      final mid = (i + .5) / n;
      final h = math.max(4.0, bars[i] * size.height);
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (size.height - h) / 2, w, h),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        r,
        Paint()..color = mid >= start && mid <= end ? on : off,
      );
    }
    final mx = (start * size.width).clamp(0.0, size.width - 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(mx, 0, 4, size.height),
        const Radius.circular(2),
      ),
      Paint()..color = marker,
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.start != start ||
      old.end != end ||
      old.bars != bars ||
      old.on != on ||
      old.off != off ||
      old.marker != marker;
}

/// Dashed primary card: `plus` box, "Choose from your music" and the file
/// types, `chev`.
class ChooseMusicButton extends StatelessWidget {
  const ChooseMusicButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final r = BorderRadius.circular(18);
    return Semantics(
      button: true,
      child: Material(
        color: t.tint,
        borderRadius: r,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: CustomPaint(
            painter: DashedRRectPainter(
              color: t.primary,
              radius: 18,
              strokeWidth: 1.5,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                spacing: 12,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.primary,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: AppIcon(
                      'plus',
                      size: 20,
                      strokeWidth: 2.5,
                      color: t.onPrimary,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.chooseFromMusic,
                          style: ts(15, FontWeight.w800, t.text),
                        ),
                        Opacity(
                          opacity: .85,
                          child: Text(
                            l10n.musicFormats,
                            style: ts(12, FontWeight.w600, t.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppIcon('chev', size: 18, color: t.tintText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A song or tone: icon tile, name and line, play button and radio.
class SoundRow extends StatelessWidget {
  const SoundRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.playing,
    required this.onTap,
    required this.onPlay,
  });

  final String icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool playing;
  final VoidCallback onTap;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Semantics(
                button: true,
                inMutuallyExclusiveGroup: true,
                checked: selected,
                label: '$title, $subtitle',
                excludeSemantics: true,
                child: Row(
                  spacing: 12,
                  children: [
                    IconTile(icon: icon, size: 36, radius: 11, iconSize: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(15, FontWeight.w600, t.text),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(12, FontWeight.w400, t.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            RoundPlayButton(
              size: 32,
              iconSize: 14,
              playing: playing,
              background: t.surface2,
              iconColor: t.text,
              onTap: onPlay,
            ),
            ExcludeSemantics(child: _Radio(selected: selected)),
          ],
        ),
      ),
    );
  }
}

/// 22 px radio: a 2 px primary ring with a 10 px dot, or a faint ring.
class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? t.primary : t.faint, width: 2),
      ),
      child: selected
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: t.primary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}
