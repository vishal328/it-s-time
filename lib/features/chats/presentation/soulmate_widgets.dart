// E-09 SOULMATE (prototype .soul-letters, .soulbar, .soul-badge and soulSheet): the letter bar on top
// of S13, the 8-segment progress and the SOULMATE badge on S11, and the journey sheet (each step,
// a question to ask, the confirm step, Hide SOULMATE).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/ui/pressable.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/conversation_controller.dart';
import '../data/soulmate.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';

/// S13 (prototype .soul-letters under the chat header): the 8 letters on their own band, unlocked
/// ones on the brand gradient, and the hint under them ("Tap to see how to unlock the next letter");
/// tapping opens the journey sheet. A letter unlocked while you watch pops and glows. All 8: the band
/// itself turns to the gradient with "You are SOULMATES".
class SoulLetterBar extends StatelessWidget {
  const SoulLetterBar({super.key, required this.letters, required this.onTap});
  final int letters;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = letters >= 8;
    return Semantics(
      button: true,
      label: '${context.t('soulmate.title')}, $letters/8. ${context.t(done ? 'soulmate.done' : 'soulmate.next')}',
      excludeSemantics: true,
      child: Material(
        color: context.tones.soulBarBg,
        child: InkWell(
          key: const Key('soul-bar'),
          onTap: onTap,
          child: AnimatedContainer(
            key: done ? const Key('soul-complete') : null,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 9),
            decoration: BoxDecoration(
              gradient: done ? AppColors.gradient : null,
              border: Border(bottom: BorderSide(color: c.line.withValues(alpha: .6))),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 8; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      _Letter(soulmateLetters[i], on: i < letters, done: done, key: Key('soul-letter-$i')),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                if (done)
                  IconText(
                    VIcons.hearts,
                    context.t('soulmate.done'),
                    style: VibraType.micro.copyWith(color: c.onPrimary, fontWeight: FontWeight.w800),
                    iconColor: c.onPrimary,
                  )
                else
                  Text(
                    context.t('soulmate.next'),
                    style: VibraType.micro.copyWith(color: c.muted, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The header's SOULMATE badge: the word itself in a small pill, the unlocked letters bold in the brand
/// colour and the rest faint, so the word visibly fills in as the two of you go. All eight: the pill
/// turns to the gradient with hearts. It pops when a letter unlocks; tapping it opens the journey sheet.
/// It replaces the band of letters that sat under the header in every chat. [compact] (a narrow
/// header, a long name): hearts and "1/8" instead of the word, so the name keeps its room.
class SoulWord extends StatefulWidget {
  const SoulWord({super.key, required this.letters, required this.onTap, this.compact = false});
  final int letters;
  final VoidCallback onTap;
  final bool compact;

  /// A letter still to unlock: grey, fainter on the dark theme so the lit ones stand out.
  static Color locked(BuildContext context) =>
      context.colors.subtle.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? .5 : 1);

  /// The style of the word's letters; the header measures the full word with it.
  static final TextStyle style = VibraType.micro.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.1, height: 1.2);

  @override
  State<SoulWord> createState() => _SoulWordState();
}

class _SoulWordState extends State<SoulWord> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void didUpdateWidget(SoulWord old) {
    super.didUpdateWidget(old);
    if (widget.letters > old.letters && !VibraMotion.reduced(context)) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = widget.letters.clamp(0, 8);
    final done = n >= 8;
    final style = SoulWord.style;
    return Semantics(
      button: true,
      label: '${context.t('soulmate.title')}, $n/8',
      excludeSemantics: true,
      child: Pressable(
        scale: .94,
        child: GestureDetector(
          key: const Key('soul-word'),
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _pop,
            builder: (context, child) => Transform.scale(
              scale: 1 + .15 * Curves.easeOut.transform((1 - (_pop.value - .3).abs() / .7).clamp(0.0, 1.0)),
              child: child,
            ),
            child: AnimatedContainer(
              key: done ? const Key('soul-word-done') : null,
              duration: const Duration(milliseconds: 400),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: done ? null : c.card,
                gradient: done ? AppColors.gradient : null,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: done ? Colors.transparent : c.lav2, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.compact) ...[
                    VIcon(VIcons.hearts, size: 12, color: done ? c.onPrimary : c.primaryText),
                    const SizedBox(width: 4),
                    Text(
                      '$n/8',
                      key: const Key('soul-word-count'),
                      style: style.copyWith(color: done ? c.onPrimary : c.primaryText),
                    ),
                  ] else ...[
                    if (done) ...[VIcon(VIcons.hearts, size: 12, color: c.onPrimary), const SizedBox(width: 4)],
                    for (var i = 0; i < 8; i++)
                      Text(
                        soulmateLetters[i],
                        key: Key('soul-word-$i'),
                        style: style.copyWith(color: done ? c.onPrimary : (i < n ? c.primaryText : SoulWord.locked(context))),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One letter tile (28 x 30, radius 9): gradient with a white letter when unlocked, card with a faint
/// letter when not. It pops (and glows for a moment) when it unlocks while you watch.
class _Letter extends StatefulWidget {
  const _Letter(this.letter, {super.key, required this.on, required this.done});
  final String letter;
  final bool on, done;

  @override
  State<_Letter> createState() => _LetterState();
}

class _LetterState extends State<_Letter> with SingleTickerProviderStateMixin {
  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);

  @override
  void didUpdateWidget(_Letter old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = widget.on;
    // On the completed (gradient) band the tiles turn white with gradient letters.
    final tile = Container(
      width: 28,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: widget.done ? c.onPrimary : (on ? null : c.card),
        gradient: on && !widget.done ? AppColors.gradient : null,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: on ? Colors.transparent : c.line, width: 1.5),
      ),
      child: widget.done
          ? ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => AppColors.gradient.createShader(r),
              child: Text(
                widget.letter,
                style: VibraType.label.copyWith(fontWeight: FontWeight.w800, color: c.onPrimary),
              ),
            )
          : Text(
              widget.letter,
              style: VibraType.label.copyWith(fontWeight: FontWeight.w800, color: on ? c.onPrimary : context.tones.soulLetterOff),
            ),
    );
    return AnimatedBuilder(
      animation: _pop,
      child: tile,
      builder: (_, child) {
        final t = _pop.value;
        final scale = t >= 1 ? 1.0 : 1 + .35 * Curves.elasticOut.transform(1 - t) * (1 - t);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            boxShadow: t < 1 ? [BoxShadow(color: c.pink.withValues(alpha: .55 * (1 - t)), blurRadius: 14)] : null,
          ),
          child: Transform.scale(scale: scale, child: child),
        );
      },
    );
  }
}

/// S11: the chat row's SOULMATE progress, the same word as the chat header's pill in small type:
/// unlocked letters in the brand colour, the rest faint.
class SoulSegments extends StatelessWidget {
  const SoulSegments({super.key, required this.letters});
  final int letters;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = VibraType.badge.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.2, height: 1.2);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Semantics(
        label: '${context.t('soulmate.title')}, $letters/8',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 8; i++)
              Text(soulmateLetters[i], style: style.copyWith(color: i < letters ? c.primaryText : SoulWord.locked(context))),
          ],
        ),
      ),
    );
  }
}

