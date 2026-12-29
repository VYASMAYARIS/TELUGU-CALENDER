# Building తెలుగు క్యాలెండర్ 2027 from source

This document covers building the Android release APK from source. The app is
fully offline: it ships a pre-generated 427-day Panchangam dataset and makes no
network calls. See `docs/INSTALL.md` for installing the APK on a device and
`LICENSES/ATTRIBUTION.md` for third-party credits.

## Toolchain

| Tool | Version | Notes |
|------|---------|-------|
| Flutter | stable 3.50.4 (channel `stable`) | `pubspec.yaml` requires Dart SDK `^3.14.4`; `material_ui` is mandatory on Flutter 3.50+ |
| JDK | 17 | `android/app/build.gradle.kts` sets `sourceCompatibility`/`targetCompatibility` and Kotlin `jvmTarget` to 17 |
| Android SDK | platform 34 + build-tools | per Phase 0 of `.kiro/specs/telugu-calendar-2027/tasks.md` |
| Gradle | 9.5.0 | fetched automatically by the wrapper (`android/gradle/wrapper/gradle-wrapper.properties`); invoked through `android/gradlew.bat` |

Confirm the toolchain before building:

```powershell
flutter doctor -v
```

Phase 0 exit criterion: `flutter doctor -v` shows no errors for the Android toolchain.

### Local machine configuration

`android/local.properties` is developer-local and git-ignored. It must point at
your Flutter and Android SDK installs, for example:

```properties
flutter.sdk=C:\\path\\to\\flutter
sdk.dir=C:\\path\\to\\android-sdk
```

## Android build configuration (verified from `android/`)

- `applicationId` / `namespace`: `com.telugucalendar.telugu_calendar_2027`
- `versionName` `1.0.0`, `versionCode` `1` (from `version: 1.0.0+1` in `pubspec.yaml`)
- `compileSdk`, `minSdk`, `targetSdk`, `ndkVersion`: inherited from the Flutter
  Gradle plugin defaults (`flutter.compileSdkVersion` etc.), not pinned in this
  repo. The target emulators are API 24 (low-end) and API 33 (mid-range); see
  Phase 0 and Phase 6.3 of `tasks.md`.
- Release signing: **currently signs with the debug keystore** so that
  `flutter run --release` works out of the box (see the `buildTypes { release }`
  TODO in `android/app/build.gradle.kts`). Add a real signing config before any
  public distribution.

## Runtime dependencies

From `pubspec.yaml` — deliberately minimal (requirement R2), no network package:

| Package | Version | Purpose |
|---------|---------|---------|
| `material_ui` | `^1.14.0` | Official flutter.dev Material widget library; first-party, no network use. Replaces the deprecated `package:flutter/material.dart` on Flutter 3.50+ |
| `share_plus` | `^13.3.1` | Share the rendered day PNG |
| `path_provider` | `^2.1.7` | Temp directory for that PNG |

Month JSON is loaded lazily from the bundle via `rootBundle`; there is no HTTP
client reachable from the app.

## Build steps

```powershell
# 1. Fetch Dart/Flutter dependencies
flutter pub get

# 2. (optional) run the test suite
flutter test

# 3. Build the release APK
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`
(`build/` is git-ignored).

To produce smaller per-ABI APKs instead of one universal APK:

```powershell
flutter build apk --release --split-per-abi
```

## Offline guarantees and the release checks

The project enforces "no network" in two places you should understand before shipping:

1. **Android manifest (`android/`).** `android/app/src/main/AndroidManifest.xml`
   does not declare the INTERNET permission. `android/app/src/release/AndroidManifest.xml`
   additionally removes `INTERNET` and `ACCESS_NETWORK_STATE` with
   `tools:node="remove"`, so the manifest merger strips them from every release
   build even if a dependency tries to contribute one (requirement R2.1). The
   `debug` and `profile` variants keep INTERNET on purpose (hot reload / VM
   service) and are never distributed.
2. **Data pipeline gate (`tools/release_gate.py`).** The gate scans the generator
   code for network-capable modules (`requests`, `urllib`, `urlopen`, `httpx`,
   `aiohttp`, `http.client`, `webbrowser`, `socket`) and for the restricted
   Panchangam website domains, failing the build on any hit. It also requires
   every validation group in `assets/data/metadata.json` to be human-`verified`.

Phase 6.1 of `tasks.md` calls for a CI check asserting the INTERNET permission is
absent from the built APK. After building, verify it directly with the Android
build-tools:

```powershell
# No output means the permission is absent (expected for a release APK)
aapt dump permissions build\app\outputs\flutter-apk\app-release.apk | Select-String INTERNET
```

## Data pipeline (development-time only — not shipped as code)

The app ships only the JSON output under `assets/data/`; the Python generator and
validators are **not** part of the APK. Do not run them as part of a normal app
build. They are documented here for completeness.

- Python 3.11+ (the committed venv uses 3.12.10). The virtual environment lives
  at `tools/.venv/` and is git-ignored, as is the JPL kernel cache `tools/cache/`.
- **Generation:** `tools/panchang/generate.py` uses `astronomy-engine` (MIT) for
  the ephemeris; `assets/data/metadata.json` records the generator commit, Python
  version and `astronomy-engine` version (2.1.19).
- **Validation only (not bundled):** an independent cross-check in
  `tools/validate/crosscheck.py` uses Skyfield + JPL DE421, and
  `tools/validate/validate.py` runs structural/government-order checks.
- **Release gate:** `tools/release_gate.py` orchestrates the validators and the
  no-network / no-restricted-source scans described above. Invoke it with the
  venv interpreter, e.g. `tools\.venv\Scripts\python.exe tools/release_gate.py`.

Source and licence analysis for every data source is in `docs/source_evaluation.md`.
