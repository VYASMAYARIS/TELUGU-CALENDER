# Design: తెలుగు క్యాలెండర్ 2027

## 1. Architecture
```
lib/
  main.dart, app.dart
  presentation/   splash/ calendar/ today/ festivals/ widgets/ theme/
  domain/         entities (PanchangDay, Interval, Festival), use cases (nearest date, festival filter, countdown, lane packing)
  data/           repositories (MonthRepository, FestivalRepository), json parsing + validation
  core/           telugu_format.dart, clock.dart (injectable), reduced_motion.dart
assets/data/      months/2026-12.json ... 2028-01.json, festivals.json, metadata.json
assets/fonts/     NotoSansTelugu (Regular, Medium, SemiBold, Bold, ExtraBold) + OFL.txt
assets/art/       original vector-derived festival illustrations (WebP/SVG-to-Path)
tools/            data generator, validators, release gate (Python)
```
State: `ValueNotifier`/`ChangeNotifier` with `provider`-free plain Flutter (InheritedNotifier). Dependencies: only `share_plus` (share PNG) and `path_provider` (temp file). No network package. Month JSON is loaded lazily via `rootBundle` and cached (LRU of 3).

## 2. Data model (per month asset)
Each day: `date`, `vara`, `sunrise`, `sunset`, `moonrise`, `moonset` (ISO-8601 with +05:30; null if the event does not occur that civil day), `masa {name, adhika, nija, kshaya}`, `paksha`, `samvatsara`, `ayana`, `ritu`, `moonSign` (list of intervals), and interval lists `tithi[]`, `nakshatra[]`, `yoga[]`, `karana[]` each `{name, start, end}` as absolute timestamps so after-midnight ends are exact. Muhurta fields are `{start,end}` lists (Varjyam and Durmuhurtham may have several). `festivalIds[]`, `holiday {type, name}`.

Parsing is strict: missing mandatory field, non-consecutive date, non-contiguous interval chain or unknown enum throws `DatasetException`; UI shows a Telugu error screen and never substitutes values.

## 3. Data pipeline (development time)
1. Library: evaluate and choose by licence.
   - cosinekitty/astronomy (MIT): sun/moon positions, rise/set. Selected as the ephemeris core.
   - VedAstro: check licence of code and data before any use; reference only unless clearly permissive.
   - nityapanchangam.com, Prokerala, drikpanchang.com, telugucalendar.org: terms generally restrict scraping, storage or redistribution. Used only for manual spot comparison, never copied, never bundled.
2. `tools/generate.py`: computes sidereal Sun and Moon longitude (Lahiri), tithi (12° of elongation), nakshatra (13°20′), yoga (sum of longitudes / 13°20′), karana (6°), exact transition instants via bisection to 1 s, sunrise/sunset/moonrise/moonset for Hyderabad with a documented refraction/limb convention, Amanta masa from new-moon to new-moon with Sankranti rule for Adhika/Kshaya, Samvatsara change at Ugadi, muhurta windows by documented formulas (eighths of the day for Rahu/Yama/Gulika; Durmuhurtham, Varjyam, Amrita from nakshatra tables).
3. `tools/festival_rules.yaml`: each festival has an explicit rule (e.g. "Tithi prevailing at sunrise", "at Aparahna", "at Pradosha"), source note and `review_status`.
4. `tools/validate.py`: structural checks; continuity checks; cross-checks against an independent computation (second ephemeris/implementation) with tolerance report; a manual reference sheet of dates checked by a human against printed or licensed Panchangams, recorded in `validation/reference_checks.csv`.
5. `tools/release_gate.py`: fails unless `metadata.json` marks every group `verified`.
Generator output is deterministic; metadata records library versions, commit and checksum.

