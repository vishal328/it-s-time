// S13 · Conversation (prototype `conversation`): a white header (back, avatar with the online dot,
// name, "Online" or "Last seen recently", ⋯), the "Be kind" and "You both like" rows, bubbles with
// the time and ticks (clock while it waits to send, ✓ sent, ✓✓ delivered, bold ✓✓ read), the request
// note, and the composer. Older messages load on scroll. ⋯: Pin, Mute (8 hours, 1 week, always),
// Delete chat; Report and Block. SOULMATE (E-09) is a ring in the header (the newest letter, filling
// an eighth per letter) that opens the journey sheet; when a letter unlocks the full band of letters
// slides down for a moment, then tucks back in. Each unlock also shows as a system row.
import 'streak_badge.dart';

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoLocalizations;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/l10n/time_ago.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/ui/liquid_glass.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/reactions.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../tags/data/tag_catalog_repository.dart';
import '../../home/live_sync.dart';
import '../data/conversation_controller.dart';
import '../../live/live_activities.dart';
import '../data/outbox.dart';
import '../data/soul_tip.dart';
import '../data/voice.dart';
import 'chat_photo_viewer.dart';
import 'soulmate_widgets.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';
import '../../safety/safety.dart';
import '../../../core/ui/verified_badge.dart';
import '../../../core/sound/vibra_sound.dart';

