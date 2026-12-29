# Source Licence Review — తెలుగు క్యాలెండర్ 2027

**Task:** 2.1 (Phase 2, Data pipeline)
**Satisfies:** R8.2 (permissively licensed ephemeris), R8.3 (third-party sources used only within their licences; no API response stored where terms prohibit it)
**All pages retrieved:** 2026-12-29 (IST)
**Author:** data-pipeline licence review
**Status:** complete for the six listed sources; one gap recorded in §9

Every claim below links to the page it came from. Where a licence could not be
verified, that is stated rather than assumed. Quotations are limited to short
phrases; the substance is paraphrased.

---

## 1. Verdict summary

| # | Source | Licence / terms | Verdict |
|---|--------|-----------------|---------|
| 1 | [cosinekitty/astronomy](https://github.com/cosinekitty/astronomy) (Astronomy Engine) | [MIT](https://github.com/cosinekitty/astronomy/blob/master/LICENSE) | **USABLE AS CODE DEPENDENCY** |
| 2 | [VedAstro](https://github.com/VedAstro/VedAstro) | Own code [MIT](https://github.com/VedAstro/VedAstro/blob/master/LICENSE.md); engine depends on Swiss Ephemeris (copyleft-or-paid); site/API output restricted by [ToS](https://vedastro.org/TermsOfService.html) | **DO NOT USE** (see carve-out in §3) |
| 3 | [nityapanchangam.com](https://nityapanchangam.com) | [Terms of Service](https://nityapanchangam.com/terms), updated 2026-09-16 | **REFERENCE-ONLY SPOT CHECK** |
| 4 | [Prokerala](https://www.prokerala.com) | [Site ToS](https://www.prokerala.com/terms.htm) + [API ToS](https://api.prokerala.com/tos) | **REFERENCE-ONLY SPOT CHECK** |
| 5 | [drikpanchang.com](https://www.drikpanchang.com) | No readable site-wide terms page found; [app T&C](https://www.drikpanchang.com/contactus/privacy-policy/app/dp-apps-terms-and-conditions.html) asserts copyright and database rights | **REFERENCE-ONLY SPOT CHECK** |
| 6 | [telugucalendar.org](https://telugucalendar.org) | [Disclaimer and Terms of Use](https://telugucalendar.org/2020/disclaimer-terms.php) — liability disclaimer only, no reuse grant | **REFERENCE-ONLY SPOT CHECK** |

"REFERENCE-ONLY SPOT CHECK" throughout this memo means: a human may open the page
in a browser and compare a value by eye. No copying, no automated retrieval, no
storage of the retrieved values in the repository or in `assets/data/`, no
redistribution in the APK.

---

## 2. cosinekitty/astronomy (Astronomy Engine)

- **Licence URL:** https://github.com/cosinekitty/astronomy/blob/master/LICENSE
  (raw: https://raw.githubusercontent.com/cosinekitty/astronomy/master/LICENSE)
- **Licence:** MIT License. Copyright notice reads 2019–2025, Don Cross.
- **Package distribution:** published as `astronomy-engine` on PyPI with the
  licence recorded as MIT ([PyPI](https://pypi.org/project/astronomy-engine/)).
- **Retrieved:** 2026-12-29. Licence text confirmed verbatim from the raw file.
- **Verdict: USABLE AS CODE DEPENDENCY.**

### Does MIT permit bundling derived computed output in a commercial app?

Yes. The grant covers use, copying, modification, merging, publication,
distribution, sublicensing and selling of copies, subject to one condition only:
the copyright notice and permission notice must be included in copies or
substantial portions of the Software. There is no copyleft clause, no
non-commercial restriction, and no clause of any kind governing the *output* of
running the software. Computed sunrise times, tithi boundaries and nakshatra
transitions produced by `tools/generate.py` are therefore ours to bundle in
`assets/data/` and to ship in a paid or ad-free commercial APK.

Two practical consequences for this project:

1. The Flutter app does not link Astronomy Engine; only the development-time
   generator does. Strictly, the notice condition attaches to distribution of the
   Software, not of its output. We should still credit Astronomy Engine in
   `LICENSES/ATTRIBUTION.md` (task 6.5) and record the library version in
   `metadata.json` per R8.4 — that is the honest and conventional thing to do,
   and it costs nothing.
2. The MIT warranty disclaimer is absolute. Correctness of our dataset is our
   problem, not Don Cross's, which is exactly why R8.5 and design §3.4 exist.

### Accuracy note (fitness, not licensing)

The project README states the design target is accuracy within ±1 arcminute,
built on a truncated VSOP87 series verified against NOVAS C 3.1 and JPL Horizons
([README](https://github.com/cosinekitty/astronomy/blob/master/README.md)). The
Sun–Moon elongation changes at roughly 30 arcminutes per hour, so a 1-arcminute
position error maps to roughly 2 minutes of error on a tithi or nakshatra
boundary instant. That is comfortably inside normal tolerance for display, but it
is *not* negligible for a value whose only job is to decide which element prevails
at sunrise on a boundary day. The §3.4 cross-check must therefore report absolute
time differences, not just a pass/fail, and any transition falling within a few
minutes of sunrise should be flagged for human review.

---

## 3. VedAstro

VedAstro has to be assessed in three parts, because the licences genuinely differ.

### 3a. VedAstro's own source code

- **Licence URL:** https://github.com/VedAstro/VedAstro/blob/master/LICENSE.md
- **Licence:** MIT License. Copyright notice reads 2014–2022, VedAstro @ VedAstro.org.
  GitHub's licence endpoint reports SPDX `MIT` for the repository
  ([api.github.com/repos/VedAstro/VedAstro/license](https://api.github.com/repos/VedAstro/VedAstro/license)).
- **Retrieved:** 2026-12-29.

On its own this would be permissive. It is not the whole picture.

### 3b. The calculation engine underneath it — this is the blocker

`Library/Library.csproj` carries `<PackageReference Include="SwissEphNet" Version="2.8.0.2" />`
([Library.csproj](https://github.com/VedAstro/VedAstro/blob/master/Library/Library.csproj)),
and the repository's own topics list `swiss-ephemeris` and `swisseph`. VedAstro's
public API page describes the service as powered by Swiss Ephemeris
([API.html](https://vedastro.org/API.html)).

SwissEphNet is a .NET port of Swiss Ephemeris and ships Astrodienst's licence
text, not an MIT grant
([SwissEphNet LICENSE](https://github.com/ygrenier/SwissEphNet/blob/master/LICENSE)).
That text sets out the dual-licensing model: the developer must choose either the
GNU copyleft licence or the paid Swiss Ephemeris Professional License, and if they
choose the copyleft option they take on the obligation to place their whole
software project under that licence or a compatible one. Current upstream Swiss
Ephemeris states the same model with AGPL as the copyleft arm
([aloistr/swisseph LICENSE](https://github.com/aloistr/swisseph/blob/master/LICENSE),
[Astrodienst licensing page](https://www.astro.com/swisseph/swephinfo_e.htm)).

VedAstro cannot relicense Astrodienst's code under MIT, so the MIT file in the
VedAstro repository governs VedAstro's own files only. Taking VedAstro as a
dependency means taking Swiss Ephemeris as a dependency, which means either
publishing this project under AGPL or buying the Professional Edition
(CHF 700 for six years per the Astrodienst page). Neither is wanted here, and
R8.2 asks for a *permissively* licensed ephemeris, which this is not.

### 3c. VedAstro's hosted data and API responses

- **Terms URL:** https://vedastro.org/TermsOfService.html
- **No last-updated date is stated on the page.** Retrieved 2026-12-29.
- Section 2 ("Use License") grants permission to temporarily download one copy of
  the materials for personal, non-commercial transitory viewing only, and then
  expressly withholds the rights to modify or copy the materials, to use them for
  any commercial purpose or public display, and to mirror them on another server.

That rules out every use this project would have for VedAstro's hosted output.
Bundling their values into `assets/data/` would be copying, commercial use, public
display and mirroring at once.

### Verdict

**DO NOT USE.** Not as a code dependency (3b), and not as a data source (3c).

**Narrow carve-out, for the record:** VedAstro's own `Library/Logic/Calculate`
files are MIT and may legitimately be *read* as an algorithm reference — for
example to compare our masa or Adhika-masa rule against a published open
implementation. Reading MIT-licensed code is unrestricted. What we must not do is
copy those files into `tools/`, because MIT permits that but the Swiss Ephemeris
calls they contain do not travel with an MIT grant. If anyone wants to use
VedAstro this way, the rule is: read for understanding, write our own code from
the documented classical rule, cite the rule not the repository.

---

## 4. nityapanchangam.com

- **Terms URL:** https://nityapanchangam.com/terms
- **Licence/terms name:** "Terms of Service — Nitya Panchangam". No open licence.
- **Stated last update:** 2026-09-16. **Retrieved:** 2026-12-29.

What the terms say, paraphrased:

- §5 permits personal, non-commercial use (viewing, printing, sharing links) and
  "educational quoting" with attribution and a link back.
- §6 prohibits high-volume scraping and rate-limit evasion, and says bulk data may
  be licensable on request. It also prohibits republishing their content
  substantially verbatim elsewhere without permission.
- §7 claims copyright in the site's editorial content and in the compiled
  panchangam data, and notes their own engine uses Swiss Ephemeris under its
  copyleft terms.

**Verdict: REFERENCE-ONLY SPOT CHECK.** A human may open a date and compare it to
our generated value. We may not script retrieval, and we may not put their values
into the repository or the APK.

**Independence caveat for §3.4.** Their terms state the values come from Swiss
Ephemeris with Lahiri ayanamsa, which is the same engine family as `pyswisseph`.
Agreement with this site therefore does *not* count as a second independent
confirmation on top of a Swiss-Ephemeris-based cross-check. Treat it as a
convention sanity check (does their tithi-at-sunrise rule match ours?), not as an
independent numerical witness.

**Possible legitimate route if we ever need bulk data:** §6 invites a licensing
enquiry. That would be a written permission, recorded in `metadata.json`, and
would change the verdict. It has not been requested.

---

## 5. Prokerala

Two separate documents apply and both matter.

- **Website terms URL:** https://www.prokerala.com/terms.htm
- **API terms URL:** https://api.prokerala.com/tos ("Astrology API Terms of Service")
- **Neither page states a last-updated date in its visible text.** Retrieved 2026-12-29.
- Operator identified in the API terms as Ennexa Technologies Pvt. Ltd.

### Website terms

Section 8 is titled "Data Mining and Automated Access Restrictions". It prohibits
automated access, data mining, scraping and harvesting of content from the
services, naming bots, spiders, scrapers and any automated script or methodology
used to access, copy or monitor any part of the service. Section 8.2 asserts that
their calculation methods and databases are proprietary and that unauthorised
extraction, reproduction or commercial use is prohibited. Section 8.3 offers a
research exception only by prior written agreement
(research@prokerala.com).

### API terms

The API terms contain a "Storage of Data" block that is directly on point for
R8.3:

- *Caching Data* — cached Prokerala Data must be refreshed at least every
  24 hours unless the documentation or a written agreement allows longer.
- *Deletion at Termination* — on termination or account deletion, stored
  Prokerala Data must be deleted.
- *No Other Storing* — you may not copy, permanently archive, scrape, create a
  database from, or otherwise store Prokerala Data, including transformed or
  hashed representations intended to get around the storage restriction.

Additional terms worth knowing: free-plan users must display a visible clickable
attribution link to prokerala.com; the API may not be resold or exposed as
standalone access; rate limits may not be evaded.

### Verdict

**REFERENCE-ONLY SPOT CHECK** — and for this project, effectively unusable even
with an API key.

Our entire product is a permanent, offline, bundled 427-day dataset. That is a
permanent archive and a database, built to be redistributed inside an APK. It is
the exact thing the "No Other Storing" clause forbids, and it cannot be
reconciled with a 24-hour cache-refresh obligation in an app that has no INTERNET
permission (R2.1). There is no version of this integration that complies.

Manual browser comparison of a handful of dates by a person remains acceptable
under the website terms, which restrict *automated* access. Even then, do not
transcribe their values into the repository: record only the outcome of the
comparison (match / mismatch / delta) in `validation/reference_checks.csv`.

---

## 6. drikpanchang.com

- **App terms URL:** https://www.drikpanchang.com/contactus/privacy-policy/app/dp-apps-terms-and-conditions.html
  (retrieved 2026-12-29; no stated revision date)
- **Privacy policy URL:** https://www.drikpanchang.com/contactus/privacy-policy/dp-privacy-policy.html
  — identifies the operator as Adarsh Mobile Applications LLP.
- **robots.txt:** https://www.drikpanchang.com/robots.txt
- **Licence:** none. No open licence or reuse grant exists on any page located.

### What was found

The Android/iOS app terms prohibit copying or modifying the app or any part of it,
extracting its source, translating it, or making derivative versions, and assert
that the trade marks, copyright, **database rights** and other intellectual
property remain with Drikpanchang.com. Those terms are written for the app, but
the database-rights claim tells you plainly how the operator views their
panchang data.

`robots.txt` disallows `/ajax/` and `/dp-api/` for **all** user agents, and
blocks a long list of named crawlers outright. `/dp-api/` and `/ajax/` are the
endpoints that serve the panchang values. Automated retrieval of their data is
therefore off-limits by the site's own machine-readable policy, independent of
any contract question.

### Gap, stated rather than guessed

A site-wide terms-of-use page is listed in their sitemap at
`https://www.drikpanchang.com/contactus/privacy-policy/dp-terms-and-conditions.html`,
but on 2026-12-29 that URL returned no readable content when fetched. **I could
not verify the website terms of use.** I am not going to infer their contents.

The absence of a verifiable licence is not permission. With no grant of any kind,
default copyright applies: we have no right to copy, store or redistribute their
panchang data.

### Verdict

**REFERENCE-ONLY SPOT CHECK (no copying, no storage, no redistribution).** Human
browsing for eyeball comparison only. No scripted requests, including to
`/dp-api/` or `/ajax/`. If we ever want more than that, the only correct route is
to write to feedback@drikpanchang.com and get permission in writing.

---

## 7. telugucalendar.org

- **Terms URL:** https://telugucalendar.org/2020/disclaimer-terms.php
  ("TeluguCalendar.Org Website Disclaimer" / "Disclaimer and Terms of Use")
- **No stated publication or revision date on the page.** Retrieved 2026-12-29.
- **robots.txt:** https://telugucalendar.org/robots.txt — allows general crawlers,
  blocks a list of SEO and bulk-crawl bots.
- **Licence:** none.

The page is a liability disclaimer plus a privacy/cookies policy. It states the
site does not warrant the correctness, completeness or accuracy of its
astrological data, that everything is provided as-is, that users should consult a
professional astrologer rather than rely on the site alone, that material
downloaded from the site is used at the user's own risk, and that disputes fall
under Hyderabad jurisdiction and Indian law.

What it does **not** contain is any copyright licence, any reuse or
redistribution grant, or any attribution mechanism. It also contains no explicit
anti-scraping clause — but that is not a permission either. Absent a licence, all
rights are reserved by default, so we have no right to copy or redistribute their
calendar data.

A further point on fitness, separate from licensing: the site disclaims the
accuracy of its own data in the first paragraph. A source that declines to stand
behind its numbers is a weak reference even for spot-checking. Prefer a printed
Panchangam of known provenance, or scholar review (task 2.7), as the authority of
record for ambiguous dates.

### Verdict

**REFERENCE-ONLY SPOT CHECK (no copying, no storage, no redistribution).**

---

## 8. R8.3 call-out: sources whose terms restrict scraping, caching, storage or redistribution

R8.3 forbids storing any API response where the terms prohibit it. These are the
sources that trigger it. **None of these values may appear in `assets/data/`, in
`tools/`, in test fixtures, or anywhere in version control.**

| Source | Restriction | Clause |
|--------|-------------|--------|
| **Prokerala (API)** | **Hard blocker.** Cached data must be refreshed every 24 h; must be deleted on termination; may not be copied, permanently archived, scraped, turned into a database, or stored even in transformed or hashed form | [api.prokerala.com/tos](https://api.prokerala.com/tos), "Storage of Data" |
| **Prokerala (website)** | All automated access, scraping, harvesting and data mining prohibited; extraction and commercial use of their data prohibited | [prokerala.com/terms.htm](https://www.prokerala.com/terms.htm) §8.1, §8.2 |
| **nityapanchangam.com** | High-volume scraping and rate-limit evasion prohibited; substantially verbatim republication prohibited; compiled panchangam data claimed as their copyright | [nityapanchangam.com/terms](https://nityapanchangam.com/terms) §6, §7 |
| **drikpanchang.com** | `/dp-api/` and `/ajax/` disallowed for all user agents; database rights asserted over panchang data; no reuse licence exists | [robots.txt](https://www.drikpanchang.com/robots.txt), [app T&C](https://www.drikpanchang.com/contactus/privacy-policy/app/dp-apps-terms-and-conditions.html) |
| **VedAstro (vedastro.org)** | Personal, non-commercial viewing only; copying, modification, commercial use, public display and mirroring all withheld | [TermsOfService.html](https://vedastro.org/TermsOfService.html) §2 |
| **telugucalendar.org** | No scraping clause, but no licence either, so copying and redistribution are unlicensed by default | [disclaimer-terms.php](https://telugucalendar.org/2020/disclaimer-terms.php) |

### Operational rules for `tools/validate.py` and the reference-check sheet

1. No HTTP client in `tools/` may target any of the six sources. Reference checks
   are performed by a human in a browser.
2. `validation/reference_checks.csv` records the date checked, the source
   consulted, the date consulted, and the **comparison outcome** (match, or the
   signed delta in minutes). It must not store the third party's full value set,
   and it must never be read by the generator.
3. `metadata.json` (R8.4) names Astronomy Engine and the cross-check library as
   the sources of record. No third-party website may be named as a data source,
   because none of them is one.
4. Rule 1 should be enforced mechanically, not by memory. A grep in
   `tools/release_gate.py` for the six domains in `tools/` and `assets/`, failing
   the build on a hit, is a cheap guard that makes R8.3 auditable. Noted here as
   a recommendation for task 2.8; this memo does not change `tools/`.

---

## 9. Recommended second implementation for the design §3.4 cross-check

Design §3.4 requires a cross-check against an independent computation. It must be
a different ephemeris from Astronomy Engine, or the check validates nothing.

### Recommendation: Skyfield with a JPL DE kernel

| Component | Licence | URL | Compatible with this project? |
|-----------|---------|-----|-------------------------------|
| Skyfield | MIT | [LICENSE](https://github.com/skyfielders/python-skyfield/blob/master/LICENSE) | **Yes.** Permissive, same posture as Astronomy Engine |
| jplephem (Skyfield's kernel reader) | MIT | [LICENSE.txt](https://github.com/brandon-rhodes/python-jplephem/blob/master/LICENSE.txt) | **Yes** |
| JPL DE ephemeris kernels (e.g. `de440s.bsp`) from NASA/JPL NAIF | No licence fee; public distribution, commercial use permitted, redistribution of unmodified kernels permitted | [NAIF Rules](https://naif.jpl.nasa.gov/naif/rules.html) | **Yes** |

All three verified 2026-12-29. The NAIF rules page states that use of SPICE
components in commercial products is allowed with no fees or licensing required,
that kernels on the NAIF server may be downloaded and used by anyone, and that
redistribution of unmodified kernels is permitted. Acknowledgement is encouraged
rather than required; we should give it anyway in `LICENSES/ATTRIBUTION.md`.

**Why this is genuinely independent.** Astronomy Engine evaluates a truncated
VSOP87 analytic series, self-contained with no data files. Skyfield interpolates
Chebyshev coefficients from JPL's numerically integrated DE ephemeris. Different
model, different data, different author, different language runtime. A
disagreement is informative; agreement to within a second or two is real evidence.

**Why not Swiss Ephemeris.** See below — it works, but it buys a licensing
argument we do not need.

### Swiss Ephemeris via pyswisseph: licence and why it is the second choice

- **Licence URL:** https://github.com/astrorigin/pyswisseph/blob/master/LICENSE.txt
  — GitHub reports SPDX **AGPL-3.0** for the repository
  ([licence endpoint](https://api.github.com/repos/astrorigin/pyswisseph/license)).
- **Upstream terms:** https://www.astro.com/swisseph/swephinfo_e.htm and
  https://github.com/aloistr/swisseph/blob/master/LICENSE — dual licensing:
  **either** AGPL, **or** the paid Swiss Ephemeris Professional License
  (CHF 700, valid six years, unlimited projects per the Astrodienst page).
- **Retrieved:** 2026-12-29.

**Is it compatible with this project? Not safely, and this is the point the
task flags.** Astrodienst state the AGPL arm carries the obligation to place the
developer's *whole software project* under AGPL or a compatible licence, and that
the choice must be made before distributing software containing any part of Swiss
Ephemeris and before activating any public service built on it. For a closed,
commercially shipped Flutter APK, that is the wrong direction.

There is an argument that a development-time validation script, never
distributed and never exposed as a network service, does not trigger the AGPL's
distribution or network-use obligations, and that the Flutter app — which would
contain no Swiss Ephemeris code at all — is unaffected. That argument is probably
right. It is also exactly the kind of argument a one-person offline calendar app
should not need to make, especially since `tools/` sits in the same repository as
`lib/` and would itself be published. Astrodienst's own published reading is the
whole-project one.

Separately, R8.2 asks for a *permissively* licensed ephemeris. AGPL is not
permissive. Skyfield satisfies the requirement as written; pyswisseph does not.

**Conclusion: use Skyfield + JPL DE for `tools/validate.py`.** Keep Swiss
Ephemeris out of the repository entirely. If a third opinion is ever wanted, get
it from a licensed desktop Panchangam or from the scholar review in task 2.7,
consulted by a human and recorded as an outcome — not as code and not as data.

### Two design notes the cross-check must handle

These are not licensing points, but they determine whether §3.4 actually proves
anything.

1. **Ayanamsa is not in Skyfield.** Skyfield gives tropical positions. Lahiri
   (Chitrapaksha) ayanamsa must be supplied separately. If the cross-check
   imports the generator's own ayanamsa function, it validates everything
   *except* the ayanamsa, which is precisely the value most likely to be wrong.
   Structure the comparison in two layers:
   - **Ayanamsa-free layer:** tropical Sun and Moon longitudes, Sun–Moon
     elongation, new-moon and full-moon instants, and sunrise/sunset/moonrise/
     moonset times. These can be compared directly between the two libraries and
     cover tithi, paksha, karana and the Amanta masa boundaries.
   - **Ayanamsa layer:** test the Lahiri value itself for a few epochs against a
     citable published figure, as a separate assertion with its own citation in
     `metadata.json`. Nakshatra and yoga depend on it and inherit its error.
2. **Rise/set conventions must be stated, not assumed.** Both libraries can
   compute risings and settings, but refraction and limb (centre versus upper
   limb) assumptions differ and must be configured identically before any delta
   is meaningful. Design §3.2 already requires a documented convention; the
   cross-check should assert the convention explicitly rather than compare
   defaults.

---

## 10. Bottom line for the data pipeline

- **One source may be used as code:** Astronomy Engine (MIT). It is the ephemeris
  core, and MIT puts no restriction on bundling and selling its computed output.
- **One source is added as the independent cross-check:** Skyfield (MIT) with JPL
  DE kernels (no fee, commercial use permitted) — satisfies both design §3.4 and
  the "permissively licensed" wording of R8.2.
- **Four website sources are human spot-check only:** nityapanchangam.com,
  Prokerala, drikpanchang.com, telugucalendar.org. No copying, no automated
  retrieval, no storage, no redistribution.
- **One source is excluded outright:** VedAstro — its MIT file does not cover the
  Swiss Ephemeris code its engine depends on, and its hosted output is licensed
  for personal non-commercial viewing only.
- **Every Panchangam value shipped in the APK must trace to our own generator**,
  computed from Astronomy Engine and documented classical rules. No third-party
  site's values enter the dataset. That is R8.1, R8.2 and R8.3 together, and
  this review finds no licensed route to shortcut them.

### Verified gap

The drikpanchang.com site-wide terms of use could not be read (§6). Treated as
"no permission granted", which is the conservative reading and does not change
the verdict. If that page becomes readable, re-check it before any further use.
