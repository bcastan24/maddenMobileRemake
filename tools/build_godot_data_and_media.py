import json
import math
import os
import random
import re
import struct
import wave

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SWIFT_TEAMS = os.path.join(ROOT, "ios", "GridironClassic", "Data", "SeedTeamsAndPlayers.swift")
SWIFT_CAT = os.path.join(ROOT, "ios", "GridironClassic", "Data", "SeedCatalogs.swift")
OUT_JSON = os.path.join(ROOT, "godot", "GridironClassic", "data", "seed_catalog.json")
AUDIO_DIR = os.path.join(ROOT, "godot", "GridironClassic", "assets", "audio")


def parse_teams_and_players():
    with open(SWIFT_TEAMS, "r", encoding="utf-8") as f:
        text = f.read()

    teams = []
    team_pat = re.compile(
        r'NFLTeam\(id:\s*"([^"]+)",\s*city:\s*"([^"]+)",\s*name:\s*"([^"]+)",\s*abbr:\s*"([^"]+)",\s*'
        r'conference:\s*\.([A-Za-z]+),\s*division:\s*\.([A-Za-z]+),\s*primaryHex:\s*(0x[0-9A-Fa-f]+),\s*'
        r'secondaryHex:\s*(0x[0-9A-Fa-f]+),\s*stadiumName:\s*"([^"]+)",\s*playbookStyle:\s*"([^"]+)"\)'
    )
    for m in team_pat.finditer(text):
        teams.append({
            "id": m.group(1),
            "city": m.group(2),
            "name": m.group(3),
            "abbr": m.group(4),
            "conference": m.group(5),
            "division": m.group(6),
            "primaryHex": m.group(7).replace("0x", "#"),
            "secondaryHex": m.group(8).replace("0x", "#"),
            "stadiumName": m.group(9),
            "playbookStyle": m.group(10),
        })

    players = []
    card_pat = re.compile(
        r'card\("([^"]+)",\s*"([^"]+)",\s*"([^"]+)",\s*"([^"]+)",\s*(\d+),\s*\.([A-Za-z]+),\s*\.([A-Za-z0-9]+),\s*"([^"]+)",\s*\.([a-z]+),\s*(\d+)([^\)]*)\)'
    )
    for m in card_pat.finditer(text):
        extra = m.group(11)
        auctionable = "false" not in re.findall(r'auctionable:\s*(true|false)', extra)
        espn_m = re.search(r'espnId:\s*(\d+)', extra)
        boost_stat_m = re.search(r'boostStat:\s*\.([A-Z]+)', extra)
        boost_amt_m = re.search(r'boostAmt:\s*(\d+)', extra)
        spd_m = re.search(r'spdDelta:\s*(-?\d+)', extra)
        str_m = re.search(r'strDelta:\s*(-?\d+)', extra)

        ovr = int(m.group(10))
        pos = m.group(6)
        spd_delta = int(spd_m.group(1)) if spd_m else 0
        str_delta = int(str_m.group(1)) if str_m else 0

        base = max(52, min(97, ovr))
        is_skill = pos in ("WR", "HB", "CB", "S", "KR", "PR")
        is_line = pos in ("OT", "OG", "C", "DT", "DE")
        is_qb = pos == "QB"
        is_kick = pos in ("K", "P")
        stats = {
            "SPD": min(99, max(50, base + (4 if is_skill else (-14 if is_line else 0)) + spd_delta)),
            "STR": min(99, max(50, base + (6 if is_line else -6) + str_delta)),
            "AGI": min(99, max(50, base + (3 if is_skill else -8))),
            "ACC": min(99, max(50, base + (3 if is_skill else -6))),
            "AWR": base,
            "CAT": min(99, max(45, base + (4 if pos in ("WR", "TE") else -12))),
            "CIT": min(99, max(45, base + (3 if pos in ("WR", "TE") else -14))),
            "RTE": min(99, max(45, base + (4 if pos in ("WR", "TE") else -14))),
            "THP": min(99, max(45, base + (6 if is_qb else -30))),
            "THA": min(99, max(45, base + (4 if is_qb else -32))),
            "TRK": min(99, max(45, base + (4 if pos in ("HB", "FB", "TE") else -14))),
            "ELU": min(99, max(45, base + (4 if pos in ("HB", "WR", "KR") else -14))),
            "TAK": min(99, max(45, base + (5 if pos in ("MLB", "OLB", "S", "DE", "DT") else -26))),
            "HTP": min(99, max(45, base + (4 if pos in ("MLB", "S", "OLB") else -22))),
            "ZCV": min(99, max(45, base + (4 if pos in ("CB", "S", "MLB") else -25))),
            "KPW": min(99, max(45, base + (6 if is_kick else -35))),
            "KAC": min(99, max(45, base + (4 if is_kick else -35))),
        }

        tier = m.group(9)
        qs = 25000 if tier == "master" else (10000 if tier == "elite" else (1200 if tier == "gold" else (350 if tier == "silver" else 100)))
        if not auctionable:
            qs = 100

        players.append({
            "id": m.group(1),
            "firstName": m.group(2),
            "lastName": m.group(3),
            "teamAbbr": m.group(4),
            "jerseyNumber": int(m.group(5)),
            "position": pos,
            "era": m.group(7),
            "programName": m.group(8),
            "tier": tier,
            "baseOvr": ovr,
            "isAuctionable": auctionable,
            "quicksellCoins": qs,
            "boostStat": boost_stat_m.group(1) if boost_stat_m else None,
            "boostAmount": int(boost_amt_m.group(1)) if boost_amt_m else 0,
            "espnId": int(espn_m.group(1)) if espn_m else None,
            "stats": stats,
        })

    return teams, players


