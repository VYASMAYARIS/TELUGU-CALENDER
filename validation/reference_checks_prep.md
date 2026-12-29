# Reference Checks — Human Reviewer Worksheet

Prepared for the human verifier of the offline Telugu Panchangam project.
This worksheet extracts, for each row in `validation/reference_checks.csv`, exactly what **our generated dataset** says
(`assets/data/months/*.json` and `assets/data/festivals.json`). The reviewer compares each value against their own
authoritative Panchangam / ephemeris source and fills the blank fields.

**This file is the only artifact produced. No code, data, CSV, or report was modified.**
No external websites were consulted; all values below are read straight from our dataset.

## How to read this worksheet
- All times are **IST wall clock**, rounded to the nearest minute, as stored in the dataset.
- Dataset location / conventions (from `assets/data/metadata.json`):
  - **Location:** Hyderabad, Telangana — lat 17.385, lon 78.4867, height 0 m, TZ Asia/Kolkata (+05:30).
  - **Rise/set:** upper limb with standard refraction, sea-level observer.
  - **Time precision:** rounded to nearest minute; **a rise/set in the final 30 s of a day is kept at 23:59 of that day rather than crossing midnight.**
  - **Panchangam day:** sunrise to next sunrise; tithi/nakshatra/yoga/karana lists contain every element that overlaps that window, with absolute start & end times.
  - **Ayanamsa:** Lahiri (Chitra-paksha); ephemeris astronomy-engine (geocentric apparent, true ecliptic of date).
  - **Lunar calendar:** Amanta (month ends at Amavasya).
- **Index base:** the numeric indices stored in the JSON are **0-based**. Name labels below use the standard orders:
  - Tithi 0–29: Shukla Pratipada(0)…Purnima(14), Krishna Pratipada(15)…Chaturdashi(28), Amavasya(29).
  - Nakshatra 0–26: Ashwini(0), Bharani(1), …, Shravana(21), Dhanishta(22), …, Revati(26).
  - Yoga 0–26: Vishkambha(0), …, Vyatipata(16), Variyan(17), …
  - Masa 0–11: Chaitra(0), Vaishakha(1), Jyeshtha(2), Ashadha(3), Shravana(4), Bhadrapada(5), Ashwayuja(6), Kartika(7), Margashira(8), Pushya(9), Magha(10), Phalguni(11).
  - Paksha: Shukla(0), Krishna(1). Ayana: Uttarayana(0), Dakshinayana(1).
  - Samvatsara 0-based over the 60-year cycle (Prabhava=0 … Parabhava=39, Plavanga=40, Kilaka=41 …).
  - These name mappings are a reading aid; the reviewer should verify against the raw index + time shown per row.

> **NOTE ON ROW COUNT:** the task brief mentions 12 rows, but `reference_checks.csv` currently contains **14 data rows**. All 14 are worked below.

> **STALE CSV NOTE FLAGGED (for the lead):** row `2027-04-12, moonset`. See Row 12 — the note text is out of date and should be updated.

---

## Row 1 — 2027-04-07 · festival_date: ugadi
**CSV note:** Ugadi / Chaitra Shukla Pratipada at sunrise; also confirm samvatsara Plavanga starts this day.

**Our dataset shows:**
- `festivals.json` id `ugadi` → **date: 2027-04-07**; region TG, AP. ruleText: "చైత్ర శుక్ల పాడ్యమి సూర్యోదయ సమయానికి ఉన్న రోజు" (Chaitra Shukla Pratipada present at sunrise).
- Day `2027-04-07` (`months/2027-04.json`): sunrise **06:06**, masa **0 = Chaitra**, paksha **0 = Shukla**.
- Tithi at sunrise: **index 0 = Shukla Pratipada**, active `2027-04-07T05:21 → 2027-04-08T04:29` (so Pratipada is running at the 06:06 sunrise — rule satisfied).
- Samvatsara: value **40 = Plavanga**. It flips on this very day: `2027-04-06` = 39 (Parabhava/Vishvavasu), `2027-04-07` = 40 (Plavanga). Confirms samvatsara Plavanga starts on Ugadi.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 2 — 2027-04-07 · tithi_end
**CSV note:** Pratipada end (dataset 2027-04-08 04:29 IST). Record signed delta in minutes, not the source's time.

