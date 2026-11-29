# Vibra asset kit

Logo used here is concept 1 ("v." spark), pending hd's pick. It appears only in loaders/, splash/ and notification-icon/.

| Folder | What | Use in |
|---|---|---|
| avatar/ | Layered SVG parts, avatar-manifest.json, vibra_avatar.dart, avatar.ts | Flutter avatar + Avatar Studio; admin and API |
| gifts/ | 8 gift SVGs, currency-diamond.svg, gifts.json (id, name, price) | Phase 2 gift sheet, chat gift bubble, wallet; seed gifts table from gifts.json |
| loaders/ | vibra_loader.dart, VibraLoader.tsx | Mobile and admin loading states |
| empty-states/ | 10 SVGs + empty-states.json (title/body copy) | Every empty list in the app |
| achievements/ | 8 badges, earned and locked | S20 Achievements |
| notification-icon/ | ic_stat_vibra.png in drawable-* sizes + SVG | Android FCM small icon (set default_notification_icon in AndroidManifest) |
| splash/ | splash PNGs + flutter_native_splash.yaml | Native splash |
| source/ | Python/Node generators | Re-run to regenerate everything |

Flutter needs one package for SVG: flutter_svg. Everything else is plain Flutter.
Store avatars as the 7 option names (body, color, eyes, mouth, top, extra, bg), never as images.
