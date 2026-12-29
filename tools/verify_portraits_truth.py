import json, os, urllib.request, urllib.parse, importlib.util

cat = json.load(open("godot/GridironClassic/data/seed_catalog.json", "r", encoding="utf-8"))
p_dir = "godot/GridironClassic/assets/players"
headers = {"User-Agent": "GridironClassicVerify/1.0"}

spec = importlib.util.spec_from_file_location("fp", "tools/fetch_all_player_photos.py")
fp_mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fp_mod)

mismatches = []
verified = 0
no_espn_id = []
for p in cat["players"]:
    pid = p["id"]
    full = f"{p['firstName']} {p['lastName']}"
    eid = p.get("espnId") or fp_mod.KNOWN_ESPN.get(pid)
    if eid:
        try:
            req = urllib.request.Request(f"https://site.web.api.espn.com/apis/common/v3/sports/football/nfl/athletes/{eid}", headers=headers)
            data = json.loads(urllib.request.urlopen(req, timeout=5).read().decode("utf-8"))
            ath = data.get("athlete", data)
            aname = ath.get("displayName", "")
            if p["lastName"].lower().replace(".", "") not in aname.lower().replace(".", ""):
                mismatches.append((pid, full, eid, aname))
            else:
                verified += 1
        except Exception as e:
            mismatches.append((pid, full, eid, f"ERR:{e}"))
    else:
        no_espn_id.append((pid, full, os.path.getsize(os.path.join(p_dir, pid + ".png"))))

print(f"Verified ESPN IDs: {verified}, Mismatches: {len(mismatches)}, Without static ESPN ID (used search/wiki): {len(no_espn_id)}")
for m in mismatches:
    print("  MISMATCH:", m)
for x in no_espn_id:
    print("  NO STATIC ID:", x)
