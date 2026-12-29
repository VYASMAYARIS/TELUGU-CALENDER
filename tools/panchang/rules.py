"""Festival observance rules.

Each festival is derived from computed Panchangam data by an explicit rule.
Nothing here is a hard-coded date. Rules marked review=True encode a
convention that a traditional Panchangam reviewer must confirm (task 2.7).

Kala (time-of-day) windows, all in IST, for the Panchangam day that starts
at the civil date's sunrise:
  sunrise    instant of sunrise                         (udaya tithi)
  madhyahna  3rd of 5 equal parts of daytime
  aparahna   4th of 5 equal parts of daytime
  pradosha   sunset to 3 night muhurtas (of 15) after sunset
  nishita    8th of 15 night muhurtas
  arunodaya  4 ghatis (of 30 night ghatis) before sunrise
  moonrise   instant of the first moonrise inside the Panchangam day

When the target tithi touches the kala on two days, `pick` decides
('first' unless stated). When it touches none (kshaya), the festival falls
on the Panchangam day in which the tithi begins.
"""
from __future__ import annotations

from dataclasses import dataclass
from datetime import date, datetime, timedelta

MASA_TE = ["చైత్ర", "వైశాఖ", "జ్యేష్ఠ", "ఆషాఢ", "శ్రావణ", "భాద్రపద", "ఆశ్వయుజ", "కార్తీక", "మార్గశిర", "పుష్య", "మాఘ", "ఫాల్గుణ"]
TITHI_TE = ["పాడ్యమి", "విదియ", "తదియ", "చవితి", "పంచమి", "షష్ఠి", "సప్తమి", "అష్టమి", "నవమి", "దశమి",
            "ఏకాదశి", "ద్వాదశి", "త్రయోదశి", "చతుర్దశి", "పౌర్ణమి"]
RASHI_TE = ["మేష", "వృషభ", "మిథున", "కర్కాటక", "సింహ", "కన్య", "తుల", "వృశ్చిక", "ధనుస్", "మకర", "కుంభ", "మీన"]
VARA_TE = ["ఆదివారం", "సోమవారం", "మంగళవారం", "బుధవారం", "గురువారం", "శుక్రవారం", "శనివారం"]
KALA_TE = {"sunrise": "సూర్యోదయ సమయానికి", "madhyahna": "మధ్యాహ్న కాలంలో", "aparahna": "అపరాహ్ణ కాలంలో",
           "pradosha": "ప్రదోష కాలంలో", "nishita": "నిశీథ (అర్ధరాత్రి) కాలంలో", "arunodaya": "అరుణోదయ కాలంలో",
           "moonrise": "చంద్రోదయ సమయానికి"}

CHAITRA, VAISHAKHA, JYESHTHA, ASHADHA, SHRAVANA, BHADRAPADA, ASHVAYUJA, KARTIKA, MARGASHIRA, PUSHYA, MAGHA, PHALGUNA = range(12)
DHANU, MAKARA = 8, 9


def tithi_te(t: int) -> str:
    if t == 29:
        return "అమావాస్య"
    if t < 15:
        return ("శుక్ల " + TITHI_TE[t]) if t != 14 else "పౌర్ణమి"
    return "బహుళ " + TITHI_TE[t - 15]


def T(masa, tithi, kala="sunrise", pick="first", review=False):
    return {"t": "tithi", "masa": masa, "tithi": tithi if isinstance(tithi, list) else [tithi],
            "kala": kala, "pick": pick, "review": review}


