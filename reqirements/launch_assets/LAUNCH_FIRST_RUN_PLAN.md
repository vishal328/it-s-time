# It's Time: Launch and first run, implementation plan

This plan adds the "Launch and first run" row of the design prototype to the existing Flutter project (`its_time`, the one in `its_time.zip`). Nothing is rebuilt from scratch. New code sits next to the current `lib/core`, `lib/home` and `lib/features` folders, and the current Home, drawer and features keep working throughout.

Design source: [It's Time app design prototype](https://claude.ai/artifact/TLHwiUVBZSv9upZ6DToWbi), page "Light theme" and "Dark theme", row "Launch and first run".

The asset pack next to this file holds everything the screens need: icons, illustrations, logo, buddy avatars and reference screenshots of every screen (light and dark, at 2x).

---

## 1. Recommendation: ticket by ticket

Build it **ticket by ticket, one PR per ticket**, in the order below. Reasons:

- Each screen can be checked against its reference PNG on its own, so "pixel perfect" is verifiable instead of a feeling.
- T0 to T2 (tokens, strings, first-run state) are shared by every later screen. Getting them right first stops the same colour or string being typed 13 times.
- The app stays shippable after every ticket. The new flow only turns on in T10, when all screens exist.

| # | Ticket | Screens | Depends on | Size |
|---|---|---|---|---|
| T0 | Design tokens, dark theme, fonts, icon widget, assets | none (foundation) | | M |
| T1 | Localization for 9 languages | none (foundation) | T0 | M |
| T2 | Profile and first-run state, startup routing | none (foundation) | T0 | S |
| T3 | Splash and brand splash | Main, SplashBrand | T0, T2 | S |
| T4 | Choose language | LanguageSetup | T1, T2 | S |
| T5 | Onboarding 1 to 3 | Onboarding1, 2, 3 | T0, T1 | M |
| T6 | Your name | NameEmpty, NameFilled | T2 | S |
| T7 | Profile picture | AvatarEmpty, AvatarPicked, AvatarPhoto | T2, T6 | M |
| T8 | Permissions | Permissions | T0 | S |
| T9 | First-run Home | HomeFirstRun | T0, T2, tab bar choice | M |
| T10 | Wire the flow, golden tests, QA | all | T3 to T9 | M |

---

## 2. Packages

Already in `pubspec.yaml` and reused: `shared_preferences`, `permission_handler`, `geolocator`, `intl`, `flutter_local_notifications`, `alarm`.

Add with `flutter pub add` so you get the latest stable version:

| Package | Why | Ticket |
|---|---|---|
| `flutter_localizations` (SDK) | Material/Cupertino strings and date formats in 9 languages | T1 |
| `flutter_svg` | Draw the design's own line icons from SVG, so icons match exactly (Material Icons look different) | T0 |
| `image_picker` | "Take a photo" and "Choose from gallery" on the profile picture sheet | T7 |
| `path_provider` | Save the chosen photo inside the app's documents folder (stays on the phone) | T7 |
| `flutter_native_splash` (dev) | Native splash (Android 12+ splash API and iOS LaunchScreen) so there is no white flash before Flutter starts | T3 |

Not needed: a state library (the app already uses `ChangeNotifier` + `AppServices`), a router package (plain `Navigator` is enough for a linear flow), a page indicator package (the dots are 3 containers).

Add to `pubspec.yaml` → `flutter: generate: true` (T1).

### Native setup

- **Android** `AndroidManifest.xml`: `CAMERA` is not required by `image_picker` (it uses the system camera app). Keep the existing `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `ACCESS_FINE_LOCATION`.
- **iOS** `Info.plist`: add `NSCameraUsageDescription` = "Take a photo for your profile picture. It stays on this phone." and `NSPhotoLibraryUsageDescription` = "Choose a photo for your profile picture. It stays on this phone." Keep the existing location strings.
- **iOS** `CFBundleLocalizations`: add `en es pt fr hi gu ja de ru`.

---

## 3. Fonts

The design uses Open Sans at weights **400, 500, 600, 700, 800**. The project bundles only 400, 600 and 700.

- Add `OpenSans-Medium.ttf` (500) and `OpenSans-ExtraBold.ttf` (800) to `assets/fonts/` and register them. Every big title in the design is 800, so without this titles render too thin.
- For Hindi, Gujarati and Japanese, bundle `NotoSansDevanagari`, `NotoSansGujarati` and `NotoSansJP` (400/600/700/800) and set them as `fontFamilyFallback: ['NotoSansDevanagari', 'NotoSansGujarati', 'NotoSansJP']` in the theme. Open Sans covers Latin and Cyrillic (Russian). Bundling keeps the app fully offline. Noto Sans JP is large (several MB per weight), so use a variable font file or subset it if app size matters.
- All fonts are OFL; keep `OFL.txt`.

---

## 4. Design tokens (T0)

Design px = Flutter logical px. The prototype phone is **390 × 844**, so every number below is used as-is.

Create `lib/core/app_tokens.dart` as a `ThemeExtension<AppTokens>` with a light and a dark instance, and make `buildAppTheme(Brightness)` return both themes. `MaterialApp` gets `theme`, `darkTheme` and `themeMode` (from settings: Light, Dark, Auto = system).

| Token | Light | Dark |
|---|---|---|
| bg | `#F6F8FC` | `#0B1120` |
| surface | `#FFFFFF` | `#141E33` |
| surface2 | `#EEF3FD` | `#1A2742` |
| border | `#DBEAFE` | `#22314F` |
| text | `#0F172A` | `#F1F5F9` |
| muted | `#5F6B7A` | `#A3B1C6` |
| faint | `#8A94A3` | `#7C8BA3` |
| primary | `#2563EB` | `#3B82F6` |
| onPrimary | `#FFFFFF` | `#FFFFFF` |
| tint | `#DBEAFE` | `rgba(59,130,246,.18)` = `#2E3B82F6` |
| tintText | `#2563EB` | `#93C5FD` |
| hero | `#2563EB` | `#13234A` |
| heroMuted | `#DBEAFE` | `#93C5FD` |
| danger | `#DC2626` | `#F87171` |
| dangerTint | `#FEE2E2` | `rgba(248,113,113,.15)` |
| switchOff | `#D5DFEE` | `#2B3A57` |
| navBg | `#FFFFFF` | `#111A2E` |
| onbBg (onboarding background) | `#F5F8FF` | `#0B1120` |
| glow | `rgba(37,99,235,.10)` | `rgba(59,130,246,.22)` |
| inputBg | `#FFFFFF` | `#111A2E` |
| scrim | `rgba(15,23,42,.55)` | `rgba(2,6,23,.70)` |
| card shadow | `0 6 18 rgba(37,99,235,.08)` | none |

Brand constants (same in both): primary `#2563EB`, secondary `#3B82F6`, lightBlue `#DBEAFE`, sky `#38BDF8`, navy `#0F172A`. Brand gradient: `LinearGradient(135°, [#2563EB, #3B82F6 @60%, #38BDF8])`.

### Shared widgets (T0), in `lib/ui/`

Build these once; every screen uses them. Numbers come straight from the design.

| Widget | Spec |
|---|---|
| `AppIcon(name, size, color, strokeWidth=2)` | `SvgPicture.asset('assets/icons/$name.svg', colorFilter: srcIn)`. All icons are 24×24 viewBox, round caps and joins, stroke 2. |
| `PrimaryButton` | height 56, radius 16, bg primary, text 16/700 onPrimary, shadow `0 8 18 rgba(37,99,235,.28)`, gap 8 between text and icon. Optional trailing `chev` icon 20. |
| `SecondaryButton` | same size, bg tint, text tintText, no shadow |
| `GhostButton` | transparent, text tintText, height 48 |
| `DisabledButton` | bg surface2, text faint, no shadow |
| `IconTile(icon, size, radius)` | square, bg tint, icon tintText at 50% of size |
| `SquareBackButton` | 44×44, radius 14, bg surface, 1px border, `back` icon 22 |
| `AppCard` | bg surface, 1px border, radius 20, card shadow (light only) |
| `StepBars(current, total)` | row of flexible bars, height 5, radius 3, gap 6, primary up to current, border colour after |
| `AppDivider` | 1px border colour, 16 inset both sides |

---

## 5. Strings (T1)

Use Flutter gen-l10n: `l10n.yaml` + `lib/l10n/app_en.arb` (template) and `app_es/pt/fr/hi/gu/ja/de/ru.arb`. Copy is exactly as in the design. "It's Time" is never translated.

The English launch strings (ARB keys in brackets):

| Screen | Strings |
|---|---|
| Brand splash | `appName` It's Time · `tagline` Alarms that know where you are |
| Choose language | `chooseLanguageTitle` Choose your language · `chooseLanguageBody` We picked your phone's language. You can change it any time from the menu. · `searchLanguages` Search languages · `continueLabel` Continue |
| Onboarding 1 | `onb1Title` Wake up right on time · `onb1Body` Set alarms in seconds, choose repeat days, and snooze with one tap. |
| Onboarding 2 | `onb2Title` Never miss your stop · `onb2Body` Choose a place on the map. We'll ring when you get close, so you can relax on the way. |
| Onboarding 3 | `onb3Title` Remember what matters · `onb3Body` Reminders, notes, a compass and a stopwatch. Everything for your day in one place. · `letsStart` Let's start |
| Onboarding common | `stepOf` {current} of {total} · `skip` Skip · `back` Back |
| Your name | `stepLabel` STEP {n} OF {total} · `nameTitle` What should we call you? · `nameBody` We use it to greet you on Home. You can change it any time. · `yourName` Your name · `nameCounter` {count}/24 · `namePrivacy` Stays on your phone. No account, phone number or email needed. · `previewOnHome` Preview on Home |
| Profile picture | `avatarTitle` Pick your wake-up buddy · `avatarBody` Choose a buddy or add your own photo. You can change it any time. · `photo` Photo · `addPhoto` Add a photo · `photoPrivacy` Your photo stays on this phone. · `takePhoto` Take a photo · `takePhotoSub` Use the camera · `chooseGallery` Choose from gallery · `chooseGallerySub` Pick a photo you already have · `removePicture` Remove picture · `removePictureSub` Go back to your initial · `cancel` Cancel · buddy names (Owl, Rooster, Cat, Dog, Fox, Panda, Bunny, Penguin, Lion, Frog, Koala) for screen readers |
| Permissions | `permTitle` Two quick permissions · `permBody` So your alarms can ring and wake the screen. You can change these any time in Settings. · `permNotifTitle` Notifications · `permNotifBody` Needed for alarms and reminders to ring and show on the lock screen. · `allow` Allow · `permLocTitle` Location · `permLocBody` Only used for location alarms, and only while one is turned on. · `allowWhileInUse` Allow while in use · `doLater` I'll do this later |
| First-run Home | `goodMorning` Good morning · `goodAfternoon` Good afternoon · `goodEvening` Good evening · `greetingWithName` {greeting}, {name} · `setFirstAlarm` Set your first alarm · `takes10s` It takes about 10 seconds · `getStarted` Get started · `stepsDone` {done} of {total} · `gsAlarmSub` Pick a time and repeat days · `gsReminder` Add a reminder · `gsReminderSub` Like "Call mom at 6:30 PM" · `gsLocation` Try a location alarm · `gsLocationSub` Ring when you reach your stop · `tools` Tools · `compass` Compass · `stopwatch` Stopwatch · `ready` Ready |

Greeting rule: 5:00–11:59 morning, 12:00–16:59 afternoon, otherwise evening. (The current Home says "Good Morning" with capitals; the design uses sentence case.)

Language list on the picker, in this order, native name first and English name after (no English name on the English row): English · Español (Spanish) · Português (Portuguese) · Français (French) · हिन्दी (Hindi) · ગુજરાતી (Gujarati) · 日本語 (Japanese) · Deutsch (German) · Русский (Russian). Badges: EN ES PT FR HI GU JA DE RU.

The non-English ARB files are AI-written in the design and need a native speaker check before release.

---

## 6. State and routing (T2)

`lib/core/profile_store.dart`, a `ChangeNotifier` added to `AppServices`, saved in `SharedPreferences`:

| Key | Type | Default |
|---|---|---|
| `first_run_done` | bool | false |
| `locale` | String? (`en`, `es`, ...) | null = follow the phone if supported, else `en` |
| `theme_mode` | `light` / `dark` / `system` | `system` |
| `user_name` | String (max 24) | empty |
| `avatar_kind` | `initial` / `buddy` / `photo` | `initial` |
| `avatar_buddy` | String (`owl`, ...) | null |
| `avatar_photo_path` | String (file in app documents) | null |

Startup (`app.dart`): load the store in `main()` with the other repositories. `home:` becomes a `StartupGate`:

- `first_run_done == false` → SplashBrand → LanguageSetup → Onboarding1–3 → Name → Profile picture → Permissions → Home (first-run).
- otherwise → Home directly (the native splash covers loading).
- Skip on onboarding goes to Name. Skip on Name and on Profile picture goes to Permissions. Both buttons on Permissions finish the flow.
- `first_run_done` is set to true when Permissions is left, so a user who quits halfway sees the flow again.
- Use `pushReplacement` between steps, except Back buttons, which go to the previous step.

The ring-screen listener in `app.dart` stays as it is, so an alarm can still ring over the onboarding.

---

## 7. Screens

All screens: background from the token named, safe-area top inset replaces the design's 44–52 px status bar spacing (design top padding 52 = status bar 44 + 8). Text colour `text` unless noted.

### T3 · Splash (`Main`) and brand splash (`SplashBrand`)

**Native splash** via `flutter_native_splash`: background `#FFFFFF` (dark `#0B1120`), centred `app_logo.png` (round logo), Android 12 icon background `#FFFFFF`. This replaces the `Main` screen; the design's 120×4 loading bar can't be shown natively and is dropped.

**Brand splash** (Flutter, first run only, about 1.2 s or tap to continue):
- background primary `#2563EB` (dark: hero `#13234A`), all text white
- two decorative rings centred: 520 and 380 diameter, 1px white at 12% and 16% opacity
- logo 200×200, round
- "It's Time" 44/700, 8 below the logo
- tagline 16/400 in lightBlue `#DBEAFE`, 4 below
- fade into LanguageSetup (300 ms)

### T4 · Choose language (`LanguageSetup`)

- padding top 60, sides 20, bottom 12: globe tile 48×48 radius 16 (bg tint, icon 26 tintText), 6 below it the title 26/800, 6 below the body 14/400 muted
- below, horizontal padding 16, gap 10:
  - search field: height 48, radius 16, bg surface, 1px border, `search` icon 20 muted, placeholder 15/400. Filters by native or English name.
  - list card (AppCard, clipped): 9 rows of height 50, padding 0 14, gap 12, dividers between rows
    - badge 34×26 radius 8, text 11/800. Selected: bg primary, white text. Others: bg surface2, muted text.
    - native name 16, weight 800 tintText when selected, else 600 text
    - English name 13 muted
    - selected: row bg tint and a 22 circle primary with `check` 13 white (stroke 3). Others: 22 px empty space.
  - Continue: PrimaryButton with trailing chev, 26 from the bottom
- Preselect the phone language when it is one of the 9. Tapping a row changes `locale` at once, so the screen itself switches language.

### T5 · Onboarding 1–3 (`Onboarding1/2/3`)

One `PageView` with 3 pages; swiping also works. Background onbBg.
- top bar: padding top 52, sides 20, height 44. Left "{n} of 3" 14/700 muted. Right on pages 1–2: Skip pill height 44, padding 0 16, radius 22, bg tint, text 15/700 tintText. Not shown on page 3.
- illustration area (fills the remaining height, centred): glow circle 320 diameter in glow colour behind `onboarding_{n}.png`, image width 310, max height 320, `BoxFit.contain`
- text block, fixed height 176 (so nothing jumps between pages), padding 0 28, gap 12:
  - dots: active 28×8, others 8×8, radius 4, gap 6; active primary, others border colour; animate width 200 ms
  - title 30/800, line height 1.15
  - body 16/400 muted, line height 1.55
- buttons row: padding 28 sides, 28 top, 40 bottom, gap 12
  - Back (pages 2–3): 56×56, radius 16, 1.5px border, `back` 22
  - PrimaryButton fills the rest: "Continue" + trailing chev on pages 1–2, "Let's start" without icon on page 3

### T6 · Your name (`NameEmpty`, `NameFilled`)

- top row: padding top 52, sides 20, gap 16: SquareBackButton (to Onboarding 3), StepBars(1 of 3) filling the middle, Skip text 15/700 tintText
- content: padding 28 top, 24 sides, gap 10
  - "STEP 1 OF 3" 13/800 tintText
  - title 30/800, line height 1.2
  - body 16/400 muted, line height 1.5
  - 14 extra top space, then a row: "Your name" 13/700 and the counter "{n}/24" 13/700 muted
  - text field: height 56, radius 16, 2px primary border, focus ring `0 0 0 4 glow`, bg inputBg, padding 0 16, text 18/600 (hint 18/500 faint "Your name"). `autofocus: true`, `maxLength: 24` without the default counter, `textCapitalization.words`, trimmed.
  - privacy line: `shield` 16 in `#22C55E`, text 13/400 muted, line height 1.45, gap 8
  - preview card (only when the name is not empty), 10 below: radius 18, bg hero, padding 14, gap 12: 40×40 radius 13 box white 16% with `moon` 20 white (use `sun` in the morning), then "Preview on Home" 12 heroMuted over "{greeting}, {name}" 17/800 white
  - button pinned 28 from the bottom: DisabledButton "Continue" while empty, PrimaryButton "Continue" + chev when filled

### T7 · Profile picture (`AvatarEmpty`, `AvatarPicked`, `AvatarPhoto`)

- top row: as on Name, but StepBars(2 of 3) and Back goes to Name
- content: padding 22 top, 24 sides, gap 14
  - big avatar 120×120 circle, centred. Ring: `0 0 0 5 surface`, `0 0 0 7 primary`, shadow `0 12 30 glow`.
    - initial: bg tint, first letter of the name 56/800 tintText
    - buddy: buddy colour, emoji image 64
    - photo: `Image.file` cover
    - camera badge 38×38 at bottom-right (−2, −2), bg primary, 3px border in bg colour, `camera` 18 white → opens the photo sheet
  - 6 below: "STEP 2 OF 3" 13/800 tintText, title 26/800, body 15/400 muted line height 1.45, all centred, gap 6
  - nothing picked: name card (radius 16, bg surface, 1px border, padding 12 16): "Your name" 12 muted over the name 17/800, and a 36×36 radius 12 tint box with `edit` 18 → back to Name
  - buddy or photo picked: the hero preview card as on the Name screen, with the 40 px round avatar instead of the moon
  - grid: 4 columns, gap 14, square circles
    - first cell "Photo": 2px dashed primary border, bg tint, `camera` 24 and "Photo" 11/800 tintText
    - 11 buddies in this order, with light / dark backgrounds: Owl `#E9D5FF`/`#3B2A5A`, Rooster `#FED7AA`/`#4A2A12`, Cat `#FEF08A`/`#4A3A0A`, Dog `#E7D8CF`/`#3E2C22`, Fox `#FDBA74`/`#4A2208`, Panda `#E2E8F0`/`#1F2937`, Bunny `#FBCFE8`/`#4A1F35`, Penguin `#BFDBFE`/`#14284A`, Lion `#FDE68A`/`#4A3A0A`, Frog `#BBF7D0`/`#123A22`, Koala `#CBD5E1`/`#1F2937`. Emoji image 36.
    - selected: ring `0 0 0 3 bg`, `0 0 0 5 primary`, plus a 24 tick badge top-right (bg primary, 2px bg-colour border, `check` 13 white stroke 3)
  - PrimaryButton "Continue" + chev, 28 from the bottom. It works with nothing picked (the initial is used).
- **Emoji are images**, not text: use `assets/avatars/{id}.png` (Noto Color Emoji, Apache 2.0). Text emoji look different on every phone, so images are the only way to match the design.
- **Photo sheet** (`showModalBottomSheet`, scrim colour): radius 28 top, bg surface, padding 10 20 30. Handle 40×5 border colour, 14 below it "Add a photo" 20/800, "Your photo stays on this phone." 14 muted. Three rows (padding 12 4, gap 14): IconTile 44 + title 16/700 + subtitle 13 muted. "Remove picture" uses dangerTint tile and danger text; it is shown as in the design and does nothing visible when only the initial is set. Then SecondaryButton "Cancel" height 50.
  - Take a photo → `ImagePicker().pickImage(source: camera, maxWidth: 512, imageQuality: 85)`, Choose from gallery → `source: gallery`. Copy the file to `getApplicationDocumentsDirectory()/avatar.jpg`, set `avatar_kind = photo`.
  - Handle refusal: if the camera or photos permission is denied, show a SnackBar with "Open settings".

### T8 · Permissions (`Permissions`)

- padding top 64, sides 24, gap 10: IconTile `shield` 64 radius 22; title 28/800 (10 top margin); body 16/400 muted line height 1.5
- cards: padding 22 20 0, gap 12. Each AppCard padding 16: IconTile 48 radius 16, title 16/700, body 14 muted line height 1.45; button right-aligned 12 below, height 40, radius 12, text 14/700, padding 0 16.
  - Notifications: PrimaryButton "Allow" → `Permission.notification.request()`, then on Android `Permission.scheduleExactAlarm.request()` (reuse `Permissions.ensureAlarmPermissions()`)
  - Location: SecondaryButton "Allow while in use" → `Permission.locationWhenInUse.request()`
  - after a grant, the button turns into a green "Allowed" state with `check` (not drawn in the design; small addition, confirm)
- bottom, padding 0 24 40, gap 6: PrimaryButton "Continue", GhostButton "I'll do this later" (height 48). Both finish the flow.

### T9 · First-run Home (`HomeFirstRun`)

Shown on Home while the user has no alarms, no reminders and no location alarms.
- hero: bg hero, white text, padding 44 20 26, gap 14, two decorative circles (260 at right −80 top −60, white 7%; 120 at right 30 top 70, sky 18%)
  - row: menu button 44×44 radius 14 white 14% with `menu` 24 → drawer; date 13 heroMuted ("Saturday, 5 December", `DateFormat('EEEE, d MMMM', locale)`); "{greeting}, {name}" 18/700. Without a name: just the greeting.
  - empty-alarm card: radius 22, white 12% fill, 1.5px dashed white 40% border, padding 18, gap 14: 56×56 radius 18 white box with `plus` 28 primary (stroke 2.5); "Set your first alarm" 18/700 and "It takes about 10 seconds" 14 lightBlue → Add alarm
- body sheet: bg, radius 26 top, overlaps the hero by 18, padding 20 20 96, gap 14
  - Get started card: header "Get started" 17/700 and "{done} of 3" 13/700 tintText, progress bar height 6 radius 3 (surface2 track, primary fill, minimum 6%). Three rows (padding 12 16, gap 12): step box 26×26 radius 9 (number 13/700 muted on surface2, or primary with white check when done), title 15/700, subtitle 13 muted, `chev` 18 faint. Dividers between rows. Steps tick themselves when an alarm, a reminder or a location alarm exists.
  - "Tools" 17/700, then 2 cards in a row (gap 10, padding 12, gap 10): IconTile 40 radius 13, name 15/700, sub 12 muted. Compass shows the live heading ("132° SE"), Stopwatch shows "Ready" or the running time.
- bottom bar: the floating pill (design option A) unless you pick another tab bar style; see open questions.

---

## 8. Assets (in the pack)

```
assets/
  icon/app_logo.png             512×512 round logo (already in the project)
  icons/*.svg                   56 line icons from the design (24 viewBox, stroke 2)
  onboarding/onboarding_1..3.png transparent illustrations
  avatars/*.png                 11 buddies (owl, rooster, cat, dog, fox, panda, bunny, penguin, lion, frog, koala)
reference/                      every launch screen, light and dark, 780×1688 (2x)
```

Register `assets/icons/`, `assets/onboarding/`, `assets/avatars/` in `pubspec.yaml`.

---

## 9. Testing and "pixel perfect" check (T10)

- **Golden tests** per screen at `Size(390, 844)`, `devicePixelRatio: 2`, light and dark, with fonts loaded (`loadAppFonts` or a font loader in `flutter_test_config.dart`). Compare side by side with `reference/*.png`. Golden files are produced by Flutter and checked by eye against the references once, then kept as regression tests.
- Widget tests: Continue is disabled with an empty name; Skip routes; language change switches strings immediately; `first_run_done` set only after Permissions; second launch opens Home.
- Manual: Android 8 / 12 / 14 and iOS 16+, small screen (360×640) and large font (1.3×) to catch overflow; TalkBack/VoiceOver labels on icon-only buttons (Back, camera badge, buddies).

---

## 10. Open questions

1. **Tab bar style** for Home: the design board has options A–H, A (floating pill) is used until you choose.
2. **"Allowed" state** on the Permissions buttons is not drawn in the design. I'd add it as described above.
3. **Exact alarm permission** (Android 12+) is requested together with notifications, since alarms cannot ring on time without it. The design shows one card for both.
4. The existing code imports `package:material_ui/material_ui.dart` instead of `package:flutter/material.dart`. New files follow the same import so the project stays consistent.
