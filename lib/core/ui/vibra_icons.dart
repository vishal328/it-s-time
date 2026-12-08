// Vibra UI icons: the prototype's line icons (29) plus extras in the same style, duotone: each icon with
// an area has a soft tone layer under its outline (VIcon draws both; line-only icons stay single tone).
// 24x24, round 2px stroke (some icons use the prototype's own heavier stroke). Rendered with flutter_svg,
// tinted with the surrounding IconTheme / DefaultTextStyle colour like a normal Icon.
//   VIcon(VIcons.chat)   VIcon(VIcons.gift, size: 21, color: AppColors.pink)
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class VIconData {
  const VIconData(this.body, this.stroke, {this.filled = false, this.tone});
  final String body;
  final double stroke;
  final bool filled;

  /// Duotone: the icon's main shape, drawn as a soft fill under the outline (null: a line-only icon
  /// such as an arrow or a cross, which stays a single tone).
  final String? tone;

  /// The duotone picture: [tone] filled with [toneColor] under the outline in [color].
  String duotone(Color color, Color toneColor, [double? strokeOverride]) {
    final ink = _hex(color);
    final soft = _hex(toneColor);
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
        '<g fill="$soft" fill-opacity="${_alpha(toneColor)}" stroke="none">$tone</g>'
        '<g fill="none" stroke="$ink" stroke-opacity="${_alpha(color)}" stroke-width="${strokeOverride ?? stroke}" '
        'stroke-linecap="round" stroke-linejoin="round">${body.replaceAll('currentColor', ink)}</g></svg>';
  }

  static String _hex(Color c) =>
      '#${((c.r * 255).round() << 16 | (c.g * 255).round() << 8 | (c.b * 255).round()).toRadixString(16).padLeft(6, '0')}';
  static String _alpha(Color c) => c.a.toStringAsFixed(3);
  String svg([double? strokeOverride]) => filled
      ? '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#000">$body</svg>'
      : '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="${strokeOverride ?? stroke}" stroke-linecap="round" stroke-linejoin="round">${body.replaceAll('currentColor', '#000')}</svg>';
}

abstract final class VIcons {
  static const home = VIconData(
    '<path d="M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/>',
    2,
    filled: false,
    tone: '<path d="M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/>',
  );
  static const compass = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="m15.5 8.5-2 5-5 2 2-5z"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  // A rounded speech bubble with a typing row of dots (the Chats tab and every chat entry point).
  static const chat = VIconData(
    '<path d="M4 7.5A4.5 4.5 0 0 1 8.5 3h7A4.5 4.5 0 0 1 20 7.5v5a4.5 4.5 0 0 1-4.5 4.5H11l-4.4 3.5c-.7.5-1.6 0-1.6-.8V16.6A4.5 4.5 0 0 1 4 12.5z"/><circle cx="8.5" cy="10" r="1.15" fill="currentColor" stroke="none"/><circle cx="12" cy="10" r="1.15" fill="currentColor" stroke="none"/><circle cx="15.5" cy="10" r="1.15" fill="currentColor" stroke="none"/>',
    2,
    filled: false,
    tone: '<path d="M4 7.5A4.5 4.5 0 0 1 8.5 3h7A4.5 4.5 0 0 1 20 7.5v5a4.5 4.5 0 0 1-4.5 4.5H11l-4.4 3.5c-.7.5-1.6 0-1.6-.8V16.6A4.5 4.5 0 0 1 4 12.5z"/>',
  );
  static const back = VIconData('<path d="M15 18l-6-6 6-6"/>', 2.4, filled: false);
  static const filter = VIconData(
    '<path d="M4 6h9M17 6h3M4 12h3M11 12h9M4 18h11M19 18h1"/><circle cx="15" cy="6" r="2"/><circle cx="9" cy="12" r="2"/><circle cx="17" cy="18" r="2"/>',
    2,
    filled: false,
    tone: '<circle cx="15" cy="6" r="2"/><circle cx="9" cy="12" r="2"/><circle cx="17" cy="18" r="2"/>',
  );
  static const bell = VIconData(
    '<path d="M6 8a6 6 0 1 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.9 1.9 0 0 0 3.4 0"/>',
    2,
    filled: false,
    tone: '<path d="M6 8a6 6 0 1 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/>',
  );
  static const search = VIconData(
    '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
    2.2,
    filled: false,
    tone: '<circle cx="11" cy="11" r="7"/>',
  );
  static const heart = VIconData(
    '<path d="M12 20s-7.5-4.6-9.2-9.4C1.6 7.2 4 4 7.2 4c2 0 3.6 1.2 4.8 3 1.2-1.8 2.8-3 4.8-3C20 4 22.4 7.2 21.2 10.6 19.5 15.4 12 20 12 20z"/>',
    2,
    filled: false,
    tone: '<path d="M12 20s-7.5-4.6-9.2-9.4C1.6 7.2 4 4 7.2 4c2 0 3.6 1.2 4.8 3 1.2-1.8 2.8-3 4.8-3C20 4 22.4 7.2 21.2 10.6 19.5 15.4 12 20 12 20z"/>',
  );
  static const heartF = VIconData(
    '<path d="M12 20s-7.5-4.6-9.2-9.4C1.6 7.2 4 4 7.2 4c2 0 3.6 1.2 4.8 3 1.2-1.8 2.8-3 4.8-3C20 4 22.4 7.2 21.2 10.6 19.5 15.4 12 20 12 20z"/>',
    2,
    filled: true,
  );
  static const comment = VIconData('<path d="M4 5h16v11H9l-5 4z"/>', 2, filled: false, tone: '<path d="M4 5h16v11H9l-5 4z"/>');
  static const share = VIconData(
    '<path d="M4 12v7a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-7M16 6l-4-4-4 4M12 2v13"/>',
    2,
    filled: false,
    tone: '<path d="M4 12v7a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-7z"/>',
  );
  static const save = VIconData('<path d="M6 3h12v18l-6-4-6 4z"/>', 2, filled: false, tone: '<path d="M6 3h12v18l-6-4-6 4z"/>');
  static const more = VIconData(
    '<circle cx="5" cy="12" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="19" cy="12" r="1"/>',
    2.8,
    filled: false,
  );
  static const plus = VIconData('<path d="M12 5v14M5 12h14"/>', 2.4, filled: false);
  static const pen = VIconData(
    '<path d="M4 20h4L19 9l-4-4L4 16z"/><path d="m13.5 6.5 4 4"/>',
    2,
    filled: false,
    tone: '<path d="M4 20h4L19 9l-4-4L4 16z"/>',
  );
  static const close = VIconData('<path d="M6 6l12 12M18 6 6 18"/>', 2.2, filled: false);