String chatRoute(String chatId) => '/chats/$chatId';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key, required this.chatId, this.sendFlame = false});
  final String chatId;

  /// Opened from "Send a flame" on the iPhone's streak Live Activity (?send=flame): sends one flame.
  final bool sendFlame;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> with UiStateMixin {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  bool _hasText = false;

  /// Messages created after this animate in; the history that was already there just shows.
  final _openedAt = DateTime.now();

  /// "Jump to latest" shows once you are far from the newest message.
  bool _showJump = false;

  /// E-11: the message being answered (swipe a bubble to the right, or Reply in its menu).
  Bubble? _replyTo;

  // G-04: hold the mic to record; slide left to cancel; it sends when released (or at the limit).
  bool _recording = false;
  bool _slidAway = false;
  DateTime? _recStart;
  final _levels = <double>[];
  StreamSubscription<double>? _levelSub;
  Timer? _recTick;

  /// E-09: the letters band shown for a moment after a letter unlocks (null: tucked into the header word).
  int? _soulBand;
  Timer? _soulTimer;

  /// The one-time tip under the header's SOULMATE word (see [SoulTipSeen]), pointed at it via [_soulLink].
  bool _soulTip = false;
  bool _soulTipAsked = false;
  Timer? _soulTipTimer;
  final _soulLink = LayerLink();
  Duration _recElapsed = Duration.zero;

  static const _cancelDistance = 100.0;
  static const _minVoice = Duration(seconds: 1);

  Future<void> _startRecording() async {
    final recorder = ref.read(voiceRecorderProvider);
    final denied = context.t('conversation.micDenied');
    // The microphone permission is asked here, the first time someone records.
    if (!await recorder.permission()) {
      if (mounted) VibraToast.show(context, denied);
      return;
    }
    final path = await ref.read(recordingPathProvider)();
    await recorder.start(path);
    _levels.clear();
    _levelSub = recorder.levels().listen(_levels.add);
    final max = Duration(seconds: ref.read(configProvider).value?.config.uploads.voiceMaxSeconds ?? 60);
    ui.update(() {
      _recording = true;
      _slidAway = false;
      _recStart = chatClock();
      _recElapsed = Duration.zero;
    });
    _recTick = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted || _recStart == null) return;
      final e = chatClock().difference(_recStart!);
      ui.update(() => _recElapsed = e);
      if (e >= max) unawaited(_finishRecording());
    });
  }

  Future<void> _finishRecording({bool cancel = false}) async {
    if (!_recording) return;
    final recorder = ref.read(voiceRecorderProvider);
    _recTick?.cancel();
    // Not awaited: the levels are already collected, and the stop must not wait on the stream.
    unawaited(_levelSub?.cancel());
    _levelSub = null;
    final elapsed = _recStart == null ? Duration.zero : chatClock().difference(_recStart!);
    ui.update(() {
      _recording = false;
      _recStart = null;
    });
    if (cancel || _slidAway) {
      await recorder.cancel();
      return;
    }
    final path = await recorder.stop();
    if (path == null || elapsed < _minVoice) {
      if (mounted) VibraToast.show(context, context.t('conversation.tooShort'));
      return;
    }
    await ref
        .read(conversationProvider(widget.chatId).notifier)
        .sendVoice(path, durationMs: elapsed.inMilliseconds, waveform: waveformOf(_levels));
  }

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      final has = _text.text.trim().isNotEmpty;
      if (has != _hasText) ui.update(() => _hasText = has);
    });
    if (widget.sendFlame) unawaited(ref.read(outboxProvider).enqueue(widget.chatId, liveFlame));
    // Leaving the app from here puts this chat in the phone's pill (live_activities.dart).
    Future.microtask(() => _openChat.open(widget.chatId));
  }

  late final LiveOpenChat _openChat = ref.read(liveOpenChatProvider.notifier);

  @override
  void dispose() {
    final open = _openChat;
    final id = widget.chatId;
    Future.microtask(() => open.close(id));
    _text.dispose();
    _scroll.dispose();
    _recTick?.cancel();
    _soulTimer?.cancel();
    _soulTipTimer?.cancel();
    _levelSub?.cancel();
    super.dispose();
  }

  /// A letter unlocked while the chat is open: the band slides down with the old count, the new letter
  /// pops into place, then it tucks back into the header word.
  void _celebrateLetter(int from, int to) {
    Feel.unlock();
    _soulTimer?.cancel();
    _hideSoulTip();
    if (VibraMotion.reduced(context)) return;
    ui.update(() => _soulBand = from);
    _soulTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      ui.update(() => _soulBand = to);
      _soulTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) ui.update(() => _soulBand = null);
      });
    });
  }

  /// Shows the SOULMATE tip the first time this phone opens a chat with the journey on. It counts as
  /// seen at once, and closes by itself after a while.
  void _maybeShowSoulTip(bool soulOn) {
    if (!soulOn || _soulTipAsked || ref.read(soulTipSeenProvider).value != false) return;
    _soulTipAsked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ui.update(() => _soulTip = true);
      ref.read(soulTipSeenProvider.notifier).markSeen();
      _soulTipTimer = Timer(const Duration(seconds: 10), _hideSoulTip);
    });
  }

  void _hideSoulTip() {
    _soulTipTimer?.cancel();
    if (mounted && _soulTip) ui.update(() => _soulTip = false);
  }

  void _openSoulSheet() {
    _hideSoulTip();
    showSoulmateSheet(context, widget.chatId);
  }

  Future<void> _send() async {
    final t = _text.text;
    if (t.trim().isEmpty) return;
    _text.clear();
    final reply = _replyTo;
    ui.update(() => _replyTo = null);
    await ref.read(conversationProvider(widget.chatId).notifier).send(t, replyTo: reply);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Read only while the app is in front.
    ref.listen(appForegroundProvider, (_, v) => ref.read(conversationProvider(widget.chatId).notifier).setVisible(v));
    // A message from them arriving while you read: a soft blip (not for the ones loaded with the chat).
    ref.listen(conversationProvider(widget.chatId).select((v) => v.value?.stored.firstOrNull), (prev, next) {
      if (prev != null && next != null && next.key != prev.key && !next.mine && next.kind != ChatMessageKind.system) Feel.receive();
    });
    ref.listen(conversationProvider(widget.chatId).select((v) => v.value?.letters), (prev, next) {
      if (prev != null && next != null && next > prev) _celebrateLetter(prev, next);
    });
    final async = ref.watch(conversationProvider(widget.chatId));
    final s = async.value;
    final d = s?.detail;
    // E-09: the journey lives in the header's word while it is on for this chat (null: off, hidden by
    // you, or the chat is closed), so the messages keep the whole screen.
    final soulLetters = d != null && d.status != ChatDetailStatus.closed ? s?.letters : null;
    ref.watch(soulTipSeenProvider);
    _maybeShowSoulTip(soulLetters != null);
    final me = ref.watch(sessionProvider).user?.id ?? '';
    final media = MediaQuery.of(context);
    // final keyboard = media.viewInsets.bottom > 0;
    // Room the floating composer takes over the list (its pill, the reply strip, the bottom inset).
    final dockSpace = 76 + media.padding.bottom + (_replyTo != null ? 62 : 0);

    Widget body;
    // Nothing on this phone yet (first open): the loader, not an empty chat, until the server answers.
    if (s == null || (d == null && s.bubbles.isEmpty)) {
      body = Center(
        child: async.hasError
            ? Text(context.t('conversation.loadError'), style: VibraType.body.copyWith(color: c.muted))
            : const VibraLoader(),
      );
    } else {
      final bubbles = s.bubbles;
      final iAsked = d != null && d.status == ChatDetailStatus.request && d.startedBy == me && bubbles.any((b) => b.mine);
      final tags = _commonTags(ref, d);
      final until = s.typingUntil;
      final typing = until != null && until.isAfter(DateTime.now());
      final atStart = s.reachedStart || s.olderCursor == null;
      bool sys(Bubble b) => b.kind == ChatMessageKind.system;
      DateTime day(Bubble b) {
        final t = b.createdAt.toLocal();
        return DateTime(t.year, t.month, t.day);
      }

      // Bubbles from one person within a few minutes join into a group: tighter, one tail at the end.
      bool joined(Bubble? a, Bubble b) =>
          a != null &&
          !sys(a) &&
          !sys(b) &&
          a.mine == b.mine &&
          day(a) == day(b) &&
          a.createdAt.difference(b.createdAt).abs() < const Duration(minutes: 3);

      final rows = <Widget>[];
      for (var i = 0; i < bubbles.length; i++) {
        final b = bubbles[i];
        final newer = i > 0 ? bubbles[i - 1] : null;
        final older = i + 1 < bubbles.length ? bubbles[i + 1] : null;
        if (sys(b)) {
          // The list is upside down: the finale goes under its letter.
          for (final (j, (icon, text)) in soulmateSysTexts(context, b.text).reversed.indexed) {
            rows.add(_Sys(text, icon: icon, key: Key('sys-${b.key}-$j')));
          }
        } else {
          rows.add(
            _Appear(
              key: ValueKey('appear-${b.key}'),
              // Only messages that arrive while the chat is open animate in; history just shows.
              animate: b.createdAt.isAfter(_openedAt) || b.state == BubbleState.pending,
              fromRight: b.mine,
              child: _BubbleView(
                bubble: b,
                chatId: widget.chatId,
                otherName: d?.other.displayName ?? '',
                canAnswer: d?.status == ChatDetailStatus.active,
                groupTop: !joined(older, b),
                groupBottom: !joined(newer, b),
                onReply: (b) => ui.update(() => _replyTo = b),
              ),
            ),
          );
        }
        // A day chip above the first message of each day.
        if ((older == null && atStart) || (older != null && day(older) != day(b))) {
          rows.add(_DayChip(day: day(b), key: Key('day-${day(b).toIso8601String()}')));
        }
      }

      body = NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth != 0) return false;
          if (n.metrics.extentAfter < 400) ref.read(conversationProvider(widget.chatId).notifier).loadOlder();
          if (n is ScrollUpdateNotification) {
            // Upside-down list: pixels grow as you read older messages.
            final jump = n.metrics.pixels > 500;
            if (jump != _showJump) ui.update(() => _showJump = jump);
          }
          return false;
        },
        // Short chats start at the top (the prototype's column); long ones stay on the newest message.
        child: Align(
          alignment: Alignment.topCenter,
          child: ListView(
            key: const Key('conversation-list'),
            controller: _scroll,
            reverse: true,
            shrinkWrap: true,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(12, 10, 12, dockSpace + 6),
            children: [
              if (typing) const _TypingBubble(key: Key('typing-bubble')),
              if (iAsked) _Sys(context.t('conversation.requestSent'), icon: VIcons.mail, key: const Key('request-sent')),
              ...rows,
              if (s.loadingOlder)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: VibraLoader()),
                ),
              if (atStart) ...[
                if (tags.isNotEmpty)
                  _Sys(
                    context.t('conversation.bothLike', {'tags': tags.join(', ')}),
                    icon: VIcons.target,
                    key: const Key('both-like'),
                    background: context.tones.sysCommonBg,
                    color: context.tones.sysCommonText,
                  ),
                _Sys(context.t('conversation.beKind'), icon: VIcons.heartF),
              ],
            ],
          ),
        ),
      );
    }

    final canSend = d?.canSend ?? true;
    final name = d?.other.displayName ?? '';
    return Scaffold(
      backgroundColor: c.bg,
      // The header's card runs up under the status bar (one bar, not a strip of page colour above it),
      // so the top inset is the header's own padding.
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    detail: d,
                    preview: s?.preview,
                    chatId: widget.chatId,
                    soulLetters: soulLetters,
                    soulLink: _soulLink,
                    onSoulTap: _openSoulSheet,
                  ),
                  // The full band of letters only for a moment, when one unlocks.
                  AnimatedSize(
                    duration: VibraMotion.medium,
                    curve: VibraMotion.enter,
                    alignment: Alignment.topCenter,
                    child: _soulBand != null && s?.letters != null
                        ? SoulLetterBar(letters: _soulBand!, onTap: _openSoulSheet)
                        : const SizedBox(width: double.infinity),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(child: body),
                        // Jump back to the newest message after scrolling up a long way.
                        PositionedDirectional(
                          end: 18,
                          bottom: dockSpace + 10,
                          child: IgnorePointer(
                            ignoring: !_showJump,
                            child: AnimatedScale(
                              scale: _showJump ? 1 : .6,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              child: AnimatedOpacity(
                                opacity: _showJump ? 1 : 0,
                                duration: const Duration(milliseconds: 180),
                                child: Semantics(
                                  button: true,
                                  label: context.t('conversation.toLatest'),
                                  child: GestureDetector(
                                    key: const Key('jump-latest'),
                                    onTap: () =>
                                        _scroll.animateTo(0, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic),
                                    child: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: LiquidGlass(
                                        circle: true,
                                        tint: .7,
                                        shadows: [
                                          BoxShadow(
                                            color: c.shadow.withValues(alpha: c.shadow.a * 2),
                                            blurRadius: 16,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                        fallback: BoxDecoration(
                                          color: c.card,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: c.shadow.withValues(alpha: c.shadow.a * 2),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: RotatedBox(quarterTurns: 1, child: VIcon(VIcons.chev, size: 22, color: c.primary)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(left: 0, right: 0, bottom: 0, child: _composer(context, d, canSend, name)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // The one-time tip, its arrow under the header's SOULMATE word.
            if (_soulTip && soulLetters != null)
              Positioned(
                left: 0,
                top: 0,
                width: math.min(300, media.size.width - 32),
                child: CompositedTransformFollower(
                  link: _soulLink,
                  targetAnchor: Alignment.bottomCenter,
                  followerAnchor: Alignment.topRight,
                  offset: const Offset(SoulTip.arrowFromEnd, 2),
                  child: SoulTip(onTap: _openSoulSheet, onClose: _hideSoulTip),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The composer, styled like the tab dock: a floating rounded pill (Liquid Glass on iPhone) with the
  /// photo button, a field that grows to five lines, and one round button that turns from the mic into
  /// Send as you type. The reply strip joins the top of the pill. Recording takes over the field.
  Widget _composer(BuildContext context, ChatDetail? d, bool canSend, String name) {
    final c = context.colors;
    final active = d?.status == ChatDetailStatus.active;
    final showMic = !_hasText && active;
    final shadow = [
      BoxShadow(
        color: c.shadow.withValues(alpha: c.shadow.a * 2.2),
        blurRadius: 30,
        offset: const Offset(0, 10),
      ),
    ];
    final field = _recording
        ? Container(
            key: const Key('recording'),
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const _PulseDot(),
                const SizedBox(width: 8),
                Text(
                  '${_recElapsed.inMinutes}:${(_recElapsed.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: VibraType.bodyStrong.copyWith(color: c.ink, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: Text(
                      context.t(_slidAway ? 'conversation.releaseCancel' : 'conversation.slideCancel'),
                      key: ValueKey(_slidAway),
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VibraType.bodySmall.copyWith(color: _slidAway ? c.danger : c.muted, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: TextField(
                key: const Key('composer'),
                controller: _text,
                enabled: canSend,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                // E-11: "typing…" on their phone, at most one event every 3 s.
                onChanged: (v) {
                  if (v.trim().isNotEmpty) ref.read(conversationProvider(widget.chatId).notifier).typing();
                },
                style: VibraType.body.copyWith(color: c.ink),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
                  hintText: canSend
                      ? context.t('conversation.placeholder', {'name': name})
                      : context.t(d?.waitingFor == ChatDetailWaitingFor.closed ? 'conversation.closed' : 'conversation.waiting'),
                  hintStyle: VibraType.body.copyWith(color: c.subtle),
                ),
              ),
            ),
          );

    final photo = Semantics(
      button: true,
      label: context.t('conversation.addPhoto'),
      child: GestureDetector(
        key: const Key('add-photo'),
        onTap: () => ref.read(conversationProvider(widget.chatId).notifier).sendPhoto(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: c.primary.withValues(alpha: .10), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: VIcon(VIcons.attach, size: 22, color: c.primary),
        ),
      ),
    );

    // Mic and Send share one button; only its icon turns and pops as it changes (one widget, so the
    // button never doubles up mid-animation).
    final sendable = canSend && _hasText;
    final Widget action = Semantics(
      button: true,
      label: context.t(showMic ? 'conversation.record' : 'conversation.send'),
      child: GestureDetector(
        key: Key(showMic ? 'record' : 'send'),
        onTap: !showMic && sendable
            ? () {
                Feel.send();
                _send();
              }
            : null,
        onLongPressStart: showMic
            ? (_) {
                HapticFeedback.mediumImpact();
                _startRecording();
              }
            : null,
        onLongPressMoveUpdate: showMic
            ? (m) {
                final away = m.offsetFromOrigin.dx < -_cancelDistance;
                if (away != _slidAway) {
                  HapticFeedback.selectionClick();
                  ui.update(() => _slidAway = away);
                }
              }
            : null,
        onLongPressEnd: showMic ? (_) => _finishRecording() : null,
        onLongPressCancel: showMic ? () => _finishRecording(cancel: true) : null,
        child: AnimatedScale(
          scale: _recording ? 1.18 : 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: showMic || sendable ? 1 : .45,
            duration: const Duration(milliseconds: 160),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, a) => ScaleTransition(
                scale: a,
                child: RotationTransition(turns: Tween(begin: -.12, end: 0.0).animate(a), child: child),
              ),
              child: showMic
                  ? _RoundAction(key: const ValueKey('icon-mic'), color: _recording ? c.danger : null, icon: VIcons.mic)
                  : const _RoundAction(key: ValueKey('icon-send'), icon: VIcons.send),
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(10, 6, 10, 8 + MediaQuery.paddingOf(context).bottom),
      child: LiquidGlass(
        borderRadius: BorderRadius.circular(28),
        tint: .72,
        shadows: shadow,
        fallback: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: c.line.withValues(alpha: .7)),
          boxShadow: shadow,
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_replyTo != null)
                _ReplyBar(bubble: _replyTo!, otherName: d?.other.displayName ?? '', onClose: () => ui.update(() => _replyTo = null)),
              Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (active && !_recording) ...[photo, const SizedBox(width: 2)],
                    Expanded(child: field),
                    const SizedBox(width: 4),
                    action,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Up to 3 shared tag names (the tag catalog has them in the app's language).
  static List<String> _commonTags(WidgetRef ref, ChatDetail? d) {
    if (d == null || d.commonTagIds.isEmpty) return const [];
    final catalog = ref.watch(tagCatalogProvider).value;
    if (catalog == null) return const [];
    final byId = {
      for (final cat in catalog.categories)
        for (final t in cat.tags) t.id: t.label,
    };
    return [for (final id in d.commonTagIds) ?byId[id]].take(3).toList();
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.detail,
    this.preview,
    required this.chatId,
    this.soulLetters,
    required this.soulLink,
    required this.onSoulTap,
  });

  /// SOULMATE letters for the header word (null: no word).
  final int? soulLetters;
  final ChatDetail? detail;

  /// The person from the chat list while [detail] loads.
  final ChatListItemOther? preview;
  final String chatId;

  /// Where the one-time SOULMATE tip points.
  final LayerLink soulLink;
  final VoidCallback onSoulTap;

  /// Whether the full SOULMATE word would squeeze the name or status: then the pill shows "1/8".
  static bool _compactSoul(BuildContext context, double width, ChatDetail? d, String status) {
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String text, TextStyle style) => (TextPainter(
      text: TextSpan(text: text, style: style),
      textScaler: scaler,
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout()).width;
    // Back button, avatar and gaps, the ⋯ button, and the pill's padding, border and gap.
    const fixed = 44 + 2 + 40 + 10 + 4 + 44.0;
    final pill = measure('SOULMATE', SoulWord.style) + 22;
    final name =
        measure(d?.other.displayName ?? '', VibraType.bodyStrong) + ((d?.other.verified ?? false) ? 20 : 0) + (d?.streak != null ? 54 : 0);
    final line = measure(status, VibraType.caption.copyWith(fontWeight: FontWeight.w700));
    return width - fixed - pill < math.max(name, line);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final d = detail;
    final online = d != null && ref.watch(isOnlineProvider(d.other.id));
    final until = ref.watch(conversationProvider(chatId).select((s) => s.value?.typingUntil));
    final typing = until != null && until.isAfter(DateTime.now());
    Widget roundButton(VIconData icon, String label, VoidCallback onTap, Key key) => Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        key: key,
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // A 44 pt target with a bare icon, like the system bar.
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: VIcon(icon, size: icon == VIcons.more ? 22 : 24, color: c.ink),
          ),
        ),
      ),
    );
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Status bar icons readable on the card (dark icons on light, light on dark).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Container(
        padding: EdgeInsets.fromLTRB(4, MediaQuery.paddingOf(context).top + 2, 6, 8),
        decoration: BoxDecoration(
          color: c.card,
          border: Border(bottom: BorderSide(color: c.line.withValues(alpha: .6))),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final compact = soulLetters != null && _compactSoul(context, box.maxWidth, d, context.t('conversation.lastSeen'));
            return Row(
              children: [
                roundButton(
                  VIcons.back,
                  MaterialLocalizations.of(context).backButtonTooltip,
                  () => context.canPop() ? context.pop() : context.go('/'),
                  const Key('conversation-back'),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: GestureDetector(
                    key: const Key('conversation-person'),
                    behavior: HitTestBehavior.opaque,
                    onTap: d == null ? null : () => context.push('/users/${d.other.id}?via=chat'),
                    child: Row(
                      children: [
                        if (d != null)
                          VibraAvatar(AvatarConfig.fromJson(d.other.avatar.toJson()), size: 40, online: online)
                        else if (preview case final p?)
                          VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      d?.other.displayName ?? preview?.displayName ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: VibraType.bodyStrong.copyWith(color: c.ink),
                                    ),
                                  ),
                                  if (d?.other.verified ?? false) ...[const SizedBox(width: 5), const VerifiedBadge(size: 15)],
                                  if (d?.streak case final st?) ...[
                                    const SizedBox(width: 6),
                                    StreakBadge(key: const Key('conversation-streak'), days: st.days, atRisk: st.atRisk),
                                  ],
                                ],
                              ),
                              if (d != null)
                                Row(
                                  children: [
                                    Flexible(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 200),
                                        transitionBuilder: (child, a) => FadeTransition(
                                          opacity: a,
                                          child: SlideTransition(
                                            position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(a),
                                            child: child,
                                          ),
                                        ),
                                        layoutBuilder: (current, previous) =>
                                            Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                                        child: KeyedSubtree(
                                          key: ValueKey(typing ? 0 : (online ? 1 : 2)),
                                          child: Text(
                                            context.t(
                                              typing
                                                  ? 'conversation.typing'
                                                  : online
                                                  ? 'conversation.online'
                                                  : 'conversation.lastSeen',
                                            ),
                                            key: const Key('conversation-status'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: VibraType.caption.copyWith(
                                              color: typing ? c.primary : (online ? AppColors.onlineText : c.muted),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (soulLetters case final n?) ...[
                  CompositedTransformTarget(
                    link: soulLink,
                    child: SoulWord(letters: n, compact: compact, onTap: onSoulTap),
                  ),
                  const SizedBox(width: 4),
                ],
                if (d != null)
                  roundButton(VIcons.more, context.t('conversation.more'), () => _more(context, ref, d), const Key('conversation-more')),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _more(BuildContext context, WidgetRef ref, ChatDetail d) async {
    final n = ref.read(conversationProvider(chatId).notifier);
    final error = context.t('conversation.error');
    Future<void> run(Future<void> Function() action, String? done, {VIconData? icon}) async {
      try {
        await action();
        if (done != null && context.mounted) VibraToast.show(context, done, icon: icon);
      } on ApiException catch (_) {
        if (context.mounted) VibraToast.show(context, error);
      }
    }

    final muted = d.mutedUntil != null && d.mutedUntil!.isAfter(DateTime.now());
    final choice = await showVibraSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VibraSheetOption(
            key: const Key('more-pin'),
            label: sheet.t(d.pinned ? 'conversation.unpin' : 'conversation.pin'),
            onTap: () => Navigator.pop(sheet, 'pin'),
          ),
          VibraSheetOption(
            key: const Key('more-mute'),
            label: sheet.t(muted ? 'conversation.unmute' : 'conversation.mute'),
            onTap: () => Navigator.pop(sheet, muted ? 'unmute' : 'mute'),
          ),
          VibraSheetOption(key: const Key('more-clear'), label: sheet.t('conversation.clear'), onTap: () => Navigator.pop(sheet, 'clear')),
          VibraSheetOption(key: const Key('more-report'), label: sheet.t('report.action'), onTap: () => Navigator.pop(sheet, 'report')),
          VibraSheetOption(
            key: const Key('more-block'),
            label: sheet.t('block.action'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'block'),
          ),
          VibraSheetOption(
            key: const Key('more-delete'),
            label: sheet.t('conversation.delete'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'delete'),
          ),
        ],
      ),
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'report':
        await showReportSheet(
          context,
          ref,
          title: context.t('report.title', {'name': d.other.displayName ?? ''}),
          targetType: ReportBodyTargetType.chat,
          targetId: chatId,
        );
      case 'block':
        if (await blockUser(context, ref, userId: d.other.id, name: d.other.displayName ?? '') && context.mounted) {
          Navigator.of(context).maybePop();
        }
      case 'pin':
        // patch() refreshes the chat list (pin, mute and delete alike).
        await run(() => n.patch(ChatPatch(pinned: !d.pinned)), context.t(d.pinned ? 'conversation.unpinned' : 'conversation.pinned'));
      case 'unmute':
        await run(() => n.patch(const ChatPatch(mute: ChatPatchMute.off)), context.t('conversation.unmuted'));
      case 'mute':
        final mute = await showVibraSheet<ChatPatchMute>(
          context,
          title: context.t('conversation.mute'),
          builder: (sheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (m, key) in [
                (ChatPatchMute.field8h, 'conversation.mute8h'),
                (ChatPatchMute.field1w, 'conversation.mute1w'),
                (ChatPatchMute.always, 'conversation.muteAlways'),
              ])
                VibraSheetOption(key: Key('mute-${m.value}'), label: sheet.t(key), onTap: () => Navigator.pop(sheet, m)),
            ],
          ),
        );
        if (mute == null || !context.mounted) return;
        await run(
          () => n.patch(ChatPatch(mute: mute)),
          context.t(mute == ChatPatchMute.off ? 'conversation.unmuted' : 'conversation.muted'),
          icon: mute == ChatPatchMute.off ? null : VIcons.bellOff,
        );
      case 'clear':
        final sure = await showVibraSheet<bool>(
          context,
          title: context.t('conversation.clearTitle'),
          builder: (sheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
                child: Text(
                  sheet.t('conversation.clearBody', {'name': d.other.displayName ?? ''}),
                  style: VibraType.body.copyWith(color: sheet.colors.muted),
                ),
              ),
              VibraSheetOption(
                key: const Key('clear-confirm'),
                label: sheet.t('conversation.clear'),
                danger: true,
                onTap: () => Navigator.pop(sheet, true),
              ),
              VibraSheetOption(key: const Key('clear-cancel'), label: sheet.t('common.cancel'), onTap: () => Navigator.pop(sheet, false)),
            ],
          ),
        );
        if (sure != true || !context.mounted) return;
        await run(() => n.patch(const ChatPatch(cleared: true)), context.t('conversation.cleared'));
      case 'delete':
        final done = context.t('conversation.deleted');
        try {
          await n.patch(const ChatPatch(deleted: true));
        } on ApiException catch (_) {
          if (context.mounted) VibraToast.show(context, error);
          return;
        }
        if (!context.mounted) return;
        context.canPop() ? context.pop() : context.go('/');
        VibraToast.show(context, done);
    }
  }
}

/// .sys: a centred note (12/700 on lavender).
class _Sys extends StatelessWidget {
  const _Sys(this.text, {super.key, this.background, this.color, this.icon});
  final String text;
  final Color? background, color;

  /// Before the text (where the prototype had an emoji).
  final VIconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: background ?? c.lav2, borderRadius: BorderRadius.circular(10)),
        child: icon == null
            ? Text(
                text,
                textAlign: TextAlign.center,
                style: VibraType.caption.copyWith(color: color ?? AppColors.sysText, fontWeight: FontWeight.w700),
              )
            : IconText(
                icon!,
                text,
                textAlign: TextAlign.center,
                style: VibraType.caption.copyWith(color: color ?? AppColors.sysText, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}

class _BubbleView extends ConsumerWidget {
  const _BubbleView({
    required this.bubble,
    required this.chatId,
    required this.otherName,
    required this.canAnswer,
    required this.onReply,
    this.groupTop = true,
    this.groupBottom = true,
  });
  final Bubble bubble;

  /// First / last bubble of a run from the same person: rounder outer corners and more space around it.
  final bool groupTop, groupBottom;
  final String chatId;
  final String otherName;

  /// Reply and react need an active chat and a stored message.
  final bool canAnswer;
  final ValueChanged<Bubble> onReply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final b = bubble;
    final t = b.createdAt.toLocal();
    final time = clockTime(context, t); // the phone's 12/24-hour style
    final fg = b.mine ? c.onPrimary : c.ink;
    final meta = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          time,
          style: VibraType.badge.copyWith(color: fg.withValues(alpha: .65), fontWeight: FontWeight.w600),
        ),
        if (b.mine) ...[
          const SizedBox(width: 4),
          switch (b.state) {
            BubbleState.pending => VIcon(VIcons.clock, key: Key('pending-${b.key}'), size: 11, color: fg.withValues(alpha: .65)),
            BubbleState.failed => VIcon(VIcons.alert, size: 12, color: fg),
            BubbleState.sent => VIcon(VIcons.check, key: Key('sent-${b.key}'), size: 13, color: fg.withValues(alpha: .65)),
            BubbleState.delivered => VIcon(VIcons.checkAll, key: Key('delivered-${b.key}'), size: 14, color: fg.withValues(alpha: .65)),
            BubbleState.read => VIcon(VIcons.checkAll, key: Key('read-${b.key}'), size: 14, color: fg),
            null => const SizedBox.shrink(),
          },
        ],
      ],
    );
    final photo = b.kind == ChatMessageKind.image && !b.unsent;
    final bubble_ = Container(
      // Wide enough to read on a small phone, never a long line on a tablet.
      constraints: BoxConstraints(maxWidth: math.min(MediaQuery.sizeOf(context).width * .78, 520)),
      margin: EdgeInsets.only(top: groupTop ? 6 : 1.5, bottom: groupBottom ? 2 : 0),
      // A photo sits in a 4 px frame (.bubble.me with padding:4px).
      padding: photo ? const EdgeInsets.all(4) : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: b.mine ? AppColors.gradient : null,
        color: b.mine ? null : c.card,
        // Grouped bubbles: the sender's side is tight inside a run and the tail sits on the last one.
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(b.mine || groupTop ? 20 : 6),
          topEnd: Radius.circular(!b.mine || groupTop ? 20 : 6),
          bottomStart: Radius.circular(b.mine ? 20 : (groupBottom ? 4 : 6)),
          bottomEnd: Radius.circular(!b.mine ? 20 : (groupBottom ? 4 : 6)),
        ).resolve(Directionality.of(context)),
        boxShadow: b.mine
            ? null
            : [
                BoxShadow(
                  color: c.shadow.withValues(alpha: c.shadow.a * 1.2),
                  blurRadius: 6,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (b.reply != null && !b.unsent) _QuoteView(quote: b.reply!, onBrand: b.mine, otherName: otherName),
          if (b.unsent)
            Row(
              key: Key('unsent-${b.key}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                VIcon(VIcons.block, size: 15, color: fg.withValues(alpha: .7)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    context.t(b.mine ? 'conversation.unsentMine' : 'conversation.unsent'),
                    style: VibraType.body.copyWith(color: fg.withValues(alpha: .75), fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            )
          else if (b.kind == ChatMessageKind.voice)
            _VoiceBubble(bubble: b)
          else if (photo)
            GestureDetector(
              key: Key('photo-${b.key}'),
              onTap: () => openChatPhoto(
                context,
                b,
                senderName: otherName,
                onReply: canAnswer && b.serverId != null ? () => onReply(b) : null,
                onDelete: b.serverId == null ? null : () => _delete(context, ref),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _Photo(bubble: b, width: 180),
              ),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text(b.text ?? '', style: VibraType.body.copyWith(color: fg)),
            ),
          SizedBox(height: photo ? 4 : 2),
          Padding(padding: photo ? const EdgeInsets.only(right: 8, bottom: 4) : EdgeInsets.zero, child: meta),
        ],
      ),
    );
    final me = ref.watch(sessionProvider).user?.id ?? '';
    final answerable = canAnswer && b.serverId != null && !b.unsent;
    final withReactions = b.reactions.isEmpty
        ? bubble_
        : Column(
            crossAxisAlignment: b.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              bubble_,
              _Reactions(bubble: b, me: me, chatId: chatId),
            ],
          );
    final interactive = !answerable && b.serverId == null
        ? withReactions
        : _SwipeToReply(
            enabled: answerable,
            onReply: () => onReply(b),
            child: GestureDetector(
              key: Key('longpress-${b.key}'),
              onLongPress: () => _menu(context, ref, me, answerable),
              child: withReactions,
            ),
          );
    return Align(
      key: Key('bubble-${b.key}'),
      alignment: b.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: b.state != BubbleState.failed
          ? interactive
          : GestureDetector(
              key: Key('failed-${b.key}'),
              onTap: () => _failed(context, ref),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  bubble_,
                  Text(
                    context.t(switch (b.failedCode) {
                      'BLOCKED_WORDS' ||
                      'LINKS_NOT_ALLOWED' ||
                      'REQUEST_PENDING' ||
                      'IMAGE_REJECTED' ||
                      'PHOTOS_AFTER_ACCEPT' ||
                      'VOICE_AFTER_ACCEPT' ||
                      'VOICE_TOO_LONG' => 'conversation.failed.${b.failedCode}',
                      _ => 'conversation.notSent',
                    }),
                    style: VibraType.caption.copyWith(color: c.danger, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
    );
  }

  /// Long press: react (the admin's emoji), Reply, Copy, Delete (for me or for everyone).
  Future<void> _menu(BuildContext context, WidgetRef ref, String me, bool answerable) async {
    final b = bubble;
    final reactions = ref.read(configProvider).value?.config.chat.reactions ?? const <String>[];
    final mine = b.reactions.where((r) => r.userId == me).firstOrNull?.emoji;
    final n = ref.read(conversationProvider(chatId).notifier);
    final copied = context.t('conversation.copied');
    final failed = context.t('conversation.error');
    final choice = await showVibraSheet<String>(
      context,
      builder: (sheet) {
        final c = sheet.colors;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (answerable && reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final e in reactions)
                      GestureDetector(
                        key: Key('react-$e'),
                        onTap: () => Navigator.pop(sheet, 'react:$e'),
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: e == mine ? c.lav2 : null, shape: BoxShape.circle),
                          child: Text(e, style: VibraType.titleMedium),
                        ),
                      ),
                  ],
                ),
              ),
            if (answerable)
              VibraSheetOption(
                key: const Key('menu-reply'),
                label: sheet.t('conversation.reply'),
                onTap: () => Navigator.pop(sheet, 'reply'),
              ),
            if ((b.text ?? '').isNotEmpty && !b.unsent)
              VibraSheetOption(key: const Key('menu-copy'), label: sheet.t('conversation.copy'), onTap: () => Navigator.pop(sheet, 'copy')),
            if (b.serverId != null)
              VibraSheetOption(
                key: const Key('menu-delete'),
                label: sheet.t('conversation.deleteMessage'),
                danger: true,
                onTap: () => Navigator.pop(sheet, 'delete'),
              ),
          ],
        );
      },
    );
    if (choice == null || !context.mounted) return;
    try {
      if (choice.startsWith('react:')) {
        final e = choice.substring(6);
        // The same emoji again takes it back.
        e == mine ? Feel.tick() : Feel.pop();
        await n.react(b, e == mine ? null : e);
      } else if (choice == 'reply') {
        onReply(b);
      } else if (choice == 'copy') {
        await Clipboard.setData(ClipboardData(text: b.text ?? ''));
        if (context.mounted) VibraToast.show(context, copied);
      } else if (choice == 'delete') {
        await _delete(context, ref);
      }
    } on ApiException catch (_) {
      if (context.mounted) VibraToast.show(context, failed);
    }
  }

  /// Delete: for everyone (your own message, while the admin's window is open) or for you only.
  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final b = bubble;
    final n = ref.read(conversationProvider(chatId).notifier);
    final failed = context.t('conversation.error');
    final tooLate = context.t('conversation.unsendTooLate');
    final everyone = n.canUnsend(b);
    final choice = await showVibraSheet<String>(
      context,
      title: context.t('conversation.deleteMessageTitle'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (everyone)
            VibraSheetOption(
              key: const Key('delete-everyone'),
              label: sheet.t('conversation.deleteForEveryone'),
              danger: true,
              onTap: () => Navigator.pop(sheet, 'everyone'),
            ),
          VibraSheetOption(
            key: const Key('delete-me'),
            label: sheet.t('conversation.hide'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'me'),
          ),
          VibraSheetOption(key: const Key('delete-cancel'), label: sheet.t('common.cancel'), onTap: () => Navigator.pop(sheet)),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    try {
      choice == 'everyone' ? await n.unsend(b) : await n.hide(b);
    } on ApiException catch (e) {
      if (context.mounted) VibraToast.show(context, e.code == 'UNSEND_TOO_LATE' ? tooLate : failed);
    }
  }

  Future<void> _failed(BuildContext context, WidgetRef ref) async {
    final choice = await showVibraSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VibraSheetOption(
            key: const Key('failed-retry'),
            label: sheet.t('conversation.retry'),
            onTap: () => Navigator.pop(sheet, 'retry'),
          ),
          VibraSheetOption(
            key: const Key('failed-delete'),
            label: sheet.t('conversation.deleteMessage'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'delete'),
          ),
        ],
      ),
    );
    final outbox = ref.read(outboxProvider);
    if (choice == 'retry') await outbox.retry(bubble.key);
    if (choice == 'delete') await outbox.discard(bubble.key);
  }
}

/// Starts (or opens) a chat with [userId] and goes to it; says why when it can't.
Future<void> openChatWith(BuildContext context, WidgetRef ref, String userId) async {
  final error = context.t('conversation.error');
  try {
    final r = (await ref.read(apiProvider).chats.startChat(body: StartChatBody(userId: userId))).data!;
    if (!context.mounted) return;
    if (r.outcome == StartChatResultOutcome.refused || r.chat == null) {
      VibraToast.show(context, context.t('conversation.refused.${r.reason?.value ?? 'UNAVAILABLE'}'));
      return;
    }
    // A new chat or request shows in the list when you come back.
    ref.read(liveSyncProvider).chats(force: true);
    await context.push(chatRoute(r.chat!.id));
  } on Object catch (_) {
    if (context.mounted) VibraToast.show(context, error);
  }
}

/// A small "👋 Hi" button (.follow-btn) that opens the chat (S06 rows, S07).
class HiButton extends ConsumerStatefulWidget {
  const HiButton({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<HiButton> createState() => _HiButtonState();
}

class _HiButtonState extends ConsumerState<HiButton> with UiStateMixin {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: Key('hi-${widget.userId}'),
        onTap: _busy
            ? null
            : () async {
                Feel.send();
                // The hand waves while the chat opens; one swing shows before the chat slides in.
                ui.update(() => _busy = true);
                if (!VibraMotion.reduced(context)) await Future<void>.delayed(const Duration(milliseconds: 350));
                if (!context.mounted) return;
                await openChatWith(context, ref, widget.userId);
                if (mounted) ui.update(() => _busy = false);
              },
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(10)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              WaveHand(key: Key('hi-wave-${widget.userId}'), waving: _busy, size: 16, color: c.primary),
              const SizedBox(width: 5),
              Text(
                context.t('discover.hi'),
                style: VibraType.bodySmall.copyWith(color: c.primary, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A photo from the outbox file or the signed URL; a quiet placeholder when it can't load.
class _Photo extends StatelessWidget {
  const _Photo({required this.bubble, this.width});
  final Bubble bubble;
  final double? width;
  static const fit = BoxFit.cover;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget broken() => Container(
      width: width ?? 180,
      height: width ?? 180,
      color: c.cardAlt,
      alignment: Alignment.center,
      child: VIcon(VIcons.image, size: 28, color: c.subtle),
    );
    // Decoded at the size shown (a phone photo can be 12 MP; a 180 px bubble needs a fraction of that).
    // Full screen keeps twice the screen width for pinch zoom.
    final px = ((width ?? MediaQuery.sizeOf(context).width * 2) * MediaQuery.devicePixelRatioOf(context)).round();
    final path = bubble.localPath;
    if (path != null) {
      return Image.file(File(path), width: width, fit: fit, cacheWidth: px, gaplessPlayback: true, errorBuilder: (_, _, _) => broken());
    }
    final url = bubble.imageUrl;
    if (url == null) return broken();
    return Image.network(
      url,
      width: width,
      fit: fit,
      cacheWidth: px,
      gaplessPlayback: true,
      // A quiet tile while it loads, the same size, so the chat does not jump.
      frameBuilder: (_, child, frame, sync) => sync || frame != null
          ? child
          : SizedBox(
              width: width ?? 180,
              height: width ?? 180,
              child: ColoredBox(color: c.cardAlt),
            ),
      errorBuilder: (_, _, _) => broken(),
    );
  }
}

/// The quoted message inside a reply bubble (E-11): who, and a line of what they said.
class _QuoteView extends ConsumerWidget {
  const _QuoteView({required this.quote, required this.onBrand, required this.otherName});
  final Quote quote;

  /// On your gradient bubble (white text) or theirs (ink).
  final bool onBrand;
  final String otherName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final me = ref.watch(sessionProvider).user?.id;
    final fg = onBrand ? c.onPrimary : c.ink;
    final who = quote.senderId == me ? context.t('conversation.you') : otherName;
    final text = switch (quote.kind) {
      'image' => context.t('chats.photo'),
      'deleted' => context.t('conversation.unsent'),
      _ => quote.text ?? '',
    };
    return Container(
      key: Key('quote-${quote.id}'),
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: fg.withValues(alpha: .6), width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            who,
            style: VibraType.caption.copyWith(color: fg, fontWeight: FontWeight.w800),
          ),
          if (quote.kind == 'image')
            IconText(
              VIcons.camera,
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: VibraType.bodySmall.copyWith(color: fg.withValues(alpha: .85)),
            )
          else
            Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: VibraType.bodySmall.copyWith(color: fg.withValues(alpha: .85)),
            ),
        ],
      ),
    );
  }
}

/// The bar above the composer while answering a message (E-11).
class _ReplyBar extends ConsumerWidget {
  const _ReplyBar({required this.bubble, required this.otherName, required this.onClose});
  final Bubble bubble;
  final String otherName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final who = bubble.mine ? context.t('conversation.you') : otherName;
    final text = bubble.kind == ChatMessageKind.image ? context.t('chats.photo') : (bubble.text ?? '');
    return Container(
      key: const Key('reply-bar'),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 34,
            decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('conversation.replyingTo', {'name': who}),
                  style: VibraType.caption.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                ),
                if (bubble.kind == ChatMessageKind.image)
                  IconText(
                    VIcons.camera,
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VibraType.bodySmall.copyWith(color: c.muted),
                  )
                else
                  Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VibraType.bodySmall.copyWith(color: c.muted),
                  ),
              ],
            ),
          ),
          IconButton(
            key: const Key('reply-cancel'),
            tooltip: context.t('conversation.cancelReply'),
            onPressed: onClose,
            icon: VIcon(VIcons.close, size: 18, color: c.muted),
          ),
        ],
      ),
    );
  }
}

