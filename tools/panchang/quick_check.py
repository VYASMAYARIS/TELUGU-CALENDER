"""Developer aid: compare computed festival dates with government holiday orders."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
fest = {f["id"]: f for f in json.loads((ROOT / "assets/data/festivals.json").read_text(encoding="utf-8"))["festivals"]}
hol = json.loads((ROOT / "tools/panchang/sources/holidays.json").read_text(encoding="utf-8"))["holidays"]
ok = bad = 0
for h in hol:
    if not h.get("check"):
        continue
    dates = fest[h["festival"]]["dates"]
    hit = h["date"] in dates
    near = [d for d in dates if d[:7] == h["date"][:7]]
    ok += hit
    bad += not hit
    print(f"{'OK  ' if hit else 'DIFF'} {h['scope']} {h['festival']:22s} G.O. {h['date']}  computed {near}")
print(f"\n{ok} match, {bad} differ")