  /// No connection (the offline pill; same 24 px stroke style).
  static const cloudOff = VIconData(
    '<path d="M7.5 18.5h9.8a3.7 3.7 0 0 0 1.4-7.1M15.6 6.6A6 6 0 0 0 6.2 9.2 4.7 4.7 0 0 0 7.5 18.5"/><path d="m3 3 18 18"/>',
    2,
    filled: false,
  );

  /// C-04: a message waiting in the outbox, and one that could not be sent (not in the brand kit's set;
  /// drawn in the same 24 px stroke style).
  static const clock = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  static const alert = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="M12 7.5v5.5M12 16.5v.01"/>',
    2.2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );

  /// G-04: the voice bubble's play and pause (not in the brand kit's set; same 24 px grid, filled).
  static const play = VIconData(
    '<path d="M8 5.5v13a1 1 0 0 0 1.5.86l10.4-6.5a1 1 0 0 0 0-1.72L9.5 4.64A1 1 0 0 0 8 5.5z"/>',
    0,
    filled: true,
  );
  static const pause = VIconData(
    '<rect x="6.5" y="5" width="4" height="14" rx="1.2"/><rect x="13.5" y="5" width="4" height="14" rx="1.2"/>',
    0,
    filled: true,
  );
  // A paper plane with its fold, pointing up-right.
  static const send = VIconData(
    '<path d="M20.5 3.5 3.8 10.1c-.8.3-.8 1.5 0 1.8l6.4 2.5 2.5 6.4c.3.8 1.5.8 1.8 0z"/><path d="m20.5 3.5-10.3 10.9"/>',
    2,
    filled: false,
    tone: '<path d="M20.5 3.5 3.8 10.1c-.8.3-.8 1.5 0 1.8l6.4 2.5 2.5 6.4c.3.8 1.5.8 1.8 0z"/>',
  );
  static const image = VIconData(
    '<rect x="3" y="4" width="18" height="16" rx="3"/><circle cx="9" cy="10" r="2"/><path d="m21 16-5-5-9 9"/>',
    2,
    filled: false,
    tone: '<rect x="3" y="4" width="18" height="16" rx="3"/>',
  );
  static const gift = VIconData(
    '<rect x="3" y="8" width="18" height="5" rx="1"/><path d="M5 13v8h14v-8M12 8v13M12 8S10.5 3 8 3.5 7 8 12 8zm0 0s1.5-5 4-4.5S17 8 12 8z"/>',
    2,
    filled: false,
    tone: '<rect x="3" y="8" width="18" height="5" rx="1"/><path d="M5 13v8h14v-8z"/>',
  );
  static const smile = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="M8.5 14.5s1.2 2 3.5 2 3.5-2 3.5-2M9 9.5h.01M15 9.5h.01"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  static const pin = VIconData(
    '<path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/>',
    2,
    filled: false,
    tone: '<path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z"/>',
  );
  static const hash = VIconData('<path d="M5 9h15M4 15h15M10 3 8 21M16 3l-2 18"/>', 2, filled: false);
  static const chev = VIconData('<path d="m9 6 6 6-6 6"/>', 2.2, filled: false);
  static const gear = VIconData(
    '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>',
    2,
    filled: false,
    tone: '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/>',
  );
  static const dice = VIconData(
    '<rect x="3" y="3" width="18" height="18" rx="4"/><circle cx="8" cy="8" r="1.2" fill="currentColor"/><circle cx="16" cy="16" r="1.2" fill="currentColor"/><circle cx="12" cy="12" r="1.2" fill="currentColor"/><circle cx="16" cy="8" r="1.2" fill="currentColor"/><circle cx="8" cy="16" r="1.2" fill="currentColor"/>',
    2,
    filled: false,
    tone: '<rect x="3" y="3" width="18" height="18" rx="4"/>',
  );
  static const check = VIconData('<path d="m5 12 5 5 9-10"/>', 2.6, filled: false);
  static const checkAll = VIconData('<path d="M18 6 7 17l-5-5M22 10l-7.5 7.5L13 16"/>', 2.2, filled: false);
  static const lock = VIconData(
    '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
    2,
    filled: false,
    tone: '<rect x="4" y="11" width="16" height="10" rx="2"/>',
  );
  static const inbox = VIconData(
    '<path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5h13L22 12v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-6z"/>',
    2,
    filled: false,
    tone: '<path d="M5.5 5h13L22 12v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-6z"/>',
  );
  static const tag = VIconData(
    '<path d="M3 12V4a1 1 0 0 1 1-1h8l9 9-9 9z"/><circle cx="7.5" cy="7.5" r="1.5"/>',
    2,
    filled: false,
    tone: '<path d="M3 12V4a1 1 0 0 1 1-1h8l9 9-9 9z"/>',
  );
  static const user = VIconData(
    '<circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7z"/>',
  );
  static const users = VIconData(
    '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.3c2.1.8 3.5 2.8 3.5 5.7"/>',
    2,
    filled: false,
    tone: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6z"/>',
  );
  static const eye = VIconData(
    '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    2,
    filled: false,
    tone: '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12z"/>',
  );
  static const eyeOff = VIconData(
    '<path d="M3 3l18 18M10.6 5.1A10 10 0 0 1 12 5c6.4 0 10 7 10 7a17 17 0 0 1-3.2 4M6.6 6.6C3.7 8.4 2 12 2 12s3.6 7 10 7c1.9 0 3.5-.6 4.9-1.4"/><path d="M9.9 9.9a3 3 0 0 0 4.2 4.2"/>',
    2,
    filled: false,
  );
  static const flag = VIconData('<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>', 2, filled: false, tone: '<path d="M5 4h11l-2 4 2 4H5z"/>');
  static const block = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="M5.6 5.6l12.8 12.8"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  static const trash = VIconData(
    '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>',
    2,
    filled: false,
    tone: '<path d="M6 7l1 13h10l1-13z"/>',
  );
  static const logout = VIconData('<path d="M15 4h4a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-4M10 17l-5-5 5-5M5 12h11"/>', 2, filled: false);
  static const camera = VIconData(
    '<path d="M3 8a2 2 0 0 1 2-2h2l2-2h6l2 2h2a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><circle cx="12" cy="13" r="3.5"/>',
    2,
    filled: false,
    tone: '<path d="M3 8a2 2 0 0 1 2-2h2l2-2h6l2 2h2a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
  );
  static const globe = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c2.5 2.6 3.8 5.6 3.8 9s-1.3 6.4-3.8 9c-2.5-2.6-3.8-5.6-3.8-9S9.5 5.6 12 3z"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  static const shield = VIconData(
    '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>',
    2,
    filled: false,
    tone: '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>',
  );
  static const info = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  static const help = VIconData(
    '<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.3-1 .9-1 1.7M12 17h.01"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  static const star = VIconData(
    '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/>',
    2,
    filled: false,
    tone: '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/>',
  );
  static const crown = VIconData(
    '<path d="M3 8l4.5 4L12 5l4.5 7L21 8l-2 11H5z"/>',
    2,
    filled: false,
    tone: '<path d="M3 8l4.5 4L12 5l4.5 7L21 8l-2 11H5z"/>',
  );
  static const diamond = VIconData(
    '<path d="M7 4h10l4 5-9 11L3 9z"/><path d="M3 9h18M12 20 9 9l3-5 3 5z"/>',
    2,
    filled: false,
    tone: '<path d="M7 4h10l4 5-9 11L3 9z"/>',
  );
  static const copy = VIconData(
    '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V5a1 1 0 0 0-1-1H5a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h3"/>',
    2,
    filled: false,
    tone: '<rect x="8" y="8" width="12" height="12" rx="2"/>',
  );
  static const refresh = VIconData('<path d="M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5"/>', 2, filled: false);
  static const external = VIconData(
    '<path d="M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
    2,
    filled: false,
  );
  static const sparkle = VIconData(
    '<path d="M12 3c.5 4.5 2.5 6.5 7 7-4.5.5-6.5 2.5-7 7-.5-4.5-2.5-6.5-7-7 4.5-.5 6.5-2.5 7-7z"/><path d="M19 16v4M17 18h4"/>',
    2,
    filled: false,
    tone: '<path d="M12 3c.5 4.5 2.5 6.5 7 7-4.5.5-6.5 2.5-7 7-.5-4.5-2.5-6.5-7-7 4.5-.5 6.5-2.5 7-7z"/>',
  );
  static const reply = VIconData('<path d="M10 8 5 12.5l5 4.5"/><path d="M5 12.5h9a5 5 0 0 1 5 5V19"/>', 2, filled: false);
  static const bellOff = VIconData(
    '<path d="M3 3l18 18M8.3 4.2A6 6 0 0 1 18 8c0 3.6.8 5.9 1.6 7.2M18 17H3s3-2 3-9"/><path d="M10.3 21a1.9 1.9 0 0 0 3.4 0"/>',
    2,
    filled: false,
  );
  static const mic = VIconData(
    '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>',
    2,
    filled: false,
    tone: '<rect x="9" y="3" width="6" height="11" rx="3"/>',
  );
  static const calendar = VIconData(
    '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>',
    2,
    filled: false,
    tone: '<rect x="3" y="5" width="18" height="16" rx="2"/>',
  );
  static const wallet = VIconData(
    '<path d="M4 7a2 2 0 0 1 2-2h12v4"/><rect x="3" y="7" width="18" height="13" rx="2"/><path d="M16 13.5h.01"/>',
    2,
    filled: false,
    tone: '<rect x="3" y="7" width="18" height="13" rx="2"/>',
  );

  /// The Apple logo for "Continue with Apple" (Apple's sign-in button guidelines).
  static const apple = VIconData(
    '<path d="M16.37 12.54c-.02-2.3 1.88-3.4 1.97-3.46-1.07-1.57-2.74-1.78-3.33-1.8-1.42-.14-2.77.83-3.49.83-.72 0-1.83-.81-3.01-.79-1.55.02-2.98.9-3.77 2.29-1.61 2.79-.41 6.92 1.16 9.18.77 1.11 1.68 2.35 2.88 2.31 1.16-.05 1.59-.75 2.99-.75 1.39 0 1.79.75 3.01.72 1.24-.02 2.03-1.13 2.79-2.24.88-1.29 1.24-2.53 1.26-2.6-.03-.01-2.42-.93-2.46-3.69zM14.07 5.79c.64-.77 1.07-1.85.95-2.92-.92.04-2.03.61-2.69 1.38-.59.68-1.11 1.77-.97 2.82 1.02.08 2.07-.52 2.71-1.28z"/>',
    0,
    filled: true,
  );
  static const download = VIconData('<path d="M12 4v11M7 10l5 5 5-5M4 20h16"/>', 2, filled: false);

  /// No-emoji UI (drawn for the app in the set's style: 24 px grid, 2 px round stroke).
  static const mail = VIconData(
    '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3.5 7 8.5 6 8.5-6"/>',
    2,
    filled: false,
    tone: '<rect x="3" y="5" width="18" height="14" rx="2"/>',
  );
  static const rocket = VIconData(
    '<path d="M12 15 9 12c1-4.2 3.6-7.6 9-9 0 5.4-3.4 8-6 9z"/><path d="M9 12H5.5L7.5 8H11M12 15v3.5l4-2V13"/><path d="M6.5 16.5C5 18 5 20 5 20s2 0 3.5-1.5"/>',
    2,
    filled: false,
    tone: '<path d="M12 15 9 12c1-4.2 3.6-7.6 9-9 0 5.4-3.4 8-6 9z"/>',
  );
  static const party = VIconData(
    '<path d="M4 20 8.5 8.5l7 7z"/><path d="M13.5 5.5c.8-.9.8-2 .8-2M18 9.6c1.4-.6 2.6-.4 2.6-.4M16 3.6l.5 1.6M19.3 6.2l1.4-.6M14.5 9 18.5 5"/>',
    2,
    filled: false,
    tone: '<path d="M4 20 8.5 8.5l7 7z"/>',
  );
  static const trophy = VIconData(
    '<path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M8 6H5.5a2.5 2.5 0 0 0 2.6 3.9M16 6h2.5a2.5 2.5 0 0 1-2.6 3.9M12 13v4M8.5 21h7M9.5 17h5v4h-5z"/>',
    2,
    filled: false,
    tone: '<path d="M8 4h8v5a4 4 0 0 1-8 0z"/>',
  );
  static const flame = VIconData(
    '<path d="M12 3c.6 3.2 5 5.4 5 10.5a5 5 0 0 1-10 0c0-2.2 1.1-3.8 2.3-4.8.1 2 1 3.2 2.2 3.4-.9-3.3.1-6.5.5-9.1z"/>',
    2,
    filled: false,
    tone: '<path d="M12 3c.6 3.2 5 5.4 5 10.5a5 5 0 0 1-10 0c0-2.2 1.1-3.8 2.3-4.8.1 2 1 3.2 2.2 3.4-.9-3.3.1-6.5.5-9.1z"/>',
  );
  static const bolt = VIconData('<path d="M13 3 5 14h6l-1 7 8-11h-6z"/>', 2, filled: false, tone: '<path d="M13 3 5 14h6l-1 7 8-11h-6z"/>');
  static const target = VIconData(
    '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1.2" fill="currentColor"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="9"/>',
  );
  static const wave = VIconData(
    '<path d="M8 13V6.5a1.5 1.5 0 0 1 3 0V11M11 11V5a1.5 1.5 0 0 1 3 0v6M14 11V6.5a1.5 1.5 0 0 1 3 0V14a7 7 0 0 1-7 7h-.4a6 6 0 0 1-4.8-2.4l-2.2-2.9a1.5 1.5 0 0 1 2.3-1.9L8 16"/>',
    2,
    filled: false,
    tone: '<path d="M8 13V6.5h9V14a7 7 0 0 1-7 7h-.4a6 6 0 0 1-4.8-2.4l-2.2-2.9 3.4-1.7z"/>',
  );
  // The vibes (Wanna Chat ... Deep Talks; see vibe_icon.dart), drawn in the same style.
  static const moon = VIconData(
    '<path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z"/>',
    2,
    filled: false,
    tone: '<path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z"/>',
  );
  static const rain = VIconData(
    '<path d="M7 15h10a4 4 0 0 0 .6-8A6 6 0 0 0 6.3 8.6 3.3 3.3 0 0 0 7 15z"/><path d="m8.5 18-1 2.5M12.5 18l-1 2.5M16.5 18l-1 2.5"/>',
    2,
    filled: false,
    tone: '<path d="M7 15h10a4 4 0 0 0 .6-8A6 6 0 0 0 6.3 8.6 3.3 3.3 0 0 0 7 15z"/>',
  );
  static const sleepy = VIconData(
    '<circle cx="11" cy="13" r="8"/><path d="M7.5 12c.7.6 1.6.6 2.3 0M12.2 12c.7.6 1.6.6 2.3 0"/><circle cx="11" cy="16.3" r="1.2"/><path d="M17 3h4l-4 4h4"/>',
    2,
    filled: false,
    tone: '<circle cx="11" cy="13" r="8"/>',
  );
  static const thought = VIconData(
    '<path d="M8 17a5 5 0 0 1-.6-10A6 6 0 0 1 18.5 8a4.5 4.5 0 0 1-1 9z"/><circle cx="6" cy="20.5" r="1"/><path d="M12.6 12.4a1 1 0 1 1 1-1.3 2 2 0 1 1-2.5 2.3"/>',
    2,
    filled: false,
    tone: '<path d="M8 17a5 5 0 0 1-.6-10A6 6 0 0 1 18.5 8a4.5 4.5 0 0 1-1 9z"/>',
  );
  static const pushpin = VIconData('<path d="M9 3h6M10 3v6l-3 4h10l-3-4V3M12 13v8"/>', 2, filled: false);
  static const bulb = VIconData(
    '<path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0 0 12 3z"/>',
    2,
    filled: false,
    tone: '<path d="M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0 0 12 3z"/>',
  );
  static const music = VIconData(
    '<path d="M9 18V5l11-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="17" cy="16" r="3"/>',
    2,
    filled: false,
    tone: '<circle cx="6" cy="18" r="3"/><circle cx="17" cy="16" r="3"/>',
  );
  static const plane = VIconData(
    '<path d="M21 15.5v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0v5l-8 5v2l8-2.5V18l-2.5 2v1.5L12 20.5l3.5 1V20L13 18v-5z"/>',
    2,
    filled: false,
    tone: '<path d="M21 15.5v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0v5l-8 5v2l8-2.5V18l-2.5 2v1.5L12 20.5l3.5 1V20L13 18v-5z"/>',
  );
  static const megaphone = VIconData(
    '<path d="M4 10v4h3l8 5V5l-8 5z"/><path d="M18.5 9a4 4 0 0 1 0 6M7 14l1.5 5.5"/>',
    2,
    filled: false,
    tone: '<path d="M4 10v4h3l8 5V5l-8 5z"/>',
  );
  static const hearts = VIconData(
    '<path d="M10 17.5s-6-3.6-7.4-7.3C1.7 7.6 3.6 5 6.2 5c1.6 0 2.9 1 3.8 2.4"/><path d="M15 20s-5-3-6.2-6.3C8 11.4 9.6 9.2 11.8 9.2c1.3 0 2.4.8 3.2 2 .8-1.2 1.9-2 3.2-2 2.2 0 3.8 2.2 3 4.5C20 17 15 20 15 20z"/>',
    2,
    filled: false,
    tone: '<path d="M15 20s-5-3-6.2-6.3C8 11.4 9.6 9.2 11.8 9.2c1.3 0 2.4.8 3.2 2 .8-1.2 1.9-2 3.2-2 2.2 0 3.8 2.2 3 4.5C20 17 15 20 15 20z"/>',
  );
  static const female = VIconData(
    '<circle cx="12" cy="9" r="5"/><path d="M12 14v7M9 18h6"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="9" r="5"/>',
  );
  static const male = VIconData(
    '<circle cx="10" cy="14" r="5"/><path d="M13.5 10.5 20 4M15 4h5v5"/>',
    2,
    filled: false,
    tone: '<circle cx="10" cy="14" r="5"/>',
  );
  static const transgender = VIconData(
    '<circle cx="12" cy="12" r="4"/><path d="m15 9 5-5M16 4h4v4M12 16v5M9.5 19h5M9 9 4 4M4 8V4h4M5.5 8.5 8.5 5.5"/>',
    2,
    filled: false,
    tone: '<circle cx="12" cy="12" r="4"/>',
  );
}

/// Draws a Vibra icon. Icons with a tone layer are duotone: the outline in [color] over a soft fill of
/// the same colour ([toneOpacity]), or of [toneColor] where a screen wants an accent (the selected tab).
class VIcon extends StatelessWidget {
  const VIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth,
    this.semanticLabel,
    this.toneColor,
    this.toneOpacity = defaultToneOpacity,
  });
  final VIconData icon;
  final double size;
  final Color? color;
  final double? strokeWidth;
  final String? semanticLabel;
  final Color? toneColor;
  final double toneOpacity;

  /// How strong the soft layer is when it uses the icon's own colour.
  static const defaultToneOpacity = 0.22;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFF1A1530);
    if (icon.tone != null && !icon.filled) {
      final tone = toneColor ?? c.withValues(alpha: c.a * toneOpacity);
      return SvgPicture.string(
        icon.duotone(c, tone, strokeWidth),
        width: size,
        height: size,
        semanticsLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
      );
    }
    return SvgPicture.string(
      icon.svg(strokeWidth),
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