/// Reaction chips under a bubble: each emoji with its count; yours is lavender (tap it to take it back).
class _Reactions extends ConsumerWidget {
  const _Reactions({required this.bubble, required this.me, required this.chatId});
  final Bubble bubble;
  final String me;
  final String chatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final counts = <String, int>{};
    for (final r in bubble.reactions) {
      counts[r.emoji] = (counts[r.emoji] ?? 0) + 1;
    }
    final mine = bubble.reactions.where((r) => r.userId == me).firstOrNull?.emoji;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Wrap(
        spacing: 4,
        children: [
          for (final MapEntry(key: e, value: n) in counts.entries)
            GestureDetector(
              key: Key('reaction-$e-${bubble.key}'),
              onTap: e == mine ? () => ref.read(conversationProvider(chatId).notifier).react(bubble, null).catchError((Object _) {}) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: e == mine ? c.lav2 : c.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: e == mine ? c.softBorder : c.line),
                ),
                child: Text(n > 1 ? '$e $n' : e, style: VibraType.bodySmall.copyWith(color: c.ink)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Swipe a bubble to the right to answer it (E-11): it follows the finger up to 72 px; past 56 it replies.
class _SwipeToReply extends StatefulWidget {
  const _SwipeToReply({required this.enabled, required this.onReply, required this.child});
  final bool enabled;
  final VoidCallback onReply;
  final Widget child;

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> with UiStateMixin {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return GestureDetector(
      onHorizontalDragUpdate: (d) => ui.update(() => _dx = (_dx + d.delta.dx).clamp(0, 72)),
      onHorizontalDragEnd: (_) {
        if (_dx >= 56) {
          Feel.tick();
          widget.onReply();
        }
        ui.update(() => _dx = 0);
      },
      onHorizontalDragCancel: () => ui.update(() => _dx = 0),
      child: Transform.translate(offset: Offset(_dx, 0), child: widget.child),
    );
  }
}

/// A voice note (G-04): play / pause, the 40-bar waveform filling as it plays (tap to seek), the time
/// and the speed (1×, 1.5×, 2×). The audio downloads once (VoiceCache) and plays from disk after.
class _VoiceBubble extends ConsumerStatefulWidget {
  const _VoiceBubble({required this.bubble});
  final Bubble bubble;

  @override
  ConsumerState<_VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends ConsumerState<_VoiceBubble> with UiStateMixin {
  VoiceEngine? _engine;
  bool _loading = false;
  bool _playing = false;
  double _speed = 1;
  Duration _position = Duration.zero;
  final _subs = <StreamSubscription<Object?>>[];

  Duration get _length => Duration(milliseconds: widget.bubble.voiceMs ?? 0);

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _engine?.dispose();
    super.dispose();
  }

  Future<VoiceEngine?> _ready() async {
    if (_engine != null) return _engine;
    final b = widget.bubble;
    final path =
        b.localPath ??
        (b.mediaId != null && b.audioUrl != null ? await ref.read(voiceCacheProvider).fileFor(b.mediaId!, b.audioUrl!) : null);
    if (path == null) return null;
    final e = ref.read(voiceEngineProvider)();
    await e.load(path);
    await e.setSpeed(_speed);
    _subs
      ..add(e.position.listen((p) => mounted ? ui.update(() => _position = p) : null))
      ..add(
        e.completed.listen((done) async {
          if (!done || !mounted) return;
          await e.pause();
          await e.seek(Duration.zero);
          if (mounted) {
            ui.update(() {
              _playing = false;
              _position = Duration.zero;
            });
          }
        }),
      );
    return _engine = e;
  }

  Future<void> _toggle() async {
    if (_loading) return;
    final failed = context.t('conversation.error');
    ui.update(() => _loading = true);
    try {
      final e = await _ready();
      if (e == null) return;
      if (_playing) {
        await e.pause();
      } else {
        await e.play();
      }
      if (mounted) ui.update(() => _playing = !_playing);
    } on Object catch (_) {
      if (mounted) VibraToast.show(context, failed);
    } finally {
      if (mounted) ui.update(() => _loading = false);
    }
  }

  Future<void> _seek(double fraction) async {
    final e = await _ready();
    if (e == null) return;
    final to = _length * fraction.clamp(0.0, 1.0);
    await e.seek(to);
    if (mounted) ui.update(() => _position = to);
  }

  Future<void> _nextSpeed() async {
    final s = switch (_speed) {
      1.0 => 1.5,
      1.5 => 2.0,
      _ => 1.0,
    };
    ui.update(() => _speed = s);
    await _engine?.setSpeed(s);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final b = widget.bubble;
    final fg = b.mine ? c.onPrimary : c.primary;
    final played = _length.inMilliseconds == 0 ? 0.0 : (_position.inMilliseconds / _length.inMilliseconds).clamp(0.0, 1.0);
    final shown = _playing || _position > Duration.zero ? _position : _length;
    final bars = b.waveform.isEmpty ? List.filled(waveformBars, 20) : b.waveform;
    return SizedBox(
      key: Key('voice-${b.key}'),
      width: 220,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.t(_playing ? 'conversation.pause' : 'conversation.play'),
            child: GestureDetector(
              key: Key('voice-play-${b.key}'),
              onTap: _toggle,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: b.mine ? c.onPrimary.withValues(alpha: .25) : c.lav2, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: _loading
                    ? SizedBox(width: 18, child: VibraLoader(size: 16, onBrand: b.mine))
                    : VIcon(_playing ? VIcons.pause : VIcons.play, size: 16, color: fg),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => GestureDetector(
                key: Key('voice-wave-${b.key}'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _seek(d.localPosition.dx / box.maxWidth),
                onHorizontalDragUpdate: (d) => _seek(d.localPosition.dx / box.maxWidth),
                child: SizedBox(
                  height: 28,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (final (i, v) in bars.indexed)
                        Expanded(
                          child: Center(
                            child: Container(
                              width: 2.5,
                              height: 4 + v / 100 * 22,
                              decoration: BoxDecoration(
                                color: (i + .5) / bars.length <= played ? fg : fg.withValues(alpha: .35),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${shown.inMinutes}:${(shown.inSeconds % 60).toString().padLeft(2, '0')}',
                key: Key('voice-time-${b.key}'),
                style: VibraType.caption.copyWith(color: b.mine ? c.onPrimary : c.ink),
              ),
              GestureDetector(
                key: Key('voice-speed-${b.key}'),
                onTap: _nextSpeed,
                child: Text(
                  context.t('conversation.speed', {'x': _speed == 1 ? '1' : '$_speed'}),
                  style: VibraType.badge.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A message that arrives while the chat is open slides up from its sender's side and settles.
class _Appear extends StatelessWidget {
  const _Appear({super.key, required this.animate, required this.fromRight, required this.child});
  final bool animate;
  final bool fromRight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!animate || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(
          offset: Offset((fromRight ? 24 : -24) * (1 - t), 14 * (1 - t)),
          child: Transform.scale(scale: .92 + .08 * t, alignment: fromRight ? Alignment.bottomRight : Alignment.bottomLeft, child: child),
        ),
      ),
    );
  }
}

/// Today / Yesterday / the date, centred between days.
class _DayChip extends StatelessWidget {
  const _DayChip({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final m = MaterialLocalizations.of(context);
    final label = switch (today.difference(day).inDays) {
      0 => CupertinoLocalizations.of(context).todayLabel,
      1 => context.t('time.yesterday'),
      _ => day.year == now.year ? m.formatMediumDate(day) : m.formatShortDate(day),
    };
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 14, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: c.card.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.line),
        ),
        child: Text(
          label,
          style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Their bubble with three bouncing dots while they type.
class _TypingBubble extends StatefulWidget {
  const _TypingBubble({super.key});

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: _Appear(
        animate: true,
        fromRight: false,
        child: Container(
          margin: const EdgeInsets.only(top: 6, bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(20),
              topEnd: Radius.circular(20),
              bottomEnd: Radius.circular(20),
              bottomStart: Radius.circular(4),
            ).resolve(Directionality.of(context)),
            boxShadow: [
              BoxShadow(
                color: c.shadow.withValues(alpha: c.shadow.a * 1.2),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Builder(
                    builder: (_) {
                      // Each dot rises in turn.
                      final t = ((_ctrl.value - i * .18) % 1.0);
                      final lift = t < .4 ? math.sin(t / .4 * math.pi) : 0.0;
                      return Transform.translate(
                        offset: Offset(0, -4 * lift),
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: c.muted.withValues(alpha: .45 + .45 * lift),
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The red recording dot, breathing.
class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: .35, end: 1.0).animate(_ctrl),
    child: Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: context.colors.danger, shape: BoxShape.circle),
    ),
  );
}

/// The composer's round action (mic / send): the brand gradient with a soft glow, like the dock's pill.
class _RoundAction extends StatelessWidget {
  const _RoundAction({super.key, required this.icon, this.color});
  final VIconData icon;

  /// A solid colour instead of the gradient (red while recording).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final glow = color ?? c.primary;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: color == null ? AppColors.gradient : null,
        color: color,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: glow.withValues(alpha: .35), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      alignment: Alignment.center,
      child: VIcon(icon, size: 21, color: c.onPrimary),
    );
  }
}
