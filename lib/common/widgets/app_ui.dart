import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:its_time/export/app_utils_exports.dart';

/// Shared building blocks of the "Launch and first run" design.
/// Every number comes straight from the design (390 x 844 logical px).

/// Text style helper. Font family comes from the theme.
TextStyle ts(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  double? letterSpacing,
}) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  // Flutter lays Open Sans out ~1.5% wider than the browser the design was
  // drawn in; a tiny negative tracking keeps the line breaks the same.
  letterSpacing: letterSpacing ?? -size * 0.012,
);

/// A design line icon from `assets/icons/ui/{name}.svg`.
/// All icons are 24x24 viewBox, round caps and joins, stroke 2.
/// Other stroke widths use a sibling file, e.g. `check_w3.svg` for 3 and
/// `plus_w2_5.svg` for 2.5.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.name, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  });

  final String name;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  String get _file {
    if (strokeWidth == 2) return name;
    final w = strokeWidth == strokeWidth.roundToDouble()
        ? strokeWidth.toInt().toString()
        : strokeWidth.toString().replaceAll('.', '_');
    return '${name}_w$w';
  }

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      AppAssets.uiIcon(_file),
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        color ?? context.tokens.text,
        BlendMode.srcIn,
      ),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

enum _ButtonKind { primary, secondary, ghost, disabled }

/// Full-width button family: primary, secondary, ghost and disabled.
class AppButton extends StatelessWidget {
  const AppButton.primary({
    super.key,
    required this.label,
    required this.onTap,
    this.trailingChevron = false,
    this.leadingIcon,
    this.height = 56,
    this.radius = 16,
    this.fontSize = 16,
    this.expand = true,
    this.padding = EdgeInsets.zero,
  }) : _kind = _ButtonKind.primary;

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onTap,
    this.trailingChevron = false,
    this.leadingIcon,
    this.height = 56,
    this.radius = 16,
    this.fontSize = 16,
    this.expand = true,
    this.padding = EdgeInsets.zero,
  }) : _kind = _ButtonKind.secondary;

  const AppButton.ghost({
    super.key,
    required this.label,
    required this.onTap,
    this.height = 48,
    this.radius = 16,
    this.fontSize = 16,
    this.expand = true,
    this.padding = EdgeInsets.zero,
  }) : _kind = _ButtonKind.ghost,
       trailingChevron = false,
       leadingIcon = null;

  const AppButton.disabled({
    super.key,
    required this.label,
    this.trailingChevron = false,
    this.leadingIcon,
    this.height = 56,
    this.radius = 16,
    this.fontSize = 16,
    this.expand = true,
    this.padding = EdgeInsets.zero,
  }) : _kind = _ButtonKind.disabled,
       onTap = null;

  final String label;
  final VoidCallback? onTap;
  final bool trailingChevron;

  /// Icon name before the label (20 px, 8 gap), e.g. `check` on Save.
  final String? leadingIcon;
  final double height;
  final double radius;
  final double fontSize;
  final bool expand;
  final EdgeInsets padding;
  final _ButtonKind _kind;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (Color bg, Color fg, List<BoxShadow> shadow) = switch (_kind) {
      _ButtonKind.primary => (t.primary, t.onPrimary, AppTokens.buttonShadow),
      _ButtonKind.secondary => (t.tint, t.tintText, const <BoxShadow>[]),
      _ButtonKind.ghost => (
        Colors.transparent,
        t.tintText,
        const <BoxShadow>[],
      ),
      _ButtonKind.disabled => (t.surface2, t.faint, const <BoxShadow>[]),
    };
    final radiusGeom = BorderRadius.circular(radius);
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Container(
        // Min height, so a long label (German, Russian, large text) wraps to
        // a second line and the button grows instead of cutting it off.
        constraints: BoxConstraints(minHeight: height),
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(borderRadius: radiusGeom, boxShadow: shadow),
        child: Material(
          color: bg,
          borderRadius: radiusGeom,
          child: InkWell(
            onTap: onTap,
            borderRadius: radiusGeom,
            child: Padding(
              padding: padding,
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leadingIcon != null) ...[
                    AppIcon(leadingIcon!, size: 20, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        label,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: ts(fontSize, FontWeight.w700, fg),
                      ),
                    ),
                  ),
                  if (trailingChevron) ...[
                    const SizedBox(width: 8),
                    AppIcon('chev', size: 20, color: fg),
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

/// Square tile with a tinted background and a centred icon at 50% size.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.size = 48,
    this.radius = 16,
    this.background,
    this.iconColor,
    this.iconSize,
  });

  final String icon;
  final double size;
  final double radius;
  final Color? background;
  final Color? iconColor;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? t.tint,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: AppIcon(
        icon,
        size: iconSize ?? size / 2,
        color: iconColor ?? t.tintText,
      ),
    );
  }
}