**Our dataset shows:**
- Day `2027-04-07`: tithi **index 0 = Shukla Pratipada**, start `2027-04-07T05:21`, **end `2027-04-08T04:29` IST**.
- The following tithi (Dwitiya, index 1) begins `2027-04-08T04:29`. Matches the note's stated value.
- Reviewer: record **signed delta = (our end) − (source end)** in minutes.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 3 — 2027-01-15 · festival_date: makara_sankranti
**CSV note:** Makara Sankranti date and Sankramana falling before sunset rule (TG/AP orders: 15-01-2027).

**Our dataset shows:**
- `festivals.json` id `makara_sankranti` → **dates: 2027-01-15, 2028-01-15**; region TG, AP. ruleText: "సూర్యుడు మకర రాశిలో ప్రవేశించే సంక్రమణం రోజు (సంక్రమణం సూర్యాస్తమయం తర్వాత అయితే మరుసటి రోజు)" (Sankramana day; if the Sankramana is after sunset, next day).
- Day `2027-01-15`: sunrise **06:49**, sunset **18:01**.
- **Ayana flips to Uttarayana (0) on this day:** `2027-01-14` = ayana 1 (Dakshinayana) → `2027-01-15` = ayana 0 (Uttarayana). Per conventions, Uttarayana begins at Makara Sankranti, so this is consistent with the Sankramana being attributed to the 15th (i.e. falling before sunset).
- **Limitation:** the per-day JSON does **not** store the exact solar Sankramana timestamp. The `rashi` array in each day is the **moon's** rashi (chandra rashi), not the sun's. So the exact "Sankramana before sunset" clock time cannot be read from our data; the reviewer can confirm only the attributed date (2027-01-15) and the Uttarayana boundary.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 4 — 2027-01-15 · sunrise
**CSV note:** Hyderabad sunrise/sunset; note the source's location and rise convention (upper limb + refraction).

**Our dataset shows:**
- Day `2027-01-15` (`months/2027-01.json`): **sunrise 06:49**, sunset **18:01** IST.
- Convention: upper limb + standard refraction, sea-level, Hyderabad (lat 17.385, lon 78.4867).
- Reviewer: match the source's location & rise convention before computing delta; record **signed delta_minutes = (our sunrise) − (source sunrise)**.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 5 — 2027-03-06 · festival_date: maha_shivaratri
**CSV note:** Magha Krishna Chaturdashi at nishita (dataset 06-03-2027).

**Our dataset shows:**
- `festivals.json` id `maha_shivaratri` → **date: 2027-03-06**; region TG, AP. ruleText: "మాఘ బహుళ చతుర్దశి నిశీథ (అర్ధరాత్రి) కాలంలో ఉన్న రోజు" (Magha Krishna Chaturdashi present at nishita/midnight).
- Day `2027-03-06`: sunrise **06:31**, masa **10 = Magha**, paksha **1 = Krishna**.
- Tithi: index **27 = Krishna Trayodashi** active `2027-03-05T09:54 → 2027-03-06T12:04`; then index **28 = Krishna Chaturdashi** active `2027-03-06T12:04 → 2027-03-07T13:47`.
- At **nishita (midnight of 06→07 Mar)**, Chaturdashi (28) is active (it runs from 12:04 on the 6th into the 7th). Rule satisfied → date 2027-03-06.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 6 — 2027-09-04 · festival_date: vinayaka_chavithi
**CSV note:** Bhadrapada Shukla Chaturthi at madhyahna (dataset 04-09-2027).

