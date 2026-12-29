"""Independent astronomical cross-check of the generated Panchangam dataset.

Usage:  tools\\.venv\\Scripts\\python.exe tools/validate/crosscheck.py

Second implementation, required by design §3.4 and docs/source_evaluation.md §9:
  * Ephemeris: Skyfield + JPL DE421 (tools/cache/de421.bsp). Neither
    astronomy-engine nor tools/panchang/astro.py is imported.
  * Ayanamsa: Lahiri re-implemented here from its published definition
    (23°15'00.658" true on 1956-03-21 0h TT, IAE 1989) with IAU 2006 general
    precession and Skyfield's own IAU 2000A nutation, then tested separately
    against published Lahiri values (see AYANAMSA_REFERENCES).

Conventions (stated, not assumed):
  * Longitudes: geocentric apparent position (light-time, aberration,
    deflection), rotated to the true ecliptic and equinox of date
    (skyfield.framelib.ecliptic_frame). sidereal = tropical - true Lahiri.
  * Rise/set: observer 17.3850 N, 78.4867 E, WGS84, height 0 m, topocentric.
    Event = upper limb on the horizon with standard refraction:
      Sun : centre altitude -50' (34' refraction + 16' semidiameter; USNO definition)
      Moon: centre altitude -34' - asin(1737.4 km / topocentric distance)
    (skyfield.almanac.find_risings/find_settings default horizon functions).
    Moonrise/moonset are attributed to the IST civil date on which they occur;
    no event on that date -> null.
  * Delta T: Skyfield built-in IERS table + its long-term prediction.

Outputs: section "crosscheck" of validation/report.md, and the
"astronomy_crosscheck" and "ayanamsa" groups of metadata["validation"].
Exit status 1 if any tolerance or ayanamsa assertion fails.
"""
from __future__ import annotations

import math
import sys
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import numpy as np
from skyfield import almanac
from skyfield.api import load, load_file, wgs84
from skyfield.framelib import ecliptic_frame
from skyfield.nutationlib import iau2000a_radians

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import (IST, ROOT, load_days, md_table, now_ist, parse,  # noqa: E402
                    update_validation, write_report_section)

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

KERNEL = ROOT / "tools" / "cache" / "de421.bsp"
LAT, LON, HEIGHT = 17.3850, 78.4867, 0.0
NAK = 360.0 / 27.0
WIDTH = {"tithi": 12.0, "karana": 6.0, "nakshatra": NAK, "yoga": NAK, "rashi": 30.0, "sun_rashi": 30.0}
COUNT = {"tithi": 30, "karana": 60, "nakshatra": 27, "yoga": 27, "rashi": 12, "sun_rashi": 12}
TOL_MIN = {"sunrise": 2, "sunset": 2, "moonrise": 2, "moonset": 2,
           "tithi": 2, "karana": 2, "nakshatra": 3, "yoga": 3, "rashi": 3}
SENSITIVE_S = 180  # transitions within 3 minutes of sunrise

# ---------------------------------------------------------------- ayanamsa
ARC = 1 / 3600.0
LAHIRI_DEF_TRUE_DEG = 23 + 15 / 60 + 0.658 / 3600   # 1956-03-21 0h TT, true (IAE 1989 p.556 revision)
LAHIRI_DEF_JD_TT = 2435553.5
JD_J2000 = 2451545.0