# id -> (type, regions, art, rule)
# type: festival | regional | observance | monthly
FESTIVALS: list[dict] = [
    {"id": "bhogi", "type": "festival", "region": ["TG", "AP"], "art": "bonfire",
     "rule": {"t": "sankranti", "rashi": MAKARA, "offset": -1, "review": True}},
    {"id": "makara_sankranti", "type": "festival", "region": ["TG", "AP"], "art": "kite",
     "rule": {"t": "sankranti", "rashi": MAKARA, "offset": 0, "review": True}},
    {"id": "kanuma", "type": "festival", "region": ["TG", "AP"], "art": "cattle",
     "rule": {"t": "sankranti", "rashi": MAKARA, "offset": 1, "review": True}},
    {"id": "mukkanuma", "type": "regional", "region": ["AP"], "art": "cattle",
     "rule": {"t": "sankranti", "rashi": MAKARA, "offset": 2, "review": True}},
    {"id": "dhanurmasam", "type": "observance", "region": ["TG", "AP"], "art": "muggu",
     "rule": {"t": "sankranti", "rashi": DHANU, "offset": 0, "review": True}},
    {"id": "vaikuntha_ekadashi", "type": "festival", "region": ["TG", "AP"], "art": "conch",
     "rule": T(PUSHYA, 10, review=True)},
    {"id": "ratha_saptami", "type": "observance", "region": ["TG", "AP"], "art": "sun_chariot",
     "rule": T(MAGHA, 6)},
    {"id": "sri_panchami", "type": "observance", "region": ["TG", "AP"], "art": "veena",
     "rule": T(MAGHA, 4)},
    {"id": "bhishma_ekadashi", "type": "observance", "region": ["TG", "AP"], "art": "lotus",
     "rule": T(MAGHA, 10)},
    {"id": "maha_shivaratri", "type": "festival", "region": ["TG", "AP"], "art": "lingam",
     "rule": T(MAGHA, 28, "nishita", review=True)},
    # Telugu practice: Holi / Kamuni Punnami is observed on Phalguna Purnima (udaya).
    {"id": "holi", "type": "festival", "region": ["TG", "AP"], "art": "colours",
     "rule": T(PHALGUNA, 14, review=True)},
    {"id": "ugadi", "type": "festival", "region": ["TG", "AP"], "art": "toran",
     "rule": T(CHAITRA, 0)},
    {"id": "sri_rama_navami", "type": "festival", "region": ["TG", "AP"], "art": "bow",
     "rule": T(CHAITRA, 8, "madhyahna", review=True)},
    {"id": "akshaya_tritiya", "type": "observance", "region": ["TG", "AP"], "art": "kalasham",
     "rule": T(VAISHAKHA, 2)},
    {"id": "narasimha_jayanti", "type": "observance", "region": ["TG", "AP"], "art": "pillar",
     "rule": T(VAISHAKHA, 13, "pradosha", review=True)},
    {"id": "hanuman_jayanti", "type": "observance", "region": ["TG", "AP"], "art": "mace",
     "rule": T(VAISHAKHA, 24, review=True)},
    {"id": "toli_ekadashi", "type": "festival", "region": ["TG", "AP"], "art": "tulasi",
     "rule": T(ASHADHA, 10)},
    {"id": "guru_purnima", "type": "observance", "region": ["TG", "AP"], "art": "palm_leaf",
     "rule": T(ASHADHA, 14)},
    {"id": "bonalu", "type": "regional", "region": ["TG"], "art": "bonam",
     "rule": {"t": "weekday_in_masa", "masa": ASHADHA, "vara": 0, "review": True}},
    {"id": "nagula_panchami", "type": "regional", "region": ["TG"], "art": "serpent",
     "rule": T(SHRAVANA, 4)},
    {"id": "varalakshmi_vratam", "type": "festival", "region": ["TG", "AP"], "art": "kalasham",
     "rule": {"t": "weekday_before", "of": "shravana_purnima", "vara": 5, "review": True}},
    {"id": "shravana_purnima", "type": "festival", "region": ["TG", "AP"], "art": "rakhi",
     "rule": T(SHRAVANA, 14)},
    {"id": "krishnashtami", "type": "festival", "region": ["TG", "AP"], "art": "flute",
     "rule": T(SHRAVANA, 22, "nishita", review=True)},
    {"id": "polala_amavasya", "type": "regional", "region": ["TG", "AP"], "art": "cattle",
     "rule": T(SHRAVANA, 29)},
    {"id": "vinayaka_chavithi", "type": "festival", "region": ["TG", "AP"], "art": "modak",
     "rule": T(BHADRAPADA, 3, "madhyahna", review=True)},
    {"id": "mahalaya_amavasya", "type": "observance", "region": ["TG", "AP"], "art": "new_moon",
     "rule": T(BHADRAPADA, 29)},
    {"id": "engili_pula_bathukamma", "type": "regional", "region": ["TG"], "art": "bathukamma",
     "rule": T(BHADRAPADA, 29, review=True)},
    {"id": "saddula_bathukamma", "type": "regional", "region": ["TG"], "art": "bathukamma",
     "rule": T(ASHVAYUJA, 7, review=True)},
    {"id": "bathukamma", "type": "regional", "region": ["TG"], "art": "bathukamma",
     "rule": {"t": "range", "from": "engili_pula_bathukamma", "to": "saddula_bathukamma"}},
    {"id": "navaratri_arambham", "type": "festival", "region": ["TG", "AP"], "art": "kalasham",
     "rule": T(ASHVAYUJA, 0)},
    {"id": "durgashtami", "type": "festival", "region": ["TG", "AP"], "art": "trident",
     "rule": T(ASHVAYUJA, 7)},
    # Mahanavami: Ashtami-joined Navami is preferred, so Navami is taken at madhyahna.
    {"id": "maharnavami", "type": "festival", "region": ["TG", "AP"], "art": "trident",
     "rule": T(ASHVAYUJA, 8, "madhyahna", review=True)},
    {"id": "vijayadashami", "type": "festival", "region": ["TG", "AP"], "art": "jammi",
     "rule": T(ASHVAYUJA, 9, "aparahna", review=True)},
    {"id": "atla_taddi", "type": "regional", "region": ["AP"], "art": "full_moon",
     "rule": T(ASHVAYUJA, 17, "moonrise", review=True)},
    {"id": "naraka_chaturdashi", "type": "festival", "region": ["TG", "AP"], "art": "diya",
     "rule": T(ASHVAYUJA, 28, "arunodaya", review=True)},
    {"id": "deepavali", "type": "festival", "region": ["TG", "AP"], "art": "lamp_row",
     "rule": T(ASHVAYUJA, 29, "pradosha", review=True)},
    {"id": "karthika_masam", "type": "observance", "region": ["TG", "AP"], "art": "karthika_deepam",
     "rule": {"t": "masa_start", "masa": KARTIKA}},
    {"id": "nagula_chavithi", "type": "regional", "region": ["AP", "TG"], "art": "serpent",
     "rule": T(KARTIKA, 3)},
    {"id": "karthika_somavaram", "type": "observance", "region": ["TG", "AP"], "art": "lingam",
     "rule": {"t": "weekday_in_masa", "masa": KARTIKA, "vara": 1}},
    {"id": "kshirabdi_dwadashi", "type": "observance", "region": ["TG", "AP"], "art": "tulasi",
     "rule": T(KARTIKA, 11)},
    {"id": "karthika_pournami", "type": "festival", "region": ["TG", "AP"], "art": "karthika_deepam",
     "rule": T(KARTIKA, 14, review=True)},
    {"id": "subrahmanya_shashthi", "type": "observance", "region": ["TG", "AP"], "art": "vel",
     "rule": T(MARGASHIRA, 5)},
    {"id": "datta_jayanti", "type": "observance", "region": ["TG", "AP"], "art": "lotus",
     "rule": T(MARGASHIRA, 14, "pradosha", review=True)},
    # Recurring monthly observances.
    {"id": "ekadashi", "type": "monthly", "region": ["TG", "AP"], "art": "tulasi",
     "rule": T(None, [10, 25], review=True),
     "suppressedBy": ["vaikuntha_ekadashi", "bhishma_ekadashi", "toli_ekadashi"]},
    {"id": "pradosham", "type": "monthly", "region": ["TG", "AP"], "art": "trident",
     "rule": T(None, [12, 27], "pradosha", review=True)},
    {"id": "sankashti_chaturthi", "type": "monthly", "region": ["TG", "AP"], "art": "moon_modak",
     "rule": T(None, 18, "moonrise", review=True)},
    {"id": "masa_shivaratri", "type": "monthly", "region": ["TG", "AP"], "art": "lingam",
     "rule": T(None, 28, "nishita"), "suppressedBy": ["maha_shivaratri"]},
    {"id": "pournami", "type": "monthly", "region": ["TG", "AP"], "art": "full_moon",
     "rule": T(None, 14, review=True)},
    {"id": "amavasya", "type": "monthly", "region": ["TG", "AP"], "art": "new_moon",
     "rule": T(None, 29, review=True)},
]