**Our dataset shows:**
- `festivals.json` id `vinayaka_chavithi` → **date: 2027-09-04**; region TG, AP. ruleText: "భాద్రపద శుక్ల చవితి మధ్యాహ్న కాలంలో ఉన్న రోజు" (Bhadrapada Shukla Chaturthi present at madhyahna).
- Day `2027-09-04`: sunrise **06:03**, masa **5 = Bhadrapada**, paksha **0 = Shukla**.
- Tithi: index **3 = Shukla Chaturthi** active `2027-09-03T14:19 → 2027-09-04T12:26`; then index 4 (Panchami) from 12:26.
- **Madhyahna** (midday segment around ~11:00–13:30) falls while Chaturthi (3) is active (until 12:26). Rule satisfied → date 2027-09-04.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 7 — 2027-10-29 · festival_date: deepavali
**CSV note:** Amavasya at pradosha; also compare Amavasya end (dataset 2027-10-29 19:06 IST) as a signed delta.

**Our dataset shows:**
- `festivals.json` id `deepavali` → **date: 2027-10-29**; region TG, AP. ruleText: "ఆశ్వయుజ అమావాస్య ప్రదోష కాలంలో ఉన్న రోజు" (Ashwayuja Amavasya present at pradosha).
- Day `2027-10-29`: sunrise **06:13**, sunset **17:46**, masa **6 = Ashwayuja**, paksha **1 = Krishna**.
- Tithi: index **29 = Amavasya** active `2027-10-28T20:48 → 2027-10-29T19:06`; then index 0 (next Shukla Pratipada) from 19:06.
- **Pradosha** (roughly the ~2 h after sunset 17:46, i.e. ~17:46–19:40) overlaps Amavasya, which ends **19:06**. Rule satisfied → date 2027-10-29.
- **Amavasya end to compare:** `2027-10-29T19:06` IST. Reviewer: record **signed delta_minutes = (our 19:06) − (source Amavasya end)**.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 8 — 2027-09-13 · nakshatra_end (BOUNDARY-SENSITIVE)
**CSV note:** Shravana→Dhanishta about 1–2 min after sunrise (Skyfield +82 s). Check nakshatra-at-sunrise and the end time delta.

**Our dataset shows (`months/2027-09.json`, day 2027-09-13):**
- **Sunrise: 06:04.**
- Nakshatra list for the panchangam day:
  - index **21 = Shravana**, active `2027-09-12T02:59 → 2027-09-13T06:05`
  - index **22 = Dhanishta**, active `2027-09-13T06:05 → 2027-09-14T08:59`
- **Element active at sunrise:** **Shravana (21)** — sunrise 06:04 falls just before the transition.
- **Transition time:** `2027-09-13T06:05` (Shravana→Dhanishta).
- **Offset from sunrise:** transition is **+1 min after sunrise** (06:05 − 06:04). CSV note cites external Skyfield ≈ +82 s; our minute-rounded value is +1 min. Reviewer: compare which nakshatra the source shows at sunrise and the signed end-time delta.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 9 — 2027-07-27 · nakshatra_end (BOUNDARY-SENSITIVE)
**CSV note:** Ashwini→Bharani about 24 s before sunrise. Check which nakshatra the source shows at sunrise.

**Our dataset shows (`months/2027-07.json`, day 2027-07-27):**
- **Sunrise: 05:54.**
- Nakshatra list for the panchangam day begins with:
  - index **1 = Bharani**, active `2027-07-27T05:53 → 2027-07-28T05:48`
  - index **2 = Krittika**, active `2027-07-28T05:48 → 2027-07-29T04:58`
- The previous nakshatra **Ashwini (0)** ended at `2027-07-27T05:53`, i.e. **1 min before sunrise**, so Ashwini is **not** listed in this day's window (it does not overlap sunrise→next-sunrise).
- **Element active at sunrise:** **Bharani (1)** — the Ashwini→Bharani transition (05:53) is **−1 min (before sunrise 05:54)**. CSV note cites external ≈ 24 s before sunrise; our minute-rounded transition is 1 min before. Reviewer: confirm the source shows **Bharani** at sunrise (not Ashwini).

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 10 — 2027-02-13 · tithi_end (AFTER-MIDNIGHT ATTRIBUTION)
**CSV note:** Saptami ends 2027-02-14 02:07 IST but belongs to the 13th Panchangam day (Ratha Saptami). Check the source attributes it the same way.