## 4. UI/UX
Palette: Maroon #812E2D (header, primary), Ivory #FBF7EE (surface), Gold #C49A50 (hairline dividers, Pournami ring), Ink #24231F (text), Leaf #466B50 (Pournami/positive, Ekadashi dot), Vermilion #C94B32 (Sundays, holidays, Amavasya filled dot).
Type: Noto Sans Telugu; date numerals ExtraBold 20 to 24 sp; headings Bold; tithi labels Medium 10 to 11 sp with `maxLines:1` and scaled fallback to a symbol-only mode when the cell is too narrow.
Marker system (one legend, always the same):
- Sunday: vermilion numeral
- Government holiday: vermilion numeral plus underline bar
- Festival: small maroon diamond below numeral
- Pournami: gold ring around numeral
- Amavasya: solid ink disc behind numeral (inverted)
No card chrome; rows separated by 0.5 dp gold-tinted hairlines.

Screens:
- Calendar: maroon-text-on-ivory header with month/year (tap opens compact picker sheet), lunar month and Samvatsaram line, weekday strip, PageView grid (6 rows), detail panel below (draggable sheet, collapsed shows tithi, nakshatra, festival, sunrise/sunset), jump-to-today control.
- Today: large date numeral, vara, full Panchangam list grouped (Panchangam, Timings, Auspicious, Inauspicious), daylight timeline, share button.
- Festivals: search field, month chips, upcoming countdown header, list with illustration thumbnail, type label, date; detail page with description and significance.

Timeline painter: x-axis from sunrise to next sunrise (the Panchangam day) with the sunrise to sunset daylight span highlighted; lanes packed greedily by interval overlap; midnight tick labelled; Sun and Moon glyphs positioned from actual rise/set instants.

Illustrations: original flat vector motifs (kolam, diya, kite, bonam pot, flower stack for Bathukamma, mango leaves, etc.) drawn in the palette, exported as small WebP or rendered with CustomPainter. Authored in-project; licence file states original work.

## 5. Splash (1800 ms, one AnimationController)
- 0 to 250 ms: ivory ground, solid maroon "TELUGU" with "CALENDAR 2027" in gold below.
- 250 to 750 ms: "తెలుగు" falls from above with Curves.easeInQuad (gravity-like), slight motion blur via stretched ghost.
- 750 ms: impact. `HapticFeedback.lightImpact()` once. English word is pre-tessellated into about 40 triangles/shards (path clipped by a Delaunay-like fixed grid), shards fly out with randomised seeded velocity, rotate, fade by 1250 ms. About 24 gold dust particles. Telugu word does a 2 percent squash and settles.
- 1100 to 1500 ms: "క్యాలెండర్ 2027" fades and slides in beside the Telugu word.
- 1500 to 1800 ms: shared-element transition to the calendar header title.
Repeat launches: 400 ms fade. Reduced motion: 250 ms cross-fade, no haptic, no particles. First-launch flag is a single boolean in a local file (the only persisted state; not user data).

## 6. Share
`RepaintBoundary` of a dedicated off-screen share card at 1080 px wide, `toImage`, PNG to temp dir, `share_plus`. No INTERNET permission.

## 7. Testing strategy
Unit: dataset integrity, date arithmetic, lane packing, nearest-date clamp, parsing failures. Golden/widget: grid at 320, 360, 411, 600, 900 dp and text scale 1.0/1.3/2.0; Telugu glyph rendering with the bundled font (golden plus a conjunct glyph test list). Integration: splash with and without reduced motion; navigation Dec 2026 to Jan 2028. Device: install release APK on API 24 low-RAM emulator and a mid-range profile, airplane mode on, run integration suite, capture screenshots.

## 8. Risks
- Panchangam correctness is the main risk. Mitigated by independent cross-check, human reference checks and the release gate.
- Sunrise-based rules for ambiguous festivals (Ugadi, Sankranti punyakalam, Vinayaka Chavithi, Deepavali) need scholar sign-off.
- Muhurta tables (Varjyam, Amrita, Durmuhurtham) must be sourced from a citable classical rule; if no citable rule is accepted, those fields stay absent and release stays blocked.
