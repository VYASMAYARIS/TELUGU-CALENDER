"""Reproducible Panchangam dataset generator for తెలుగు క్యాలెండర్ 2027.

Usage:  python tools/panchang/generate.py
Writes: assets/data/months/YYYY-MM.json, assets/data/festivals.json,
        assets/data/metadata.json (validation status is filled in by
        tools/validate/validate.py, never by this script).

No value is typed by hand except the government holiday orders and the
festival catalogue text (tools/panchang/sources/*.json). Every Panchangam
value and every festival date is computed from the ephemeris and the
rules in rules.py.
"""
from __future__ import annotations

import hashlib
import json
import subprocess
import sys
from bisect import bisect_right
from dataclasses import dataclass
from datetime import date, datetime, timedelta
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from astro import IST, Ephemeris, bisect_change  # noqa: E402
import rules  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SRC = Path(__file__).resolve().parent / "sources"
OUT = ROOT / "assets" / "data"

LOCATION = {"name_te": "హైదరాబాద్", "name_en": "Hyderabad, Telangana, India",
            "latitude": 17.3850, "longitude": 78.4867, "height_m": 0.0,
            "timezone": "Asia/Kolkata", "utc_offset": "+05:30"}

FIRST_DATE = date(2026, 12, 1)
LAST_DATE = date(2028, 1, 31)
SCAN_START = datetime(2026, 2, 1, tzinfo=IST)   # covers Chaitra 2026 for samvatsara
SCAN_END = datetime(2028, 3, 20, tzinfo=IST)
STEP = timedelta(hours=1)
NAK = 360.0 / 27.0

# Muhurta Chintamani 6.49-51 (Varjyam start ghati of 60) and the matching
# Amrita ghati list (Prashna Marga / Uttara Kalamrita). Window = 4 ghatis,
# ghati = 1/60 of the actual nakshatra duration.
VARJYAM_GHATI = [50, 24, 30, 40, 14, 21, 30, 20, 32, 30, 20, 18, 21, 20, 14, 14, 10, 14, 56, 24, 20, 10, 10, 18, 16, 24, 30]
AMRITA_GHATI = [42, 48, 54, 52, 38, 35, 54, 44, 56, 54, 44, 42, 45, 44, 38, 38, 28, 38, 44, 48, 44, 34, 34, 42, 40, 48, 54]

# Day divided in 8; 1-based segment indexed by weekday with Sunday = 0.
RAHU_SEG = [8, 2, 7, 5, 6, 4, 3]
YAMA_SEG = [5, 4, 3, 2, 1, 7, 6]
GULIKA_SEG = [7, 6, 5, 4, 3, 2, 1]
# Durmuhurtham: 1-based day muhurtas (of 15); Tuesday adds the 7th night muhurta.
DUR_DAY = [[14], [9, 12], [4], [8], [6, 12], [4, 9], [1, 2]]
DUR_NIGHT = [[], [], [7], [], [], [], []]

# Chandramana ritu by lunar month (Chaitra = 0).
RITU_OF_MASA = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5]


def vara(d: date) -> int:
    """Weekday with Sunday = 0."""
    return (d.weekday() + 1) % 7


def iso(dt: datetime | None) -> str | None:
    if dt is None:
        return None
    dt = dt.astimezone(IST)
    dt = (dt + timedelta(seconds=30)).replace(second=0, microsecond=0)
    return dt.strftime("%Y-%m-%dT%H:%M")


def iso_on(dt: datetime | None, owner: date) -> str | None:
    """Round a rise/set to the nearest minute, but keep it on its own civil date.

    A rise/set belongs to a single day. Nearest-minute rounding of an event in
    the final 30 s of the day would carry the minute across midnight (e.g.
    23:59:45 -> 00:00 next day), leaving the stored date inconsistent with the
    day that owns the event. In that rare boundary case, clamp to 23:59 of the
    owning day rather than crossing midnight.
    """
    if dt is None:
        return None
    r = (dt.astimezone(IST) + timedelta(seconds=30)).replace(second=0, microsecond=0)
    if r.date() > owner:
        r = datetime(owner.year, owner.month, owner.day, 23, 59, tzinfo=IST)
    elif r.date() < owner:
        r = datetime(owner.year, owner.month, owner.day, 0, 0, tzinfo=IST)
    return r.strftime("%Y-%m-%dT%H:%M")


@dataclass
class Interval:
    index: int
    start: datetime
    end: datetime


