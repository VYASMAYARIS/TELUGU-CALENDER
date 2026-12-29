# Telugu Proofreading Findings — తెలుగు క్యాలెండర్ 2027

Scope reviewed (read-only):
- `assets/data/festivals.json` — every entry's `te`, `en`, `desc`, `sig` (72 entries: festivals, regional, observances, monthly, and government `holiday` entries). `desc`/`sig` are null/empty on `holiday`-type entries by design — not flagged.
- Telugu strings in `lib/`: `lib/core/telugu.dart` (all Panchangam term tables and labels), `lib/main.dart`, `lib/presentation/splash/splash_screen.dart`, `lib/presentation/theme/palette.dart`.
- Cross-check only (not edited): `tools/panchang/rules.py` term tables (`MASA_TE`, `TITHI_TE`, `RASHI_TE`, `VARA_TE`, `KALA_TE`) and generated `ruleText` strings.

Overall the Telugu is clean: no broken conjuncts or stray/zero-width matras were found, the Panchangam term tables (tithi, nakshatra, yoga, masa, ritu, samvatsara, vara, rashi, paksha, ayana) are spelled correctly, and `desc`/`sig` prose contains no outright misspellings. The findings below are consistency and style issues plus a short list of items needing a native speaker's confirmation.

## Issue table

| # | Severity | Location | Current Telugu | Problem | Suggested correction |
|---|----------|----------|----------------|---------|----------------------|
| 1 | warning | `festivals.json` → id `maharnavami`, field `te` (also `en` = "Maharnavami") | మహర్నవమి | The ninth day of Dasara is normally written మహానవమి (Maha Navami). This entry's own Telugu alias list contains మహానవమి, so the display name is internally inconsistent. మహర్నవమి implies a visarga sandhi (మహః+నవమి) that is not the standard form. | మహానవమి (and align `en` to "Maha Navami"), unless the "Mahar-" regional form is intentional — see Unsure list. |
| 2 | warning | `festivals.json` → id `engili_pula_bathukamma`, field `te` | ఎంగిలిపూల బతుకమ్మ | Spacing is inconsistent with the rest of the dataset: the `ruleText` of `bathukamma` and the aliases write it as two words "ఎంగిలి పూల బతుకమ్మ". | Standardize to one spelling — recommend ఎంగిలిపూల బతుకమ్మ or ఎంగిలి పూల బతుకమ్మ used everywhere. |
| 3 | warning | `festivals.json` → id `dhanurmasam`, `ruleText` (generated from `tools/panchang/rules.py` `RASHI_TE`) | ...ధనుస్ రాశిలో... | The rashi name appears as ధనుస్ here but the UI Panchangam display (`lib/core/telugu.dart` `rashi`) uses ధనుస్సు. A user can see both forms. | Use the same form in both places — the Telugu rashi name is normally ధనుస్సు. (Fix is in `rules.py`, which is out of edit scope — flag only.) |
| 4 | info | `festivals.json` → `desc` of `navaratri_arambham` and `nagula_chavithi` | ...ఆశ్వయుజ శుద్ధ పాడ్యమి... / ...కార్తీక శుద్ధ చవితి... | These use శుద్ధ for the bright fortnight, while the paksha label (`telugu.dart` `paksha`) and all `ruleText` use శుక్ల. Both are valid traditional Telugu; only the mixed usage is a consistency nit. | Optionally standardize on శుక్ల (or keep శుద్ధ deliberately) across prose. |
| 5 | info | `festivals.json` → `sig` of `holi` | ...వసంత రుతువు... | Spelled రుతువు (ర+ు), whereas `lib/core/telugu.dart` `rituFull` renders ఋతువు (vocalic ఋ). Both spellings are accepted in modern Telugu; only inconsistent across the app. | Pick one spelling (ఋతువు or రుతువు) and use it consistently. |
| 6 | info | `festivals.json` → id `akshaya_tritiya`, field `te` | అక్షయ తృతీయ | Uses the Sanskrit తృతీయ while the app's tithi term and this entry's own `ruleText` use తదియ (వైశాఖ శుక్ల తదియ). Likely a deliberate proper-name choice, noted for awareness. | No change required; keep తృతీయ if intended as the festival's formal name. |
| 7 | info | `festivals.json` → `sig` of `bhogi` and `dhanurmasam` | ...శ్రీ రంగనాథుని... | The deity name is commonly written as one word శ్రీరంగనాథుని. Two-word form is acceptable. | Optionally శ్రీరంగనాథుని for consistency. |

## Terms needing a native Telugu speaker's confirmation (not asserted as wrong)

These are spelling variants where regional/traditional Telugu Panchangams differ; a native speaker should confirm the project's preferred form.

- `lib/core/telugu.dart`, `karana()` / `_movableKarana` list — **తైతుల**. The 4th movable karana is "Taitila"; many Telugu sources write తైతిల. Confirm తైతుల vs తైతిల.
- `lib/core/telugu.dart`, `karana()` fixed-karana branch — **నాగవం** (returned for k == 59). The last karana is "Naga"; Telugu forms vary between నాగవ and నాగవం. Confirm.
- `festivals.json` → id `vinayaka_chavithi`, `sig` — **శమంతకమణి**. The Puranic jewel is Syamantaka; some Telugu texts write స్యమంతక / స్యమంతకమణి. Confirm the preferred spelling.
- `festivals.json` → id `maharnavami` — the **మహర్నవమి** form (see issue #1): confirm whether this is an intentional regional spelling or should be మహానవమి.
- `lib/core/telugu.dart`, `nakshatra` list — **అనూరాధ** (17th). Both అనూరాధ and అనురాధ are in use; confirm the house style.

## Counts by severity

- error: 0
- warning: 3 (issues #1–#3)
- info: 4 (issues #4–#7)
- unsure (needs native confirmation): 5 items

## Required human confirmation

This report is advisory and read-only. No `.json`, `.dart`, `.py`, `.csv`, `tasks.md`, or report/validation file was edited, no generator or release gate was run, and the `telugu_proofreading` validation group was **not** marked verified. A native Telugu speaker must review and confirm these findings (especially the "Unsure" items) before the `telugu_proofreading` gate is marked verified — that remains a human decision.