def describe(rule: dict) -> str:
    t = rule["t"]
    if t == "tithi":
        names = " / ".join(tithi_te(x) for x in rule["tithi"])
        masa = (MASA_TE[rule["masa"]] + " ") if rule["masa"] is not None else "ప్రతి నెల "
        text = f"{masa}{names} {KALA_TE[rule['kala']]} ఉన్న రోజు"
    elif t == "sankranti":
        off = {-1: "ముందు రోజు", 0: "రోజు", 1: "మరుసటి రోజు", 2: "తర్వాత మూడవ రోజు"}[rule["offset"]]
        text = f"సూర్యుడు {RASHI_TE[rule['rashi']]} రాశిలో ప్రవేశించే సంక్రమణం {off} (సంక్రమణం సూర్యాస్తమయం తర్వాత అయితే మరుసటి రోజు)"
    elif t == "weekday_in_masa":
        text = f"{MASA_TE[rule['masa']]} మాసంలోని ప్రతి {VARA_TE[rule['vara']]}"
    elif t == "weekday_before":
        text = f"శ్రావణ పౌర్ణమికి ముందు వచ్చే {VARA_TE[rule['vara']]}"
    elif t == "range":
        text = "ఎంగిలి పూల బతుకమ్మ నుండి సద్దుల బతుకమ్మ వరకు"
    elif t == "masa_start":
        text = f"{MASA_TE[rule['masa']]} మాసం మొదటి రోజు"
    else:
        raise ValueError(t)
    return text


