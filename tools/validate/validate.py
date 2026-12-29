
"""Structural and rule checks for the generated Panchangam dataset.

Usage:  tools\\.venv\\Scripts\\python.exe tools/validate/validate.py

Reads only assets/data/*, tools/panchang/sources/holidays.json, the fonts in
assets/fonts and validation/reference_checks.csv. Writes the "validate"
section of validation/report.md and the structure, government_orders,
manual_reference_checks, traditional_review and telugu_proofreading groups
of metadata["validation"]. Exit status 1 on any failure.
"""
from __future__ import annotations

import csv
import json
import re
import sys
from collections import Counter, defaultdict
from datetime import date, timedelta
from pathlib import Path

from fontTools.ttLib import TTFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import (FESTIVALS, HOLIDAYS_SRC, META, MONTHS_DIR, REF_CSV, ROOT,  # noqa: E402
                    load_days, md_table, now_ist, parse, sha256_text, update_validation,
                    write_report_section)

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

FIRST, LAST, NDAYS, NFILES = date(2026, 12, 1), date(2028, 1, 31), 427, 14
UGADI = date(2027, 4, 7)
SAMV_BEFORE, SAMV_FROM = 39, 40          # Parabhava, Plavanga
COUNT = {"tithi": 30, "karana": 60, "nakshatra": 27, "yoga": 27, "rashi": 12}
SPAN_KEYS = list(COUNT)
TOL = 1.0  # minutes, for derived windows (both ends rounded to the minute).
# Length checks add the rounding of the reference span itself (1/8 of the day, 4/60 of the nakshatra).

# Conventions as documented in metadata.json "conventions" (weekday 0 = Sunday).
RAHU_SEG = [8, 2, 7, 5, 6, 4, 3]
YAMA_SEG = [5, 4, 3, 2, 1, 7, 6]
GULIKA_SEG = [7, 6, 5, 4, 3, 2, 1]
DUR_DAY = [[14], [9, 12], [4], [8], [6, 12], [4, 9], [1, 2]]
DUR_NIGHT = [[], [], [7], [], [], [], []]

# Government-order dates that differ from the computed date for a documented,
# tradition-dependent reason. Reported for traditional review, not failed.
KNOWN_DIFFERENCES = {
    ("TG", "krishnashtami", "2027-08-26"): (
        "Telangana order 26-08-2027 vs computed 24-08-2027 (Shravana Krishna Ashtami at nishita). "
        "The computed date equals the Andhra Pradesh order (AP G.O.Rt.No.2231: 24-08-2027). "
        "Smarta/Vaishnava (and Rohini-yoga) traditions differ; needs traditional review."),
}