class Scanner:
    """Hourly scan of all angular quantities, refined by bisection."""

    KEYS = {
        "tithi": lambda s, m, e: int(e // 12.0),
        "karana": lambda s, m, e: int(e // 6.0),
        "nakshatra": lambda s, m, e: int(m // NAK),
        "yoga": lambda s, m, e: int(((s + m) % 360.0) // NAK),
        "rashi": lambda s, m, e: int(m // 30.0),
        "sun_rashi": lambda s, m, e: int(s // 30.0),
    }

    def __init__(self, eph: Ephemeris):
        self.eph = eph

    def value(self, key: str, dt: datetime) -> int:
        return self.KEYS[key](*self.eph.longitudes(dt))

    def run(self) -> dict[str, list[Interval]]:
        changes: dict[str, list[tuple[datetime, int]]] = {k: [] for k in self.KEYS}
        t = SCAN_START
        prev = {k: f(*self.eph.longitudes(t)) for k, f in self.KEYS.items()}
        first = dict(prev)
        while t < SCAN_END:
            t1 = t + STEP
            lon = self.eph.longitudes(t1)
            for k, f in self.KEYS.items():
                v = f(*lon)
                if v != prev[k]:
                    tc = bisect_change(lambda x, k=k: self.value(k, x), t, t1)
                    changes[k].append((tc, v))
                    prev[k] = v
            t = t1
        out: dict[str, list[Interval]] = {}
        for k, ch in changes.items():
            ivs: list[Interval] = []
            for i in range(len(ch) - 1):
                ivs.append(Interval(ch[i][1], ch[i][0], ch[i + 1][0]))
            # Sanity: consecutive indices must step by exactly one (mod n).
            mod = {"tithi": 30, "karana": 60, "nakshatra": 27, "yoga": 27, "rashi": 12, "sun_rashi": 12}[k]
            for a, b in zip(ivs, ivs[1:]):
                if (a.index + 1) % mod != b.index:
                    raise RuntimeError(f"{k}: skipped index between {a} and {b}")
            out[k] = ivs
            _ = first
        return out


def find(ivs: list[Interval], dt: datetime) -> Interval:
    starts = [iv.start for iv in ivs]
    i = bisect_right(starts, dt) - 1
    iv = ivs[i]
    if not (iv.start <= dt < iv.end):
        raise RuntimeError(f"instant {dt} not covered")
    return iv


def overlapping(ivs: list[Interval], a: datetime, b: datetime) -> list[Interval]:
    return [iv for iv in ivs if iv.start < b and iv.end > a]


@dataclass
class LunarMonth:
    start: datetime
    end: datetime
    masa: int          # 0 = Chaitra
    kind: str          # normal | adhika | nija
    kshaya_next: bool


def lunar_months(iv: dict[str, list[Interval]]) -> list[LunarMonth]:
    new_moons = [x.start for x in iv["tithi"] if x.index == 0]
    sun = iv["sun_rashi"]
    months: list[LunarMonth] = []
    for a, b in zip(new_moons, new_moons[1:]):
        r0 = find(sun, a).index
        r1 = find(sun, b).index
        name = (r0 + 1) % 12
        if r0 == r1:
            kind = "adhika"
        else:
            kind = "normal"
        months.append(LunarMonth(a, b, name, kind, (r1 - r0) % 12 == 2))
    for prev, cur in zip(months, months[1:]):
        if prev.kind == "adhika" and cur.masa == prev.masa:
            cur.kind = "nija"
    return months


def month_at(months: list[LunarMonth], dt: datetime) -> LunarMonth:
    for m in months:
        if m.start <= dt < m.end:
            return m
    raise RuntimeError(f"no lunar month for {dt}")


def samvatsara_at(months: list[LunarMonth], dt: datetime) -> int:
    """60-year cycle index (0 = Prabhava). Year begins with (nija) Chaitra; 1987-88 = Prabhava."""
    starts = [m.start for m in months if m.masa == 0 and m.kind != "adhika"]
    last = max(s for s in starts if s <= dt)
    return (last.year - 1987) % 60


def git_commit() -> str:
    try:
        return subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, stderr=subprocess.DEVNULL).decode().strip()
    except Exception:
        return "uncommitted"


def main() -> None:
    eph = Ephemeris(LOCATION["latitude"], LOCATION["longitude"], LOCATION["height_m"])
    print("scanning ephemeris ...", flush=True)
    iv = Scanner(eph).run()
    months = lunar_months(iv)

    # Sun and Moon events for every civil date we need (one day of margin each side).
    sun: dict[date, tuple[datetime, datetime]] = {}
    moon: dict[date, tuple[datetime | None, datetime | None]] = {}
    d = FIRST_DATE - timedelta(days=2)
    while d <= LAST_DATE + timedelta(days=2):
        midnight = datetime(d.year, d.month, d.day, tzinfo=IST)
        sr = eph.rise_set("sun", +1, midnight)
        ss = eph.rise_set("sun", -1, sr)
        assert sr.date() == d and ss.date() == d, d
        sun[d] = (sr, ss)
        mr = eph.rise_set("moon", +1, midnight)
        ms = eph.rise_set("moon", -1, midnight)
        moon[d] = (mr if mr and mr.date() == d else None, ms if ms and ms.date() == d else None)
        d += timedelta(days=1)

    days: list[dict] = []
    ctx_days: list[rules.DayCtx] = []
    d = FIRST_DATE - timedelta(days=1)
    while d <= LAST_DATE + timedelta(days=1):
        sr, ss = sun[d]
        nsr = sun[d + timedelta(days=1)][0]
        pss = sun[d - timedelta(days=1)][1]
        w = vara(d)
        lm = month_at(months, sr)
        t_sr = find(iv["tithi"], sr)
        s_sid = eph.longitudes(sr)[0]
        day_len = ss - sr
        night_len = nsr - ss
        prev_night = sr - pss
        p8 = day_len / 8
        dm = day_len / 15
        nm = night_len / 15
        pnm = prev_night / 15

        def seg8(n: int):
            return [sr + p8 * (n - 1), sr + p8 * n]

        dur = [[sr + dm * (k - 1), sr + dm * k] for k in DUR_DAY[w]]
        dur += [[ss + nm * (k - 1), ss + nm * k] for k in DUR_NIGHT[w]]
        # Varjyam and Amrita Kalam from every nakshatra that touches this Panchangam day.
        varj, amr = [], []
        for nk in overlapping(iv["nakshatra"], sr - timedelta(days=2), nsr + timedelta(days=1)):
            length = nk.end - nk.start
            for table, bucket in ((VARJYAM_GHATI, varj), (AMRITA_GHATI, amr)):
                a = nk.start + length * (table[nk.index] / 60.0)
                b = a + length * (4 / 60.0)
                if a < nsr and b > sr:
                    bucket.append([a, b])
        mr, ms = moon[d]
        # Moonrise inside this Panchangam day (may fall after midnight); used by Sankashti rule.
        pd_moonrise = eph.rise_set("moon", +1, sr, 1.2)
        if pd_moonrise and pd_moonrise >= nsr:
            pd_moonrise = None

        window = (sr, nsr)
        rec = {
            "date": d.isoformat(),
            "vara": w,
            "sunrise": iso_on(sr, d), "sunset": iso_on(ss, d),
            "moonrise": iso_on(mr, d), "moonset": iso_on(ms, d),
            "samvatsara": samvatsara_at(months, sr),
            "ayana": 0 if (s_sid >= 270.0 or s_sid < 90.0) else 1,
            "ritu": RITU_OF_MASA[lm.masa],
            "masa": lm.masa,
            "masaKind": lm.kind,
            "paksha": 0 if t_sr.index < 15 else 1,
        }
        for key in ("tithi", "nakshatra", "yoga", "karana", "rashi"):
            rec[key] = [[x.index, iso(x.start), iso(x.end)] for x in overlapping(iv[key], *window)]
        rec.update({
            "rahu": [iso(x) for x in seg8(RAHU_SEG[w])],
            "yamaganda": [iso(x) for x in seg8(YAMA_SEG[w])],
            "gulika": [iso(x) for x in seg8(GULIKA_SEG[w])],
            # Abhijit = 8th of 15 day muhurtas; not prescribed on Wednesdays (documented convention).
            "abhijit": None if w == 3 else [iso(sr + dm * 7), iso(sr + dm * 8)],
            "brahma": [iso(sr - pnm * 2), iso(sr - pnm)],
            "durmuhurtham": [[iso(a), iso(b)] for a, b in dur],
            "varjyam": [[iso(a), iso(b)] for a, b in sorted(varj)],
            "amrita": [[iso(a), iso(b)] for a, b in sorted(amr)],
            "festivals": [],
            "holidays": [],
        })
        days.append(rec)
        ctx_days.append(rules.DayCtx(d, w, sr, ss, nsr, pss, pd_moonrise, lm.masa, lm.kind))
        d += timedelta(days=1)

    # ---- festivals ----
    texts_path = SRC / "festival_texts.json"
    texts = json.loads(texts_path.read_text(encoding="utf-8"))["festivals"] if texts_path.exists() else {}
    missing_text = [f["id"] for f in rules.FESTIVALS if f["id"] not in texts]
    if missing_text:
        print(f"WARNING: no catalogue text for {missing_text}; release gate will fail", flush=True)
    catalog = {"festivals": [dict(f, **texts.get(f["id"], {"te": None, "en": f["id"], "aliases": [], "desc": None, "sig": None}))
                             for f in rules.FESTIVALS]}
    holidays = json.loads((SRC / "holidays.json").read_text(encoding="utf-8"))
    hol_sources = holidays["sources"]
    engine = rules.Engine(ctx_days, iv["tithi"], months, iv["sun_rashi"], find)
    occurrences = engine.evaluate(catalog["festivals"])
    by_date = {r["date"]: r for r in days}
    fest_dates: dict[str, list[str]] = {}
    for fid, dates in occurrences.items():
        keep = [x for x in dates if FIRST_DATE <= x <= LAST_DATE]
        fest_dates[fid] = [x.isoformat() for x in sorted(set(keep))]
        for x in keep:
            by_date[x.isoformat()]["festivals"].append(fid)
    for h in holidays["holidays"]:
        rec = by_date.get(h["date"])
        if rec is None:
            continue
        rec["holidays"].append({"te": h["te"], "en": h["en"], "scope": h["scope"], "kind": h["kind"],
                                "moonSighting": bool(h.get("moonSighting")), "source": hol_sources[h["source"]]})

    # Calendar order: named festivals before recurring monthly observances.
    order = {f["id"]: (f["type"] == "monthly", i) for i, f in enumerate(catalog["festivals"])}
    for rec in days:
        rec["festivals"].sort(key=lambda f: order[f])

    # ---- write outputs ----
    (OUT / "months").mkdir(parents=True, exist_ok=True)
    final = [r for r in days if FIRST_DATE.isoformat() <= r["date"] <= LAST_DATE.isoformat()]
    checks = {}
    ym = sorted({r["date"][:7] for r in final})
    for key in ym:
        payload = {"month": key, "days": [r for r in final if r["date"].startswith(key)]}
        text = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
        (OUT / "months" / f"{key}.json").write_text(text, encoding="utf-8")
        checks[key] = hashlib.sha256(text.encode("utf-8")).hexdigest()

    fest_out = []
    for f in catalog["festivals"]:
        entry = {k: v for k, v in f.items() if k not in ("rule", "suppressedBy")}
        entry["dates"] = fest_dates.get(f["id"], [])
        entry["ruleText"] = rules.describe(f["rule"])
        entry["needsReview"] = bool(f["rule"].get("review"))
        entry["holidays"] = [{"date": h["date"], "scope": h["scope"], "kind": h["kind"]}
                             for h in holidays["holidays"] if h.get("festival") == f["id"]
                             and FIRST_DATE.isoformat() <= h["date"] <= LAST_DATE.isoformat()]
        fest_out.append(entry)
    # Government holidays that are not tied to a festival rule get their own catalogue entries.
    hol_entries: dict[str, dict] = {}
    for h in holidays["holidays"]:
        if h.get("festival"):
            continue
        hid = "hol_" + h["key"]
        e = hol_entries.setdefault(hid, {"id": hid, "te": h["te"], "en": h["en"], "aliases": h.get("aliases", []),
                                         "type": "holiday", "region": [], "art": "seal", "desc": None, "sig": None,
                                         "dates": [], "holidays": [], "needsReview": False,
                                         "moonSighting": bool(h.get("moonSighting")),
                                         "ruleText": "ప్రభుత్వ సెలవు ఉత్తర్వు ప్రకారం"})
        if h["scope"] not in e["region"]:
            e["region"].append(h["scope"])
        if FIRST_DATE.isoformat() <= h["date"] <= LAST_DATE.isoformat():
            if h["date"] not in e["dates"]:
                e["dates"].append(h["date"])
            e["holidays"].append({"date": h["date"], "scope": h["scope"], "kind": h["kind"]})
    for e in hol_entries.values():
        e["dates"].sort()
    fest_out += sorted(hol_entries.values(), key=lambda e: e["dates"][0] if e["dates"] else "9")
    ftext = json.dumps({"festivals": fest_out}, ensure_ascii=False, separators=(",", ":"))
    (OUT / "festivals.json").write_text(ftext, encoding="utf-8")
    checks["festivals"] = hashlib.sha256(ftext.encode("utf-8")).hexdigest()

    import astronomy  # noqa: F401
    from importlib.metadata import version
    meta_path = OUT / "metadata.json"
    old = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
    meta = {
        "dataVersion": "2027.1.0",
        "generatedAt": datetime.now(IST).isoformat(timespec="seconds"),
        "generator": {"script": "tools/panchang/generate.py", "commit": git_commit(),
                      "python": sys.version.split()[0], "astronomy-engine": version("astronomy-engine")},
        "coverage": {"first": FIRST_DATE.isoformat(), "last": LAST_DATE.isoformat(), "days": len(final), "months": len(ym)},
        "location": LOCATION,
        "conventions": {
            "ephemeris": "astronomy-engine (MIT, github.com/cosinekitty/astronomy): geocentric apparent longitudes, true ecliptic of date",
            "ayanamsa": "Lahiri (Chitra-paksha), Swiss Ephemeris SE_SIDM_LAHIRI definition with IAU 2006 precession; true value includes nutation",
            "lunarCalendar": "Amanta (month ends at Amavasya); masa named by the solar sign at the opening new moon + 1; no Sankranti in a month = Adhika",
            "samvatsara": "60-year cycle, changes at Chaitra Shukla Pratipada (new moon opening nija Chaitra); 1987-88 = Prabhava",
            "panchangamDay": "sunrise to next sunrise; tithi/nakshatra/yoga/karana lists contain every element that overlaps that window, with absolute start and end times",
            "riseSet": "upper limb with standard refraction, sea-level observer, Hyderabad",
            "ayana": "sidereal: Uttarayana from Makara Sankranti to Karkataka Sankranti",
            "ritu": "Chandramana ritu by lunar month (Chaitra-Vaishakha = Vasanta ...)",
            "rahuYamaGulika": "daytime (sunrise-sunset) divided into 8 parts; weekday segment table",
            "durmuhurtham": "daytime divided into 15 muhurtas; Sun 14; Mon 9,12; Tue 4 + night 7; Wed 8; Thu 6,12; Fri 4,9; Sat 1,2",
            "abhijit": "8th of 15 day muhurtas; omitted on Wednesdays",
            "brahmaMuhurtham": "14th of 15 night muhurtas (previous sunset to sunrise)",
            "varjyamAmrita": "Muhurta Chintamani 6.49-51 ghati tables, 4 ghatis scaled to the actual nakshatra length",
            "timePrecision": "rounded to the nearest minute, IST wall clock; a rise/set in the final 30 s of a day is kept at 23:59 of that day rather than crossing midnight",
            "festivalRules": "tools/panchang/rules.py and festivals_catalog.json; each festival lists its rule in ruleText",
            "governmentHolidays": "tools/panchang/sources/holidays.json (Telangana G.O.Rt.No.1743 and 1715, Andhra Pradesh G.O.Rt.No.2231)",
        },
        "sources": [
            {"name": "astronomy-engine", "url": "https://github.com/cosinekitty/astronomy", "licence": "MIT", "use": "ephemeris, bundled data derived from it"},
            {"name": "Skyfield + JPL DE421", "url": "https://rhodesmill.org/skyfield/", "licence": "MIT / public domain (JPL)", "use": "independent cross-check only, not bundled"},
            {"name": "Telangana G.O.Rt.No.1743 (28-11-2026)", "use": "2027 general and optional holidays"},
            {"name": "Telangana G.O.Rt.No.1715 (06-12-2025)", "use": "December 2026 holidays"},
            {"name": "Andhra Pradesh G.O.Rt.No.2231 (30-11-2026)", "use": "2027 general holidays"},
            {"name": "VedAstro, Prokerala API, nityapanchangam.com, drikpanchang.com, telugucalendar.org",
             "use": "not used as data sources; see docs/source_evaluation.md"},
        ],
        "checksums": checks,
        "validation": old.get("validation", {}),
    }
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"wrote {len(final)} days in {len(ym)} months, {len(fest_out)} festival entries")


if __name__ == "__main__":
    main()