/// 44x44 back button with a 1px border.
class SquareBackButton extends StatelessWidget {
  const SquareBackButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = MaterialLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.backButtonTooltip,
      child: Material(
        color: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: t.border),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: SizedBox.square(
            dimension: 44,
            child: Center(child: AppIcon('back', size: 22, color: t.text)),
          ),
        ),
      ),
    );
  }
}

/// Screen header: back button, title 22/700 with an optional 13 muted
/// subtitle, then [trailing] (gap 12) or a 44 spacer so the title block
/// stays centred in the row. Design padding 48 16 10 (status bar 44 + 4).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.onBack,
    this.onMenu,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  /// Tab screens: a Menu button (opens the drawer) in place of Back.
  final VoidCallback? onMenu;

  /// Buttons on the right, e.g. [HeaderIconButton]s.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 4,
        16,
        10,
      ),
      child: Row(
        children: [
          if (onMenu != null)
            HeaderIconButton(
              icon: 'menu',
              label: MaterialLocalizations.of(context).openAppDrawerTooltip,
              onTap: onMenu!,
            )
          else
            SquareBackButton(onTap: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: ts(22, FontWeight.w700, t.text, height: 1.2),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, FontWeight.w400, t.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing ?? const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// 44x44 header button, radius 14, icon 22: surface with a 1px border, or
/// primary with a white icon.
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: primary ? BorderSide.none : BorderSide(color: t.border),
    );
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: primary ? t.primary : t.surface,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: AppIcon(
                icon,
                size: 22,
                color: primary ? t.onPrimary : t.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filter chip: height 38, padding 0 16, radius 19, 14/600, optional icon
/// 16 (gap 6). Selected: primary with white text; else surface, 1px border.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = selected ? t.onPrimary : t.text;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(19),
      side: selected ? BorderSide.none : BorderSide(color: t.border),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? t.primary : t.surface,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Container(
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(label, style: ts(14, FontWeight.w600, fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Search box: radius 16, surface, 1px border, padding 0 14, `search` 20
/// muted, gap 10, text 15.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.height = 50,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          AppIcon('search', size: 20, color: t.muted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: ts(15, FontWeight.w400, t.text),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: ts(15, FontWeight.w400, t.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Surface card: 1px border, radius 20, soft shadow in light theme.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 20,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: r,
        border: Border.all(color: t.border),
        boxShadow: t.cardShadow,
      ),
      child: clip
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius - 1),
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );
  }
}

/// Row of progress bars: primary up to [current], border colour after.
class StepBars extends StatelessWidget {
  const StepBars({super.key, required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 5,
              decoration: BoxDecoration(
                color: i < current ? t.primary : t.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 1px divider in the border colour, inset 16 on both sides.
class AppDivider extends StatelessWidget {
  const AppDivider({super.key, this.inset = 16});

  final double inset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: inset),
    child: Container(height: 1, color: context.tokens.border),
  );
}

/// Small text button used for "Skip" in the setup steps.
class TextLink extends StatelessWidget {
  const TextLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
      child: Text(
        label,
        style: ts(15, FontWeight.w700, context.tokens.tintText),
      ),
    ),
  );
}

/// Sets status bar icon colours for screens without an AppBar.
class StatusBarStyle extends StatelessWidget {
  const StatusBarStyle({super.key, required this.child, this.lightIcons});

  final Widget child;

  /// Force light icons (e.g. on blue hero backgrounds). Null = follow theme.
  final bool? lightIcons;

  @override
  Widget build(BuildContext context) {
    final light = lightIcons ?? context.tokens.isDark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayFor(light ? Brightness.dark : Brightness.light),
      child: child,
    );
  }
}