**Our dataset shows (`months/2027-02.json`):**
- Day `2027-02-13`: sunrise **06:44**, masa **10 = Magha**, paksha **0 = Shukla**.
- Tithi: index **6 = Shukla Saptami**, active `2027-02-13T03:00 → 2027-02-14T02:07`; then index 7 (Ashtami) from `2027-02-14T02:07`.
- The **13th's panchangam day** runs sunrise `2027-02-13T06:44` → next sunrise `2027-02-14T06:43`. The Saptami end `2027-02-14T02:07` is **after midnight but before the 14th's sunrise**, so it sits inside the 13th's window and is attributed to **2027-02-13**.
- `festivals.json` id `ratha_saptami` → **date: 2027-02-13**, consistent with this attribution.
- Reviewer: confirm the source attributes the Saptami end (02:07 on the 14th) to the **13th** Panchangam day the same way.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 11 — 2027-08-24 · festival_date: krishnashtami (KNOWN REGIONAL DIFFERENCE)
**CSV note:** Known difference: TG order 26-08, AP order and dataset 24-08. Record which date the consulted tradition gives.

**Our dataset shows:**
- `festivals.json` id `krishnashtami` → **date: 2027-08-24**; region TG, AP. ruleText: "శ్రావణ బహుళ అష్టమి నిశీథ (అర్ధరాత్రి) కాలంలో ఉన్న రోజు" (Shravana Krishna Ashtami present at nishita/midnight).
- Day `2027-08-24`: sunrise **06:01**, masa **4 = Shravana**, paksha **1 = Krishna**.
- Tithi: index **21 = Krishna Saptami** active `2027-08-23T20:53 → 2027-08-24T20:25`; then index **22 = Krishna Ashtami** active `2027-08-24T20:25 → 2027-08-25T19:20`.
- At **nishita (midnight of 24→25 Aug)**, Ashtami (22) is active → dataset date **2027-08-24**.
- Our dataset carries a **single date (24-08)** for this festival (no separate 26-08 entry for TG). Reviewer: record which date the consulted tradition gives (TG G.O. reportedly 26-08 vs. AP / dataset 24-08) and mark match/differs accordingly.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 12 — 2027-04-12 · moonset  ⚠️ STALE CSV NOTE — VALUE RE-READ FROM CURRENT DATA
**CSV note (OUTDATED):** "Moonset in the last minute before midnight (dataset rounds to 2027-04-13 00:00; 13th shows none). Check attribution."

**Actual current dataset value (`months/2027-04.json`, re-read now):**
- Day `2027-04-12`: **moonset = `2027-04-12T23:59`** (on the **12th**), moonrise 10:14, sunrise 06:03, sunset 18:31.
- Day `2027-04-13`: **moonset = (empty / none)**, moonrise 11:18.
- Day `2027-04-11` (context): moonset `2027-04-11T22:59`.

**Resolution of the stale note:**
- The note's claim that the dataset "**rounds to 2027-04-13 00:00**" is **no longer true** — the generator fix now keeps a set in the final 30 s of a day at **23:59 of that day** rather than crossing midnight (see the `timePrecision` convention in `metadata.json`). The moonset is now reported as **2027-04-12T23:59 on the 12th**.
- The note's secondary claim "13th shows none" is still factually true (the 13th has no moonset entry), but the primary claim about rounding to `2027-04-13 00:00` is stale.
- **ACTION FOR LEAD:** update the `notes` text of this CSV row to reflect that the 2027-04-12 moonset is now `2027-04-12T23:59` (kept on the 12th, not rounded to 00:00 on the 13th). *(I did not edit the CSV — read-only.)*
- Reviewer: verify the moonset time and that attributing it to the **12th** (not the 13th) matches the source convention.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 13 — 2027-09-29 · nakshatra_end (BOUNDARY-SENSITIVE)
**CSV note:** Purva Phalguni→Uttara Phalguni about 47 s after sunrise. Check nakshatra-at-sunrise.

