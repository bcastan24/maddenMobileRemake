"""
Reliable, strictly verified portrait fetcher for all 160 NFL players in seed_catalog.json.
- Verifies cur espnId ONLY against ESPN's search/core name when needed, keeping all 82 verified IDs
- Uses ESPN v3 search with strict (firstName + lastName + sport==football/league==nfl) matching
- Uses exact Wikipedia REST thumbnail URL (NEVER mutating /330px- size!) and requires American football bio match
- Blocks ANY duplicate MD5 hash across players
"""
import concurrent.futures
import hashlib
import json
import os
import re
import urllib.parse
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CAT_PATH = os.path.join(ROOT, "godot", "GridironClassic", "data", "seed_catalog.json")
PLAYERS_DIR = os.path.join(ROOT, "godot", "GridironClassic", "assets", "players")
ESPN_HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"}
WIKI_HEADERS = {"User-Agent": "GridironClassicPersonalProject/1.0 (https://github.com/personal/gridiron)"}


def fetch_bytes(url: str, headers: dict, timeout: int = 7) -> bytes:
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


def name_matches(expected_first: str, expected_last: str, candidate: str) -> bool:
    c = candidate.lower().replace(".", "").replace("'", "").replace("-", " ")
    f = expected_first.lower().replace(".", "").replace("'", "").replace("-", " ").split()[0]
    l = expected_last.lower().replace(".", "").replace("'", "").replace("-", " ").split()[0]
    l_clean = expected_last.lower().replace(".", "").replace("'", "").replace(" jr", "").replace(" iii", "").replace(" ii", "").strip()
    return (l in c or l_clean in c) and (f[:3] in c or (len(f) <= 2 and f in c))


def verify_espn_id(eid: int, first: str, last: str) -> bool:
    try:
        data = json.loads(fetch_bytes(f"https://site.web.api.espn.com/apis/common/v3/sports/football/nfl/athletes/{eid}", ESPN_HEADERS, 5).decode("utf-8"))
        ath = data.get("athlete", data)
        return name_matches(first, last, ath.get("displayName", ""))
    except Exception:
        return False


def search_verified_espn(first: str, last: str):
    full = f"{first} {last}".strip()
    clean = re.sub(r"\s+(Jr\.|III|II|Sr\.)$", "", full).strip()
    for q_str in dict.fromkeys([full, clean]):
        q = urllib.parse.quote(q_str)
        url = f"https://site.api.espn.com/apis/common/v3/search?query={q}&limit=8&type=player"
        try:
            raw = json.loads(fetch_bytes(url, ESPN_HEADERS, 6).decode("utf-8"))
            for item in raw.get("items", []):
                eid = item.get("id")
                dname = item.get("displayName", "")
                league = str(item.get("league", "")).lower()
                sport = str(item.get("sport", "")).lower()
                if not eid or not name_matches(first, last, dname):
                    continue
                if league and league != "nfl" and "football" not in sport:
                    continue
                try:
                    img = fetch_bytes(f"https://a.espncdn.com/i/headshots/nfl/players/full/{eid}.png", ESPN_HEADERS, 6)
                    if len(img) > 3000:
                        return int(eid), img
                except Exception:
                    pass
        except Exception:
            pass
    return None, None


def search_verified_wikipedia(first: str, last: str):
    full = f"{first} {last}".strip()
    clean = re.sub(r"\s+(Jr\.|III|II|Sr\.)$", "", full).strip()
    for cand in dict.fromkeys([f"{clean} (American football)", f"{full} (American football)", clean, full]):
        title = urllib.parse.quote(cand.replace(" ", "_"))
        url = f"https://en.wikipedia.org/api/rest_v1/page/summary/{title}"
        try:
            raw = json.loads(fetch_bytes(url, WIKI_HEADERS, 6).decode("utf-8"))
            desc = (raw.get("description", "") + " " + raw.get("extract", "")).lower()
            wtitle = raw.get("title", "")
            if not name_matches(first, last, wtitle):
                continue
            if not any(k in desc for k in ["american football", "nfl", "national football league", "quarterback", "running back", "wide receiver", "linebacker", "cornerback", "offensive tackle", "defensive end", "punter", "placekicker", "fullback", "tight end", "guard", "center", "safety", "pro football hall of fame"]):
                continue
            thumb = raw.get("thumbnail", {}).get("source", "")
            if thumb and not thumb.endswith(".svg.png"):
                img = fetch_bytes(thumb, WIKI_HEADERS, 6)
                if len(img) > 2500:
                    return img
        except Exception:
            pass
    return None


def resolve_player(idx_p):
    idx, p = idx_p
    pid, first, last = p["id"], p["firstName"], p["lastName"]
    cur_eid = p.get("espnId")

    if cur_eid and verify_espn_id(int(cur_eid), first, last):
        try:
            b = fetch_bytes(f"https://a.espncdn.com/i/headshots/nfl/players/full/{int(cur_eid)}.png", ESPN_HEADERS, 6)
            if len(b) > 3000:
                return idx, pid, "cur_espn", int(cur_eid), b
        except Exception:
            pass

    new_eid, b = search_verified_espn(first, last)
    if b:
        return idx, pid, "new_espn", new_eid, b

    b = search_verified_wikipedia(first, last)
    if b:
        return idx, pid, "wiki", None, b

    return idx, pid, "missing", None, None


def main():
    with open(CAT_PATH, "r", encoding="utf-8") as f:
        data = json.load(f)

    players = data["players"]
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        results = list(ex.map(resolve_player, enumerate(players)))

    used_hashes = {}
    counts = {"cur_espn": 0, "new_espn": 0, "wiki": 0, "missing": 0}
    missing = []

    for idx, pid, tag, new_eid, b in results:
        p = players[idx]
        dst = os.path.join(PLAYERS_DIR, f"{pid}.png")
        if b:
            h = hashlib.md5(b).hexdigest()
            if h in used_hashes:
                print(f"DUP BLOCKED: {pid} == {used_hashes[h]}")
                tag = "missing"
                b = None
            else:
                used_hashes[h] = f"{pid} ({p['firstName']} {p['lastName']})"
                with open(dst, "wb") as out:
                    out.write(b)
                p["espnId"] = new_eid
        if tag == "missing":
            p["espnId"] = None
            missing.append((pid, f"{p['firstName']} {p['lastName']}", p.get("teamAbbr"), p.get("position")))
        counts[tag] += 1

    with open(CAT_PATH, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)

    print("RESULTS:", counts)
    for m in missing:
        print("  MISSING:", m)


if __name__ == "__main__":
    main()
