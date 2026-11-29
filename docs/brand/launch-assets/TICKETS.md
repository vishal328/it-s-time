# Vibra brand & asset tickets (for Claude Code)

**Setup once:** download `vibra-brand-kit.zip` and unzip it into **both** repos at `docs/brand/` (commit it). Every path below is relative to `docs/brand/`. Logo = concept 1 ("v." spark) until hd picks; if it changes, re-export only `logo/`, `assets/loaders/`, `assets/splash/`, `assets/notification-icon/`, `launch-assets/admin-branding/` and `website-kit/site/assets/animated/logo-motion.svg`.

Rules for all tickets: match the prototype exactly (light theme = prototype colours), no hard-coded colours or text styles in widgets, one package for SVG (`flutter_svg`), no Lottie, no network fetch for any bundled asset.

---

## BR-01 · App theme: colours, dark mode, typography (vibra-app)
```
Read docs/brand/launch-assets/theme/app_colors.dart and docs/brand/typography/vibra_typography.dart.
1. Copy them to lib/core/theme/ (app_colors.dart, vibra_typography.dart). Light values are the prototype's; keep them exact.
2. Bundle Plus Jakarta Sans static TTFs 400/500/600/700/800 under assets/fonts/ as family "PlusJakartaSans" in pubspec.yaml.
3. MaterialApp: theme = vibraTheme(Brightness.light, VibraType.textTheme), darkTheme = vibraTheme(Brightness.dark, ...),
   themeMode from a local setting (System / Light / Dark) stored with shared_preferences; add the picker to Settings.
4. Apply VibraType.forLocale for hi, gu, ja. Clamp text scaling to 1.0–1.3 in MaterialApp.builder.
5. Replace any Color(0x..) / TextStyle literals in widgets with context.colors and Theme.of(context).textTheme.
Done when: every existing screen looks identical to the prototype in light mode, dark mode has no unreadable text, analyzer clean.
```

## BR-02 · UI icon set (vibra-app)
```
Copy docs/brand/launch-assets/icons/vibra_icons.dart to lib/core/ui/vibra_icons.dart.
Use VIcon(VIcons.x) for every icon the prototype draws (home, compass, chat, bell, gift, send, ...). Sizes and stroke
weights as in the prototype's IC map (e.g. back 2.4, check 2.6). Do not add another icon package.
Done when: no Material Icons left in user-facing screens except system ones (keyboard, share sheet).
```

## BR-03 · Avatar engine (vibra-app + vibra-server)
```
App: copy docs/brand/assets/avatar/vibra_avatar.dart to lib/features/avatar/. Use VibraAvatar(config, size:, online:)
everywhere an avatar shows; Avatar Studio (S15) edits AvatarConfig via copyWith; random avatar on signup uses AvatarConfig.random().
API: copy docs/brand/assets/avatar/avatar.ts to api/src/common/avatar/. Store avatar as JSON column of the 7 option names
(body,color,eyes,mouth,top,extra,bg); validate every value against AVATAR_OPTIONS (reject unknown). Never store images.
Admin: render avatars with avatarSvg() in user tables and the moderation queue.
Done when: an avatar saved in the app renders the same in admin; invalid option names get a 422.
```

## BR-04 · Loaders (vibra-app + admin)
```
App: copy docs/brand/assets/loaders/vibra_loader.dart to lib/core/ui/. Use VibraLoader for screen/sheet loads,
VibraDots for buttons and list "load more" footers, VibraLoadingScreen for blocking work. No CircularProgressIndicator.
Admin: copy docs/brand/assets/loaders/VibraLoader.tsx to admin/src/components/. VibraPageLoader for route loads (Suspense
fallback), VibraTopBar while any query is refetching (useIsFetching > 0), VibraDots inside loading buttons.
```

## BR-05 · Empty states (vibra-app)
```
Copy docs/brand/assets/empty-states/*.svg to assets/empty/. Build EmptyState(id) that reads the title/body i18n keys
(empty.<id>.title / empty.<id>.body; English copy is in empty-states.json, add all 7 languages) and shows the SVG at 160x140.
Use it on: discover, match (dark), feed, my posts, chats, requests, followers, notifications, gifts, blocked.
```

## BR-06 · Achievement badges (vibra-app + vibra-server)
```
Copy docs/brand/assets/achievements/*.svg to assets/achievements/. S20 shows ach-<id>.svg when earned, ach-<id>-locked.svg otherwise.
Seeder: achievements table ids must match the file ids (first-hello, first-post, explorer, social-butterfly,
first-connection, vibra-creator, gift-giver, soulmate). Idempotent seeder, migration with up and down.
```

