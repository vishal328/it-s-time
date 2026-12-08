// S16 · Edit profile (prototype `editprofile`): a local draft of name, username, bio and country.
// Save sends only what changed (and works offline: it waits in the outbox); Back leaves everything
// as it was. Change avatar opens Avatar Studio; Manage my tags opens My tags.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../../core/ui/vibra_text_field.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/countries_repository.dart';
import '../data/me_controller.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> with UiStateMixin {
  Me? _base;
  late final TextEditingController _name = TextEditingController();
  late final TextEditingController _handle = TextEditingController();
  late final TextEditingController _bio = TextEditingController();
  CountryItem? _country;
  bool _countryChanged = false;

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _init(Me me) {
    if (_base != null) return;
    _base = me;
    _name.text = me.displayName ?? '';
    _handle.text = me.handle ?? '';
    _bio.text = me.bio ?? '';
    final c = me.country;
    _country = c == null ? null : CountryItem(c.code, c.name, c.flag);
  }

  Future<void> _save() async {
    final me = _base!;
    final name = _name.text.trim();
    final handle = _handle.text.trim().replaceFirst('@', '').toLowerCase();
    final bio = _bio.text.trim();
    if (name.isEmpty) {
      VibraToast.show(context, context.t('onboarding.error.noName'));
      return;
    }
    final patch = MePatch(
      displayName: name != (me.displayName ?? '') ? name : null,
      handle: handle != (me.handle ?? '') ? handle : null,
      // "" clears the bio (the API stores no bio).
      bio: bio != (me.bio ?? '') ? bio : null,
      countryCode: _countryChanged ? _country?.code : null,
    );
    if (patch.toJson().isNotEmpty) {
      await ref.read(meProvider.notifier).updateProfile(patch, country: _countryChanged ? _country?.toJson() : null);
    }
    if (!mounted) return;
    VibraToast.show(context, context.t('profile.edit.saved'));
    context.pop();
  }

  Future<void> _pickCountry() async {
    final picked = await showVibraSheet<CountryItem>(context, title: context.t('profile.country'), builder: (_) => const _CountryPicker());
    if (picked != null) {
      ui.update(() {
        _country = picked;
        _countryChanged = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final me = ref.watch(meProvider).value?.me;
    if (me == null) {
      return Scaffold(
        backgroundColor: c.bg,
        body: const Center(child: VibraLoader()),
      );
    }
    _init(me);
    final lockedUntil = me.usernameChangeableAt;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VibraSubHeader(
              title: context.t('profile.edit.title'),
              onBack: () => context.pop(),
              actionLabel: context.t('profile.edit.save'),
              onAction: _save,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                children: [
                  Center(
                    child: GestureDetector(
                      key: const Key('edit-avatar'),
                      onTap: () => context.push('/me/avatar'),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 96),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: c.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: c.bg, width: 3),
                                  ),
                                  alignment: Alignment.center,
                                  child: VIcon(VIcons.sparkle, size: 15, color: c.onPrimary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.t('profile.changeAvatar'),
                            style: VibraType.bodyStrong.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                  VibraFieldLabel(context.t('onboarding.name')),
                  VibraTextField(key: const Key('edit-name'), controller: _name, maxLength: 30),
                  VibraFieldLabel(context.t('profile.username')),
                  VibraTextField(key: const Key('edit-handle'), controller: _handle, maxLength: 30),
                  if (lockedUntil != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        context.t('profile.usernameLocked', {
                          'date': MaterialLocalizations.of(context).formatMediumDate(lockedUntil.toLocal()),
                        }),
                        style: VibraType.caption.copyWith(color: c.muted),
                      ),
                    ),
                  VibraFieldLabel(context.t('profile.bio')),
                  VibraTextArea(key: const Key('edit-bio'), controller: _bio, maxLength: 150),
                  VibraFieldLabel(context.t('profile.country')),
                  VibraPickerField(
                    key: const Key('edit-country'),
                    value: _country == null ? null : '${_country!.name} ${_country!.flag}',
                    hint: context.t('profile.countryHint'),
                    onTap: _pickCountry,
                  ),
                  VibraFieldLabel(context.t('profile.tags')),
                  _ManageTagsRow(count: me.tagIds.length),
                  const SizedBox(height: 18),
                  IconText(
                    VIcons.lock,
                    context.t('profile.edit.privacy'),
                    style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w400),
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

class _ManageTagsRow extends StatelessWidget {
  const _ManageTagsRow({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      key: const Key('edit-tags'),
      onTap: () => context.push('/profile/tags'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: c.lav, borderRadius: BorderRadius.circular(11)),
              alignment: Alignment.center,
              child: VIcon(VIcons.tag, size: 19, color: c.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(context.t('profile.manageTags'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
            ),
            Text(
              context.t('profile.selected', {'n': '$count'}),
              style: VibraType.label.copyWith(color: c.subtle, fontWeight: FontWeight.w600),
            ),
            VIcon(VIcons.chev, size: 18, color: c.subtle),
          ],
        ),
      ),
    );
  }
}

/// The world list with search (the API's names in the app's language).
class _CountryPicker extends ConsumerStatefulWidget {
  const _CountryPicker();

  @override
  ConsumerState<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends ConsumerState<_CountryPicker> with UiStateMixin {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = ref.watch(countriesProvider).value;
    if (all == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: VibraLoader()),
      );
    }
    final q = _q.toLowerCase();
    final list = q.isEmpty ? all : all.where((x) => x.name.toLowerCase().contains(q) || x.code.toLowerCase() == q).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        VibraTextField(
          key: const Key('country-search'),
          hint: context.t('profile.countrySearch'),
          onChanged: (v) => ui.update(() => _q = v.trim()),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: MediaQuery.sizeOf(context).height * .5,
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final x = list[i];
              return InkWell(
                key: Key('country-${x.code}'),
                onTap: () => Navigator.of(context).pop(x),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('${x.flag}  ${x.name}', style: VibraType.body.copyWith(color: c.ink)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