def generate_catalog_json():
    teams, players = parse_teams_and_players()
    catalog = {
        "teams": teams,
        "players": players,
        "collectibles": [
            {"id": "trophy_bronze", "title": "Bronze Trophy", "description": "Trade in Sets for Silver Trophies or Player Packs.", "category": "trophy", "tier": "bronze", "quicksellCoins": 100},
            {"id": "trophy_silver", "title": "Silver Trophy", "description": "Trade 5 Silver Trophies for a Gold Trophy.", "category": "trophy", "tier": "silver", "quicksellCoins": 350},
            {"id": "trophy_gold", "title": "Gold Trophy", "description": "Used in Team Sets, Flashbacks, and Elite Upgrades.", "category": "trophy", "tier": "gold", "quicksellCoins": 1500},
            {"id": "trophy_elite", "title": "Elite Trophy", "description": "Premier Set currency for Legends and Masters.", "category": "trophy", "tier": "elite", "quicksellCoins": 6500},
            {"id": "col_domination", "title": "Domination Collectible", "description": "Earned from NFL Domination Live Events toward 99 OVR Gronkowski.", "category": "domination", "tier": "elite", "quicksellCoins": 250},
            {"id": "col_freeze", "title": "Frozen Collectible", "description": "Seasonal Ultimate Freeze token for 99 OVR Bo Jackson.", "category": "promo", "tier": "gold", "quicksellCoins": 500},
            {"id": "col_h2h_master", "title": "H2H Master Collectible", "description": "Earned by climbing Head-to-Head Divisions toward Mobile Master OBJ.", "category": "h2hCollectible", "tier": "master", "quicksellCoins": 0},
            {"id": "col_season_master", "title": "Season Master Collectible", "description": "Earned by winning a 16-game Season Super Bowl.", "category": "seasonCollectible", "tier": "master", "quicksellCoins": 0},
            {"id": "col_qs_10k", "title": "10,000 Coin Quicksell", "description": "Redeem immediately for 10,000 Coins.", "category": "quicksell", "tier": "gold", "quicksellCoins": 10000},
        ],
        "packs": [
            {"id": "pack_starter", "title": "Welcome Pack", "subtitle": "2 Gold Players + 3 Silver Players", "category": "Featured", "ribbonTag": "", "costCoins": 0, "costCash": 0, "cardCount": 5, "guaranteedElite": False, "guaranteedGoldCount": 2, "trophyCount": 0, "eraFilter": "", "foil": "pack_welcome_foil.png"},
            {"id": "pack_pro", "title": "Pro Pack", "subtitle": "The fan-favorite pack: 1 Gold or better, 2 Silver, 2 Bronze + Trophy.", "category": "Player Packs", "ribbonTag": "#1 ITEM", "costCoins": 7500, "costCash": 150, "cardCount": 5, "guaranteedElite": False, "guaranteedGoldCount": 1, "trophyCount": 1, "eraFilter": "", "foil": "pack_pro_foil.png"},
            {"id": "pack_all_pro", "title": "All-Pro Pack", "subtitle": "Contains 1 Guaranteed Elite, 3 Gold or better players, and 2 Trophies.", "category": "Player Packs", "ribbonTag": "NEW", "costCoins": 35000, "costCash": 400, "cardCount": 6, "guaranteedElite": True, "guaranteedGoldCount": 3, "trophyCount": 2, "eraFilter": "", "foil": "pack_allpro_foil.png"},
            {"id": "pack_legends", "title": "All-Era Legends Pack", "subtitle": "2 Elites (2015-16, Retro, or 2025-26 Stars) + 3 Gold players.", "category": "Featured", "ribbonTag": "NEW", "costCoins": 65000, "costCash": 700, "cardCount": 6, "guaranteedElite": True, "guaranteedGoldCount": 3, "trophyCount": 1, "eraFilter": "retroLegend", "foil": "pack_legends_foil.png"},
            {"id": "pack_freeze", "title": "Ultimate Freeze Pack", "subtitle": "Themed Winter Stars + Frozen Collectibles toward 99 OVR Bo Jackson.", "category": "Featured", "ribbonTag": "NEW", "costCoins": 50000, "costCash": 550, "cardCount": 5, "guaranteedElite": True, "guaranteedGoldCount": 2, "trophyCount": 1, "eraFilter": "themedProgram", "foil": "pack_freeze_foil.png"},
            {"id": "pack_pro_bundle", "title": "10x Pro Pack Bundle", "subtitle": "10 Pro Packs plus an Elite Bundle Topper.", "category": "Bundles", "ribbonTag": "NEW", "costCoins": 0, "costCash": 1200, "cardCount": 10, "guaranteedElite": True, "guaranteedGoldCount": 5, "trophyCount": 3, "eraFilter": "", "foil": "pack_pro_foil.png"},
        ],
        "sets": [
            {"id": "set_trophy_silver", "category": "Upgrades", "title": "Bronze Trophy Upgrade", "description": "Add 5 Bronze Trophies for a Silver Trophy & 1,500 Coins.", "reqCount": 5, "reqKind": "collectible", "reqTier": "bronze", "reqId": "trophy_bronze", "rewardPlayerId": "", "rewardPackId": "", "rewardCoins": 1500, "isRepeatable": True},
            {"id": "set_gold_upgrade", "category": "Recommended", "title": "Silver Player Exchange", "description": "Trade 5 Silver Players for an All-Pro Pack & 2,500 Coins.", "reqCount": 5, "reqKind": "player", "reqTier": "silver", "reqId": "", "rewardPlayerId": "", "rewardPackId": "pack_all_pro", "rewardCoins": 2500, "isRepeatable": True},
            {"id": "set_domination_gronk", "category": "Events", "title": "Domination 99 Gronkowski", "description": "Add 4 Domination Collectibles for 99 OVR Domination Gronk (+5 STR).", "reqCount": 4, "reqKind": "collectible", "reqTier": "elite", "reqId": "col_domination", "rewardPlayerId": "dom_gronk_99", "rewardPackId": "", "rewardCoins": 25000, "isRepeatable": False},
            {"id": "set_freeze_bo", "category": "Seasonal", "title": "Ultimate Freeze 99 Bo Jackson", "description": "Add 4 Frozen Collectibles for 99 OVR Bo Jackson (+2 SPD).", "reqCount": 4, "reqKind": "collectible", "reqTier": "gold", "reqId": "col_freeze", "rewardPlayerId": "uf_bo_99", "rewardPackId": "", "rewardCoins": 20000, "isRepeatable": False},
            {"id": "set_mm_obj", "category": "Players", "title": "Mobile Master 99 Odell Beckham", "description": "Combine 4 Elite Trophies for 99 OVR Mobile Master OBJ (+5 AWR).", "reqCount": 4, "reqKind": "collectible", "reqTier": "elite", "reqId": "trophy_elite", "rewardPlayerId": "mm_obj_99", "rewardPackId": "", "rewardCoins": 50000, "isRepeatable": False},
            {"id": "set_legends_moss", "category": "Players", "title": "Ultimate Legend 99 Randy Moss", "description": "Trade 4 Gold Players for 99 OVR Ultimate Legend Randy Moss.", "reqCount": 4, "reqKind": "player", "reqTier": "gold", "reqId": "", "rewardPlayerId": "ul_moss_99", "rewardPackId": "", "rewardCoins": 15000, "isRepeatable": True},
        ],
        "liveEvents": [
            {"id": "ev_tutorial", "title": "Training Camp Drill", "programName": "Onboarding", "description": "Complete 2 passes downfield to learn touch passing & ball-carrier skill moves.", "mapX": 50.0, "mapY": 50.0, "staminaCost": 0, "minLevel": 1, "starRating": 1.0, "isRepeatable": False, "challengeType": "passingDrill", "cpuTeamAbbr": "DAL", "firstWinCoins": 2500, "repeatCoins": 250, "xpReward": 150, "rewardCollectibleId": "trophy_bronze", "rewardPackId": "", "expiresMinutes": 9999, "isTutorial": True},
            {"id": "ev_daily_warmup", "title": "Daily Warm-Up", "programName": "Daily Warm-Up", "description": "Gain 30 rushing yards in 4 attempts. Grants a Pro Pack on first win!", "mapX": 73.0, "mapY": 66.0, "staminaCost": 3, "minLevel": 1, "starRating": 2.5, "isRepeatable": True, "challengeType": "rushingDrill", "cpuTeamAbbr": "MIA", "firstWinCoins": 1200, "repeatCoins": 300, "xpReward": 90, "rewardCollectibleId": "trophy_silver", "rewardPackId": "pack_pro", "expiresMinutes": 420, "isTutorial": False},
            {"id": "ev_scrimmage", "title": "Oklahoma Scrimmage", "programName": "Scrimmage", "description": "Beat the linebacker 1-on-1 into the end zone.", "mapX": 55.0, "mapY": 58.0, "staminaCost": 2, "minLevel": 1, "starRating": 2.0, "isRepeatable": True, "challengeType": "oklahoma", "cpuTeamAbbr": "KC", "firstWinCoins": 750, "repeatCoins": 200, "xpReward": 65, "rewardCollectibleId": "trophy_bronze", "rewardPackId": "", "expiresMinutes": 95, "isTutorial": False},
            {"id": "ev_freeze", "title": "Ultimate Freeze Blitz", "programName": "Ultimate Freeze", "description": "Complete 2 passes downfield for a Frozen Collectible & 1,800 Coins.", "mapX": 43.0, "mapY": 28.0, "staminaCost": 5, "minLevel": 1, "starRating": 3.5, "isRepeatable": True, "challengeType": "passingDrill", "cpuTeamAbbr": "GB", "firstWinCoins": 1800, "repeatCoins": 450, "xpReward": 150, "rewardCollectibleId": "col_freeze", "rewardPackId": "", "expiresMinutes": 290, "isTutorial": False},
            {"id": "ev_clutch_fg", "title": "Clutch Kicking Clinic", "programName": "Special Teams", "description": "Swipe the kicking wedge to drill a 45-yard Field Goal.", "mapX": 78.0, "mapY": 36.0, "staminaCost": 4, "minLevel": 1, "starRating": 3.0, "isRepeatable": True, "challengeType": "fgDrill", "cpuTeamAbbr": "NE", "firstWinCoins": 1500, "repeatCoins": 350, "xpReward": 110, "rewardCollectibleId": "col_qs_10k", "rewardPackId": "", "expiresMinutes": 210, "isTutorial": False},
            {"id": "ev_domination", "title": "NFL Domination", "programName": "Domination", "description": "4th Quarter Comeback! Score a touchdown from the 35-yard line for a Domination Token.", "mapX": 22.0, "mapY": 54.0, "staminaCost": 10, "minLevel": 3, "starRating": 4.5, "isRepeatable": True, "challengeType": "comeback", "cpuTeamAbbr": "ARI", "firstWinCoins": 2000, "repeatCoins": 600, "xpReward": 240, "rewardCollectibleId": "col_domination", "rewardPackId": "", "expiresMinutes": 185, "isTutorial": False},
        ],
        "plays": [
            # RUN (8)
            {"id": "play_hb_blast", "formation": "I Form Pro", "name": "HB Blast", "category": "Run", "shortTag": "RUN", "isSuggested": True, "primaryTarget": "HB", "routes": {"HB": [[0, 2], [1, 14]], "WR1": [[0, 10]], "WR2": [[0, 10]]}},
            {"id": "play_fb_dive", "formation": "I Form Pro", "name": "FB Dive", "category": "Run", "shortTag": "RUN", "isSuggested": True, "primaryTarget": "HB", "routes": {"HB": [[0, 2], [-0.5, 11]], "WR1": [[0, 9]], "WR2": [[0, 9]]}},
            {"id": "play_hb_dive_wk", "formation": "Singleback Ace", "name": "HB Dive Weak", "category": "Run", "shortTag": "RUN", "isSuggested": False, "primaryTarget": "HB", "routes": {"HB": [[-2, 2], [-3, 13]], "WR1": [[-1, 9]], "TE": [[2, 7]]}},
            {"id": "play_hb_slam", "formation": "Singleback Bunch", "name": "HB Slam", "category": "Run", "shortTag": "RUN", "isSuggested": False, "primaryTarget": "HB", "routes": {"HB": [[2, 2], [3, 13]], "WR1": [[0, 11]], "WR2": [[0, 11]]}},
            {"id": "play_hb_toss", "formation": "Strong I", "name": "HB Toss", "category": "Run", "shortTag": "RUN", "isSuggested": False, "primaryTarget": "HB", "routes": {"HB": [[8, 1], [12, 16]], "WR1": [[-2, 8]], "TE": [[4, 6]]}},
            {"id": "play_hb_counter", "formation": "Singleback Ace", "name": "HB Counter", "category": "Run", "shortTag": "RUN", "isSuggested": False, "primaryTarget": "HB", "routes": {"HB": [[-3, 0], [5, 15]], "WR1": [[0, 12]], "WR2": [[0, 12]]}},
            {"id": "play_hb_pitch", "formation": "Strong I", "name": "Strong Toss", "category": "Run", "shortTag": "RUN", "isSuggested": False, "primaryTarget": "HB", "routes": {"HB": [[-9, 1], [-13, 16]], "WR1": [[-3, 9]], "WR2": [[2, 9]]}},
            {"id": "play_qb_draw", "formation": "Shotgun Spread", "name": "HB Inside Zone", "category": "Run", "shortTag": "RUN", "isSuggested": False, "primaryTarget": "HB", "routes": {"HB": [[2, 3], [0, 14]], "WR1": [[0, 12]], "WR2": [[0, 12]], "TE": [[4, 9]]}},
            # SHORT PASS (8)
            {"id": "play_double_slants", "formation": "Shotgun Spread", "name": "Double Slants", "category": "Short Pass", "shortTag": "PASS", "isSuggested": True, "primaryTarget": "WR1", "routes": {"WR1": [[0, 4], [11, 13]], "WR2": [[0, 4], [-11, 13]], "TE": [[0, 8], [6, 8]], "HB": [[-6, 2], [-10, 6]]}},
            {"id": "play_stick", "formation": "Shotgun Trips", "name": "TE Stick", "category": "Short Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "TE", "routes": {"TE": [[0, 7], [3, 7]], "WR1": [[0, 16]], "WR2": [[6, 4]], "HB": [[-5, 3]]}},
            {"id": "play_spot", "formation": "Shotgun Spread", "name": "Bunch Spot", "category": "Short Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR2", "routes": {"WR2": [[0, 6], [-5, 8]], "WR1": [[0, 14]], "TE": [[5, 3], [11, 3]], "HB": [[-6, 2], [-10, 5]]}},
            {"id": "play_fl_drag", "formation": "Singleback Ace", "name": "FL Drag", "category": "Short Pass", "shortTag": "PASS", "isSuggested": True, "primaryTarget": "WR2", "routes": {"WR2": [[0, 3], [-16, 5]], "WR1": [[0, 15]], "TE": [[0, 9], [7, 13]], "HB": [[5, 3]]}},
            {"id": "play_motion_shallow", "formation": "Shotgun Spread", "name": "Motion Y Shallow", "category": "Short Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "TE", "routes": {"TE": [[-14, 4]], "WR1": [[0, 12], [6, 18]], "WR2": [[0, 8], [-6, 8]], "HB": [[6, 4]]}},
            {"id": "play_smash", "formation": "I Form Pro", "name": "Smash", "category": "Short Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "TE", "routes": {"WR1": [[0, 6]], "TE": [[0, 10], [8, 17]], "WR2": [[0, 6]], "HB": [[-5, 4]]}},
            {"id": "play_curl_flats", "formation": "Singleback Ace", "name": "Curl Flats", "category": "Short Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR1", "routes": {"WR1": [[0, 10], [2, 8]], "WR2": [[0, 10], [-2, 8]], "TE": [[8, 3]], "HB": [[-7, 3]]}},
            {"id": "play_quick_out", "formation": "Shotgun Trips", "name": "Quick Outs", "category": "Short Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR1", "routes": {"WR1": [[0, 5], [-7, 5]], "WR2": [[0, 5], [7, 5]], "TE": [[0, 11]], "HB": [[4, 3]]}},
            # LONG PASS (8)
            {"id": "play_hail_mary", "formation": "Shotgun Spread", "name": "Hail Mary", "category": "Long Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR1", "routes": {"WR1": [[0, 32]], "WR2": [[0, 32]], "TE": [[-2, 28]], "HB": [[4, 8]]}},
            {"id": "play_seam_678", "formation": "Shotgun Spread", "name": "Seam 678", "category": "Long Pass", "shortTag": "PASS", "isSuggested": True, "primaryTarget": "TE", "routes": {"WR1": [[0, 12], [6, 24]], "WR2": [[0, 26]], "TE": [[-1, 14], [6, 24]], "HB": [[5, 4]]}},
            {"id": "play_te_corner", "formation": "Singleback Ace", "name": "TE Corner", "category": "Long Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "TE", "routes": {"WR1": [[0, 12], [-8, 22]], "WR2": [[0, 14]], "TE": [[0, 10], [10, 20]], "HB": [[-4, 3]]}},
            {"id": "play_hb_angle", "formation": "Shotgun Trips", "name": "HB Angle", "category": "Long Pass", "shortTag": "PASS", "isSuggested": True, "primaryTarget": "HB", "routes": {"HB": [[-5, 3], [6, 12]], "WR1": [[0, 20]], "WR2": [[0, 14], [-8, 20]], "TE": [[0, 8], [8, 8]]}},
            {"id": "play_double_hitch", "formation": "Singleback Bunch", "name": "Double Hitch", "category": "Long Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR1", "routes": {"WR1": [[0, 14], [3, 12]], "WR2": [[0, 14], [-3, 12]], "TE": [[0, 18], [8, 24]], "HB": [[6, 5]]}},
            {"id": "play_slot_in_drag", "formation": "Singleback Bunch", "name": "Slot In Drag", "category": "Long Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR2", "routes": {"WR1": [[0, 3], [15, 5]], "WR2": [[0, 9], [-12, 10]], "TE": [[0, 12], [8, 18]], "HB": [[5, 5]]}},
            {"id": "play_four_verts", "formation": "Shotgun Spread", "name": "Four Verticals", "category": "Long Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "TE", "routes": {"WR1": [[0, 28]], "WR2": [[0, 28]], "TE": [[-2, 26]], "HB": [[-6, 4], [-6, 14]]}},
            {"id": "play_deep_attack", "formation": "I Form Pro", "name": "Deep Attack", "category": "Long Pass", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR1", "routes": {"WR1": [[0, 10], [10, 24]], "WR2": [[0, 22]], "TE": [[0, 6], [10, 6]], "HB": [[-4, 3]]}},
            # PLAY ACTION (6)
            {"id": "play_pa_crossers", "formation": "Singleback Ace", "name": "PA Crossers", "category": "Play Action", "shortTag": "PASS", "isSuggested": True, "primaryTarget": "WR1", "routes": {"WR1": [[0, 8], [16, 20]], "WR2": [[0, 16]], "TE": [[0, 6], [-14, 12]], "HB": [[1, 3]]}},
            {"id": "play_pa_te_drag", "formation": "I Form Pro", "name": "PA TE Drag", "category": "Play Action", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "TE", "routes": {"TE": [[0, 5], [-14, 10]], "WR1": [[0, 22]], "WR2": [[0, 10], [10, 15]], "HB": [[5, 2]]}},
            {"id": "play_pa_te_corner", "formation": "Strong I", "name": "PA TE Corner", "category": "Play Action", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "TE", "routes": {"TE": [[0, 9], [10, 19]], "WR1": [[0, 22]], "WR2": [[-8, 12]], "HB": [[2, 2]]}},
            {"id": "play_pa_all_go", "formation": "I Form Pro", "name": "PA All Go", "category": "Play Action", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR1", "routes": {"WR1": [[0, 28]], "WR2": [[0, 28]], "TE": [[0, 24]], "HB": [[-4, 2]]}},
            {"id": "play_pa_boot", "formation": "Strong I", "name": "PA Boot Over", "category": "Play Action", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR2", "routes": {"WR1": [[0, 6], [14, 12]], "WR2": [[0, 12], [-14, 20]], "TE": [[8, 4]], "HB": [[-3, 2]]}},
            {"id": "play_pa_post", "formation": "Singleback Ace", "name": "PA Deep Post", "category": "Play Action", "shortTag": "PASS", "isSuggested": False, "primaryTarget": "WR1", "routes": {"WR1": [[0, 12], [10, 26]], "WR2": [[0, 8], [-8, 8]], "TE": [[0, 18]], "HB": [[4, 3]]}},
            # SPECIAL TEAMS (4)
            {"id": "play_fg", "formation": "Field Goal", "name": "Field Goal", "category": "Special Teams", "shortTag": "ST", "isSuggested": True, "primaryTarget": "K", "routes": {}},
            {"id": "play_fake_fg", "formation": "Field Goal", "name": "Fake FG Pass", "category": "Special Teams", "shortTag": "ST", "isSuggested": False, "primaryTarget": "TE", "routes": {"TE": [[0, 6], [6, 12]], "WR1": [[0, 12]]}},
            {"id": "play_punt", "formation": "Punt", "name": "Punt", "category": "Special Teams", "shortTag": "ST", "isSuggested": False, "primaryTarget": "P", "routes": {}},
            {"id": "play_fake_punt", "formation": "Punt", "name": "Fake Punt Run", "category": "Special Teams", "shortTag": "ST", "isSuggested": False, "primaryTarget": "HB", "routes": {"HB": [[4, 2], [8, 12]]}},
            # DEFENSE PLAYBOOK (12)
            {"id": "def_43_cover2", "formation": "4-3 Over", "name": "Cover 2 Zone", "category": "Defense", "shortTag": "DEF", "isSuggested": True, "primaryTarget": "MLB1", "defRole": "MLB2", "routes": {"CB1": [[-1, 5]], "CB2": [[1, 5]], "S1": [[-6, 16]], "S2": [[6, 16]], "LB2": [[0, 9]]}},
            {"id": "def_43_cover3", "formation": "4-3 Over", "name": "Cover 3 Sky", "category": "Defense", "shortTag": "DEF", "isSuggested": True, "primaryTarget": "S1", "defRole": "S1", "routes": {"CB1": [[0, 15]], "CB2": [[0, 15]], "S1": [[0, 18]], "S2": [[6, 6]], "LB1": [[-4, 7]], "LB3": [[4, 7]]}},
            {"id": "def_43_blitz", "formation": "4-3 Stack", "name": "Sam Mike Blitz", "category": "Defense", "shortTag": "BLITZ", "isSuggested": True, "primaryTarget": "LB2", "defRole": "LB2", "routes": {"LB1": [[2, -5]], "LB2": [[0, -6]], "CB1": [[0, 10]], "CB2": [[0, 10]], "S1": [[-4, 14]], "S2": [[4, 14]]}},
            {"id": "def_34_tampa2", "formation": "3-4 Odd", "name": "Tampa 2", "category": "Defense", "shortTag": "DEF", "isSuggested": False, "primaryTarget": "MLB1", "defRole": "LB2", "routes": {"LB2": [[0, 13]], "CB1": [[-1, 6]], "CB2": [[1, 6]], "S1": [[-6, 16]], "S2": [[6, 16]]}},
            {"id": "def_34_pinch", "formation": "3-4 Odd", "name": "Pinch Buck 0", "category": "Defense", "shortTag": "BLITZ", "isSuggested": False, "primaryTarget": "LB1", "defRole": "LB1", "routes": {"LB1": [[3, -6]], "LB2": [[0, -6]], "LB3": [[-3, -6]], "CB1": [[0, 9]], "CB2": [[0, 9]]}},
            {"id": "def_nickel_man", "formation": "Nickel 2-4-5", "name": "Cover 2 Man", "category": "Defense", "shortTag": "DEF", "isSuggested": True, "primaryTarget": "CB1", "defRole": "LB2", "routes": {"CB1": [[0, 10]], "CB2": [[0, 10]], "S1": [[-6, 16]], "S2": [[6, 16]], "LB1": [[-3, 6]]}},
            {"id": "def_nickel_fire", "formation": "Nickel 2-4-5", "name": "Nickel Fire Zone", "category": "Defense", "shortTag": "BLITZ", "isSuggested": False, "primaryTarget": "LB3", "defRole": "LB3", "routes": {"LB3": [[-2, -6]], "CB1": [[0, 14]], "CB2": [[0, 14]], "S1": [[0, 17]], "LB2": [[2, 8]]}},
            {"id": "def_nickel_c4", "formation": "Nickel 2-4-5", "name": "Cover 4 Drop", "category": "Defense", "shortTag": "DEF", "isSuggested": False, "primaryTarget": "S2", "defRole": "S2", "routes": {"CB1": [[0, 16]], "CB2": [[0, 16]], "S1": [[-4, 17]], "S2": [[4, 17]]}},
            {"id": "def_dime_man", "formation": "Dime Flat", "name": "Man 2 Deep", "category": "Defense", "shortTag": "DEF", "isSuggested": False, "primaryTarget": "S1", "defRole": "S1", "routes": {"CB1": [[0, 12]], "CB2": [[0, 12]], "S1": [[-6, 17]], "S2": [[6, 17]]}},
            {"id": "def_dime_prev", "formation": "Dime Flat", "name": "Prevent Deep", "category": "Defense", "shortTag": "DEF", "isSuggested": False, "primaryTarget": "S2", "defRole": "S2", "routes": {"CB1": [[0, 20]], "CB2": [[0, 20]], "S1": [[-6, 22]], "S2": [[6, 22]]}},
            {"id": "def_gl_blitz", "formation": "Goal Line", "name": "Goal Line Blitz", "category": "Defense", "shortTag": "BLITZ", "isSuggested": False, "primaryTarget": "LB2", "defRole": "LB2", "routes": {"LB1": [[2, -6]], "LB2": [[0, -6]], "LB3": [[-2, -6]]}},
            {"id": "def_gl_man", "formation": "Goal Line", "name": "Goal Line Stuff", "category": "Defense", "shortTag": "DEF", "isSuggested": False, "primaryTarget": "DL2", "defRole": "DL2", "routes": {"LB1": [[1, -2]], "LB2": [[0, -2]], "LB3": [[-1, -2]]}},
        ],
        "achievements": [
            {"id": "daily_event", "category": "Daily", "title": "Daily Warmup", "description": "Win 1 Live Event today.", "target": 1, "current": 0, "coins": 1000, "cash": 25, "playerId": "", "claimed": False},
            {"id": "daily_pack", "category": "Daily", "title": "Pack Ripper", "description": "Open 1 Pack from the Store.", "target": 1, "current": 0, "coins": 750, "cash": 25, "playerId": "", "claimed": False},
            {"id": "daily_drive", "category": "Daily", "title": "Drive Finisher", "description": "Complete 1 H2H or Season drive.", "target": 1, "current": 0, "coins": 1250, "cash": 50, "playerId": "", "claimed": False},
            {"id": "gp_yards_500", "category": "Gameplay", "title": "Air Raid", "description": "Throw for 500 total passing yards.", "target": 500, "current": 0, "coins": 5000, "cash": 100, "playerId": "", "claimed": False},
            {"id": "h2h_hof", "category": "H2H", "title": "Road to Hall of Fame", "description": "Reach 100,000 Fans in Head-to-Head.", "target": 100000, "current": 0, "coins": 15000, "cash": 250, "playerId": "cur_lamar_96", "claimed": False},
            {"id": "season_sb", "category": "Seasons", "title": "Lombardi Hardware", "description": "Win a 16-game Season Super Bowl.", "target": 1, "current": 0, "coins": 25000, "cash": 300, "playerId": "", "claimed": False},
            {"id": "master_sets_3", "category": "Master", "title": "Mobile Master Sets", "description": "Complete 3 Sets across any category.", "target": 3, "current": 0, "coins": 20000, "cash": 500, "playerId": "mm_obj_99", "claimed": False},
        ],
    }

    os.makedirs(os.path.dirname(OUT_JSON), exist_ok=True)
    with open(OUT_JSON, "w", encoding="utf-8") as f:
        json.dump(catalog, f, indent=2)
    print(f"Exported seed_catalog.json: {len(teams)} teams, {len(players)} players")
    return catalog


def write_wav(path, samples, sr=22050):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        frames = bytearray()
        for s in samples:
            val = max(-32767, min(32767, int(s * 32767.0)))
            frames += struct.pack("<h", val)
        w.writeframes(frames)


def generate_audio_sfx():
    sr = 22050
    rng = random.Random(2016)

    # 1. UI Click
    click = [math.sin(2 * math.pi * 1250 * t / sr) * math.exp(-t / 180.0) * 0.45 for t in range(int(sr * 0.045))]
    write_wav(os.path.join(AUDIO_DIR, "ui_click.wav"), click, sr)

    # 2. Referee Pea Whistle
    whistle = []
    for i in range(int(sr * 0.52)):
        t = i / sr
        env = min(1.0, t * 25.0) * math.exp(-max(0, t - 0.35) * 8.0)
        trill = 1.0 + 0.14 * math.sin(2 * math.pi * 38.0 * t)
        s = (0.65 * math.sin(2 * math.pi * 2780 * trill * t) + 0.35 * math.sin(2 * math.pi * 2940 * trill * t)) * env * 0.42
        whistle.append(s)
    write_wav(os.path.join(AUDIO_DIR, "whistle.wav"), whistle, sr)

    # 3. Snap Punch ("HUT!")
    snap = [((rng.uniform(-1, 1) * 0.4 + math.sin(2 * math.pi * 115 * (i / sr)) * 0.8) * math.exp(-i / 1400.0) * 0.7) for i in range(int(sr * 0.18))]
    write_wav(os.path.join(AUDIO_DIR, "snap_hut.wav"), snap, sr)

    # 4. Pad Hit Crunch
    hit = [((rng.uniform(-1, 1) * 0.75 + math.sin(2 * math.pi * 68 * (i / sr)) * 0.9) * math.exp(-i / 2100.0) * 0.85) for i in range(int(sr * 0.32))]
    write_wav(os.path.join(AUDIO_DIR, "pad_hit.wav"), hit, sr)

    # 5. Kick Boom
    kick = [math.sin(2 * math.pi * (95 - 50 * (i / (sr * 0.25))) * (i / sr)) * math.exp(-i / 1900.0) * 0.85 for i in range(int(sr * 0.28))]
    write_wav(os.path.join(AUDIO_DIR, "kick_boom.wav"), kick, sr)

    # 6. Crowd Cheer Swell
    lp = 0.0
    cheer = []
    for i in range(int(sr * 2.2)):
        t = i / sr
        env = math.sin(min(math.pi, t * math.pi / 2.2))
        n = rng.uniform(-1, 1)
        lp = lp * 0.88 + n * 0.12
        cheer.append(lp * env * 0.85)
    write_wav(os.path.join(AUDIO_DIR, "crowd_cheer.wav"), cheer, sr)

    # 7. Crowd Ambient Loop
    lp = 0.0
    amb = []
    for i in range(int(sr * 3.0)):
        n = rng.uniform(-1, 1)
        lp = lp * 0.93 + n * 0.07
        amb.append(lp * 0.25)
    write_wav(os.path.join(AUDIO_DIR, "crowd_loop.wav"), amb, sr)

    # 8. Pack Rip Foil Tear
    rip = [rng.uniform(-1, 1) * math.exp(-abs(i / sr - 0.16) * 8.0) * 0.55 for i in range(int(sr * 0.35))]
    write_wav(os.path.join(AUDIO_DIR, "pack_rip.wav"), rip, sr)

    # 9. Elite Pull Fanfare Chord
    fanfare = []
    for i in range(int(sr * 0.95)):
        t = i / sr
        env = min(1.0, t * 20.0) * math.exp(-t * 2.1)
        s = (math.sin(2 * math.pi * 440 * t) + 0.8 * math.sin(2 * math.pi * 554.37 * t) + 0.7 * math.sin(2 * math.pi * 659.25 * t) + 0.5 * math.sin(2 * math.pi * 880 * t)) * 0.25 * env
        fanfare.append(s)
    write_wav(os.path.join(AUDIO_DIR, "elite_pull.wav"), fanfare, sr)
    print("Generated 9 WAV audio SFX files")


if __name__ == "__main__":
    generate_catalog_json()
    generate_audio_sfx()
