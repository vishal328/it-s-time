# vibra-app

The Vibra Flutter app (iOS and Android): friends and dating, 18+, avatar-only profiles.

- Spec: "Vibra end-to-end build spec" (link: _add the spec URL here_)
- Rules for contributors and Claude Code: [CLAUDE.md](CLAUDE.md)
- Design source: [docs/prototype/vibra_v5.html](docs/prototype/vibra_v5.html) (screens S01–S32)
- Brand kit (read-only, copy from it): [docs/brand/](docs/brand/)
- The API and admin live in the `vibra-server` repo, next to this one.

## Requirements

- Flutter 3.50.1, pinned in `.fvmrc`. With [FVM](https://fvm.app): `fvm install` then use `fvm flutter`.
- Xcode (iOS) and Android Studio / the Android SDK (Android).
- The `vibra-server` repo next to this one (for `tool/sync_api.sh`), or a running API.

## Setup

```sh
git clone <repo-url> vibra-app && cd vibra-app
cp env/dev.example.json env/dev.json        # then set API_BASE_URL (see below)
tool/sync_api.sh                            # contract + generated API client + Drift code
flutter run --flavor dev --dart-define-from-file=env/dev.json
```

`tool/sync_api.sh` copies `../vibra-server/contracts/openapi.json` (or `../vibra_server`), or
downloads `$API_BASE_URL`'s `/docs-json` when the server repo isn't next to this one. It saves
`contracts/openapi.json` and the server commit in `contracts/VERSION` (both committed), then runs
swagger_parser and build_runner. The generated client (`lib/core/api/generated/`) and `*.g.dart`
files are not committed: run the script after cloning and after every server API change.
`tool/sync_api.sh --codegen-only` regenerates from the committed contract (CI does this).

## Flavors

| Flavor  | App ID / bundle ID   | Name          | API                              |
| ------- | -------------------- | ------------- | -------------------------------- |
| dev     | `com.vibra.dev`      | Vibra Dev     | your ngrok domain                |
| staging | `com.vibra.staging`  | Vibra Staging | `https://api-staging.vibra.app`  |
| prod    | `com.vibra`          | Vibra         | `https://api.vibra.app`          |

Always pass both the flavor and its env file:

```sh
flutter run --flavor dev --dart-define-from-file=env/dev.json
flutter build appbundle --flavor prod --dart-define-from-file=env/prod.json
flutter build ipa --flavor prod --dart-define-from-file=env/prod.json
```

`env/<flavor>.json` holds `FLAVOR`, `API_BASE_URL` (ending in `/api/v1`), `WS_URL`,
`SENTRY_DSN` (empty = Sentry off), the `FIREBASE_*` app, and the sign-in client IDs
(`GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID`, `APPLE_SERVICES_ID`, see Sign-in). Only
`env/*.example.json` is committed.

- HTTPS only: Android has cleartext traffic off; iOS has App Transport Security on. The dev flavor
  alone may call `localhost` over HTTP (Android: `localhost`, `127.0.0.1`, `10.0.2.2`; iOS:
  `Runner/Info-dev.plist`).
- iOS flavors (build configurations, xcconfigs, schemes, `Info-dev.plist`) come from
  `ruby tool/ios_flavors.rb`; run it again after changing `ios/Runner/Info.plist`.
- Release signing on Android: put `android/key.properties` (never committed) next to your upload
  keystore: `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.

## Run on a phone through ngrok

1. In `vibra-server`: `pnpm dev`, then `pnpm dev:tunnel` (see its README; you get a fixed HTTPS
   domain such as `https://vibra-yourname.ngrok-free.app`).
2. In `env/dev.json` set `API_BASE_URL` to `https://<your-domain>/api/v1` and `WS_URL` to
   `wss://<your-domain>`.
3. `flutter run --flavor dev --dart-define-from-file=env/dev.json` with the phone connected. It
   works on mobile data too. The dev flavor sends `ngrok-skip-browser-warning` on every request.

Simulators and emulators can also reach the API on your machine directly:
`API_BASE_URL=http://localhost:3000/api/v1`. On the Android emulator run
`adb reverse tcp:3000 tcp:3000` first (or use `http://10.0.2.2:3000/api/v1`).

## Photo uploads

`MediaUploader` (`lib/core/media/`) resizes a photo to 1080 px on its longest side and encodes WebP
under the config's size limit (300 KB) on the device, through the `vibra/image` platform channel
(Android: `MainActivity.kt`; iOS: `AppDelegate.swift`, which needs an OS-provided WebP encoder and
is checked in F-10). It then asks the API for a presigned URL, PUTs the file straight to storage
with progress, retries network and server errors (a new link if one expired), and confirms.

Sign in first (see Sign-in; in dev the email login is quickest). The dev component gallery opens
a **Photo upload test** screen.

Local storage stand-in: run an S3-compatible server on port 9000 (see vibra-server's README,
Integrations) and point the admin's R2 card at `http://localhost:9000`. On the Android emulator
forward both ports: `adb reverse tcp:3000 tcp:3000 && adb reverse tcp:9000 tcp:9000`.

## Sign-in (S01)

The app opens on a splash while it checks the remote config and the saved session:

- no session → **Welcome** (S01);
- a session → `POST /auth/refresh` (new tokens and the current onboarding step) → Home when
  onboarding is `done`, else that step (`/onboarding/<step>`). Refused (401/403: signed out
  elsewhere, banned) → Welcome. Offline → the saved step.

Tokens and the user summary live only in secure storage (`lib/core/storage/secure_store.dart`).
The API client refreshes once for parallel requests, and the launch check uses that same refresh
(a refresh token works once; two at a time would end the session). After every sign-in the device
and its FCM token are registered (F-10); signing out ends the session on the server, which also
stops pushes to the phone.

Welcome shows a button only for the methods switched on in the remote config (`login.*`). The
Terms, Privacy and Community Guidelines links open the config's `legal.*` URLs in an in-app
browser.

| Method | Platforms | Setup |
| --- | --- | --- |
| Google | iOS, Android | Google Cloud console → Credentials: a **Web** client (its ID is `GOOGLE_WEB_CLIENT_ID` and goes in the admin's Google card too), an **iOS** client for the bundle ID (`GOOGLE_IOS_CLIENT_ID`; its reversed form becomes the URL scheme at build time, `tool/ios_google_url_scheme.sh`) and an **Android** client for `com.vibra` with your debug and release SHA-1 (`cd android && ./gradlew signingReport`). |
| Apple | iOS native; Android through Apple's web page | Apple Developer: turn on Sign in with Apple for the App ID (the app's entitlement is in `ios/Runner/Runner.entitlements`). For Android create a **Services ID** (`APPLE_SERVICES_ID`) whose return URL is `<API>/api/v1/auth/apple/callback` (a public HTTPS domain: your ngrok domain in dev). Fill the admin's Apple card (team, key, Services ID, bundle ID, Android package). |
| Email | dev flavor only | Switch on **Email login** in the admin's System page. The button and its sheet are behind the compile-time `kDevBuild` constant, so staging and production builds don't contain them; the server has no `/auth/dev-login` in production either. |

Dev builds without onboarding screens yet (A-03+) open a **Session** screen for the onboarding step,
with Sign out; the component gallery links to it too.

## Onboarding (S02–S05)

`/onboarding/<step>` shows the server's step (`GET /me/onboarding`); every Continue saves that step
with `PATCH /me/onboarding` and the session follows, so quitting and reopening lands on the same
step. Earlier steps can be revisited; later ones redirect back.

- S02 details: name, date of birth (empty until picked; private), gender chips.
- S03 avatar: rolled once on the phone from the shown, free parts and kept in Drift until saved, so
  Back or a relaunch never re-rolls it; Shuffle; Customize opens Avatar Studio in draft mode.
- S04 tags: the admin's onboarding categories from `/catalog/tags` (ETag, kept in Drift), the
  per-category limit, "Continue · N tags" disabled under `onboarding.minTags`; Skip only when that is 0.
- S05 vibe (optional), then the notifications step, the welcome toast and Home.

## My profile, Edit profile, My tags (S14, S16, S31)

`/profile` (also Home outside dev builds until the tab shell), `/profile/edit`, `/profile/tags` and
`/profile/tags/<category>`. The profile is offline-first (`features/profile/data/me_controller.dart`):
`GET /me` is kept in Drift and shown at once; edits (profile, tags, private-tag visibility, vibe)
show immediately and wait in a Drift outbox that is sent in order when the API answers. An edit the
server refuses is dropped, the profile reloaded and the reason shown. Edit profile keeps a local
draft: only Save sends it, Back changes nothing. Countries come from `GET /catalog/countries`.

## Share links and another person's profile (S07)

- S07 opens at `/users/{id}` (from lists) and `/u/{username}` (share links). Share copies `https://vibra.app/u/{username}`.
- Android: an autoVerify intent filter for `https://vibra.app/u/` plus the `vibra://app` scheme (AndroidManifest). App Links verify only once vibra.app serves `assetlinks.json` (W-03).
- iOS: `applinks:vibra.app` in Runner.entitlements (Associated Domains needs the capability on the App ID) and the `vibra` URL scheme in Info.plist. Universal Links need `apple-app-site-association` on vibra.app (W-03).
- Try it on Android: `adb shell am start -a android.intent.action.VIEW -d "vibra://app/u/<username>"`. On the iOS simulator: `xcrun simctl openurl booted "vibra://app/u/<username>"`.
- A link opened while signed out or during onboarding is remembered and opens once the person reaches Home.
- Someone who blocked you, or who does not exist, shows "not available" (the API answers 404 for both).

## Follows (S17, Follow on S07)

- Follow / Following on S07 and in the S17 rows changes at once and goes back with a toast if the API refuses (`features/follows/data/follows_controller.dart`). Your own Following count on S14 updates without a reload.
- Tapping Followers or Following on S14 or S07 opens S17 (`/users/{id}/followers`, `/users/{id}/following`). Lists load 30 at a time, the next page only when you scroll near the end; pull to refresh.
- Rows show "Follow back" when the person follows you. Blocked people never appear (the API filters them), and a block removes follows both ways.
- Try it with two phones (or a phone and the emulator) signed in as different users: follow from A, then pull to refresh S14 on B to see the new follower.

## Profile visitors (S18)

- Opening someone's profile records the visit on the server (no extra call); the app adds `?via=` (follows, visitors, ...) so Viewed me can say "via Followers". Share links count as "via Shared link".
- Visitors on S14 opens S18 (`/profile/visitors`, `/profile/views`). A pink badge on the Visitors card counts visitors since you last opened Viewed me; opening it clears the badge. When the bottom tab bar arrives, the Profile tab shows the same count.
- A visit counts at most once a day per person. People who turned off "Show me as visitor" (privacy, S-02) and blocked people never appear.
- Try it with two accounts: open B's profile from A, then pull to refresh S14 on B: the badge shows 1 and Viewed me lists A.

## Avatars and Avatar Studio (S15)

Avatars are the 7 option names from the API, drawn by `lib/features/avatar/vibra_avatar.dart`
(the brand kit's engine): `VibraAvatar(config)` or `VibraAvatar.json(apiJson)`.
`test/avatar/engine_parity_test.dart` checks it draws exactly the SVG the server and admin engine
draws (fixture from vibra-server `api/scripts/avatar-fixture.ts`; that engine was checked pixel by
pixel against the prototype).

Avatar Studio (`/me/avatar`): loads `GET /me/avatar` and the parts catalog
(`GET /catalog/avatar-parts`, ETag, kept in Drift), edits a draft, Randomize picks only shown free
options, Reset goes back to the saved avatar, Save sends `PATCH /me/avatar`, Back discards. VIP-only
options show a lock until VIP exists. In dev builds open it from the Session screen or the gallery.

## Firebase

Firebase config files are per developer and never committed:

- Android: download `google-services.json` from the Firebase console (Project settings → your
  Android app `com.vibra.dev` / `.staging` / `com.vibra`) into `android/app/src/<flavor>/`.
- iOS: download `GoogleService-Info.plist` for each bundle ID into `ios/config/<flavor>/`.

CI gets them from repository secrets (base64): `GOOGLE_SERVICES_JSON_DEV` and
`GOOGLE_SERVICE_INFO_PLIST_DEV` (`base64 -i google-services.json | pbcopy`).

## How the app is built

```
lib/
  main.dart             Sentry (when SENTRY_DSN is set), then the app
  app.dart              MaterialApp.router: theme, dark theme, theme mode, strings, text scaling 1.0–1.3
  core/
    env.dart            flavor settings from --dart-define-from-file
    providers.dart      Riverpod: database, secure storage, Dio, API, config, launch state, theme mode
    api/                Dio (token refresh, ngrok header in dev, ApiException) + generated client
    config/             GET /config with ETag; cached copy offline; built-in defaults as last resort
    db/                 Drift: config_cache, app_settings
    storage/            flutter_secure_storage wrapper: tokens and device ID
    l10n/               the app's string table: context.t('key')
    router/             go_router with the launch gate (maintenance, force update)
    theme/              app_colors.dart (tokens), vibra_typography.dart (text styles)
    ui/                 VIcon, loaders, buttons, chips, tags, segment, card, sheet, toast, tab bar, EmptyState
  features/
    launch/             maintenance and force-update screens
    dev/                component gallery (dev flavor home until the first screens land)
```

- Launch: the app fetches `/config` (with the cached ETag). Maintenance on → maintenance screen;
  installed version below `minAppVersion` → force-update screen; otherwise the app. Offline, the
  cached config is used; never fetched yet → built-in defaults (no maintenance, no minimum).
- Every visible string is a key in `lib/core/l10n/strings_en.dart`, read with `context.t('key')`.
- Widgets take colours from `context.colors` and text styles from `VibraType` only;
  `test/no_literals_test.dart` fails on hex colours, `TextStyle(...)`, Material icons or spinners.
- The dev flavor opens a component gallery to compare the shared widgets with the prototype at
  390 x 844.

## Checks

```sh
flutter analyze
flutter test
```

CI (`.github/workflows/ci.yml`) runs `tool/sync_api.sh --codegen-only`, `flutter analyze`,
`flutter test` and a debug build, and fails if the build changed any tracked file.
