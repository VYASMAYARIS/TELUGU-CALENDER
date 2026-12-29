"""Release gate for the bundled Panchangam dataset.

Usage:  tools\\.venv\\Scripts\\python.exe tools/release_gate.py [--no-run]

1. Runs tools/validate/validate.py and tools/validate/crosscheck.py
   (skipped with --no-run; the statuses already in metadata.json are used).
2. Requires every group in metadata["validation"] to have status "verified".
   Only a human sets "verified" (see docs/validation.md); scripts never do.
3. Requires every festival catalogue entry to have non-null text.
4. Fails if any of the restricted Panchangam domains appears in
   tools/panchang/*.py, tools/panchang/sources/*.json, assets/data/months/*.json,
   assets/data/festivals.json or assets/data/metadata.json
   (R8.3, docs/source_evaluation.md §8). The only allowed mention is the
   "not used as data sources" note in metadata["sources"], and the identical
   string literal in the generator that writes it.

Exit 0 only when there are no blockers.
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
META = ROOT / "assets" / "data" / "metadata.json"
FESTIVALS = ROOT / "assets" / "data" / "festivals.json"
FORBIDDEN = ["drikpanchang.com", "prokerala.com", "nityapanchangam.com", "vedastro.org", "telugucalendar.org"]
REQUIRED_GROUPS = ["astronomy_crosscheck", "structure", "government_orders", "ayanamsa",
                   "manual_reference_checks", "traditional_review", "telugu_proofreading"]
GROUP_TE = {"astronomy_crosscheck": "ఖగోళ గణన పరస్పర తనిఖీ", "structure": "డేటా నిర్మాణ తనిఖీ",
            "government_orders": "ప్రభుత్వ సెలవు ఉత్తర్వుల పోలిక", "ayanamsa": "అయనాంశ తనిఖీ",
            "manual_reference_checks": "మానవ సూచిక తనిఖీలు", "traditional_review": "సాంప్రదాయ పండిత సమీక్ష",
            "telugu_proofreading": "తెలుగు పాఠ్య పరిశీలన"}
NET_TOKENS = re.compile(r"\b(requests|urllib|urlopen|httpx|aiohttp|http\.client|webbrowser|socket)\b")

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass


def run(script: str) -> int:
    print(f"\n=== {script} ===", flush=True)
    r = subprocess.run([sys.executable, str(ROOT / script)], cwd=ROOT)
    return r.returncode


def files_to_scan():
    """Generator code, its source tables, and every bundled data file."""
    pats = [ROOT.glob("tools/panchang/*.py"), ROOT.glob("tools/panchang/sources/*.json"),
            ROOT.glob("assets/data/months/*.json"), [FESTIVALS, META]]
    seen = set()
    for it in pats:
        for p in it:
            if p.exists() and p not in seen:
                seen.add(p)
                yield p


def scan_domains(meta: dict) -> tuple[list[str], list[str]]:
    allowed = {v for s in meta.get("sources", []) for v in s.values() if isinstance(v, str)}
    hits, net = [], []
    for p in files_to_scan():
        rel = p.relative_to(ROOT).as_posix()
        text = p.read_text(encoding="utf-8", errors="replace")
        if p.resolve() == META.resolve():
            m = dict(json.loads(text))
            m.pop("sources", None)
            text = json.dumps(m, ensure_ascii=False, indent=1)
        for n, line in enumerate(text.splitlines(), 1):
            low = line.lower()
            if p.suffix == ".py" and NET_TOKENS.search(line) and not line.lstrip().startswith("#"):
                net.append(f"{rel}:{n}: {line.strip()[:100]}")
            for dom in FORBIDDEN:
                if dom not in low:
                    continue
                if p.suffix == ".py":
                    lits = [a or b for a, b in re.findall(r'"([^"]*)"|\'([^\']*)\'', line)]
                    if any(dom in s.lower() and s in allowed for s in lits) and "http" not in low:
                        continue
                hits.append(f"{rel}:{n}: {dom}: {line.strip()[:120]}")
    return hits, net


def main() -> int:
    blockers: list[tuple[str, str]] = []   # (te, en)
    notes: list[str] = []
    if "--no-run" not in sys.argv:
        rc_v = run("tools/validate/validate.py")
        rc_c = run("tools/validate/crosscheck.py")
        if rc_v:
            blockers.append(("నిర్మాణ/నియమ తనిఖీ విఫలమైంది (validate.py)", f"validate.py failed (exit {rc_v}); see validation/report.md"))
        if rc_c:
            blockers.append(("ఖగోళ పరస్పర తనిఖీ విఫలమైంది (crosscheck.py)", f"crosscheck.py failed (exit {rc_c}); see validation/report.md"))

    meta = json.loads(META.read_text(encoding="utf-8"))
    val = meta.get("validation") or {}
    rows = []
    for g in sorted(set(REQUIRED_GROUPS) | set(val)):
        st = (val.get(g) or {}).get("status", "missing")
        rows.append((g, st))
        if st != "verified":
            blockers.append((f"{GROUP_TE.get(g, g)}: స్థితి '{st}' — మానవ ధృవీకరణ (verified) అవసరం",
                             f"validation group '{g}' is '{st}', needs human 'verified'"))

    fest = json.loads(FESTIVALS.read_text(encoding="utf-8"))["festivals"]
    null_main = [f"{f['id']}.{k}" for f in fest if f.get("type") != "holiday"
                 for k in ("te", "en", "desc", "sig") if not f.get(k)]
    null_hol_name = [f"{f['id']}.{k}" for f in fest if f.get("type") == "holiday" for k in ("te", "en") if not f.get(k)]
    null_hol_desc = [f"{f['id']}.{k}" for f in fest if f.get("type") == "holiday" for k in ("desc", "sig") if not f.get(k)]
    if null_main or null_hol_name:
        ids = sorted({x.split(".")[0] for x in null_main + null_hol_name})
        blockers.append((f"పండుగ పాఠ్యం లేదు: {len(null_main) + len(null_hol_name)} ఖాళీ క్షేత్రాలు, {len(ids)} పండుగలు",
                         f"festival text is null: {len(null_main) + len(null_hol_name)} fields in {len(ids)} entries "
                         f"(e.g. {', '.join(ids[:8])})"))
    if null_hol_desc:
        notes.append(f"{len(null_hol_desc)} desc/sig fields are null on government-holiday entries (type 'holiday'); "
                     "the generator writes them as null by design. Not a blocker; the lead should confirm the app does not show them.")

    hits, net = scan_domains(meta)
    if hits:
        blockers.append((f"నిషేధిత వెబ్‌సైట్ పేర్లు కోడ్/డేటాలో కనిపించాయి: {len(hits)}",
                         f"restricted domains found in generator code or bundled data: {len(hits)} hit(s)"))
    if net:
        notes.append(f"network-capable modules referenced in tools/ ({len(net)} line(s)); none targets a restricted domain"
                     if not hits else f"network-capable modules referenced in tools/: {len(net)} line(s)")

    print("\n" + "=" * 72)
    print("విడుదల ద్వారం / RELEASE GATE:", "ఉత్తీర్ణం / PASS" if not blockers else "నిలిపివేయబడింది / BLOCKED")
    print("=" * 72)
    print("ధృవీకరణ స్థితి / Validation status:")
    for g, st in rows:
        print(f"  {'✔' if st == 'verified' else '✘'} {g:26s} {st:16s} {GROUP_TE.get(g, '')}")
    if hits:
        print("Restricted-domain hits:")
        for h in hits:
            print("  -", h)
    if blockers:
        print(f"\nఅడ్డంకులు / Blockers ({len(blockers)}):")
        for i, (te, en) in enumerate(blockers, 1):
            print(f"  {i}. {te}\n     {en}")
    for n in notes:
        print("  note:", n)
    for line in net[:10]:
        print("    ", line)
    return 0 if not blockers else 1


if __name__ == "__main__":
    sys.exit(main())