@dataclass
class DayCtx:
    date: date
    vara: int
    sunrise: datetime
    sunset: datetime
    next_sunrise: datetime
    prev_sunset: datetime
    moonrise: datetime | None
    masa: int
    masa_kind: str

    def window(self, kala: str) -> tuple[datetime, datetime] | None:
        sr, ss, nsr = self.sunrise, self.sunset, self.next_sunrise
        L = ss - sr
        N = nsr - ss
        if kala == "sunrise":
            return (sr, sr)
        if kala == "madhyahna":
            return (sr + L * 2 / 5, sr + L * 3 / 5)
        if kala == "aparahna":
            return (sr + L * 3 / 5, sr + L * 4 / 5)
        if kala == "pradosha":
            return (ss, ss + N * 3 / 15)
        if kala == "nishita":
            return (ss + N * 7 / 15, ss + N * 8 / 15)
        if kala == "arunodaya":
            pn = sr - self.prev_sunset
            return (sr - pn * 4 / 30, sr)
        if kala == "moonrise":
            return None if self.moonrise is None else (self.moonrise, self.moonrise)
        raise ValueError(kala)


class Engine:
    def __init__(self, days, tithi_ivs, months, sun_rashi_ivs, find):
        self.days: list[DayCtx] = days
        self.tithi = tithi_ivs
        self.months = months
        self.sun_rashi = sun_rashi_ivs
        self.find = find
        self.results: dict[str, list[date]] = {}

    def _masa_of(self, iv) -> tuple[int, str]:
        mid = iv.start + (iv.end - iv.start) / 2
        for m in self.months:
            if m.start <= mid < m.end:
                return m.masa, m.kind
        raise RuntimeError("tithi outside lunar months")

    @staticmethod
    def _overlap(win, iv) -> float:
        a, b = win
        if a == b:  # instant
            return 1.0 if iv.start <= a < iv.end else 0.0
        return max(0.0, (min(b, iv.end) - max(a, iv.start)).total_seconds())

    def _tithi_rule(self, r) -> list[date]:
        out = []
        first_day, last_day = self.days[0], self.days[-1]
        for iv in self.tithi:
            if iv.index not in r["tithi"]:
                continue
            if iv.end <= first_day.sunrise or iv.start >= last_day.next_sunrise:
                continue
            masa, kind = self._masa_of(iv)
            if r["masa"] is not None and (masa != r["masa"] or kind == "adhika"):
                continue
            hits = []
            for d in self.days:
                w = d.window(r["kala"])
                if w is None:
                    continue
                ov = self._overlap(w, iv)
                if ov > 0:
                    hits.append((d, ov))
            if not hits:
                for d in self.days:
                    if d.sunrise <= iv.start < d.next_sunrise:
                        hits = [(d, 0.0)]
                        break
            if not hits:
                continue
            if r["pick"] == "first" or len(hits) == 1:
                out.append(hits[0][0].date)
            elif r["pick"] == "second":
                out.append(hits[1][0].date)
            else:
                out.append(max(hits, key=lambda h: h[1])[0].date)
        return out

    def _sankranti(self, r) -> list[date]:
        out = []
        by_date = {d.date: d for d in self.days}
        for iv in self.sun_rashi:
            if iv.index != r["rashi"]:
                continue
            c = iv.start
            d = c.date()
            ctx = by_date.get(d)
            if ctx is None:
                continue
            if c > ctx.sunset:
                d = d + timedelta(days=1)
            out.append(d + timedelta(days=r["offset"]))
        return out

    def evaluate(self, festivals: list[dict]) -> dict[str, list[date]]:
        res = self.results
        pending = list(festivals)
        while pending:
            progressed = False
            for f in list(pending):
                r = f["rule"]
                t = r["t"]
                if t in ("weekday_before", "range"):
                    deps = [r["of"]] if t == "weekday_before" else [r["from"], r["to"]]
                    if any(x not in res for x in deps):
                        continue
                if t == "tithi":
                    res[f["id"]] = self._tithi_rule(r)
                elif t == "sankranti":
                    res[f["id"]] = self._sankranti(r)
                elif t == "weekday_in_masa":
                    res[f["id"]] = [d.date for d in self.days if d.masa == r["masa"] and d.masa_kind != "adhika" and d.vara == r["vara"]]
                elif t == "masa_start":
                    out, prev = [], None
                    for d in self.days:
                        if d.masa == r["masa"] and d.masa_kind != "adhika" and prev != r["masa"]:
                            out.append(d.date)
                        prev = d.masa
                    res[f["id"]] = out
                elif t == "weekday_before":
                    out = []
                    for target in res[r["of"]]:
                        x = target - timedelta(days=1)
                        while (x.weekday() + 1) % 7 != r["vara"]:
                            x -= timedelta(days=1)
                        out.append(x)
                    res[f["id"]] = out
                elif t == "range":
                    out = []
                    for a in res[r["from"]]:
                        ends = [b for b in res[r["to"]] if a <= b <= a + timedelta(days=12)]
                        if ends:
                            x = a
                            while x <= ends[0]:
                                out.append(x)
                                x += timedelta(days=1)
                    res[f["id"]] = out
                else:
                    raise ValueError(t)
                pending.remove(f)
                progressed = True
            if not progressed:
                raise RuntimeError("unresolvable festival dependencies")
        for f in festivals:
            for sup in f.get("suppressedBy", []):
                taken = set(res.get(sup, []))
                res[f["id"]] = [d for d in res[f["id"]] if d not in taken]
        return res