**Our dataset shows (`months/2027-09.json`, day 2027-09-29):**
- **Sunrise: 06:06.**
- Nakshatra list for the panchangam day:
  - index **10 = Purva Phalguni**, active `2027-09-28T08:21 → 2027-09-29T06:07`
  - index **11 = Uttara Phalguni**, active `2027-09-29T06:07 → 2027-09-30T04:00`
  - index **12 = Hasta**, active `2027-09-30T04:00 → 2027-10-01T02:12`
- **Element active at sunrise:** **Purva Phalguni (10)** — sunrise 06:06 is just before the transition.
- **Transition time:** `2027-09-29T06:07` (Purva Phalguni→Uttara Phalguni), **+1 min after sunrise**. CSV note cites external ≈ +47 s; our minute-rounded value is +1 min. Reviewer: confirm the source shows Purva Phalguni at sunrise.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Row 14 — 2027-12-09 · yoga_end (BOUNDARY-SENSITIVE)
**CSV note:** Vyatipata→Variyan about 30 s after sunrise. Check yoga-at-sunrise.

**Our dataset shows (`months/2027-12.json`, day 2027-12-09):**
- **Sunrise: 06:34.**
- Yoga list for the panchangam day:
  - index **16 = Vyatipata**, active `2027-12-08T06:58 → 2027-12-09T06:35`
  - index **17 = Variyan**, active `2027-12-09T06:35 → 2027-12-10T05:36`
  - index **18 = Parigha**, active `2027-12-10T05:36 → 2027-12-11T04:00`
- **Element active at sunrise:** **Vyatipata (16)** — sunrise 06:34 is just before the transition.
- **Transition time:** `2027-12-09T06:35` (Vyatipata→Variyan), **+1 min after sunrise**. CSV note cites external ≈ +30 s; our minute-rounded value is +1 min. Reviewer: confirm the source shows Vyatipata as the yoga at sunrise.

| source_consulted | consulted_on | outcome (match/differs) | delta_minutes | checked_by |
|---|---|---|---|---|
|  |  |  |  |  |

---

## Summary of boundary-sensitive rows (quick reference)
| Row | Date | Quantity | Active at sunrise | Sunrise | Transition | Offset (dataset, rounded) | External note |
|---|---|---|---|---|---|---|---|
| 8 | 2027-09-13 | nakshatra | Shravana (21) | 06:04 | →Dhanishta (22) 06:05 | +1 min | Skyfield +82 s |
| 9 | 2027-07-27 | nakshatra | Bharani (1) | 05:54 | Ashwini→Bharani 05:53 | −1 min (before sunrise) | ≈24 s before sunrise |
| 13 | 2027-09-29 | nakshatra | Purva Phalguni (10) | 06:06 | →Uttara Phalguni (11) 06:07 | +1 min | ≈47 s after sunrise |
| 14 | 2027-12-09 | yoga | Vyatipata (16) | 06:34 | →Variyan (17) 06:35 | +1 min | ≈30 s after sunrise |

## Flags for the lead
1. **`reference_checks.csv` row count:** 14 data rows present; task brief said 12. All 14 worked above.
2. **Row 12 (2027-04-12 moonset) CSV note is STALE:** it says the dataset rounds to `2027-04-13 00:00`; the current data instead shows **`2027-04-12T23:59` on the 12th** (13th still has no moonset). The note text should be updated. No CSV edit was made here (read-only).
3. **Row 3 (Makara Sankranti) limitation:** the per-day JSON does not store the solar Sankramana timestamp; the `rashi` field is the moon's rashi. Only the festival date and the Uttarayana ayana flip (on 2027-01-15) can be read from our data.
