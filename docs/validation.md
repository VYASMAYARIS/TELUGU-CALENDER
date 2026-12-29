# Validating the Panchangam dataset

The bundled data in `assets/data/` is produced by `tools/panchang/generate.py`.
This page explains how to check it before a release. All commands run from the
repository root in PowerShell.

```powershell
$py = "tools\.venv\Scripts\python.exe"
& $py tools/validate/validate.py     # structure and rule checks, ~1 s
& $py tools/validate/crosscheck.py   # independent astronomy check, ~10 s
& $py tools/release_gate.py          # runs both, then applies the release rules
& $py tools/release_gate.py --no-run # release rules only, using statuses already in metadata.json
```

Each script exits non-zero on failure. The two validators rewrite their own
section of `validation/report.md` and their groups in the `"validation"` key of
`assets/data/metadata.json`. They touch nothing else. `generate.py` keeps the
existing `"validation"` key when it regenerates the data.

Requirements: the venv in `tools/.venv` (Skyfield 1.53, fonttools, numpy) and the
JPL kernel `tools/cache/de421.bsp`. Nothing is downloaded at run time. Both
`tools/.venv/` and `tools/cache/` are git-ignored.

## What `validate.py` checks

- 427 unique consecutive dates 2026-12-01..2028-01-31 in 14 month files; month keys match.
- `vara` equals the weekday (Sunday = 0); sunrise before sunset, both on the civil date;
  moonrise/moonset (when not null) on the civil date.
- Tithi, nakshatra, yoga, karana and rashi lists: contiguous, index steps +1 (mod 30/27/27/60/12),
  first span contains sunrise, last span contains the next sunrise and equals the next day's first span,
  and a span that appears on two days has the same end on both.
- Paksha agrees with the tithi at sunrise. Masa changes exactly when an Amavasya ended since the
  previous sunrise, by one step. Adhika masa is reported (none in the current range).
- Samvatsara is 39 (Parabhava) before 2027-04-07 and 40 (Plavanga) from that date.
- Rahu, Yamaganda, Gulika are the documented 1/8 segment of daylight (±1 min); durmuhurtham count
  and position per weekday; Abhijit is the 8th day muhurta and null on Wednesdays; Brahma muhurtham
  is the 14th night muhurta; Varjyam/Amrita windows are 4/60 of the containing nakshatra (±1 min).
- Festival ids in the day files match `dates` in `festivals.json`; holidays in the day files match
  `tools/panchang/sources/holidays.json`.
- Government orders: every holiday with `"check": true` is compared with the computed festival date.
  Known, tradition-dependent differences (currently TG Krishnashtami 2027-08-26 vs computed 2027-08-24,
  which equals the AP order) are reported for traditional review and do not fail the check.
- Every character of every catalogue and holiday string is present in
  `assets/fonts/NotoSansTelugu-Regular.ttf` or `NotoSansLatin-Regular.ttf`.
- `metadata.json` checksums equal the SHA-256 of each file's UTF-8 text; coverage block matches.
- `validation/reference_checks.csv` has the expected header and valid outcomes.

## What `crosscheck.py` checks

A second implementation that does not import astronomy-engine or `tools/panchang/astro.py`:

- Ephemeris: Skyfield + JPL DE421, geocentric apparent longitudes on the true ecliptic of date.
- Rise/set with the same convention as the generator: upper limb, standard refraction
  (Sun centre −50′, Moon centre −34′ − semidiameter), sea level, 17.3850 N 78.4867 E.
- Every tithi, karana, nakshatra, yoga and rashi boundary, matched one to one.
  Tolerances: rise/set 2 min, tithi/karana 2 min, nakshatra/yoga/rashi 3 min.
- Element at sunrise, paksha, ayana, masa and masaKind, recomputed independently.
- Boundary-sensitive days: any transition within 3 min of sunrise, listed for human review.
- Ayanamsa as a separate layer: Lahiri re-implemented from its definition (23°15′00.658″ true at
  1956-03-21 0h TT, IAE 1989) and tested against published values, including 23°51′11″ true
  (tolerance 3″) and 23°51′25.5″ mean (tolerance 2″) for 2000-01-01.
  The report also estimates the dataset's ayanamsa difference from the nakshatra and yoga boundaries.

## Release gate

`tools/release_gate.py` blocks the release unless:

1. both validators exit 0;
2. every group in `metadata["validation"]` has status `verified`;
3. every festival-type catalogue entry has `te`, `en`, `desc` and `sig` text
   (holiday-type entries need only `te`/`en`; their null `desc`/`sig` is by design);
4. none of the restricted domains (docs/source_evaluation.md §8) appears in
   `tools/panchang/*.py`, `tools/panchang/sources/*.json`, `assets/data/months/*.json`,
   `festivals.json` or `metadata.json` (except the "not used as data sources" note).

It prints the blockers in Telugu and English.

## Statuses and human sign-off

Scripts write only `automated_pass`, `automated_fail` or `pending`. They never write `verified`.

| group | written by | how it becomes `verified` |
|---|---|---|
| `structure` | validate.py | reviewer reads the report section and signs off |
| `government_orders` | validate.py | reviewer confirms the order dates against the printed G.O.s |
| `astronomy_crosscheck` | crosscheck.py | reviewer reads the deltas and boundary-sensitive days |
| `ayanamsa` | crosscheck.py | reviewer confirms the cited figures against a printed IAE |
| `manual_reference_checks` | validate.py (`pending`) | rows in `validation/reference_checks.csv` completed |
| `traditional_review` | validate.py (`pending`) | a scholar reviews festivals marked `needsReview` and the known differences |
| `telugu_proofreading` | validate.py (`pending`) | a Telugu proofreader reviews all catalogue text |

To sign off a group, edit `assets/data/metadata.json` by hand and set, inside that group:

```json
"status": "verified",
"verifiedBy": "<name>",
"verifiedOn": "<YYYY-MM-DD>",
"verifiedFingerprint": "<the group's current dataFingerprint>",
"verifierNotes": "<what was checked>"
```

On later runs a validator keeps `verified` only if its automated result still passes and the
data fingerprint (a hash of the published checksums) is unchanged. If the data is regenerated or
the check fails, the status falls back to the automated value and the old sign-off is kept under
`previousHumanStatus`.

## Manual reference checks

`validation/reference_checks.csv` columns:
`date,quantity,source_consulted,consulted_on,outcome,delta_minutes,checked_by,notes`.

A person compares a value in a browser or a printed Panchangam and records only the outcome
(`match`, `differs`, `not_listed`) and, for times, the signed delta in minutes (dataset − source).
Do not copy the third party's values into the sheet, and never fetch those sites from code
(docs/source_evaluation.md §8). The generator never reads this file.
