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
`SENTRY_DSN` (empty = Sentry off) and, in dev only, `DEV_USER_TOKEN`. Only `env/*.example.json` is committed.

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

Until sign-in exists (A-01), the dev flavor can use a test user: in `vibra-server` run
`pnpm dev:user-token` and put the token in `env/dev.json` as `DEV_USER_TOKEN` (dev flavor only).
The dev component gallery opens a **Photo upload test** screen.

Local storage stand-in: run an S3-compatible server on port 9000 (see vibra-server's README,
Integrations) and point the admin's R2 card at `http://localhost:9000`. On the Android emulator
forward both ports: `adb reverse tcp:3000 tcp:3000 && adb reverse tcp:9000 tcp:9000`.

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
