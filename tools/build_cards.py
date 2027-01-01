"""Writes every player card into seed_catalog.json.

  python tools/build_cards.py            rebuild the cards
  python tools/build_cards.py --report   also list them by position

data/card_pool.json       real players, with the ESPN id their photo comes from
data/card_ranks.txt       who is better than whom at each position, for base cards
data/card_themes.txt      the themed versions
data/card_originals.json  the first 160 cards, whose ids are in people's saves and must stay

Overalls are handed out by rank, so there are about as many cards at 64 as at 74, 84 or 94,
and they thin out from 95 up. Run tools/fetch_portraits.py afterwards for any new faces.
"""
import json
import os
import re
import sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "data")
CATALOG = os.path.join(HERE, "..", "godot", "GridironClassic", "data", "seed_catalog.json")

# How many cards share each overall, relative to the others, and how many of those are themed.
TOP = {95: .85, 96: .7, 97: .5, 98: .3, 99: .2}
SPREAD = {ovr: TOP.get(ovr, 1.0) for ovr in range(60, 100)}
THEMED = lambda ovr: 0 if ovr < 76 else .2 if ovr < 80 else .4 if ovr < 85 else .6 if ovr < 90 else .8 if ovr < 95 else 1.0
# Set prizes, achievement prizes and the few at the very top are fixed.
PINNED = {"mm_obj_99": 99, "lvl_rice_99": 99, "ul_lt_99": 99, "ul_barry_99": 99, "dom_gronk_99": 93, "uf_bo_99": 90,
          "ul_moss_99": 90, "fb_cj2k_95": 88, "cw_mays_92": 78, "ch_bush_93": 84, "cur_lamar_96": 91}
SET_ONLY = {"mm_obj_99", "dom_gronk_99", "uf_bo_99", "ul_moss_99", "fb_cj2k_95", "cw_mays_92", "ch_bush_93"}
PROGRAM_IDS = {"Team MVP": "mvp", "TOTW": "totw", "Campus Hero": "ch", "Combine Warrior": "cw", "NFL Honors": "hon", "RTTP": "rttp",
               "Most Feared": "mf", "Flashback": "fb", "Ultimate Freeze": "uf", "Domination": "dom", "Gauntlet": "gnt", "TOTY": "toty", "Ultimate Legend": "ul"}
BOOSTS = {"QB": "THA", "HB": "ELU", "FB": "STR", "WR": "CAT", "TE": "CAT", "OT": "STR", "OG": "STR", "C": "STR", "DE": "TAK", "DT": "STR",
          "OLB": "TAK", "MLB": "TAK", "CB": "ZCV", "S": "ZCV", "K": "KPW", "P": "KPW", "KR": "SPD", "PR": "SPD"}
RUNNING_QBS = {norm for norm in ("lamarjackson", "joshallen", "jalenhurts", "jaydendaniels", "camnewton", "russellwilson", "kylermurray", "michaelvick",
               "justinfields", "colinkaepernick", "tyrodtaylor", "marcusmariota", "drakemaye", "calebwilliams", "bonix", "danieljones", "timtebow",
               "vinceyoung", "robertgriffin", "anthonyrichardson", "jaxsondart", "malikwillis", "donovanmcnabb", "alexsmith", "andrewluck")}
STARTERS = "Starter"


def norm(name):
    name = name.replace("Patrick Surtain", "Pat Surtain").replace("Michael Vick", "Mike Vick")
    name = re.sub(r"\b(jr|sr|ii|iii|iv|v)\b\.?", "", name.lower())
    return re.sub(r"[^a-z]", "", name)


def load(name):
    with open(os.path.join(DATA, name), encoding="utf-8") as f:
        return json.load(f) if name.endswith(".json") else f.read()


pool = load("card_pool.json")
by_name = defaultdict(list)
for man in pool:
    by_name[norm(man["name"])].append(man)
# A man listed at a neighbouring spot is still the same man.
KIN = {"DE": {"DE", "OLB", "DT"}, "OLB": {"OLB", "DE", "MLB"}, "MLB": {"MLB", "OLB"}, "DT": {"DT", "DE"}, "OT": {"OT", "OG"}, "OG": {"OG", "OT", "C"},
       "C": {"C", "OG"}, "CB": {"CB", "S"}, "S": {"S", "CB"}, "KR": {"WR", "HB", "CB", "S"}, "PR": {"WR", "HB", "CB", "S"}, "FB": {"FB", "HB", "TE", "DT"},
       "HB": {"HB", "FB", "WR"}, "WR": {"WR", "HB"}, "TE": {"TE", "WR", "QB"}}
