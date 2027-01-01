"""Downloads the portrait behind every card that has an ESPN id and does not have one yet.

  python tools/fetch_portraits.py          fetch what is missing
  python tools/fetch_portraits.py --check  also look up the name behind every id again

A picture is only saved once ESPN's own record for that id carries the player's name, and
pictures that turn up under two ids (a placeholder, say) are reported. Personal use only.
"""
import concurrent.futures
import hashlib
import json
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "..", "godot", "GridironClassic")
PHOTOS = os.path.join(GAME, "assets", "players")
RECORD = "https://sports.core.api.espn.com/v2/sports/football/leagues/nfl/athletes/%d"
PICTURE = "https://a.espncdn.com/combiner/i?img=/i/headshots/nfl/players/full/%d.png&w=300&h=300&scale=crop"


def get(url):
    for attempt in range(3):
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "portrait-fetch/1.0"}), timeout=15).read()
        except Exception as error:
            problem = error
    raise problem


def plain(name):
    name = name.lower().replace("patrick surtain", "pat surtain").replace("michael vick", "mike vick")
    return re.sub(r"[^a-z]", "", re.sub(r"\b(jr|sr|ii|iii|iv|v)\b\.?", "", name))


def fetch(card, check):
    path = os.path.join(PHOTOS, card["photo"] + ".png")
    have = os.path.exists(path)
    name = card["firstName"] + " " + card["lastName"]
    try:
        if check or not have:
            listed = json.loads(get(RECORD % card["espnId"])).get("displayName", "")
            if plain(listed) != plain(name):
                return "WRONG MAN  %s is %s, not %s" % (card["espnId"], listed, name)
        if not have:
            data = get(PICTURE % card["espnId"])
            if data[:4] != b"\x89PNG" or len(data) < 8000:
                return "NO PICTURE  %s %s (%d bytes)" % (card["espnId"], name, len(data))
            with open(path, "wb") as f:
                f.write(data)
    except Exception as error:
        return "FAILED  %s %s: %s" % (card["espnId"], name, error)
    return ""


def main():
    with open(os.path.join(GAME, "data", "seed_catalog.json"), encoding="utf-8") as f:
        cards = json.load(f)["players"]
    people = list({c["photo"]: c for c in cards if c["espnId"]}.values())
    with concurrent.futures.ThreadPoolExecutor(8) as crew:
        bad = [b for b in crew.map(lambda c: fetch(c, "--check" in sys.argv), people) if b]
    seen = {}
    for photo in sorted({c["photo"] for c in cards}):
        path = os.path.join(PHOTOS, photo + ".png")
        if not os.path.exists(path):
            bad.append("MISSING  " + photo)
            continue
        with open(path, "rb") as f:
            key = hashlib.md5(f.read()).hexdigest()
        if key in seen:
            bad.append("SAME PICTURE  %s and %s" % (seen[key], photo))
        seen[key] = photo
    print("%d people, %d problems" % (len(people), len(bad)))
    print("\n".join(bad))


if __name__ == "__main__":
    main()
