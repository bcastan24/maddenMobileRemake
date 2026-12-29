import json, os, urllib.request, urllib.parse

CAT_PATH = os.path.join("godot", "GridironClassic", "data", "seed_catalog.json")
P_DIR = os.path.join("godot", "GridironClassic", "assets", "players")
H_ESPN = {"User-Agent": "Mozilla/5.0"}
H_WIKI = {"User-Agent": "GridironClassicPersonal/1.0 (https://localhost)"}

def fetch(url, headers):
    return urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=6).read()

def espn_check_save(pid, eid, expected_name):
    data = json.loads(fetch(f"https://site.web.api.espn.com/apis/common/v3/sports/football/nfl/athletes/{eid}", H_ESPN).decode())
    dname = data.get("athlete", data).get("displayName", "")
    img = fetch(f"https://a.espncdn.com/i/headshots/nfl/players/full/{eid}.png", H_ESPN)
    open(os.path.join(P_DIR, f"{pid}.png"), "wb").write(img)
    print(f"ESPN OK: {pid} -> {dname} (expected {expected_name}, {len(img)}B)")
    return dname

def espn_search_save(pid, q):
    raw = json.loads(fetch(f"https://site.api.espn.com/apis/common/v3/search?query={urllib.parse.quote(q)}&limit=5&type=player", H_ESPN).decode())
    for it in raw.get("items", []):
        if it.get("sport") == "football":
            eid = it["id"]
            try:
                img = fetch(f"https://a.espncdn.com/i/headshots/nfl/players/full/{eid}.png", H_ESPN)
                if len(img) > 3000:
                    open(os.path.join(P_DIR, f"{pid}.png"), "wb").write(img)
                    print(f"SEARCH OK: {pid} -> {it['displayName']} (id={eid}, {len(img)}B)")
                    return it["displayName"], int(eid)
            except Exception:
                pass
    return None, None

def wiki_save(pid, titles):
    for t in titles:
        try:
            raw = json.loads(fetch(f"https://en.wikipedia.org/api/rest_v1/page/summary/{urllib.parse.quote(t)}", H_WIKI).decode())
            th = raw.get("thumbnail", {}).get("source", "")
            if th and not th.endswith(".svg.png"):
                img = fetch(th, H_WIKI)
                open(os.path.join(P_DIR, f"{pid}.png"), "wb").write(img)
                print(f"WIKI OK: {pid} -> {raw.get('title')} ({len(img)}B)")
                return True
        except Exception:
            pass
    return False

cat = json.load(open(CAT_PATH, "r", encoding="utf-8"))
by_id = {p["id"]: p for p in cat["players"]}

# 1. J.J. Watt (13979), Eric Fisher (KC 2015 OT -> replaces missing Mitchell Van Dyk), Mike Catapano/Allen Bailey -> Allen Bailey or Tamba Hali
espn_check_save("cl16_jjwatt_98", 13979, "J.J. Watt")
by_id["cl16_jjwatt_98"]["espnId"] = 13979

# 2. Frank Ragnow, Jimmy Smith, Nate Allen via search or Wiki
if not espn_search_save("cur_ragnow_91", "Frank Ragnow")[0]:
    wiki_save("cur_ragnow_91", ["Frank_Ragnow"])

if not wiki_save("cl16_smith_83", ["Jimmy_Smith_(cornerback)"]):
    espn_search_save("cl16_smith_83", "Jimmy Smith")

if not wiki_save("cl16_allen_83", ["Nate_Allen_(safety)"]):
    espn_search_save("cl16_allen_83", "Nate Allen")

# 3. Replace obscure missing-headshot depth names with real 2015 NFL starters from same teams!
replacements = [
    ("s_wr_2", "Ted", "Ginn", "CAR", 13),
    ("b_ot_1", "Eric", "Fisher", "KC", 72),
    ("b_de_1", "Tamba", "Hali", "KC", 91),
]
for pid, fn, ln, abbr, num in replacements:
    dname, eid = espn_search_save(pid, f"{fn} {ln}")
    if dname:
        by_id[pid]["firstName"] = fn
        by_id[pid]["lastName"] = ln
        by_id[pid]["teamAbbr"] = abbr
        by_id[pid]["jerseyNumber"] = num
        by_id[pid]["espnId"] = eid
    elif wiki_save(pid, [f"{fn}_{ln}", f"{fn}_{ln}_(American_football)"]):
        by_id[pid]["firstName"] = fn
        by_id[pid]["lastName"] = ln
        by_id[pid]["teamAbbr"] = abbr
        by_id[pid]["jerseyNumber"] = num
        by_id[pid]["espnId"] = None

json.dump(cat, open(CAT_PATH, "w", encoding="utf-8"), indent=2)
