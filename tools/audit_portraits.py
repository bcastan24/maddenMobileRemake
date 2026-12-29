import json, hashlib, os

cat_path = os.path.join("godot", "GridironClassic", "data", "seed_catalog.json")
p_dir = os.path.join("godot", "GridironClassic", "assets", "players")
data = json.load(open(cat_path, "r", encoding="utf-8"))

hashes = {}
missing = []
small = []
for p in data["players"]:
    pid = p["id"]
    fp = os.path.join(p_dir, pid + ".png")
    if not os.path.exists(fp):
        missing.append(pid)
        continue
    b = open(fp, "rb").read()
    h = hashlib.md5(b).hexdigest()
    hashes.setdefault(h, []).append((pid, f"{p['firstName']} {p['lastName']}", p.get("teamAbbr"), p.get("espnId"), len(b)))
    if len(b) < 22000:
        small.append((pid, f"{p['firstName']} {p['lastName']}", len(b)))

dups = [v for v in hashes.values() if len(v) > 1]
print(f"Total players: {len(data['players'])}, Missing: {len(missing)}, Unique hashes: {len(hashes)}, Dup groups: {len(dups)}, Small(<22KB): {len(small)}")
for g in dups:
    print("DUP GROUP:", g)
for s in small[:30]:
    print("SMALL:", s)
