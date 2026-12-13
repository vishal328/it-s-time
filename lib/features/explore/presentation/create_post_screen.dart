// S09 · New post (prototype `compose`): close, "New post", Post (on once there is text or a photo);
// your avatar and name with the audience (Everyone, Followers, Only me); the text with its count
// against the admin's length; the photos (up to the admin's number, made WebP by F-09) and the
// hashtags found in the text; Add photo and Add hashtags (tags seen in Explore, as suggestions).
// Location comes later.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/media/crop_photo_screen.dart';
import '../../../core/media/image_encoder.dart';
import '../../../core/providers.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_card.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_round_button.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../profile/data/me_controller.dart';
import '../data/posts_controller.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/sound/vibra_sound.dart';

/// Picks up to [max] photos from the gallery, each then cropped to the shape the person picks (their
/// paths; a photo whose crop screen is closed is left out). Tests replace it.
final postPhotoPickerProvider = Provider<Future<List<String>> Function(int max)>(
  (ref) => (max) async {
    final picked = max == 1
        ? [?(await ImagePicker().pickImage(source: ImageSource.gallery))]
        : await ImagePicker().pickMultiImage(limit: max);
    final out = <String>[];
    for (final (i, x) in picked.indexed) {
      final nav = ref.read(routerProvider).routerDelegate.navigatorKey.currentState;
      if (nav == null) return [for (final x in picked) x.path];
      final step = picked.length > 1 ? (n: i + 1, total: picked.length) : null;
      final cropped = await cropPhoto(nav, x.path, step: step);
      if (cropped != null) out.add(cropped);
    }
    return out;
  },
);

/// The hashtags in [text] as the server reads them (lower-case, each once).
List<String> hashtagsIn(String text) {
  final out = <String>[];
  for (final m in RegExp(r'#([\p{L}\p{M}\p{N}_]{1,50})', unicode: true).allMatches(text)) {
    final t = m.group(1)!.toLowerCase();
    if (!out.contains(t)) out.add(t);
  }
  return out;
}

