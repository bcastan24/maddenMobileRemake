import json
import os
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CAT = os.path.join(ROOT, "godot", "GridironClassic", "data", "seed_catalog.json")
PLAYERS_DIR = os.path.join(ROOT, "godot", "GridironClassic", "assets", "players")
TEAMS_DIR = os.path.join(ROOT, "godot", "GridironClassic", "assets", "teams")
FONTS_DIR = os.path.join(ROOT, "godot", "GridironClassic", "assets", "fonts")

os.makedirs(FONTS_DIR, exist_ok=True)

with open(CAT, "r", encoding="utf-8") as f:
    data = json.load(f)

headers = {"User-Agent": "Mozilla/5.0"}

def fetch(url, dst):
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=8) as r:
        content = r.read()
        if len(content) > 1000:
            with open(dst, "wb") as out:
                out.write(content)
            return True
    return False

# Open-source Bebas Neue / Oswald condensed sports fonts
font_ok = False
for fname, furl in [
    ("BebasNeue.ttf", "https://github.com/google/fonts/raw/main/ofl/bebasneue/BebasNeue-Regular.ttf"),
    ("Oswald.ttf", "https://github.com/google/fonts/raw/main/ofl/oswald/Oswald%5Bwght%5D.ttf"),
]:
    try:
        if fetch(furl, os.path.join(FONTS_DIR, fname)):
            font_ok = True
    except Exception as e:
        print("Font skip:", fname, e)

extra_espn = {
    "mm_obj_99": 16733, "dom_gronk_99": 13229, "cl16_brady_96": 2330,
    "cl16_manning_96": 1428, "cl16_newton_97": 13994, "cl16_peterson_94": 10452,
    "cl16_ab_97": 13934, "cl16_julio_96": 13982, "cl16_sherman_95": 14086,
    "cl16_kuechly_96": 14877, "cl16_watt_99": 13979, "cl16_donald_96": 16716,
    "cl16_miller_97": 13976, "cl16_brees_93": 2580, "cl16_wilson_94": 14881,
    "cl16_chancellor_95": 13380, "cl16_bell_95": 15825
}

team_hits = 0
for t in data["teams"]:
    abbr = t["abbr"].lower()
    if abbr == "was": abbr = "wsh"
    url = f"https://a.espncdn.com/i/teamlogos/nfl/500/{abbr}.png"
    try:
        if fetch(url, os.path.join(TEAMS_DIR, f"{t['abbr']}.png")):
            team_hits += 1
    except Exception:
        pass

player_hits = 0
for p in data["players"]:
    eid = p.get("espnId") or extra_espn.get(p["id"])
    if not eid:
        continue
    url = f"https://a.espncdn.com/i/headshots/nfl/players/full/{eid}.png"
    try:
        if fetch(url, os.path.join(PLAYERS_DIR, f"{p['id']}.png")):
            player_hits += 1
    except Exception:
        pass

print(f"Downloaded font={font_ok}, teams={team_hits}/32, players={player_hits}")