def dms(deg: float) -> str:
    s = deg * 3600.0
    d = int(s // 3600)
    s -= d * 3600
    m = int(s // 60)
    s -= m * 60
    return f"{d}°{m:02d}'{s:05.2f}\""


def p_a_arcsec(T):
    """IAU 2006 general precession in longitude (Capitaine et al. 2003; IERS Conventions 2010 eq. 5.39)."""
    return (5028.796195 * T + 1.1054348 * T**2 + 0.00007964 * T**3
            - 0.000023857 * T**4 - 0.0000000383 * T**5)


class Lahiri:
    def __init__(self, ts):
        t0 = ts.tt_jd(LAHIRI_DEF_JD_TT)
        dpsi0 = iau2000a_radians(t0)[0]
        self.dpsi0_arcsec = math.degrees(dpsi0) * 3600
        self.mean0 = LAHIRI_DEF_TRUE_DEG - self.dpsi0_arcsec * ARC
        self.T0 = (LAHIRI_DEF_JD_TT - JD_J2000) / 36525.0

    def mean(self, t):
        T = (t.tt - JD_J2000) / 36525.0
        return self.mean0 + (p_a_arcsec(T) - p_a_arcsec(self.T0)) * ARC

    def true(self, t):
        return self.mean(t) + np.degrees(iau2000a_radians(t)[0])


# Published Lahiri values. kind = mean|true; tol in arcsec.
AYANAMSA_REFERENCES = [
    {"utc": (2000, 1, 1), "kind": "mean", "value": 23 + 51 / 60 + 25.5 / 3600, "tol": 2.0,
     "source": "Lahiri mean ayanamsa 1 Jan 2000 = 23°51'25.5\" (Indian Astronomical Ephemeris / ICRC Lahiri definition, figure supplied in the task brief)"},
    {"utc": (2000, 1, 1), "kind": "true", "value": 23 + 51 / 60 + 11 / 3600, "tol": 3.0,
     "source": "Lahiri (ICRC) ayanamsa 1 Jan 2000 = 23°51'11\" (Indian Astronomical Ephemeris; published figure)"},
    {"utc": (2019, 1, 1), "kind": "true", "value": 24 + 7 / 60 + 6.0 / 3600, "tol": 3.0,
     "source": "IAE 2019 p.427 true-ayanamsa table, 1 Jan 2019 0h UT = 24°07'06.0\" (as reproduced to 0.1\" in Swiss Ephemeris documentation, Appendix E 'How to compare the Swiss Ephemeris Lahiri Ayanamsha with IAE', astro.com/swisseph/swisseph.htm)"},
    {"utc": (2019, 1, 31), "kind": "true", "value": 24 + 7 / 60 + 10.9 / 3600, "tol": 3.0,
     "source": "IAE 2019 p.427 table, 31 Jan 2019 0h UT = 24°07'10.9\" (same citation)"},
    {"utc": (2020, 1, 1), "kind": "true", "value": 24 + 7 / 60 + 54.8 / 3600, "tol": 3.0,
     "source": "IAE 2020 table, 1 Jan 2020 0h UT = 24°07'54.8\" (same citation; Swiss Ephemeris notes IAE 2020 rounding differs by 0.1\")"},
]
AYANAMSA_DEFINITION = ("23°15'00.658\" (true) on 21 March 1956 0h TT: Indian Astronomical Ephemeris 1989 p.556 footnote "
                       "revising the Calendar Reform Committee (1955) value 23°15'00\"; quoted in Swiss Ephemeris "
                       "documentation Appendix E. Definitional anchor, not an independent test.")


# ---------------------------------------------------------------- ephemeris
class Sky:
    def __init__(self):
        self.ts = load.timescale()  # built-in IERS/Delta T data; no download
        self.eph = load_file(str(KERNEL))
        self.earth, self.sun, self.moon = self.eph["earth"], self.eph["sun"], self.eph["moon"]
        self.observer = self.earth + wgs84.latlon(LAT, LON, elevation_m=HEIGHT)
        self.lahiri = Lahiri(self.ts)

    def t(self, posix):
        # POSIX seconds -> Skyfield Time. TAI-UTC has been 37 s since 2017-01-01 and no leap second
        # has been announced through the end of the covered range. (Passing overflowing seconds to
        # ts.utc(1970, ...) would silently apply the 1970 TAI-UTC offset; that is avoided here.)
        p = np.asarray(posix, dtype=float)
        if np.any(p < 1483228800.0):
            raise ValueError("Sky.t() only valid after 2017-01-01")
        return self.ts.tai_jd(2440587.5 + (p + 37.0) / 86400.0)

    def lon(self, posix):
        """Return (sun tropical, moon tropical, true Lahiri) in degrees, arrays."""
        t = self.t(posix)
        e = self.earth.at(t)
        s = e.observe(self.sun).apparent().frame_latlon(ecliptic_frame)[1].degrees
        m = e.observe(self.moon).apparent().frame_latlon(ecliptic_frame)[1].degrees
        return np.asarray(s), np.asarray(m), np.asarray(self.lahiri.true(t))

    @staticmethod
    def angle(key, s, m, ay):
        if key in ("tithi", "karana"):
            return (m - s) % 360.0
        if key in ("nakshatra", "rashi"):
            return (m - ay) % 360.0
        if key == "yoga":
            return (s + m - 2 * ay) % 360.0
        if key == "sun_rashi":
            return (s - ay) % 360.0
        raise KeyError(key)

    def index(self, key, s, m, ay):
        return (np.floor(self.angle(key, s, m, ay) / WIDTH[key]).astype(int)) % COUNT[key]

    def crossings(self, keys, start, end, step=3600.0, iters=24):
        """Every index change of each key in [start, end] (posix s): {key: [(new_index, posix)]}."""
        grid = np.arange(start, end + step, step)
        s, m, ay = self.lon(grid)
        lo, hi, kid, ilo = [], [], [], []
        for k_i, k in enumerate(keys):
            idx = self.index(k, s, m, ay)
            ch = np.nonzero(idx[1:] != idx[:-1])[0]
            for c in ch:
                if (idx[c] + 1) % COUNT[k] != idx[c + 1]:
                    raise RuntimeError(f"{k}: more than one change in one scan step at {grid[c]}")
            lo.append(grid[ch]); hi.append(grid[ch + 1]); kid.append(np.full(len(ch), k_i)); ilo.append(idx[ch])
        lo, hi, kid, ilo = map(np.concatenate, (lo, hi, kid, ilo))
        for _ in range(iters):
            mid = (lo + hi) / 2
            s, m, ay = self.lon(mid)
            same = np.empty(len(mid), bool)
            for k_i, k in enumerate(keys):
                sel = kid == k_i
                same[sel] = self.index(k, s[sel], m[sel], ay[sel]) == ilo[sel]
            lo = np.where(same, mid, lo)
            hi = np.where(same, hi, mid)
        out = {}
        for k_i, k in enumerate(keys):
            sel = kid == k_i
            out[k] = sorted(zip(((ilo[sel] + 1) % COUNT[k]).tolist(), hi[sel].tolist()), key=lambda x: x[1])
        return out

    def rate_deg_per_min(self, key, posix):
        p = np.asarray(posix, float)
        s1, m1, a1 = self.lon(p - 60)
        s2, m2, a2 = self.lon(p + 60)
        d = (self.angle(key, s2, m2, a2) - self.angle(key, s1, m1, a1) + 180) % 360 - 180
        return d / 2.0

    def events(self, body, rising, start, end):
        target = self.sun if body == "sun" else self.moon
        f = almanac.find_risings if rising else almanac.find_settings
        t, ok = f(self.observer, target, self.t(start), self.t(end))
        return [dt.timestamp() for dt, y in zip(t.utc_datetime(), ok) if y]


# ---------------------------------------------------------------- helpers
def px(s: str) -> float:
    return parse(s).timestamp()


def ist(p: float, sec: bool = True) -> str:
    return datetime.fromtimestamp(p, IST).strftime("%Y-%m-%d %H:%M:%S" if sec else "%Y-%m-%d %H:%M")


def ist_date(p: float) -> str:
    return datetime.fromtimestamp(p, IST).date().isoformat()


def stats(deltas):
    a = np.array([d for d in deltas], float)
    if len(a) == 0:
        return {"count": 0, "maxAbsMin": None, "meanMin": None, "meanAbsMin": None}
    return {"count": int(len(a)), "maxAbsMin": round(float(np.max(np.abs(a))), 3),
            "meanMin": round(float(np.mean(a)), 3), "meanAbsMin": round(float(np.mean(np.abs(a))), 3)}


def main() -> int:
    days, _ = load_days()
    sky = Sky()
    probe = px(days[200]["sunrise"])
    drift = sky.t(probe).utc_datetime().timestamp() - probe
    assert abs(drift) < 1e-3, f"time conversion drift {drift} s"
    delta_t = float(sky.t(probe).delta_t)
    issues: list[str] = []
    print(f"loaded {len(days)} days; ephemeris {KERNEL.name}; Skyfield ΔT at {days[200]['date']} = {delta_t:.2f} s")

    # ---------------- ayanamsa layer
    ay_rows, ay_fail = [], False
    for ref in AYANAMSA_REFERENCES:
        t = sky.ts.utc(*ref["utc"])
        ours = float(sky.lahiri.mean(t) if ref["kind"] == "mean" else sky.lahiri.true(t))
        d = (ours - ref["value"]) * 3600
        ok = abs(d) <= ref["tol"]
        ay_fail |= not ok
        ay_rows.append({"epoch": "%04d-%02d-%02d 00:00 UT" % ref["utc"], "kind": ref["kind"], "ours": dms(ours),
                        "published": dms(ref["value"]), "deltaArcsec": round(d, 2), "tolArcsec": ref["tol"],
                        "pass": ok, "source": ref["source"]})
    t0 = sky.ts.tt_jd(LAHIRI_DEF_JD_TT)
    def_check = (float(sky.lahiri.true(t0)) - LAHIRI_DEF_TRUE_DEG) * 3600
    gen_const = 23.250182778 - 0.004658035  # constant quoted in metadata conventions (SE_SIDM_LAHIRI), compared, not used
    const_d = (sky.lahiri.mean0 - gen_const) * 3600
    for r in ay_rows:
        print(f"ayanamsa {r['epoch']} {r['kind']:4s} ours {r['ours']} published {r['published']} "
              f"Δ {r['deltaArcsec']:+.2f}\" {'OK' if r['pass'] else 'FAIL'}")
    print(f"ayanamsa definition anchor 1956-03-21: Δ {def_check:+.3f}\"; derived mean0 vs SE_SIDM_LAHIRI constant Δ {const_d:+.3f}\"")
    if ay_fail:
        issues.append("ayanamsa: a published Lahiri value is outside tolerance")

    # ---------------- span boundaries (tithi, karana, nakshatra, yoga, rashi)
    keys = ["tithi", "karana", "nakshatra", "yoga", "rashi", "sun_rashi"]
    first_sr = px(days[0]["sunrise"])
    last_sr = px(days[-1]["sunrise"])
    scan_start = first_sr - 4 * 86400
    scan_end = last_sr + 4 * 86400
    print("scanning Skyfield longitudes hourly and refining boundaries ...", flush=True)
    cross = sky.crossings(keys, scan_start, scan_end)

    bnd_res = {}
    for k in ["tithi", "karana", "nakshatra", "yoga", "rashi"]:
        data_b = {}
        for d in days:
            for idx, a, b in d[k]:
                data_b[(idx, a)] = px(a)
                data_b[((idx + 1) % COUNT[k], b)] = px(b)
        sky_by_idx: dict[int, list[float]] = {}
        for i, p in cross[k]:
            sky_by_idx.setdefault(i, []).append(p)
        deltas, rows, matched = [], [], set()
        unmatched = []
        for (idx, s), p in sorted(data_b.items(), key=lambda x: x[1]):
            cands = sky_by_idx.get(idx, [])
            if not cands:
                unmatched.append((idx, s)); continue
            q = min(cands, key=lambda c: abs(c - p))
            if abs(q - p) > 6 * 3600:
                unmatched.append((idx, s)); continue
            matched.add((idx, q))
            dm = (p - q) / 60.0
            deltas.append(dm)
            rows.append((idx, s, q, dm))
        lo, hi = first_sr, last_sr + 23 * 3600
        missing = [(i, p) for i, p in cross[k] if lo < p < hi and (i, p) not in matched]
        st = stats(deltas)
        st["tolMin"] = TOL_MIN[k]
        over2 = [{"index": i, "data": s, "skyfield": ist(q), "deltaMin": round(dm, 2)} for i, s, q, dm in rows if abs(dm) > 2]
        st["over2min"] = over2
        st["unmatchedData"] = [f"{i}@{s}" for i, s in unmatched]
        st["missingInData"] = [f"{i}@{ist(p)}" for i, p in missing]
        st["pass"] = (st["maxAbsMin"] is not None and st["maxAbsMin"] <= TOL_MIN[k] and not unmatched and not missing)
        # Implied angular offset (data minus Skyfield) from the mean signed time delta.
        rates = sky.rate_deg_per_min(k, np.array([q for *_, q, _ in rows]))
        st["impliedOffsetArcsec"] = round(float(np.mean(np.array([dm for *_, dm in rows]) * rates)) * -3600, 2) if rows else None
        st["impliedTimeOffsetSec"] = round(st["meanMin"] * 60, 1) if rows else None
        st["_meanRateDegPerMin"] = float(np.mean(rates)) if rows else None
        bnd_res[k] = st
        if not st["pass"]:
            issues.append(f"{k}: max |Δ| {st['maxAbsMin']} min (tol {TOL_MIN[k]}), unmatched {len(unmatched)}, missing {len(missing)}")
        print(f"{k:10s} n={st['count']:4d} max|Δ|={st['maxAbsMin']:.3f} mean={st['meanMin']:+.3f} min "
              f"implied offset {st['impliedOffsetArcsec']:+.2f}\" unmatched={len(unmatched)} missing={len(missing)} "
              f"{'OK' if st['pass'] else 'FAIL'}")

    # Separate a common time-scale offset (seen in the ayanamsa-free tithi) from an ayanamsa offset.
    tau = bnd_res["tithi"]["meanMin"]
    ay_est = {}
    for k, mult in (("nakshatra", 1), ("yoga", 2)):
        st = bnd_res[k]
        predicted = -tau * st["_meanRateDegPerMin"] * 3600
        ay_est[k] = round(-(st["impliedOffsetArcsec"] - predicted) / mult, 2)
    for st in bnd_res.values():
        st.pop("_meanRateDegPerMin", None)
    print(f"common time offset (tithi, ayanamsa-free) {tau * 60:+.1f} s; implied ayanamsa difference "
          f"(dataset - this check): from nakshatra {ay_est['nakshatra']:+.2f}\", from yoga {ay_est['yoga']:+.2f}\" "
          f"(rounding noise ≈ ±0.7\")")

    # ---------------- rise / set
    t_start = datetime.fromisoformat(days[0]["date"]).replace(tzinfo=IST).timestamp() - 86400
    t_end = datetime.fromisoformat(days[-1]["date"]).replace(tzinfo=IST).timestamp() + 2 * 86400
    ev = {}
    for name, body, rising in (("sunrise", "sun", True), ("sunset", "sun", False),
                               ("moonrise", "moon", True), ("moonset", "moon", False)):
        per_date: dict[str, float] = {}
        for p in sky.events(body, rising, t_start, t_end):
            per_date.setdefault(ist_date(p), p)
        ev[name] = per_date
    rs_res = {}
    for name in ("sunrise", "sunset", "moonrise", "moonset"):
        deltas, over2, nullmis = [], [], []
        for d in days:
            dv = d[name]
            sv = ev[name].get(d["date"])
            if dv is None or sv is None:
                if (dv is None) != (sv is None):
                    nullmis.append({"date": d["date"], "data": dv, "skyfield": None if sv is None else ist(sv)})
                continue
            dm = (px(dv) - sv) / 60.0
            deltas.append(dm)
            if abs(dm) > 2:
                over2.append({"date": d["date"], "data": dv, "skyfield": ist(sv), "deltaMin": round(dm, 2)})
        st = stats(deltas)
        st["tolMin"] = TOL_MIN[name]
        st["nullDays"] = sum(1 for d in days if d[name] is None)
        st["over2min"] = over2
        st["nullMismatch"] = nullmis
        st["pass"] = st["maxAbsMin"] is not None and st["maxAbsMin"] <= TOL_MIN[name] and not nullmis
        rs_res[name] = st
        if not st["pass"]:
            issues.append(f"{name}: max |Δ| {st['maxAbsMin']} min, null mismatches {len(nullmis)}")
        print(f"{name:10s} n={st['count']:4d} max|Δ|={st['maxAbsMin']:.3f} mean={st['meanMin']:+.3f} min "
              f"null={st['nullDays']} null-mismatch={len(nullmis)} {'OK' if st['pass'] else 'FAIL'}")

    # ---------------- element at sunrise, paksha, ayana, masa (independent recomputation)
    sr_sky = np.array([ev["sunrise"][d["date"]] for d in days])
    s, m, ay = sky.lon(sr_sky)
    sunrise_mis = []
    for k in ["tithi", "karana", "nakshatra", "yoga", "rashi"]:
        idx = sky.index(k, s, m, ay)
        for d, i in zip(days, idx):
            if d[k][0][0] != int(i):
                sunrise_mis.append({"date": d["date"], "quantity": k, "data": d[k][0][0], "skyfield": int(i)})
    t_idx = sky.index("tithi", s, m, ay)
    sun_sid = Sky.angle("sun_rashi", s, m, ay)
    for d, ti, ss in zip(days, t_idx, sun_sid):
        pk = 0 if ti < 15 else 1
        if d["paksha"] != pk:
            sunrise_mis.append({"date": d["date"], "quantity": "paksha", "data": d["paksha"], "skyfield": pk})
        ayana = 0 if (ss >= 270 or ss < 90) else 1
        if d["ayana"] != ayana:
            sunrise_mis.append({"date": d["date"], "quantity": "ayana", "data": d["ayana"], "skyfield": ayana})
    # Amanta masa: new moons from the Skyfield tithi crossings, named by the sidereal solar sign + 1.
    new_moons = [p for i, p in cross["tithi"] if i == 0]
    sun_r = cross["sun_rashi"]

    def sun_sign_at(p):
        prev = [i for i, q in sun_r if q <= p]
        return prev[-1] if prev else None
    months = []
    for a, b in zip(new_moons, new_moons[1:]):
        r0, r1 = sun_sign_at(a), sun_sign_at(b)
        if r0 is None:
            continue
        months.append((a, b, (r0 + 1) % 12, "adhika" if r0 == r1 else "normal"))
    for j in range(1, len(months)):
        if months[j - 1][3] == "adhika" and months[j][2] == months[j - 1][2]:
            months[j] = months[j][:3] + ("nija",)
    for d, p in zip(days, sr_sky):
        mm = [x for x in months if x[0] <= p < x[1]]
        if not mm:
            continue
        if (d["masa"], d["masaKind"]) != (mm[0][2], mm[0][3]):
            sunrise_mis.append({"date": d["date"], "quantity": "masa", "data": f"{d['masa']}/{d['masaKind']}",
                                "skyfield": f"{mm[0][2]}/{mm[0][3]}"})
    if sunrise_mis:
        issues.append(f"{len(sunrise_mis)} element-at-sunrise disagreements (see report)")
    print(f"element-at-sunrise / paksha / ayana / masa disagreements: {len(sunrise_mis)}")

    # ---------------- boundary-sensitive days
    sensitive = []
    for k in ("tithi", "karana", "nakshatra", "yoga", "rashi"):
        for i, p in cross[k]:
            dte = ist_date(p)
            sr = ev["sunrise"].get(dte)
            if sr is None:
                continue
            off = p - sr
            if abs(off) <= SENSITIVE_S:
                d = next((x for x in days if x["date"] == dte), None)
                if d is None:
                    continue
                sky_at = int(sky.index(k, *sky.lon(np.array([sr])))[0])
                bnd = next((b for x in days for a_i, a, b in x[k]
                            if (a_i + 1) % COUNT[k] == i and abs(px(b) - p) < 6 * 3600), None)
                sensitive.append({"date": dte, "quantity": k, "transition": f"{(i - 1) % COUNT[k]}->{i}",
                                  "transitionIST": ist(p), "sunriseIST": ist(sr), "offsetSec": round(off),
                                  "dataAtSunrise": d[k][0][0], "skyfieldAtSunrise": sky_at,
                                  "dataSunrise": d["sunrise"],
                                  "dataBoundary": bnd})
    sensitive.sort(key=lambda x: x["date"])
    for x in sensitive:
        print(f"boundary-sensitive {x['date']} {x['quantity']} {x['transition']} at {x['transitionIST']} "
              f"(sunrise {x['sunriseIST']}, {x['offsetSec']:+d} s) data@sunrise={x['dataAtSunrise']} sky@sunrise={x['skyfieldAtSunrise']}")

    ok = not issues
    status = "automated_pass" if ok else "automated_fail"
    print(f"\nCROSSCHECK: {'PASS' if ok else 'FAIL'}")
    for i in issues:
        print("  -", i)

    # ---------------- metadata
    def slim(st):
        return {k: v for k, v in st.items() if k not in ("over2min",)} | {"over2minCount": len(st["over2min"])}
    update_validation({
        "astronomy_crosscheck": {
            "status": status, "checkedAt": now_ist(), "script": "tools/validate/crosscheck.py",
            "ephemeris": "Skyfield 1.53 + JPL DE421 (independent of astronomy-engine)",
            "conventions": "geocentric apparent, true ecliptic of date; sidereal = tropical - true Lahiri; rise/set upper limb, "
                           "Sun centre -50', Moon centre -34' - semidiameter, topocentric, WGS84 17.3850N 78.4867E h=0",
            "tolerancesMin": TOL_MIN,
            "skyfieldDeltaTSec": round(delta_t, 2),
            "commonBoundaryTimeOffsetSec": round(tau * 60, 1),
            "riseSet": {k: slim(v) for k, v in rs_res.items()},
            "boundaries": {k: slim(v) for k, v in bnd_res.items()},
            "elementAtSunriseDisagreements": len(sunrise_mis),
            "boundarySensitiveDays": sorted({x["date"] for x in sensitive}),
            "issues": issues,
        },
        "ayanamsa": {
            "status": "automated_fail" if ay_fail else "automated_pass", "checkedAt": now_ist(),
            "script": "tools/validate/crosscheck.py",
            "definition": AYANAMSA_DEFINITION,
            "model": "mean = definition - IAU2000A nutation at 1956-03-21, carried with IAU 2006 p_A; true = mean + IAU2000A dpsi",
            "checks": ay_rows,
            "definitionAnchorDeltaArcsec": round(def_check, 3),
            "derivedMeanVsSE_SIDM_LAHIRI_Arcsec": round(const_d, 3),
            "impliedDataOffsetArcsec": {"nakshatra(moon sidereal)": bnd_res["nakshatra"]["impliedOffsetArcsec"],
                                        "yoga(sun+moon sidereal)": bnd_res["yoga"]["impliedOffsetArcsec"],
                                        "tithi(elongation, ayanamsa-free)": bnd_res["tithi"]["impliedOffsetArcsec"]},
            "commonTimeOffsetSec": round(tau * 60, 1),
            "impliedAyanamsaDifferenceArcsec": ay_est,
            "note": "IAE 2019/2020 values are cited second-hand via the Swiss Ephemeris documentation; a human should confirm against a printed IAE copy and record it in validation/reference_checks.csv",
        },
    })

    # ---------------- report
    shifts = [bnd_res[k]["impliedTimeOffsetSec"] for k in ("tithi", "karana", "nakshatra", "yoga")]
    common_shift = all(x is not None for x in shifts) and max(shifts) - min(shifts) <= 3.0
    ay_small = all(abs(v) <= 1.5 for v in ay_est.values())
    if common_shift:
        offset_text = (f"Tithi, karana, nakshatra and yoga boundaries all differ by about the same time "
                       f"({min(shifts):+.1f} to {max(shifts):+.1f} s; tithi and karana do not depend on the ayanamsa), "
                       "so the offset is a common time-scale shift rather than an angle error. A shift of this size is "
                       f"consistent with a ΔT (TT−UT) difference: Skyfield's IERS-based ΔT here is {delta_t:.2f} s, and the "
                       "generator's ephemeris library uses its own ΔT extrapolation (not measured here, because this "
                       "script must not import it). It is far inside tolerance. ")
    else:
        offset_text = (f"The boundary time offsets differ between quantities ({', '.join(f'{s:+.1f} s' for s in shifts)}), "
                       "so they are not a single common time-scale shift; investigate. ")
    offset_text += (f"After removing the tithi shift, the implied ayanamsa difference (dataset − this check) is "
                    f"{ay_est['nakshatra']:+.2f}\" from nakshatra and {ay_est['yoga']:+.2f}\" from yoga (minute rounding "
                    "noise is about ±0.7\"). " + ("This means the dataset uses the same ayanamsa that passes the "
                                                 "published-value tests above." if ay_small else
                                                 "This exceeds rounding noise: the dataset's ayanamsa differs from the one tested above."))
    L = ["## Astronomy cross-check (Skyfield + JPL DE421)", "",
         f"Run {now_ist()} by `tools/validate/crosscheck.py`. Result: **{'PASS' if ok else 'FAIL'}**.", "",
         "Conventions: geocentric apparent longitudes, true ecliptic and equinox of date; sidereal = tropical − true Lahiri "
         "(re-implemented here, nutation IAU 2000A from Skyfield). Rise/set: topocentric, WGS84 17.3850 N 78.4867 E, 0 m; "
         "upper limb with 34′ refraction (Sun centre at −50′, Moon centre at −34′ − semidiameter). "
         "Δ = dataset (rounded to the minute) − Skyfield (exact), so ±0.5 min is rounding alone.", "",
         "### Summary", ""]
    rows = []
    for name in ("sunrise", "sunset", "moonrise", "moonset"):
        st = rs_res[name]
        rows.append([name, st["count"], st["maxAbsMin"], st["meanMin"], st["meanAbsMin"], st["tolMin"],
                     len(st["over2min"]), f"null days {st['nullDays']}, null mismatches {len(st['nullMismatch'])}",
                     "PASS" if st["pass"] else "FAIL"])
    for k in ("tithi", "karana", "nakshatra", "yoga", "rashi"):
        st = bnd_res[k]
        rows.append([k + " boundary", st["count"], st["maxAbsMin"], st["meanMin"], st["meanAbsMin"], st["tolMin"],
                     len(st["over2min"]), f"implied offset {st['impliedOffsetArcsec']}\"; unmatched {len(st['unmatchedData'])}, "
                     f"missing {len(st['missingInData'])}", "PASS" if st["pass"] else "FAIL"])
    L.append(md_table(["quantity", "count", "max abs Δ (min)", "mean Δ (min)", "mean abs Δ (min)", "tol (min)", "cases > 2 min", "notes", "result"], rows))
    L += ["", "### Cases with abs Δ > 2 min", ""]
    big = [[n, x.get("date", x.get("index")), x["data"], x["skyfield"], x["deltaMin"]]
           for n, st in list(rs_res.items()) + list(bnd_res.items()) for x in st["over2min"]]
    L.append(md_table(["quantity", "date/index", "dataset", "Skyfield", "Δ min"], big) if big else "None.")
    nm = [[n, x["date"], x["data"], x["skyfield"]] for n, st in rs_res.items() for x in st["nullMismatch"]]
    if nm:
        L += ["", "Null mismatches (event on one side only):", "", md_table(["quantity", "date", "dataset", "Skyfield"], nm)]
    miss = [[k, ", ".join(st["unmatchedData"][:10]), ", ".join(st["missingInData"][:10])] for k, st in bnd_res.items()
            if st["unmatchedData"] or st["missingInData"]]
    if miss:
        L += ["", md_table(["quantity", "dataset boundaries with no Skyfield match", "Skyfield boundaries missing from dataset"], miss)]
    L += ["", "### Element at sunrise, paksha, ayana, masa (recomputed from Skyfield)", ""]
    L.append(md_table(["date", "quantity", "dataset", "Skyfield"], [[x["date"], x["quantity"], x["data"], x["skyfield"]] for x in sunrise_mis])
             if sunrise_mis else f"All {len(days)} days agree on tithi, karana, nakshatra, yoga and rashi at sunrise, paksha, ayana, masa and masaKind.")
    L += ["", "### Boundary-sensitive days (tithi/karana/nakshatra/yoga/rashi transition within 3 min of sunrise) — human review", ""]
    L.append(md_table(["date", "quantity", "transition", "transition IST (Skyfield)", "sunrise IST (Skyfield)", "offset s",
                       "dataset sunrise", "dataset boundary", "element at sunrise: dataset", "Skyfield"],
                      [[x["date"], x["quantity"], x["transition"], x["transitionIST"], x["sunriseIST"], x["offsetSec"],
                        x["dataSunrise"], x["dataBoundary"], x["dataAtSunrise"], x["skyfieldAtSunrise"]] for x in sensitive])
             if sensitive else "None.")
    L += ["", "### Ayanamsa (separate layer)", "",
          f"Definition: {AYANAMSA_DEFINITION}", "",
          md_table(["epoch", "kind", "ours", "published", "Δ arcsec", "tol", "result", "source"],
                   [[r["epoch"], r["kind"], r["ours"], r["published"], r["deltaArcsec"], r["tolArcsec"],
                     "PASS" if r["pass"] else "FAIL", r["source"]] for r in ay_rows]), "",
          f"Definition anchor (true value at 1956-03-21 0h TT reproduces 23°15'00.658\"): Δ {def_check:+.3f}\". "
          f"Mean value at the anchor derived with Skyfield nutation vs the SE_SIDM_LAHIRI constant 23.245524743°: Δ {const_d:+.3f}\".", "",
          "Implied offset of the dataset relative to this check (mean signed time Δ × rate of the angle): "
          f"tithi (ayanamsa-free) {bnd_res['tithi']['impliedOffsetArcsec']}\" / {bnd_res['tithi']['impliedTimeOffsetSec']} s, "
          f"karana {bnd_res['karana']['impliedTimeOffsetSec']} s, nakshatra {bnd_res['nakshatra']['impliedOffsetArcsec']}\" / "
          f"{bnd_res['nakshatra']['impliedTimeOffsetSec']} s, yoga {bnd_res['yoga']['impliedOffsetArcsec']}\" / "
          f"{bnd_res['yoga']['impliedTimeOffsetSec']} s, rashi {bnd_res['rashi']['impliedTimeOffsetSec']} s.", "",
          offset_text, "",
          "No values from any third-party Panchangam website were used. Published ayanamsa figures are cited only as assertions."]
    if issues:
        L += ["", "### Issues", ""] + [f"- {i}" for i in issues]
    write_report_section("crosscheck", "\n".join(L))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