## BR-07 · App icon, splash, notification icon (vibra-app)
```
iOS: replace ios/Runner/Assets.xcassets/AppIcon.appiconset with docs/brand/logo/png/ios/* (1024 has no alpha);
add AppIcon-dark-1024.png as the dark appearance.
Android: mipmaps from docs/brand/logo/png/android/mipmap-*; adaptive icon = android-adaptive-foreground-432.png over
android-adaptive-background-432.png, monochrome = android-monochrome-432.png (mipmap-anydpi-v26/ic_launcher.xml).
Splash: copy docs/brand/assets/splash/* to assets/splash/, merge flutter_native_splash.yaml, run dart run flutter_native_splash:create.
FCM: copy notification-icon/drawable-*/ic_stat_vibra.png to android/app/src/main/res/, set
com.google.firebase.messaging.default_notification_icon = @drawable/ic_stat_vibra and default_notification_color = #895CF6.
```

## BR-08 · Admin branding and theme (vibra-server/admin)
```
Copy docs/brand/launch-assets/theme/muiTheme.ts and docs/brand/typography/muiTypography.ts to admin/src/theme/,
docs/brand/launch-assets/admin-branding/AdminBrand.tsx to admin/src/components/, favicons to admin/public/.
Use AdminLogo in the app bar (compact when the drawer is collapsed) and AdminSignIn on /login.
Theme mode follows the OS with a toggle in the user menu (saved in localStorage). Load Plus Jakarta Sans + Noto
Devanagari/Gujarati/JP from Google Fonts in index.html.
```

## BR-09 · Legal and support pages live before store submission (vibra-server, phase 1)
```
Source: docs/brand/website-kit/site/{privacy,terms,guidelines,support,delete-account}.html + styles.css + favicons + og-image.png.
1. Fill every [bracket] placeholder (company name, address, support and privacy emails, domain, country, store links).
   Have the legal pages reviewed by a lawyer; they are drafts.
2. Serve them as static files from the API's public host for now (Nest ServeStaticModule at /legal or a Cloudflare Pages
   project on the production domain). They are needed for App Store / Play review, before the full website exists.
3. App: S01 Terms / Privacy / Community Guidelines links and Settings > Help open these URLs (url_launcher, in-app browser).
   URLs come from the admin config module, not hard-coded.
4. Store listings: privacy policy URL = privacy, support URL = support, Play account deletion URL = delete-account.
```

## WEB-01 · Marketing website (vibra-server, AFTER phase 1, last task)
```
Build the public website as a new workspace package web/ in vibra-server (pnpm workspace next to api/, admin/, contracts/).
Recommended: Astro (static output, near-zero JS, good SEO); deploy to Cloudflare Pages. Copy docs/brand/website-kit/site/
as the starting point: index.html (animated homepage), legal pages, styles.css, assets/animated/*.svg (CSS-only animations,
no Lottie), assets/mockups/*.webp (phone mockups, 1x and 2x), og-image.png.
- Pages: home, privacy, terms, guidelines, support, delete-account; add a 404 and sitemap.xml/robots.txt.
- i18n: all 7 app languages with /<lang>/ routes and hreflang; copy lives in JSON, not in the SVGs.
- Replace text store buttons with the official App Store and Google Play badges.
- Re-capture phone mockups from the real app (same frame) once phase 1 ships.
- Lighthouse 95+ on mobile; total homepage weight under 1 MB; respect prefers-reduced-motion (already in the assets).
- Legal pages from BR-09 move here; keep the same URLs so store listings don't change.
```

## BR-10 · Store listing assets (no code)
```
store-screenshots.zip (kept out of the repos): store/ios-6.9/<lang>/ (1320x2868 JPG) and store/android-phone/<lang>/ (1080x1920 JPG),
6 screens x 7 languages, play-feature-graphic.png (1024x500), captions.json. Upload per locale. Screens inside the frames are from the English prototype:
re-capture from the real app per language before launch (keep captions and frame).
```

## BR-11 · Phase 2: gifts and VIP art (vibra-server + vibra-app)
```
Gifts: copy docs/brand/assets/gifts/*.svg to app assets/gifts/; seeder creates gifts from gifts.json (id, name, diamonds),
admin can edit price and toggle active. currency-diamond.svg is the wallet/price icon.
VIP: docs/brand/launch-assets/vip/ — vip-chip.svg next to names, vip-badge.svg on the avatar corner, vip-avatar-ring.svg
around avatars of VIP users, vip-hero.svg as the S23 card background (all copy stays in i18n, not in the SVG).
```
