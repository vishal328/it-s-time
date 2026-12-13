import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/avatar_picker.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/photo_sheet.dart';
import 'package:its_time/services/avatar_photo_service.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Design "ProfileEdit" (and its "ProfilePhoto" sheet), opened from the
/// drawer header and from Settings. Changes stay a draft until Save; Back
/// with changes asks "Discard changes?".
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key, this.focusName = false});

  /// Settings → Name opens with the keyboard up.
  final bool focusName;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final ProfileState _saved = ref.read(profileProvider);
  late final TextEditingController _name = TextEditingController(
    text: _saved.userName,
  );
  late AvatarKind _kind = _saved.avatarKind;
  late String? _buddy = _saved.avatarBuddy;
  late String? _photo = _saved.avatarPhotoPath;
  int _photoVersion = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _changed =>
      _name.text.trim() != _saved.userName ||
      _kind != _saved.avatarKind ||
      (_kind == AvatarKind.buddy && _buddy != _saved.avatarBuddy) ||
      (_kind == AvatarKind.photo && _photo != _saved.avatarPhotoPath);

  /// The draft, for the avatar previews.
  ProfileState get _draft => ProfileState(
    userName: _name.text,
    avatarKind: _kind,
    avatarBuddy: _buddy,
    avatarPhotoPath: _photo,
    photoVersion: _saved.photoVersion + _photoVersion,
  );

  Future<void> _changePicture() async {
    final r = await pickFromPhotoSheet(
      context,
      title: context.l10n.changePicture,
      fileName: AvatarPhotoService.draftFileName,
    );
    if (r == null || !mounted) return;
    setState(() {
      if (r.remove) {
        _kind = AvatarKind.initial;
      } else {
        _kind = AvatarKind.photo;
        _photo = r.path;
        _photoVersion++;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final profile = ref.read(profileProvider.notifier);
      await profile.setUserName(_name.text);
      switch (_kind) {
        case AvatarKind.buddy:
          if (_buddy != null) await profile.selectBuddy(_buddy!);
        case AvatarKind.photo:
          var path = _photo!;
          if (path.endsWith(AvatarPhotoService.draftFileName)) {
            path = await AvatarPhotoService.commit(path);
          }
          if (path != _saved.avatarPhotoPath ||
              _saved.avatarKind != AvatarKind.photo ||
              _photoVersion > 0) {
            await profile.setPhoto(path);
          }
        case AvatarKind.initial:
          if (_saved.avatarKind != AvatarKind.initial) {
            await AvatarPhotoService.delete(_saved.avatarPhotoPath);
            await profile.clearAvatar();
          }
      }
      if (_kind != AvatarKind.photo) await _dropDraftPhoto();
    } on Object catch (e, st) {
      AppLog.error('Profile not saved', e, st);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.couldNotSave)));
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// A photo picked but not kept.
  Future<void> _dropDraftPhoto() async {
    final p = _photo;
    if (p != null && p.endsWith(AvatarPhotoService.draftFileName)) {
      await AvatarPhotoService.delete(p);
    }
  }

  /// Back: leave at once when nothing changed, else ask first.
  Future<void> _leave() async {
    if (!_changed || await _confirmDiscard()) {
      await _dropDraftPhoto();
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<bool> _confirmDiscard() async {
    final t = context.tokens;
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: t.scrim,
      builder: (context) => AlertDialog(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          l10n.discardChangesTitle,
          style: ts(18, FontWeight.w800, t.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              l10n.keepEditing,
              style: ts(15, FontWeight.w700, t.tintText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discard, style: ts(15, FontWeight.w700, t.danger)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final count = _name.text.characters.length;
    final canSave = _name.text.trim().isNotEmpty && !_saving;
    final draft = _draft;

    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: StatusBarStyle(
        child: Scaffold(
          backgroundColor: t.bg,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.paddingOf(context).top + 8,
                  20,
                  0,
                ),
                child: Row(
                  children: [
                    SquareBackButton(onTap: _leave),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.editProfile,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(22, FontWeight.w800, t.text),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: BigAvatar(
                          profile: draft,
                          onCamera: _changePicture,
                        ),
                      ),
                      const SizedBox(height: 14 + 7),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.yourName,
                              style: ts(13, FontWeight.w700, t.text),
                            ),
                          ),
                          Text(
                            l10n.nameCounter(count),
                            style: ts(13, FontWeight.w700, t.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _NameField(
                        controller: _name,
                        autofocus: widget.focusName,
                        label: l10n.yourName,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.yourPicture,
                        style: ts(13, FontWeight.w700, t.text),
                      ),
                      const SizedBox(height: 14),
                      BuddyGrid(
                        selectedId: _kind == AvatarKind.buddy ? _buddy : null,
                        onPhoto: _changePicture,
                        onBuddy: (id) => setState(() {
                          _kind = AvatarKind.buddy;
                          _buddy = id;
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  12,
                  24,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                child: canSave
                    ? AppButton.primary(label: l10n.save, onTap: _save)
                    : AppButton.disabled(label: l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Height 54, radius 16, 2 px primary border, padding 0 16, 17/600, max 24.
class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.autofocus,
    required this.label,
  });

  final TextEditingController controller;
  final bool autofocus;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 54,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: t.inputBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.primary, width: 2),
      ),
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        maxLength: ProfileController.maxNameLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        style: ts(17, FontWeight.w600, t.text),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          counterText: '',
          semanticCounterText: '',
          hintText: label,
          hintStyle: ts(17, FontWeight.w500, t.faint),
        ),
      ),
    );
  }
}