problems = []


def find(name, pos=None):
    men = by_name.get(norm(name), [])
    if pos:
        exact = [m for m in men if m["pos"] == pos]
        men = exact or [m for m in men if m["pos"] in KIN.get(pos, {pos})]
    return max(men, key=lambda m: m["now"] + m["then"] + m["cls"]) if men else None


def stats(pos, ovr, man):
    base = max(52, min(97, ovr))
    skill = pos in ("WR", "HB", "CB", "S", "KR", "PR")
    line = pos in ("OT", "OG", "C", "DT", "DE")
    kick = pos in ("K", "P")
    runner = norm(man["name"]) in RUNNING_QBS
    # Bigger men are stronger and smaller men quicker than the average at the position.
    usual = {"QB": 220, "HB": 213, "FB": 245, "WR": 202, "TE": 249, "OT": 314, "OG": 315, "C": 305, "DE": 272, "DT": 308, "OLB": 248, "MLB": 235,
             "CB": 193, "S": 204, "KR": 190, "PR": 190}.get(pos)
    heft = max(-4, min(4, round((man.get("weight", 0) - usual) / usual * 45))) if usual and man.get("weight") else 0
    touch = (man.get("espn") or sum(map(ord, man["name"]))) % 7 - 3
    raw = {
        "SPD": base + (4 if skill else -14 if line else 1 if runner else -18 if pos == "QB" else -22 if kick else -4 if pos == "TE" else 0) - heft,
        "STR": base + (6 if line else -6) + heft,
        "AGI": base + (3 if skill else -2 if runner else -8) - heft // 2,
        "ACC": base + (3 if skill else -6) - heft // 2,
        "AWR": base + (touch // 2),
        "CAT": base + (4 if pos in ("WR", "TE") else -12) + (touch if pos in ("WR", "TE", "HB") else 0),
        "CIT": base + (3 if pos in ("WR", "TE") else -14) + heft // 2,
        "RTE": base + (4 if pos in ("WR", "TE") else -14) - touch,
        "THP": base + (6 if pos == "QB" else -30) + touch,
        "THA": base + (4 if pos == "QB" else -32) - touch,
        "TRK": base + (4 if pos in ("HB", "FB", "TE") else -14) + heft,
        "ELU": base + (4 if pos in ("HB", "WR", "KR", "PR") else -14) - heft,
        "TAK": base + (5 if pos in ("MLB", "OLB", "S", "DE", "DT") else -26) + touch // 2,
        "HTP": base + (4 if pos in ("MLB", "S", "OLB") else -22) + heft,
        "ZCV": base + (4 if pos in ("CB", "S", "MLB") else -25) - touch // 2,
        "KPW": base + (6 if kick else -35) + touch,
        "KAC": base + (4 if kick else -35) - touch,
    }
    return {k: max(50 if k in ("SPD", "STR", "AGI", "ACC") else 45, min(99, v)) for k, v in raw.items()}


def card(cid, man, pos, era, team, program, old=None):
    old = old or {}
    espn = man.get("espn")
    return {"id": cid, "firstName": old.get("firstName") or man["first"], "lastName": old.get("lastName") or man["last"],
            "teamAbbr": team, "jerseyNumber": (old.get("jerseyNumber") if old and team == old.get("teamAbbr") else 0) or man.get("jersey") or old.get("jerseyNumber") or 0, "position": pos, "era": era, "programName": program,
            "boostStat": old.get("boostStat"), "boostAmount": old.get("boostAmount", 0), "espnId": espn,
            "photo": "e%d" % espn if espn else cid, "_man": man}


def base_cards(originals):
    """Everybody's ordinary card, best first at each position."""
    order = {}
    for pos, count, names in re.findall(r"^\[(\w+) (\d+)\] (.+)$", load("card_ranks.txt"), re.M):
        taken, ranked = set(), []
        olds = {norm(o["firstName"] + o["lastName"]): o for o in originals if o["position"] == pos and not o["_themed"]}

        def add(name, man):
            key = norm(name)
            if key in taken:
                return
            old = olds.get(key)
            if man is None and old is None:
                problems.append("no %s called %s" % (pos, name))
                return
            taken.add(key)
            man = man or {"name": name, "first": old["firstName"], "last": old["lastName"], "espn": None}
            now = bool(man.get("team"))
            era = "current2026" if now else old["era"] if old else "classic2015"
            team = man.get("team") or (old["teamAbbr"] if old else man.get("old"))
            if old and old["era"] == "classic2015":
                era, team = old["era"], old["teamAbbr"]
            ranked.append(card(old["id"] if old else "p%d%s" % (man["espn"], pos.lower() if pos in ("KR", "PR") else ""), man, pos, era, team, old["programName"] if old else "", old))

        for name in names.split(", "):
            add(name, find(name, pos))
        starters = [o for o in olds.values() if o["programName"] == STARTERS]
        for old in olds.values():
            if old["programName"] != STARTERS:
                add(old["firstName"] + " " + old["lastName"], find(old["firstName"] + " " + old["lastName"], pos))
        if pos in ("KR", "PR"):
            men = [m for m in pool if pos.lower() in m["returns"] and m["pos"] in KIN[pos]]
            now, then = sorted(men, key=lambda m: -m["now"]), []
        else:
            men = [m for m in pool if m["pos"] == pos]
            now = sorted([m for m in men if m["team"]], key=lambda m: -m["now"])
            then = sorted([m for m in men if not m["team"] and m["old"] and m["then"] > 0], key=lambda m: -m["then"])
        turn = 0
        while len(ranked) < int(count) - len(starters) and (now or then):
            side = then if turn % 5 in (1, 3) and then or not now else now
            man = side.pop(0)
            if norm(man["name"]) not in {norm(s["firstName"] + s["lastName"]) for s in starters}:
                add(man["name"], man)
            turn += 1
        for old in starters:
            add(old["firstName"] + " " + old["lastName"], find(old["firstName"] + " " + old["lastName"], pos))
        order[pos] = ranked
    return order


def themed_cards(originals):
    found = []
    for old in originals:
        if not old["_themed"]:
            continue
        name = old["firstName"] + " " + old["lastName"]
        # Nobody from before these records has a photo on file there, only a namesake.
        retro = old["era"] in ("retroLegend", "themedProgram")
        man = find(name, old["position"])
        if man and retro and not (man["cls"] or man["then"]):
            man = None
        man = man or {"name": name, "first": old["firstName"], "last": old["lastName"], "espn": None}
        team = man.get("team") if old["era"] == "current2026" and man.get("team") else old["teamAbbr"]
        found.append((old["baseOvr"] - 4, card(old["id"], man, old["position"], old["era"], team, old["programName"], old)))
    for program, names in re.findall(r"^(\w[^:#\n]+): (.+)$", load("card_themes.txt"), re.M):
        if program not in PROGRAM_IDS:
            continue
        for entry in names.split(", "):
            m = re.match(r"(.+?)(?: (20\d\d))? (\d\d)$", entry)
            name, year, rating = m[1], m[2], int(m[3])
            man = find(name)
            team = man and (man["team"] if not year else man["clubs"].get(year) or man["old"])
            if not team:
                problems.append("no club for %s %s %s" % (program, name, year))
                continue
            era = "current2026" if not year else "classic2015" if int(year) in (2014, 2015, 2016) else "themedProgram"
            if program == "Ultimate Legend":
                era = "retroLegend"
            found.append((rating, card("%s_%d" % (PROGRAM_IDS[program], man["espn"]), man, man["pos"], era, team, program)))
    return found


def spread(weights, count):
    """Turns relative weights per overall into whole numbers of cards that add up to count."""
    total = sum(weights.values())
    exact = {k: v * count / total for k, v in weights.items()}
    whole = {k: int(v) for k, v in exact.items()}
    for k in sorted(exact, key=lambda k: whole[k] - exact[k])[:count - sum(whole.values())]:
        whole[k] += 1
    return [k for k in sorted(whole) for _ in range(whole[k])]


def main():
    originals = load("card_originals.json")
    for old in originals:
        old["_themed"] = not old["programName"].startswith("Base") and old["programName"] != STARTERS
    themed = themed_cards(originals)
    order = base_cards(originals)
    free = [t for t in themed if t[1]["id"] not in PINNED]
    free.sort(key=lambda t: t[0])
    for ovr, (_, c) in zip(spread({o: SPREAD[o] * THEMED(o) for o in range(76, 99)}, len(free)), free):
        c["baseOvr"] = ovr
    themed = [c for _, c in themed]
    # Base cards: the same curve for every position, so no position runs out of steps.
    lined = []
    for ranked in order.values():
        for i, c in enumerate(reversed(ranked)):
            lined.append(((i + .5) / len(ranked), c))
    lined.sort(key=lambda t: t[0])
    for ovr, (_, c) in zip(spread({o: SPREAD[o] * (1 - THEMED(o)) for o in range(60, 94)}, len(lined)), lined):
        c["baseOvr"] = ovr
    cards = themed + [c for ranked in order.values() for c in ranked]
    best_base = {norm(c["firstName"] + c["lastName"]): c["baseOvr"] for c in cards if c not in themed}
    ids = Counter(c["id"] for c in cards)
    problems.extend("two cards called " + k for k, n in ids.items() if n > 1)
    missing = {o["id"] for o in originals} - set(ids)
    problems.extend("lost card " + k for k in missing)
    clubs = {t["abbr"] for t in json.load(open(CATALOG, encoding="utf-8"))["teams"]}
    for c in cards:
        ovr = c["baseOvr"] = PINNED.get(c["id"]) or c["baseOvr"]
        special = c in themed
        if special:
            floor = min(98, best_base.get(norm(c["firstName"] + c["lastName"]), 0) + 2)
            if ovr < floor:
                ovr = c["baseOvr"] = floor
        tier = "bronze" if ovr < 70 else "silver" if ovr < 80 else "gold" if ovr < 90 else "elite" if ovr < 98 else "master"
        c["tier"] = tier
        if not special and c["programName"] != STARTERS:
            c["programName"] = "Base " + tier.capitalize()
        if special and ovr >= 92 and not c["boostStat"]:
            c["boostStat"], c["boostAmount"] = BOOSTS[c["position"]], 3 if ovr >= 96 else 2
        if not special:
            c["boostStat"], c["boostAmount"] = None, 0
        c["setOnly"] = c["id"] in SET_ONLY
        c["isAuctionable"] = not c["setOnly"] and c["programName"] != STARTERS
        # Selling a card back is worth a little more the better it is, and far less than it costs.
        c["quicksellCoins"] = 50 if not c["isAuctionable"] else round(60 * 1.105 ** (ovr - 60) / 10) * 10
        c["stats"] = stats(c["position"], ovr, c["_man"])
        if c["teamAbbr"] not in clubs:
            problems.append("no such club %s for %s" % (c["teamAbbr"], c["id"]))
        del c["_man"]
    cards.sort(key=lambda c: (-c["baseOvr"], c["lastName"], c["id"]))
    # Only the players change; the rest of the file stays as it is, line for line.
    with open(CATALOG, encoding="utf-8", newline="") as f:
        text = f.read()
    end = "\r\n" if "\r\n" in text else "\n"
    start = text.index('"players": [')
    stop = re.compile(r"^  \]", re.M).search(text, start).end()
    rows = ("," + end).join("    " + json.dumps(c, ensure_ascii=False) for c in cards)
    text = text[:start] + '"players": [' + end + rows + end + "  ]" + text[stop:]
    json.loads(text)
    with open(CATALOG, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print("%d cards, %d themed, %d players" % (len(cards), len(themed), len({c["photo"] for c in cards})))
    tens = Counter(c["baseOvr"] // 5 * 5 for c in cards)
    print("overalls:", ", ".join("%d-%d: %d" % (k, k + 4, tens[k]) for k in sorted(tens)), "| 99s:", [c["lastName"] for c in cards if c["baseOvr"] == 99])
    print("tiers:", dict(Counter(c["tier"] for c in cards)), dict(Counter(c["era"] for c in cards)))
    print("photos not from ESPN:", [c["id"] for c in cards if not c["espnId"]])
    for p in problems:
        print("PROBLEM", p)
    if "--report" in sys.argv:
        for pos in order:
            print(pos, ", ".join("%s%s %d" % (c["lastName"], "" if c["programName"].startswith("Base") else "*", c["baseOvr"]) for c in cards if c["position"] == pos))


if __name__ == "__main__":
    main()