FONT_TE = ROOT / "assets" / "fonts" / "NotoSansTelugu-Regular.ttf"
FONT_LA = ROOT / "assets" / "fonts" / "NotoSansLatin-Regular.ttf"
REF_HEADER = ["date", "quantity", "source_consulted", "consulted_on", "outcome", "delta_minutes", "checked_by", "notes"]
REF_OUTCOMES = {"pending", "match", "differs", "not_listed"}
TIME_RE = re.compile(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$")


class Checker:
    def __init__(self):
        self.errors: dict[str, list[str]] = defaultdict(list)
        self.warnings: list[str] = []
        self.counts: Counter = Counter()

    def check(self, group: str, cond: bool, msg: str) -> bool:
        self.counts[group] += 1
        if not cond:
            self.errors[group].append(msg)
        return cond


def minutes(a, b) -> float:
    return (b - a).total_seconds() / 60.0


def near(a, b, tol=TOL) -> bool:
    return abs(minutes(a, b)) <= tol + 1e-9


def main() -> int:
    C = Checker()
    days, files = load_days()
    meta = json.loads(META.read_text(encoding="utf-8"))
    fest_doc = json.loads(FESTIVALS.read_text(encoding="utf-8"))
    hol_doc = json.loads(HOLIDAYS_SRC.read_text(encoding="utf-8"))
    catalogue = fest_doc["festivals"]
    by_id = {f["id"]: f for f in catalogue}

    # ---------------- files, dates, months
    expect_keys = []
    d = FIRST
    while d <= LAST:
        k = d.strftime("%Y-%m")
        if k not in expect_keys:
            expect_keys.append(k)
        d += timedelta(days=1)
    C.check("files", len(files) == NFILES, f"{len(files)} month files, expected {NFILES}")
    C.check("files", sorted(files) == expect_keys, f"month files {sorted(files)} != {expect_keys}")
    for k, payload in files.items():
        C.check("files", payload.get("month") == k, f"{k}.json: month key {payload.get('month')!r}")
        for x in payload["days"]:
            C.check("files", x["date"].startswith(k), f"{k}.json contains {x['date']}")
    dates = [x["date"] for x in days]
    C.check("dates", len(dates) == NDAYS, f"{len(dates)} days, expected {NDAYS}")
    C.check("dates", len(set(dates)) == len(dates), "duplicate dates: " + ", ".join(k for k, v in Counter(dates).items() if v > 1))
    exp = [(FIRST + timedelta(days=i)).isoformat() for i in range((LAST - FIRST).days + 1)]
    C.check("dates", dates == exp, "dates are not exactly the consecutive range 2026-12-01..2028-01-31")

    # ---------------- per-day checks
    all_spans = {k: {} for k in SPAN_KEYS}
    adhika_days: list[tuple[str, int, str]] = []
    for i, x in enumerate(days):
        dt = date.fromisoformat(x["date"])
        nxt = days[i + 1] if i + 1 < len(days) else None
        prv = days[i - 1] if i > 0 else None
        tag = x["date"]
        for f in ("sunrise", "sunset", "moonrise", "moonset"):
            v = x[f]
            if v is not None:
                C.check("format", bool(TIME_RE.match(v)), f"{tag} {f} bad format {v!r}")
        C.check("vara", x["vara"] == (dt.weekday() + 1) % 7, f"{tag}: vara {x['vara']} != weekday {(dt.weekday() + 1) % 7}")
        sr, ss = parse(x["sunrise"]), parse(x["sunset"])
        nsr = parse(nxt["sunrise"]) if nxt else None
        pss = parse(prv["sunset"]) if prv else None
        C.check("sun", sr < ss, f"{tag}: sunrise {x['sunrise']} not before sunset {x['sunset']}")
        C.check("sun", x["sunrise"][:10] == tag and x["sunset"][:10] == tag, f"{tag}: sunrise/sunset not on the civil date")
        for f in ("moonrise", "moonset"):
            if x[f] is not None:
                C.check("moon", x[f][:10] == tag,
                        f"{tag}: {f} {x[f]} not on the civil date (event in the last 30 s before midnight rounded up into the next date)"
                        if x[f][11:] == "00:00" else f"{tag}: {f} {x[f]} not on the civil date")

        # spans
        for k in SPAN_KEYS:
            spans = x[k]
            if not C.check("spans", len(spans) > 0, f"{tag} {k}: empty"):
                continue
            for idx, a, b in spans:
                C.check("format", TIME_RE.match(a) and TIME_RE.match(b) and 0 <= idx < COUNT[k], f"{tag} {k}: bad span {[idx, a, b]}")
                C.check("spans", parse(a) < parse(b), f"{tag} {k}: span {idx} start {a} not before end {b}")
                prev = all_spans[k].get(idx, {}).get(a)
                all_spans[k].setdefault(idx, {})[a] = b
                if prev is not None:
                    C.check("spans", prev == b, f"{k} {idx}@{a}: end {prev} vs {b} on different days")
            for (i1, a1, b1), (i2, a2, b2) in zip(spans, spans[1:]):
                C.check("spans", b1 == a2, f"{tag} {k}: gap/overlap {b1} -> {a2}")
                C.check("spans", (i1 + 1) % COUNT[k] == i2, f"{tag} {k}: index {i1} -> {i2} is not +1 mod {COUNT[k]}")
            f0, fl = spans[0], spans[-1]
            C.check("spans", parse(f0[1]) <= sr <= parse(f0[2]),
                    f"{tag} {k}: first span {f0} does not contain sunrise {x['sunrise']}")
            if parse(f0[2]) == sr:
                C.warnings.append(f"{tag} {k}: first span ends in the sunrise minute ({x['sunrise']}); rounding tie, element at sunrise is boundary-sensitive")
            if nsr is not None:
                C.check("spans", parse(fl[1]) <= nsr <= parse(fl[2]),
                        f"{tag} {k}: last span {fl} does not contain next sunrise {nxt['sunrise']}")
                if parse(fl[1]) == nsr:
                    C.warnings.append(f"{tag} {k}: last span starts in the next-sunrise minute ({nxt['sunrise']}); rounding tie, boundary-sensitive")
                C.check("spans", spans[-1] == nxt[k][0], f"{tag}->{nxt['date']} {k}: boundary span differs {spans[-1]} vs {nxt[k][0]}")
            else:
                C.check("spans", parse(spans[-1][2]) > ss, f"{tag} {k}: last span ends before sunset")

        # paksha
        t_sr = x["tithi"][0][0]
        C.check("paksha", x["paksha"] == (0 if t_sr < 15 else 1), f"{tag}: paksha {x['paksha']} vs tithi at sunrise {t_sr}")
        # samvatsara
        want = SAMV_BEFORE if dt < UGADI else SAMV_FROM
        C.check("samvatsara", x["samvatsara"] == want, f"{tag}: samvatsara {x['samvatsara']}, expected {want}")
        # ranges
        C.check("ranges", x["ayana"] in (0, 1) and 0 <= x["ritu"] <= 5 and 0 <= x["masa"] <= 11
                and x["masaKind"] in ("normal", "adhika", "nija") and 0 <= x["samvatsara"] <= 59,
                f"{tag}: ayana/ritu/masa/masaKind/samvatsara out of range")
        if x["masaKind"] != "normal":
            adhika_days.append((tag, x["masa"], x["masaKind"]))

        # rahu / yamaganda / gulika
        L = ss - sr
        w = x["vara"]
        for key, seg in (("rahu", RAHU_SEG), ("yamaganda", YAMA_SEG), ("gulika", GULIKA_SEG)):
            a, b = map(parse, x[key])
            C.check("kalam", sr <= a < b <= ss, f"{tag} {key}: {x[key]} outside daylight")
            C.check("kalam", abs(minutes(a, b) - minutes(sr, ss) / 8) <= TOL + 1 / 8,
                    f"{tag} {key}: length {minutes(a, b):.0f} min vs day/8 {minutes(sr, ss) / 8:.1f}")
            C.check("kalam", near(a, sr + L / 8 * (seg[w] - 1)), f"{tag} {key}: not segment {seg[w]} of 8")
        # durmuhurtham
        dur = x["durmuhurtham"]
        C.check("durmuhurtham", len(dur) == len(DUR_DAY[w]) + len(DUR_NIGHT[w]),
                f"{tag}: {len(dur)} durmuhurtham windows, expected {len(DUR_DAY[w]) + len(DUR_NIGHT[w])} for weekday {w}")
        for (a, b), k in zip(dur, DUR_DAY[w]):
            a, b = parse(a), parse(b)
            C.check("durmuhurtham", near(a, sr + L / 15 * (k - 1)) and near(b, sr + L / 15 * k),
                    f"{tag}: durmuhurtham {k} of 15 day muhurtas mismatch")
        if DUR_NIGHT[w] and nsr is not None and len(dur) == len(DUR_DAY[w]) + len(DUR_NIGHT[w]):
            N = nsr - ss
            for (a, b), k in zip(dur[len(DUR_DAY[w]):], DUR_NIGHT[w]):
                C.check("durmuhurtham", near(parse(a), ss + N / 15 * (k - 1)) and near(parse(b), ss + N / 15 * k),
                        f"{tag}: night durmuhurtham {k} of 15 mismatch")
        # abhijit
        if w == 3:
            C.check("abhijit", x["abhijit"] is None, f"{tag}: Wednesday abhijit should be null")
        else:
            ok = x["abhijit"] is not None
            if C.check("abhijit", ok, f"{tag}: abhijit missing"):
                a, b = map(parse, x["abhijit"])
                C.check("abhijit", near(a, sr + L / 15 * 7) and near(b, sr + L / 15 * 8), f"{tag}: abhijit is not the 8th day muhurta")
        # brahma muhurtham
        if pss is not None:
            pn = sr - pss
            a, b = map(parse, x["brahma"])
            C.check("brahma", near(a, sr - pn * 2 / 15) and near(b, sr - pn / 15), f"{tag}: brahma {x['brahma']} not 14th night muhurta")
        # varjyam / amrita: 4/60 of the containing nakshatra
        for key in ("varjyam", "amrita"):
            for a, b in x[key]:
                a, b = parse(a), parse(b)
                win_end = nsr if nsr is not None else sr + timedelta(days=1)
                C.check("varjyam_amrita", a < win_end and b > sr, f"{tag} {key}: {a}-{b} outside the Panchangam day")
                nk = [s for s in x["nakshatra"] if parse(s[1]) <= a < parse(s[2])]
                if not C.check("varjyam_amrita", len(nk) == 1, f"{tag} {key}: window {a} not inside a listed nakshatra"):
                    continue
                Ln = minutes(parse(nk[0][1]), parse(nk[0][2]))
                C.check("varjyam_amrita", abs(minutes(a, b) - Ln * 4 / 60) <= TOL + 4 / 60 and b <= parse(nk[0][2]) + timedelta(minutes=TOL),
                        f"{tag} {key}: length {minutes(a, b):.0f} min vs 4/60 of nakshatra {Ln * 4 / 60:.1f}")

    # ---------------- masa transitions
    for prv, cur in zip(days, days[1:]):
        a, b = parse(prv["sunrise"]), parse(cur["sunrise"])
        amavasya_end = any(t == 29 and a < parse(e) <= b for t, _, e in prv["tithi"])
        changed = (prv["masa"], prv["masaKind"]) != (cur["masa"], cur["masaKind"])
        C.check("masa", changed == amavasya_end,
                f"{cur['date']}: masa {'changed' if changed else 'unchanged'} but Amavasya {'ended' if amavasya_end else 'did not end'} since previous sunrise")
        if changed:
            C.check("masa", cur["masa"] == (prv["masa"] + 1) % 12 or (prv["masaKind"] == "adhika" and cur["masa"] == prv["masa"]),
                    f"{cur['date']}: masa {prv['masa']} -> {cur['masa']} is not a single step")

    # ---------------- festivals
    day_fest = defaultdict(set)
    for x in days:
        C.check("festivals", len(x["festivals"]) == len(set(x["festivals"])), f"{x['date']}: duplicate festival ids")
        for fid in x["festivals"]:
            C.check("festivals", fid in by_id and by_id[fid]["type"] != "holiday", f"{x['date']}: unknown festival id {fid!r}")
            day_fest[fid].add(x["date"])
    for f in catalogue:
        C.check("festivals", len(f.get("dates", [])) == len(set(f.get("dates", []))), f"{f['id']}: duplicate dates")
        for dd in f.get("dates", []):
            C.check("festivals", FIRST.isoformat() <= dd <= LAST.isoformat(), f"{f['id']}: date {dd} outside coverage")
        if f["type"] != "holiday":
            C.check("festivals", set(f["dates"]) == day_fest.get(f["id"], set()),
                    f"{f['id']}: catalogue dates {sorted(set(f['dates']) ^ day_fest.get(f['id'], set()))} disagree with day files")
    C.check("festivals", len(by_id) == len(catalogue), "duplicate festival ids in festivals.json")

    # holidays: day files vs holidays.json, and holiday catalogue entries
    srcs = hol_doc["sources"]
    in_range = [h for h in hol_doc["holidays"] if FIRST.isoformat() <= h["date"] <= LAST.isoformat()]
    by_date_h = defaultdict(list)
    for h in in_range:
        by_date_h[h["date"]].append({"te": h["te"], "en": h["en"], "scope": h["scope"], "kind": h["kind"],
                                     "moonSighting": bool(h.get("moonSighting")), "source": srcs[h["source"]]})
    for x in days:
        key = lambda r: json.dumps(r, sort_keys=True, ensure_ascii=False)
        C.check("holidays", sorted(map(key, x["holidays"])) == sorted(map(key, by_date_h.get(x["date"], []))),
                f"{x['date']}: day holidays differ from holidays.json")
    for h in in_range:
        if h.get("festival"):
            f = by_id.get(h["festival"])
            if C.check("holidays", f is not None, f"holidays.json links unknown festival {h['festival']!r}"):
                C.check("holidays", {"date": h["date"], "scope": h["scope"], "kind": h["kind"]} in f.get("holidays", []),
                        f"{h['festival']}: holiday {h['date']} {h['scope']} missing from festivals.json entry")
        else:
            f = by_id.get("hol_" + h["key"])
            if C.check("holidays", f is not None, f"no catalogue entry hol_{h['key']}"):
                C.check("holidays", h["date"] in f["dates"], f"hol_{h['key']}: date {h['date']} missing")

    # ---------------- government-order comparison
    gov_rows, gov_match, gov_known, gov_fail = [], 0, [], []
    for h in hol_doc["holidays"]:
        if not h.get("check"):
            continue
        f = by_id.get(h["festival"], {})
        comp = f.get("dates", [])
        nearby = [x for x in comp if abs((date.fromisoformat(x) - date.fromisoformat(h["date"])).days) <= 20]
        kd = KNOWN_DIFFERENCES.get((h["scope"], h["festival"], h["date"]))
        if h["date"] in comp:
            res = "match"; gov_match += 1
        elif kd:
            res = "known difference — traditional review"
            gov_known.append({"scope": h["scope"], "festival": h["festival"], "orderDate": h["date"],
                              "computed": nearby, "order": srcs[h["source"]].split(",")[0], "note": kd})
        else:
            res = "MISMATCH"
            gov_fail.append(f"{h['scope']} {h['festival']}: order {h['date']} vs computed {nearby}")
        gov_rows.append([h["scope"], h["festival"], h["date"], ", ".join(nearby) or "—", h["source"], res])
    for msg in gov_fail:
        C.check("government_orders", False, msg)
    C.counts["government_orders"] += len(gov_rows)

    # ---------------- glyph coverage
    cmap_te = set(TTFont(FONT_TE)["cmap"].getBestCmap())
    cmap_la = set(TTFont(FONT_LA)["cmap"].getBestCmap())
    texts: list[tuple[str, str]] = []

    def collect(where, obj):
        if isinstance(obj, str):
            texts.append((where, obj))
        elif isinstance(obj, list):
            for o in obj:
                collect(where, o)
        elif isinstance(obj, dict):
            for k, v in obj.items():
                if k not in ("id", "art", "type", "dates", "festival", "key", "date", "check"):
                    collect(f"{where}.{k}", v)
    for f in catalogue:
        collect(f"festivals.json:{f['id']}", f)
    for h in hol_doc["holidays"]:
        collect(f"holidays.json:{h['key']}", {k: h.get(k) for k in ("te", "en", "aliases")})
    collect("holidays.json:sources", hol_doc["sources"])
    for x in days:
        for h in x["holidays"]:
            collect(f"{x['date']}.holidays", {k: h[k] for k in ("te", "en", "source")})
    missing_te, missing_la = Counter(), Counter()
    example = {}
    for where, s in texts:
        for ch in s:
            cp = ord(ch)
            if ch.isspace():
                continue
            if 0x0C00 <= cp <= 0x0C7F or cp in (0x200C, 0x200D):
                if cp not in cmap_te:
                    missing_te[ch] += 1; example.setdefault(ch, where)
            elif cp not in cmap_la and cp not in cmap_te:
                missing_la[ch] += 1; example.setdefault(ch, where)
    for ch, n in sorted(missing_te.items()):
        C.check("glyphs", False, f"U+{ord(ch):04X} {ch!r} not in NotoSansTelugu-Regular ({n}x, e.g. {example[ch]})")
    for ch, n in sorted(missing_la.items()):
        C.check("glyphs", False, f"U+{ord(ch):04X} {ch!r} not in NotoSansLatin-Regular or NotoSansTelugu-Regular ({n}x, e.g. {example[ch]})")
    C.counts["glyphs"] += len(texts)
    # Festival-type entries must carry te/en/desc/sig; government-holiday entries (type "holiday")
    # have desc/sig null by design, so only their names are required.
    null_text = [f"{f['id']}.{k}" for f in catalogue
                 for k in (("te", "en") if f["type"] == "holiday" else ("te", "en", "desc", "sig")) if not f.get(k)]
    null_hol = [f"{f['id']}.{k}" for f in catalogue if f["type"] == "holiday" for k in ("desc", "sig") if not f.get(k)]
    if null_text:
        C.warnings.append(f"{len(null_text)} null festival text fields (release blocker, not a structural failure): "
                          + ", ".join(null_text[:20]))

    # ---------------- adhika masa (reported, not failed)
    adhika_months = sorted({(m, k) for _, m, k in adhika_days})
    if adhika_days:
        C.warnings.append(f"adhika/nija masa present on {len(adhika_days)} days: {adhika_months} "
                          f"({adhika_days[0][0]}..{adhika_days[-1][0]})")

    # ---------------- checksums
    for k in expect_keys:
        p = MONTHS_DIR / f"{k}.json"
        C.check("checksums", p.exists() and meta.get("checksums", {}).get(k) == sha256_text(p), f"metadata checksum mismatch for months/{k}.json")
    C.check("checksums", meta.get("checksums", {}).get("festivals") == sha256_text(FESTIVALS), "metadata checksum mismatch for festivals.json")
    cov = meta.get("coverage", {})
    C.check("checksums", cov.get("first") == FIRST.isoformat() and cov.get("last") == LAST.isoformat()
            and cov.get("days") == NDAYS and cov.get("months") == NFILES, f"metadata coverage {cov} inconsistent")

    # ---------------- manual reference checks sheet
    ref_rows, ref_err = [], []
    if REF_CSV.exists():
        with REF_CSV.open(encoding="utf-8", newline="") as fh:
            rd = csv.reader(fh)
            header = next(rd, [])
            if header != REF_HEADER:
                ref_err.append(f"header {header} != {REF_HEADER}")
            for n, row in enumerate(rd, 2):
                if not row:
                    continue
                r = dict(zip(REF_HEADER, row))
                ref_rows.append(r)
                if r.get("outcome") not in REF_OUTCOMES:
                    ref_err.append(f"line {n}: outcome {r.get('outcome')!r} not in {sorted(REF_OUTCOMES)}")
                if r.get("outcome") != "pending" and not (r.get("source_consulted") and r.get("consulted_on") and r.get("checked_by")):
                    ref_err.append(f"line {n}: completed row needs source_consulted, consulted_on and checked_by")
                if r.get("delta_minutes"):
                    try:
                        float(r["delta_minutes"])
                    except ValueError:
                        ref_err.append(f"line {n}: delta_minutes {r['delta_minutes']!r} is not a number")
    else:
        ref_err.append("validation/reference_checks.csv missing")
    for e in ref_err:
        C.check("reference_sheet", False, e)
    ref_done = [r for r in ref_rows if r.get("outcome") != "pending"]

    # ---------------- results
    structural = [g for g in C.errors if g not in ("government_orders",)]
    ok = not C.errors
    print(f"VALIDATE: {'PASS' if ok else 'FAIL'}  ({sum(C.counts.values())} checks)")
    for g in sorted(C.counts):
        e = C.errors.get(g, [])
        print(f"  {g:16s} {C.counts[g]:6d} checks  {'OK' if not e else f'{len(e)} FAILED'}")
        for m in e[:15]:
            print("      -", m)
        if len(e) > 15:
            print(f"      ... {len(e) - 15} more")
    for wmsg in C.warnings:
        print("  warning:", wmsg)
    print(f"  government orders: {gov_match} match, {len(gov_known)} known difference(s), {len(gov_fail)} mismatch(es)")
    for k in gov_known:
        print(f"      known difference: {k['scope']} {k['festival']} order {k['orderDate']} computed {k['computed']}")

    needs_review = [f["id"] for f in catalogue if f.get("needsReview")]
    update_validation({
        "structure": {"status": "automated_pass" if not structural else "automated_fail", "checkedAt": now_ist(),
                      "script": "tools/validate/validate.py", "checks": sum(v for g, v in C.counts.items() if g != "government_orders"),
                      "failedGroups": {g: len(C.errors[g]) for g in structural},
                      "failures": [m for g in structural for m in C.errors[g]][:50],
                      "adhikaMasa": [f"masa {m} {k}" for m, k in adhika_months] or "none in range",
                      "warnings": C.warnings, "nullFestivalTextFields": len(null_text),
                      "nullHolidayDescSigFields": len(null_hol)},
        "government_orders": {"status": "automated_pass" if not gov_fail else "automated_fail", "checkedAt": now_ist(),
                              "script": "tools/validate/validate.py", "compared": len(gov_rows), "match": gov_match,
                              "knownDifferences": gov_known, "mismatches": gov_fail},
        "manual_reference_checks": {"status": "pending", "file": "validation/reference_checks.csv",
                                    "rows": len(ref_rows), "completed": len(ref_done),
                                    "note": "none recorded yet" if not ref_done else f"{len(ref_done)} of {len(ref_rows)} recorded"},
        "traditional_review": {"status": "pending", "festivalsNeedingReview": len(needs_review), "ids": needs_review,
                               "knownDifferences": [f"{k['scope']} {k['festival']} {k['orderDate']}" for k in gov_known]},
        "telugu_proofreading": {"status": "pending", "nullTextFields": len(null_text), "textsScanned": len(texts)},
    })

    # ---------------- report
    R = ["## Structure and rule checks", "",
         f"Run {now_ist()} by `tools/validate/validate.py`. Result: **{'PASS' if ok else 'FAIL'}** "
         f"({sum(C.counts.values())} individual checks).", "",
         md_table(["group", "checks", "failures", "first failure"],
                  [[g, C.counts[g], len(C.errors.get(g, [])), (C.errors.get(g) or [""])[0]] for g in sorted(C.counts)]), ""]
    if C.warnings:
        R += ["Warnings:", ""] + [f"- {w}" for w in C.warnings] + [""]
    if null_text:
        R += [f"Null festival text fields ({len(null_text)}): " + ", ".join(null_text[:40]) + (" …" if len(null_text) > 40 else ""), ""]
    else:
        R += ["Every festival-type entry has te, en, desc and sig text.", ""]
    if null_hol:
        R += [f"{len(null_hol)} desc/sig fields are null on government-holiday entries (type `holiday`); this is by design.", ""]
    R += ["Adhika masa: " + (", ".join(f"masa {m} ({k})" for m, k in adhika_months) if adhika_months else "none in the covered range") + ".", ""]
    R += ["### Government holiday orders vs computed festival dates", "",
          f"{gov_match} match, {len(gov_known)} known difference(s), {len(gov_fail)} mismatch(es).", "",
          md_table(["scope", "festival", "order date", "computed", "order", "result"], gov_rows), ""]
    for k in gov_known:
        R.append(f"- **{k['scope']} {k['festival']}**: {k['note']}")
    R += ["", "### Manual reference checks", "",
          f"{len(ref_rows)} rows in `validation/reference_checks.csv`, {len(ref_done)} completed."]
    write_report_section("validate", "\n".join(R))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