/// The one-time tip under the header's SOULMATE word: what the word is and that it opens the journey.
/// Its arrow points up at the word; tapping it opens the sheet, the cross just closes it.
class SoulTip extends StatelessWidget {
  const SoulTip({super.key, required this.onTap, required this.onClose});
  final VoidCallback onTap, onClose;

  /// How far right of the arrow the bubble ends.
  static const arrowFromEnd = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      key: const Key('soul-tip'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: arrowFromEnd - 8),
          child: CustomPaint(size: const Size(16, 8), painter: _ArrowPainter(c.primary)),
        ),
        Material(
          color: c.primary,
          elevation: 6,
          shadowColor: c.primary.withValues(alpha: .4),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: VIcon(VIcons.hearts, size: 16, color: c.onPrimary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.t('soulmate.tip'),
                      style: VibraType.caption.copyWith(color: c.onPrimary, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: context.t('common.close'),
                    child: GestureDetector(
                      key: const Key('soul-tip-close'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onClose,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: VIcon(VIcons.close, size: 16, color: c.onPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color;
}

/// S11 (.soul-badge): SOULMATE on the gradient after the name.
class SoulBadge extends StatelessWidget {
  const SoulBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(7)),
      child: Text(context.t('chats.soulBadge'), style: VibraType.badge.copyWith(color: c.onPrimary, letterSpacing: .4)),
    );
  }
}

/// What a SOULMATE system row says, with its icon ("soulmate:3" → Letter "U" unlocked; the 8th adds
/// the finale).
List<(VIconData, String)> soulmateSysTexts(BuildContext context, String? text) {
  final n = soulmateUnlock(text);
  if (n == null) return const [];
  return [
    (VIcons.sparkle, context.t('soulmate.unlocked', {'letter': soulmateLetter(n)})),
    if (n == 8) (VIcons.hearts, context.t('soulmate.complete')),
  ];
}

/// soulSheet: the journey for [chatId].
Future<void> showSoulmateSheet(BuildContext context, String chatId) =>
    showVibraSheet<void>(context, builder: (_) => _SoulSheet(chatId: chatId));

class _SoulSheet extends ConsumerStatefulWidget {
  const _SoulSheet({required this.chatId});
  final String chatId;

  @override
  ConsumerState<_SoulSheet> createState() => _SoulSheetState();
}

class _SoulSheetState extends ConsumerState<_SoulSheet> with UiStateMixin {
  int _offset = 0;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, {bool close = false}) async {
    ui.update(() => _busy = true);
    try {
      await action();
      if (close && mounted) Navigator.of(context).pop();
    } on ApiException catch (_) {
      if (mounted) VibraToast.show(context, context.t('soulmate.sendError'));
    } finally {
      if (mounted) ui.update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final key = (chatId: widget.chatId, offset: _offset);
    final async = ref.watch(soulmateProvider(key));
    final s = async.value;
    final actions = ref.read(soulmateActionsProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.t('soulmate.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
          const SizedBox(height: 4),
          Text(context.t('soulmate.body'), style: VibraType.note.copyWith(color: c.muted)),
          const SizedBox(height: 12),
          if (s == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: async.hasError
                    ? Text(context.t('soulmate.loadError'), style: VibraType.body.copyWith(color: c.muted))
                    : const VibraLoader(),
              ),
            )
          else ...[
            for (final (i, m) in s.milestones.indexed)
              Padding(
                key: Key('soul-step-$i'),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: m.done ? null : c.bg,
                        gradient: m.done ? AppColors.gradient : null,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        m.letter,
                        style: VibraType.body.copyWith(
                          color: m.done ? c.onPrimary : context.tones.soulStepOff,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        m.label,
                        style: m.done ? VibraType.bodyStrong.copyWith(color: c.ink) : VibraType.body.copyWith(color: c.muted),
                      ),
                    ),
                    if (m.done) const VIcon(VIcons.check, size: 18, color: AppColors.onlineText),
                  ],
                ),
              ),
            if (s.prompt case final p?) ...[
              const SizedBox(height: 10),
              Container(
                key: const Key('soul-prompt'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: c.lav, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('soulmate.askTitle'), style: VibraType.overline.copyWith(color: c.primary)),
                    const SizedBox(height: 6),
                    Text(p.text, style: VibraType.bodyStrong.copyWith(color: c.ink)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        VibraButton(
                          key: const Key('soul-ask'),
                          label: context.t('soulmate.ask'),
                          small: true,
                          expand: false,
                          loading: _busy,
                          onPressed: _busy ? null : () => _run(() => actions.ask(widget.chatId, p.id), close: true),
                        ),
                        VibraButton(
                          key: const Key('soul-another'),
                          label: context.t('soulmate.another'),
                          variant: VibraButtonVariant.ghost,
                          small: true,
                          expand: false,
                          onPressed: _busy ? null : () => ui.update(() => _offset++),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (s.canConfirm) ...[
              const SizedBox(height: 14),
              if (s.confirmedByThem)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(context.t('soulmate.theyConfirmed'), style: VibraType.bodySmall.copyWith(color: c.muted)),
                ),
              VibraButton(
                key: const Key('soul-confirm'),
                label: context.t('soulmate.confirm'),
                variant: VibraButtonVariant.gradient,
                loading: _busy,
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await actions.confirm(widget.chatId);
                        ref.invalidate(soulmateProvider(key));
                      }),
              ),
            ] else if (s.confirmedByMe && !s.confirmedByThem)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  context.t('soulmate.waiting'),
                  key: const Key('soul-waiting'),
                  style: VibraType.bodySmall.copyWith(color: c.muted),
                ),
              ),
          ],
          const SizedBox(height: 14),
          VibraButton(
            key: const Key('soul-hide'),
            label: context.t('soulmate.hide'),
            variant: VibraButtonVariant.ghost,
            onPressed: _busy
                ? null
                : () => _run(() async {
                    await actions.setShown(false);
                    await ref.read(conversationProvider(widget.chatId).notifier).refresh();
                    if (context.mounted) VibraToast.show(context, context.t('soulmate.hidden'));
                  }, close: true),
          ),
        ],
      ),
    );
  }
}