class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> with UiStateMixin {
  final _text = TextEditingController();
  final _photos = <String>[];
  PostAudience _audience = PostAudience.everyone;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => ui.update(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  ({int maxImages, int maxLength, int maxHashtags}) get _limits {
    final p = ref.read(configProvider).value?.config.posts;
    return (maxImages: p?.maxImages ?? 4, maxLength: p?.maxLength ?? 1000, maxHashtags: p?.maxHashtags ?? 10);
  }

  bool get _canPost => !_busy && (_text.text.trim().isNotEmpty || _photos.isNotEmpty) && _text.text.length <= _limits.maxLength;

  Future<void> _addPhotos() async {
    final left = _limits.maxImages - _photos.length;
    if (left <= 0) {
      VibraToast.show(context, context.t('compose.photoLimit', {'n': '${_limits.maxImages}'}));
      return;
    }
    final picked = await ref.read(postPhotoPickerProvider)(left);
    if (picked.isEmpty || !mounted) return;
    ui.update(() => _photos.addAll(picked.take(left)));
  }

  Future<void> _audienceSheet() async {
    final picked = await showVibraSheet<PostAudience>(
      context,
      title: context.t('compose.whoCanSee'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final a in PostAudience.values)
            VibraSheetOption(
              key: Key('audience-${a.value}'),
              label: context.t('posts.audience.${a.value}'),
              trailing: a == _audience ? VIcon(VIcons.check, size: 20, color: context.colors.primary) : null,
              onTap: () => Navigator.of(sheet).pop(a),
            ),
        ],
      ),
    );
    if (picked != null) ui.update(() => _audience = picked);
  }

  Future<void> _tagSheet() async {
    final used = hashtagsIn(_text.text);
    // Trending first (what people post with now), then the ones you saw in Explore.
    final trending = [for (final t in ref.read(trendingHashtagsProvider).value ?? const <HashtagCount>[]) t.tag];
    final seen = ref.read(seenHashtagsProvider).toList()..sort();
    final suggestions = {...trending, ...seen}.where((t) => !used.contains(t)).take(24).toList();
    final tag = await showVibraSheet<String>(
      context,
      title: context.t('compose.addHashtags'),
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: suggestions.isEmpty
            ? Text(context.t('compose.hashtagHint'), style: VibraType.note.copyWith(color: context.colors.muted))
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in suggestions)
                    VibraChip(key: Key('suggest-$t'), label: '#$t', selected: false, onTap: () => Navigator.of(sheet).pop(t)),
                ],
              ),
      ),
    );
    if (tag == null) return;
    final t = _text.text;
    _text.text = '${t.isEmpty || t.endsWith(' ') || t.endsWith('\n') ? t : '$t '}#$tag ';
    _text.selection = TextSelection.collapsed(offset: _text.text.length);
  }

  Future<void> _post() async {
    if (!_canPost) return;
    if (hashtagsIn(_text.text).length > _limits.maxHashtags) {
      VibraToast.show(context, context.t('posts.error.TOO_MANY_HASHTAGS', {'n': '${_limits.maxHashtags}'}));
      return;
    }
    ui.update(() => _busy = true);
    try {
      await ref.read(postActionsProvider).publish(text: _text.text, paths: List.of(_photos), audience: _audience);
      Feel.send();
      if (!mounted) return;
      VibraToast.show(context, context.t('compose.posted'), icon: VIcons.party);
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) VibraToast.show(context, _errorText(e.code));
    } on MediaUploadException catch (e) {
      if (mounted) VibraToast.show(context, _errorText(e.code == 'OFFLINE' ? 'OFFLINE' : 'UPLOAD_FAILED'));
    } finally {
      if (mounted) ui.update(() => _busy = false);
    }
  }

  String _errorText(String code) {
    final key = 'posts.error.$code';
    final l = L10nScope.of(context);
    return l.has(key) ? l.t(key, {'n': '${_limits.maxHashtags}'}) : l.t('posts.error.generic');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final me = ref.watch(meProvider).value?.me;
    final limits = _limits;
    final tags = hashtagsIn(_text.text);
    final count = _text.text.length;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            // .sub: close, New post, Post
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  VibraRoundButton(
                    key: const Key('compose-close'),
                    icon: VIcons.close,
                    iconSize: 22,
                    label: context.t('common.close'),
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(context.t('compose.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
                  ),
                  VibraButton(
                    key: const Key('compose-post'),
                    label: context.t('compose.post'),
                    variant: VibraButtonVariant.gradient,
                    small: true,
                    expand: false,
                    loading: _busy,
                    onPressed: _canPost ? _post : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  VibraCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            if (me != null) VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 42),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(me?.displayName ?? context.t('posts.you'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                                GestureDetector(
                                  key: const Key('compose-audience'),
                                  onTap: _audienceSheet,
                                  child: Row(
                                    children: [
                                      Text(
                                        context.t('posts.audience.${_audience.value}'),
                                        style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(width: 2),
                                      VIcon(VIcons.chev, size: 14, color: c.muted),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        TextField(
                          key: const Key('compose-text'),
                          controller: _text,
                          minLines: 5,
                          maxLines: 12,
                          enabled: !_busy,
                          textCapitalization: TextCapitalization.sentences,
                          style: VibraType.bodyLarge.copyWith(color: c.ink),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            hintText: context.t('explore.whatsOnYourMind'),
                            hintStyle: VibraType.bodyLarge.copyWith(color: c.subtle),
                          ),
                        ),
                        if (_photos.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final (i, path) in _photos.indexed)
                                _Thumb(
                                  key: Key('compose-photo-$i'),
                                  path: path,
                                  onRemove: _busy ? null : () => ui.update(() => _photos.removeAt(i)),
                                ),
                            ],
                          ),
                        if (tags.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Wrap(spacing: 6, runSpacing: 6, children: [for (final t in tags) VibraTag(label: '#$t')]),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '$count/${limits.maxLength}',
                            key: const Key('compose-count'),
                            textAlign: TextAlign.right,
                            style: VibraType.caption.copyWith(color: count > limits.maxLength ? c.danger : c.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // .mcard
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(kVibraRadius),
                      boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      children: [
                        _Row(
                          key: const Key('compose-add-photo'),
                          icon: VIcons.attach,
                          tint: context.tones.sysCommonBg,
                          label: context.t('compose.addPhoto'),
                          value: _photos.isEmpty ? null : '${_photos.length}/${limits.maxImages}',
                          onTap: _busy ? null : _addPhotos,
                        ),
                        Divider(height: 1, thickness: 1, color: c.rowDivider),
                        _Row(
                          key: const Key('compose-add-tags'),
                          icon: VIcons.hash,
                          tint: c.lav,
                          label: context.t('compose.addHashtags'),
                          value: tags.isEmpty ? null : '${tags.length}',
                          onTap: _busy ? null : _tagSheet,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// .mi: a tinted icon square, the label, and a value with a chevron.
class _Row extends StatelessWidget {
  const _Row({super.key, required this.icon, required this.tint, required this.label, this.value, this.onTap});
  final VIconData icon;
  final Color tint;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
              child: VIcon(icon, size: 19, color: c.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: VibraType.bodyStrong.copyWith(color: c.ink)),
            ),
            if (value != null)
              Text(
                value!,
                style: VibraType.label.copyWith(color: c.subtle, fontWeight: FontWeight.w600),
              ),
            const SizedBox(width: 6),
            VIcon(VIcons.chev, size: 18, color: c.subtle),
          ],
        ),
      ),
    );
  }
}

/// A picked photo with its remove button.
class _Thumb extends StatelessWidget {
  const _Thumb({super.key, required this.path, this.onRemove});
  final String path;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final px = (96 * MediaQuery.devicePixelRatioOf(context)).round();
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image(
                image: ResizeImage(FileImage(File(path)), width: px),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(color: c.cardAlt),
              ),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 4,
              right: 4,
              child: Semantics(
                button: true,
                label: context.t('compose.removePhoto'),
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(9)),
                    alignment: Alignment.center,
                    child: VIcon(VIcons.close, size: 14, color: c.ink),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
