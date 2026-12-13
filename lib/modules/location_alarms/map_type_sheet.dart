import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/location_alarms/map_config.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';

/// Design "LocationMapType": the map type grid and the "On the map"
/// switches. A pick changes the map behind at once; the sheet stays open.
/// [tracking] adds "Follow me".
Future<void> showMapTypeSheet(BuildContext context, {bool tracking = false}) {
  final t = context.tokens;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: t.bg,
    barrierColor: t.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => MapTypeSheet(tracking: tracking),
  );
}

class MapTypeSheet extends ConsumerWidget {
  const MapTypeSheet({super.key, this.tracking = false});

  final bool tracking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final settings = ref.watch(mapSettingsProvider);
    final c = ref.read(mapSettingsProvider.notifier);
    final subs = {
      MapType.standard: l10n.mapStandardSub,
      MapType.satellite: l10n.mapSatelliteSub,
      MapType.terrain: l10n.mapTerrainSub,
      MapType.transit: l10n.mapTransitSub,
    };
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        26 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: t.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.mapType,
                    style: ts(20, FontWeight.w800, t.text),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: l10n.close,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.surface2,
                      shape: BoxShape.circle,
                    ),
                    child: AppIcon('x', size: 18, color: t.muted),
                  ),
                ),
              ),
            ],
          ),
          Semantics(
            label: l10n.mapType,
            container: true,
            // 2 x 2, each tile as tall as its content (large text fits).
            child: Column(
              spacing: 10,
              children: [
                for (var row = 0; row < MapType.values.length; row += 2)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      for (final type in MapType.values.skip(row).take(2))
                        Expanded(
                          child: _TypeOption(
                            type: type,
                            sub: subs[type]!,
                            selected: settings.type == type,
                            onTap: () => c.setType(type),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(l10n.onTheMap, style: ts(13, FontWeight.w800, t.muted)),
          ),
          AppCard(
            child: Column(
              children: [
                _SwitchRow(
                  icon: 'pin',
                  title: l10n.showMyPlaces,
                  sub: l10n.showMyPlacesSub,
                  value: settings.showPlaces,
                  onChanged: c.setShowPlaces,
                ),
                const AppDivider(),
                _SwitchRow(
                  icon: 'target',
                  title: l10n.showRingCircles,
                  sub: l10n.showRingCirclesSub,
                  value: settings.showRings,
                  onChanged: c.setShowRings,
                ),
                if (tracking) ...[
                  const AppDivider(),
                  _SwitchRow(
                    icon: 'nav',
                    title: l10n.followMe,
                    sub: l10n.followMeSub,
                    value: settings.followMe,
                    onChanged: c.setFollowMe,
                  ),
                ],
              ],
            ),
          ),
          AppButton.primary(
            label: l10n.doneAction,
            leadingIcon: 'check',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// Map type option: preview 92 (radius 14), name 15/800 and sub 12 muted.
/// Selected: primary border, tint background and a check badge.
class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.type,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  final MapType type;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: selected ? t.primary : t.border, width: 2),
    );
    final name = mapTypeName(context, type);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '$name, $sub',
      excludeSemantics: true,
      child: Material(
        color: selected ? t.tint : t.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 92,
                        child: SvgPicture.asset(
                          'assets/map_types/${type.name}.svg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    if (selected)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: t.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const AppIcon(
                            'check',
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(
                          15,
                          FontWeight.w800,
                          selected ? t.tintText : t.text,
                        ),
                      ),
                      Text(
                        sub,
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
      ),
    );
  }
}

/// Switch row: tile 36, title 15/700, sub 12 muted, padding 10 14.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.sub,
    required this.value,
    required this.onChanged,
  });

  final String icon;
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          IconTile(icon: icon, size: 36, radius: 11, iconSize: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ts(15, FontWeight.w700, t.text)),
                Text(sub, style: ts(12, FontWeight.w400, t.muted)),
              ],
            ),
          ),
          AppSwitch(value: value, onChanged: onChanged, label: title),
        ],
      ),
    );
  }
}
