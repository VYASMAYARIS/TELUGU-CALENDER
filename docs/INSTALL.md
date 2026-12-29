# Installing and running తెలుగు క్యాలెండర్ 2027

How to install and run the release APK on an Android device or emulator, and how
to confirm it works fully offline. To build the APK yourself, see `docs/BUILD.md`.

APK path after a release build:
`build/app/outputs/flutter-apk/app-release.apk`

- Application ID: `com.telugucalendar.telugu_calendar_2027`
- Version: `1.0.0` (version code `1`)
- The app requests **no runtime permissions** and declares **no INTERNET**
  permission; everything it shows is bundled.

## Option A: install with adb (recommended)

Requires the Android platform-tools (`adb`) on your PATH and USB debugging enabled
on the device, or a running emulator.

```powershell
# Confirm the device/emulator is visible
adb devices

# Install (use -r to reinstall over an existing copy)
adb install -r build\app\outputs\flutter-apk\app-release.apk

# Launch
adb shell monkey -p com.telugucalendar.telugu_calendar_2027 -c android.intent.category.LAUNCHER 1
```

## Option B: install the APK file on a phone directly

1. Copy `app-release.apk` to the device (USB, etc.).
2. Enable installing from unknown sources. On Android 8+ this is per-app:
   **Settings → Apps → Special access → Install unknown apps**, then allow the
   app you are installing from (Files, your browser, etc.). On older Android:
   **Settings → Security → Unknown sources**.
3. Open the APK with a file manager and confirm the install.
4. Launch "తెలుగు క్యాలెండర్ 2027" from the launcher.

Because the release APK is currently signed with the debug keystore (see
`docs/BUILD.md`), uninstall any previously installed copy signed with a different
key before reinstalling if you hit a signature-mismatch error.

## Verify it runs offline

The app is designed to work with no network (requirement R2.1). To confirm:

1. Enable **airplane mode** (and leave Wi-Fi off) on the device/emulator.
2. Launch the app and exercise all three screens: Calendar, Today, Festivals.
   Every date, Panchangam value, festival and the share-as-image feature must
   work with no connectivity.
3. Confirm the APK carries no INTERNET permission:

   ```powershell
   # Expect no output (permission absent)
   aapt dump permissions build\app\outputs\flutter-apk\app-release.apk | Select-String INTERNET
   ```

   On a device you can also check **Settings → Apps → తెలుగు క్యాలెండర్ 2027 →
   Permissions**: there should be no network/data permission.

## Device test matrix (Phase 6.3)

Per `.kiro/specs/telugu-calendar-2027/tasks.md`, install and run with airplane
mode on across:

- **Low-end emulator** — API 24, ~1 GB RAM.
- **Mid-range emulator** — API 33, ~4 GB RAM.
- **One physical device.**

The release is complete only when all tests and these offline device tests pass.
