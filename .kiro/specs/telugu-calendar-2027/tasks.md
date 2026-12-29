# Tasks: తెలుగు క్యాలెండర్ 2027

Each phase is independently verifiable. A phase is done only when its exit check passes.

## Phase 0: Environment
- [ ] 0.1 Install Flutter stable, JDK 17, Android SDK (platform 34, build-tools), create low-end (API 24, 1 GB) and mid-range (API 33, 4 GB) emulators, Python 3.11+.
- [ ] 0.2 `flutter doctor` clean; `python --version` works.
Exit: `flutter doctor -v` shows no errors for Android toolchain.

## Phase 1: Visual prototype (design approval gate)
- [ ] 1.1 Scaffold Flutter project, bundle Noto Sans Telugu weights and OFL licence, theme from palette.
- [ ] 1.2 Splash animation (CustomPainter) with reduced-motion and repeat-launch variants.
- [ ] 1.3 Calendar, Today, Festivals screens using clearly labelled **sample placeholder data** (marked "నమూనా" on screen, never shipped).
- [ ] 1.4 Original festival illustrations (first set of 8).
- [ ] 1.5 Screenshots at 360x800, 411x891, 800x1280.
Exit: user approves prototype screenshots and splash recording. No real Panchangam claims made.

## Phase 2: Data pipeline (release-critical)
- [ ] 2.1 Licence review memo for the six listed sources (`docs/source_evaluation.md`).
- [ ] 2.2 Generator: ephemeris, Lahiri, tithi/nakshatra/yoga/karana transitions, rise/set, masa, samvatsara.
- [ ] 2.3 Muhurta rules documented with citations and implemented.
- [ ] 2.4 Festival rules YAML and festival date derivation.
- [ ] 2.5 JSON schema, monthly asset emission, metadata.json.
- [ ] 2.6 Independent cross-check script and human reference-check sheet.
- [ ] 2.7 Traditional-scholar review of ambiguous rules recorded.
- [ ] 2.8 Release gate script.
Exit: `release_gate.py` passes; 427 dates; all groups `verified`.

## Phase 3: App core
- [ ] 3.1 Models, strict parsing, repositories with lazy month loading.
- [ ] 3.2 Clock injection, nearest-date clamp, today navigation.
- [ ] 3.3 Unit tests: 427 dates, weekdays, boundaries, malformed data, transition continuity, past-midnight events.
Exit: unit tests green.

## Phase 4: Features
- [ ] 4.1 Monthly calendar, picker, jump-to-today, detail panel.
- [ ] 4.2 Today screen, full Panchangam list, timeline painter with lanes, Sun/Moon visual.
- [ ] 4.3 Festival browser, search aliases, filter, countdown, detail.
- [ ] 4.4 Share-as-image.
- [ ] 4.5 Accessibility semantics, text scaling.
Exit: widget and golden tests green at all breakpoints.

## Phase 5: Splash integration and polish
- [ ] 5.1 Wire splash to real launch flow, first-launch flag.
- [ ] 5.2 Manual screenshot review; fix spacing, clipping, inconsistencies.

## Phase 6: Release verification
- [ ] 6.1 Remove INTERNET permission check in CI script.
- [ ] 6.2 Release APK build, size check.
- [ ] 6.3 Install and run on low-end and mid-range emulators and one physical device, airplane mode on.
- [ ] 6.4 Final screenshots of three screens.
- [ ] 6.5 Docs: BUILD.md, INSTALL.md, LICENSES/ATTRIBUTION.md.
Exit: all tests and offline device tests pass. Only then mark complete.
