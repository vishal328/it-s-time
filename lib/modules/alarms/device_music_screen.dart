import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_preview.dart';
import 'package:its_time/modules/alarms/alarm_sound_library.dart';
import 'package:its_time/modules/alarms/alarm_sound_screen.dart';
import 'package:its_time/services/permission_service.dart';
import 'package:its_time/services/telemetry/analytics.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// "Choose from your music": the songs on the phone, listed in the app,
/// with search and preview. Tapping one copies it into the app and returns
/// it as a [RecentSong]; Back returns null.
class DeviceMusicScreen extends ConsumerStatefulWidget {
  const DeviceMusicScreen({super.key});

  @override
  ConsumerState<DeviceMusicScreen> createState() => _DeviceMusicScreenState();
}

class _DeviceMusicScreenState extends ConsumerState<DeviceMusicScreen>
    with WidgetsBindingObserver {
  final _search = TextEditingController();
  AlarmPreview? _preview;

  /// Null while loading.
  MusicAccess? _access;
  List<DeviceSong> _songs = const [];
  bool _loading = true;
  String _query = '';

  /// The song being copied in; taps are ignored meanwhile.
  String? _importing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _preview = ref.read(alarmPreviewProvider.notifier);
    _load(ask: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    final preview = _preview;
    if (preview != null) Future.microtask(preview.stop);
    super.dispose();
  }

  /// Back from Settings: look again without asking.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _access != MusicAccess.granted &&
        !_loading) {
      _load(ask: false);
    }
  }

  Future<void> _load({required bool ask}) async {
    setState(() => _loading = true);
    final music = ref.read(deviceMusicProvider);
    final access = await music.access(ask: ask);
    if (ask) Analytics.musicAccess(access.name);
    var songs = const <DeviceSong>[];
    if (access == MusicAccess.granted) {
      try {
        songs = await music.songs();
      } on Object catch (e, st) {
        AppLog.error('Device songs', e, st);
      }
    }
    if (!mounted) return;
    setState(() {
      _access = access;
      _songs = songs;
      _loading = false;
    });
  }

  List<DeviceSong> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _songs;
    return [
      for (final s in _songs)
        if (s.title.toLowerCase().contains(q) ||
            (s.artist?.toLowerCase().contains(q) ?? false))
          s,
    ];
  }

  Future<void> _choose(DeviceSong song) async {
    if (_importing != null) return;
    HapticFeedback.selectionClick();
    setState(() => _importing = song.id);
    await _preview?.stop();
    RecentSong? result;
    try {
      result = await ref.read(deviceMusicProvider).import(song);
    } on Object catch (e, st) {
      AppLog.error('Import song', e, st);
    }
    if (!mounted) return;
    if (result != null) Analytics.songChosen('library');
    if (result == null) {
      setState(() => _importing = null);
      _snack(context.l10n.songNotAdded);
      return;
    }
    Navigator.of(context).pop(result);
  }

  /// Fallback for songs that aren't in the music library.
  Future<void> _browseFiles() async {
    await _preview?.stop();
    final RecentSong? song;
    try {
      song = await ref.read(songImporterProvider).pick();
    } on Object {
      if (mounted) _snack(context.l10n.songNotAdded);
      return;
    }
    if (song != null) Analytics.songChosen('files');
    if (song != null && mounted) Navigator.of(context).pop(song);
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final bottom = MediaQuery.paddingOf(context).bottom;

    final Widget body;
    if (_loading && _access == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_access != MusicAccess.granted) {
      body = _AccessPrompt(
        blocked: _access == MusicAccess.blocked,
        onAllow: () async {
          if (_access == MusicAccess.blocked) {
            await PermissionService.openAppSettings();
          } else {
            await _load(ask: true);
          }
        },
        onBrowse: _browseFiles,
      );
    } else {
      body = _list(context, bottom);
    }

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.chooseSong,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, double bottom) {
    final t = context.tokens;
    final l10n = context.l10n;
    final playing = ref.watch(alarmPreviewProvider);
    final songs = _visible;

    Widget message(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: ts(15, FontWeight.w600, t.muted),
      ),
    );

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (_songs.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            sliver: SliverToBoxAdapter(
              child: AppSearchField(
                controller: _search,
                hint: l10n.searchSongs,
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
          ),
        if (songs.isEmpty)
          SliverToBoxAdapter(
            child: message(
              _songs.isEmpty ? l10n.noSongsOnPhone : l10n.noMatchingSongs,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: DecoratedSliver(
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: t.border),
                boxShadow: t.cardShadow,
              ),
              sliver: SliverList.separated(
                itemCount: songs.length,
                separatorBuilder: (_, _) => const AppDivider(inset: 14),
                itemBuilder: (context, i) {
                  final s = songs[i];
                  return _SongRow(
                    song: s,
                    subtitle: _subtitle(context, s),
                    playing: playing == s.uri,
                    importing: _importing == s.id,
                    onTap: () => _choose(s),
                    onPlay: () => _preview?.toggleUri(s.uri),
                  );
                },
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottom),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: TextLink(label: l10n.browseFiles, onTap: _browseFiles),
            ),
          ),
        ),
      ],
    );
  }

  /// "Artist · 3:42".
  static String _subtitle(BuildContext context, DeviceSong s) => [
    s.artist ?? context.l10n.unknownArtist,
    if (s.durationMs != null && s.durationMs! > 0)
      AlarmFormat.clock(s.durationMs!),
  ].join(' · ');
}

/// `music` tile, title and line, play button; a spinner while copying.
class _SongRow extends StatelessWidget {
  const _SongRow({
    required this.song,
    required this.subtitle,
    required this.playing,
    required this.importing,
    required this.onTap,
    required this.onPlay,
  });

  final DeviceSong song;
  final String subtitle;
  final bool playing;
  final bool importing;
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
                label: '${song.title}, $subtitle',
                excludeSemantics: true,
                child: Row(
                  spacing: 12,
                  children: [
                    const IconTile(
                      icon: 'music',
                      size: 36,
                      radius: 11,
                      iconSize: 18,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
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
            SizedBox.square(
              dimension: 22,
              child: importing
                  ? CircularProgressIndicator(strokeWidth: 2, color: t.primary)
                  : Center(child: AppIcon('chev', size: 18, color: t.muted)),
            ),
          ],
        ),
      ),
    );
  }
}

/// No access yet: why, and Allow (or Open settings when blocked).
class _AccessPrompt extends StatelessWidget {
  const _AccessPrompt({
    required this.blocked,
    required this.onAllow,
    required this.onBrowse,
  });

  final bool blocked;
  final VoidCallback onAllow;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        spacing: 12,
        children: [
          const IconTile(icon: 'music', size: 72, radius: 22),
          const SizedBox(height: 4),
          Text(
            l10n.musicAccessTitle,
            textAlign: TextAlign.center,
            style: ts(19, FontWeight.w800, t.text),
          ),
          Text(
            l10n.musicAccessBody,
            textAlign: TextAlign.center,
            style: ts(14, FontWeight.w400, t.muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          AppButton.primary(
            label: blocked ? l10n.openSettings : l10n.allow,
            onTap: onAllow,
          ),
          TextLink(label: l10n.browseFiles, onTap: onBrowse),
        ],
      ),
    );
  }
}
