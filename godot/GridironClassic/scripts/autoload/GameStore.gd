extends Node

signal state_changed
signal toast_emitted(title: String, body: String, is_warning: bool)
signal level_up_triggered(new_level: int)
signal pack_reveal_ready(pack_title: String, items: Array)

const SAVE_PATH := "user://gridiron_save_v2.json"
const CATALOG_PATH := "res://data/seed_catalog.json"

const LINEUP_SLOTS := {
	"offense": ["QB", "HB", "FB_FLEX", "WR1", "WR2", "TE", "WR_TE_FLEX", "OT1", "OT2", "OG1", "OG2", "C"],
	"defense": ["DE1", "DE2", "DT1", "DT2", "OLB1", "OLB2", "MLB1", "MLB_FLEX", "CB1", "CB2", "NICKEL", "DIME", "FS", "SS"],
	"special": ["K", "P", "KR", "PR"],
}

var teams: Array = []
var team_by_abbr: Dictionary = {}
var players: Array = []
var player_by_id: Dictionary = {}
var collectibles: Array = []
var collectible_by_id: Dictionary = {}
var packs: Array = []
var sets: Array = []
var live_events: Array = []
var plays: Array = []

var is_authenticated: bool = false
var profile: Dictionary = {}
var player_instances: Array = []
var lineup_slots: Dictionary = {}
var computed_ovr: Dictionary = {"team": 61, "off": 61, "def": 61, "st": 61, "boosts": []}
var collectibles_inv: Dictionary = {}

# How each slot of a set can be earned, in slot order.
#   [stat, goal]: a milestone. Reaching it puts the item on the bench.
#   ["event", id], ["set", id] or ["tourney"]: something that already pays the item out.
# Stats are "<mode>_<what>", counted by track(). "any" adds up every mode.
const Ratings := preload("res://scripts/gameplay/Ratings.gd")
const Playbook := preload("res://scripts/gameplay/Playbook.gd")
const EARN := {
	"set_trophy_silver": [["event","ev_scrimmage"],["season_td",8],["event_rush",150],["h2h_pass",250],["packs",4]],
	"wheel_pro": [["event","ev_daily_warmup"],["season_win",4],["h2h_td",8]],
	"league_upgrade": [["tourney"],["season_rush",1200],["h2h_win",12],["event_win",25]],
	"set_bronze_players": [["packs",4],["season_win",3],["event_win",5],["h2h_td",5],["season_rush",300]],
	"set_gold_upgrade": [["packs",10],["season_td",30],["event_win",15],["h2h_pass",900],["season_rush",900],["season_win",20]],
	"set_combine_mays": [["event","ev_daily_warmup"],["season_win",3],["season_rush",400],["event_win",6]],
	"set_campus_bush": [["tourney"],["h2h_win",10],["season_td",60]],
	"set_flashback_cj2k": [["tourney"],["season_win",30],["season_rush",3000],["h2h_td",40],["event_win",50]],
	"set_legends_moss": [["season_win",40],["h2h_win",30],["season_pass",9000],["event_win",60],["season_td",150]],
	"set_freeze_bo": [["event","ev_freeze"],["season_pass",12000],["h2h_td",60],["any_fg",40],["season_win",50]],
	"set_domination_gronk": [["event","ev_domination"],["season_td",250],["h2h_rush",3000],["event_win",90],["season_win",80]],
	"set_mm_obj": [["set","league_upgrade"],["season_td",400],["h2h_rush",5000],["season_pass",25000],["season_win",130]],
}
var _fresh_awards: Array = []
var set_progress: Dictionary = {}
var completed_event_ids: Array = []
signal market_refreshed
var auction_listings: Array = []
var gameplan_play_ids: Array = []
var h2h_matches: Array = []
var season_campaign: Dictionary = {}
var league: Dictionary = {}
var inbox: Array = []
var achievements: Array = []

var _stamina_accum: float = 0.0

func _ready() -> void:
	_load_catalog()
	if "--verify-shots" in OS.get_cmdline_user_args() or not _load_save():
		_init_default_state()
		_seed_marketplace_and_inbox()
		save_game()
	AudioFX.sfx_volume = float(profile.get("prefs", {}).get("sfxVolume", 0.85))
	AudioFX.crowd_volume = float(profile.get("prefs", {}).get("crowdVolume", 0.55))

func _process(delta: float) -> void:
	_stamina_accum += delta
	if _stamina_accum >= 1.0:
		_stamina_accum -= 1.0
		_refresh_stamina_clock()
		var now := int(Time.get_unix_time_from_system())
		if now >= profile.get("nextMarket",0) or auction_listings.any(func(lot): return lot.status=="active" and lot.expiresAt<=now):
			refresh_auction_market()

func _load_catalog() -> void:
	var f = FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if not f:
		push_error("Missing seed_catalog.json")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	teams = parsed.get("teams", [])
	for t in teams:
		team_by_abbr[t["abbr"]] = t
	players = parsed.get("players", [])
	for p in players:
		p.stats.merge(Ratings.trench(p.position,int(p.baseOvr),p.id))
		player_by_id[p["id"]] = p
	collectibles = parsed.get("collectibles", [])
	for c in collectibles:
		collectible_by_id[c["id"]] = c
	packs = parsed.get("packs", [])
	# Rolling local promo. Only pack pulls use these windows, never owned cards.
	_refresh_promo()
	sets = parsed.get("sets", [])
	for item in sets:
		if item.id=="set_trophy_silver": item.rewardCollectibleId = "trophy_silver"
		if item.id=="set_gold_upgrade": item.category = "Upgrades"
		if item.category=="Events": item.category = "Live Events"
	sets.append({"id":"wheel_pro","title":"Wheel of Packs","description":"Exchange three Silver Trophies for a Pro Pack. Refreshes every four hours.","category":"Wheel","reqKind":"collectible","reqId":"trophy_silver","reqCount":3,"rewardPackId":"pack_pro","rewardCoins":0,"isRepeatable":true,"cooldown":14400})
	sets.append({"id":"league_upgrade","title":"League Trophy Exchange","description":"Exchange four Gold Trophies for one Elite Trophy.","category":"Leagues","reqKind":"collectible","reqId":"trophy_gold","reqCount":4,"rewardCollectibleId":"trophy_elite","rewardCoins":0,"isRepeatable":true})
	for club in teams:
		var eligible := players.filter(func(card): return card.teamAbbr==club.abbr and card.tier=="silver").size()
		if eligible>=4:
			sets.append({"id":"club_"+club.abbr,"title":club.name+" Team Set","description":"Trade four "+club.abbr+" Silver players for a Pro Pack.","category":"Team Sets","reqKind":"player","reqTier":"silver","reqTeam":club.abbr,"reqCount":4,"rewardPackId":"pack_pro","rewardCoins":0,"isRepeatable":false})
	live_events = parsed.get("liveEvents", [])
	plays = parsed.get("plays", [])
	for call in plays:
		if call.category=="Defense": Playbook.draw_defense(call)
	achievements = parsed.get("achievements", []).duplicate(true)

func _init_default_state() -> void:
	var now_sec := int(Time.get_unix_time_from_system())
	profile = {
		"uid": str(randi_range(100000000, 999999999)),
		"displayName": "GRIDIRON_16",
		"favoriteTeam": "KC",
		"provider": "Guest",
		"onboardingStep": "enterName", # enterName | pickTeam | starterPack | introDrill | complete
		"level": 1,
		"xp": 0,
		"stamina": 20,
		"staminaMax": 20,
		"staminaUpdatedAt": now_sec,
		"coins": 10000,
		"cash": 150,
		"fans": 0,
		"prefs": {"useSkillBtn": true, "autoSprint": true, "cameraWide": true, "sfxVolume": 0.85, "crowdVolume": 0.55},
	}

func _seed_marketplace_and_inbox() -> void:
	inbox = [
		{"id": "inb_1", "title": "Welcome to Gridiron 16!", "body": "Claim your kickoff Coins and Madden Cash to rip Pro Packs or bid on the Auction House.", "coins": 2500, "cash": 50, "claimed": false, "newsOnly": false},
		{"id": "inb_2", "title": "3D Engine & All-Era Rosters Active", "body": "32 NFL Teams, 2025-26 Stars, 2015-16 Classics, and Retro Legends are bundled offline.", "coins": 0, "cash": 0, "claimed": true, "newsOnly": true},
	]
	refresh_auction_market()

func save_game() -> void:
	if "--verify-shots" in OS.get_cmdline_user_args(): return
	var data := {
		"profile": profile,
		"player_instances": player_instances,
		"lineup_slots": lineup_slots,
		"collectibles_inv": collectibles_inv,
		"set_progress": set_progress,
		"completed_event_ids": completed_event_ids,
		"auction_listings": auction_listings,
		"gameplan_play_ids": gameplan_play_ids,
		"h2h_matches": h2h_matches,
		"season_campaign": season_campaign,
		"league": league,
		"inbox": inbox,
		"achievements": achievements,
	}
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

func _load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	profile = parsed.get("profile", profile)
	player_instances = parsed.get("player_instances", [])
	lineup_slots = parsed.get("lineup_slots", {})
	collectibles_inv = parsed.get("collectibles_inv", {})
	set_progress = parsed.get("set_progress", {})
	completed_event_ids = parsed.get("completed_event_ids", [])
	auction_listings = parsed.get("auction_listings", [])
	gameplan_play_ids = parsed.get("gameplan_play_ids", [])
	h2h_matches = parsed.get("h2h_matches", [])
	season_campaign = parsed.get("season_campaign", {})
	league = parsed.get("league", {})
	inbox = parsed.get("inbox", [])
	achievements = parsed.get("achievements", achievements)
	recompute_ovr()
	return true

# --- Auth & Onboarding ---
func sign_in(provider: String) -> void:
	profile["provider"] = provider
	if provider == "Linked":
		profile["coins"] = int(profile["coins"]) + 250
	is_authenticated = true
	save_game()
	state_changed.emit()

func set_display_name(raw_name: String) -> void:
	var clean := raw_name.strip_edges().substr(0, 14).to_upper()
	profile["displayName"] = "GRIDIRON_16" if clean.is_empty() else clean
	if profile["onboardingStep"] == "enterName":
		profile["onboardingStep"] = "pickTeam"
	save_game()
	state_changed.emit()

func select_favorite_team(abbr: String) -> void:
	profile["favoriteTeam"] = abbr
	_seed_starter_roster()
	profile["onboardingStep"] = "starterPack"
	save_game()
	state_changed.emit()

func complete_starter_pack() -> void:
	var items: Array = open_pack("pack_starter", false, true)
	profile["onboardingStep"] = "introDrill"
	save_game()
	state_changed.emit()
	pack_reveal_ready.emit("Welcome Pack", items)

func complete_tutorial_drill() -> void:
	profile["onboardingStep"] = "complete"
	award_rewards(2500, 0, 150)
	save_game()
	state_changed.emit()

func _seed_starter_roster() -> void:
	if not player_instances.is_empty():
		return
	var starters := {
		"QB": "b_qb_1", "HB": "b_hb_1", "FB_FLEX": "b_fb_1", "WR1": "b_wr_1", "WR2": "b_wr_2",
		"TE": "b_te_1", "WR_TE_FLEX": "b_te_1", "OT1": "b_ot_1", "OT2": "b_ot_1",
		"OG1": "b_og_1", "OG2": "b_og_1", "C": "b_c_1",
		"DE1": "b_de_1", "DE2": "b_de_1", "DT1": "b_dt_1", "DT2": "b_dt_1",
		"OLB1": "b_olb_1", "OLB2": "b_olb_1", "MLB1": "b_mlb_1", "MLB_FLEX": "b_mlb_1",
		"CB1": "b_cb_1", "CB2": "b_cb_1", "NICKEL": "b_cb_1", "DIME": "b_cb_1",
		"FS": "b_s_1", "SS": "b_s_1", "K": "b_k_1", "P": "b_p_1", "KR": "b_kr_1", "PR": "b_pr_1"
	}
	for slot in starters.keys():
		var uid := "inst_%s_%d" % [slot, randi()]
		player_instances.append({"id": uid, "templateId": starters[slot], "status": "roster"})
		lineup_slots[slot] = uid
	recompute_ovr()

# --- Stamina & Progression ---
func _refresh_stamina_clock() -> void:
	var cur := int(profile.get("stamina", 20))
	var mx := int(profile.get("staminaMax", 20))
	var now_sec := int(Time.get_unix_time_from_system())
	if cur >= mx:
		profile["staminaUpdatedAt"] = now_sec
		return
	var elapsed := now_sec - int(profile.get("staminaUpdatedAt", now_sec))
	if elapsed >= 300:
		var gained := mini(mx - cur, int(elapsed / 300))
		profile["stamina"] = cur + gained
		profile["staminaUpdatedAt"] = int(profile["staminaUpdatedAt"]) + gained * 300
		save_game()


func stamina_timer_text() -> String:
	var cur := int(profile.get("stamina", 20))
	var mx := int(profile.get("staminaMax", 20))
	if cur >= mx:
		return "FULL"
	var rem := maxi(0, 300 - (int(Time.get_unix_time_from_system()) - int(profile.get("staminaUpdatedAt", 0))))
	return "%d:%02d" % [int(rem / 60), rem % 60]

func spend_stamina(cost: int) -> bool:
	_refresh_stamina_clock()
	if int(profile.get("stamina", 0)) < cost:
		toast_emitted.emit("Low Stamina", "Need %d Stamina. Tap + to refill for 100 Cash." % cost, true)
		return false
	if profile.stamina == profile.staminaMax: profile.staminaUpdatedAt = int(Time.get_unix_time_from_system())
	profile["stamina"] = int(profile["stamina"]) - cost
	save_game()
	state_changed.emit()
	return true

func refill_stamina_cash() -> bool:
	if int(profile.get("cash", 0)) < 100:
		toast_emitted.emit("Not Enough Cash", "Need 100 Madden Cash to refill.", true)
		return false
	profile["cash"] = int(profile["cash"]) - 100
	profile["stamina"] = int(profile["staminaMax"])
	AudioFX.play_sfx("cheer")
	save_game()
	state_changed.emit()
	return true

func award_rewards(coins: int = 0, cash: int = 0, xp: int = 0, collectible_id: String = "", player_tpl_id: String = "") -> void:
	profile["coins"] = int(profile["coins"]) + coins
	profile["cash"] = int(profile["cash"]) + cash
	profile["xp"] = int(profile["xp"]) + xp
	if not collectible_id.is_empty():
		collectibles_inv[collectible_id] = int(collectibles_inv.get(collectible_id, 0)) + 1
	if not player_tpl_id.is_empty():
		player_instances.append({"id": "inst_%d_%d" % [Time.get_ticks_msec(), randi()], "templateId": player_tpl_id, "status": "bench"})

	var next_xp := int(profile["level"]) * 250 + 250
	while int(profile["xp"]) >= next_xp:
		profile["xp"] = int(profile["xp"]) - next_xp
		profile["level"] = int(profile["level"]) + 1
		profile["staminaMax"] = mini(50, 19 + int(profile["level"]))
		profile["stamina"] = profile["staminaMax"]
		profile["coins"] = int(profile["coins"]) + 1000
		level_up_triggered.emit(int(profile["level"]))
		next_xp = int(profile["level"]) * 250 + 250

	save_game()
	state_changed.emit()

# --- Lineup & OVR Boost Engine ---
func get_instance(inst_id: String) -> Dictionary:
	for inst in player_instances:
		if inst["id"] == inst_id:
			return inst
	return {}

func slot_accepts(slot_key: String, pos: String) -> bool:
	match slot_key:
		"QB": return pos == "QB"
		"HB": return pos == "HB"
		"FB_FLEX": return pos in ["HB", "FB"]
		"WR1", "WR2": return pos == "WR"
		"TE": return pos == "TE"
		"WR_TE_FLEX": return pos in ["WR", "TE"]
		"OT1", "OT2": return pos == "OT"
		"OG1", "OG2": return pos == "OG"
		"C": return pos == "C"
		"DE1", "DE2": return pos == "DE"
		"DT1", "DT2": return pos == "DT"
		"OLB1", "OLB2": return pos == "OLB"
		"MLB1", "MLB_FLEX": return pos in ["MLB", "OLB"]
		"CB1", "CB2", "NICKEL", "DIME": return pos == "CB"
		"FS", "SS": return pos == "S"
		"K": return pos == "K"
		"P": return pos == "P"
		"KR": return pos in ["KR", "WR", "HB"]
		"PR": return pos in ["PR", "WR", "CB"]
	return false

func recompute_ovr() -> void:
	var team_boosts: Dictionary = {}
	var boost_list: Array = []
	for slot in lineup_slots.keys():
		var inst := get_instance(lineup_slots[slot])
		if inst.is_empty(): continue
		var tpl: Dictionary = player_by_id.get(inst["templateId"], {})
		var bstat = tpl.get("boostStat")
		var bamt := int(tpl.get("boostAmount", 0))
		if bstat != null and bamt > 0:
			team_boosts[bstat] = int(team_boosts.get(bstat, 0)) + bamt
			boost_list.append({"stat": bstat, "amt": bamt, "src": tpl.get("lastName", "")})

	var sums := {"offense": [0, 0], "defense": [0, 0], "special": [0, 0]}
	var eff := {}
	for unit in LINEUP_SLOTS.keys():
		for slot in LINEUP_SLOTS[unit]:
			var inst := get_instance(lineup_slots.get(slot, ""))
			if inst.is_empty(): continue
			var tpl: Dictionary = player_by_id.get(inst["templateId"], {})
			var extra := 0.0
			var pstats: Dictionary = tpl.get("stats", {})
			for bs in team_boosts.keys():
				var base_v := int(pstats.get(bs, 60))
				var delta := mini(99, base_v + int(team_boosts[bs])) - base_v
				extra += float(maxi(0, delta)) * (0.35 if bs in ["AWR", "SPD", "STR"] else 0.22)
			var val := mini(99, int(tpl.get("baseOvr", 60)) + int(round(extra)))
			eff[slot] = val
			sums[unit][0] += val
			sums[unit][1] += 1

	var off_ovr := int(round(float(sums["offense"][0]) / maxf(1.0, float(sums["offense"][1]))))
	var def_ovr := int(round(float(sums["defense"][0]) / maxf(1.0, float(sums["defense"][1]))))
	var st_ovr  := int(round(float(sums["special"][0]) / maxf(1.0, float(sums["special"][1]))))
	computed_ovr = {
		"team": int(round((off_ovr * 0.44) + (def_ovr * 0.44) + (st_ovr * 0.12))),
		"off": off_ovr, "def": def_ovr, "st": st_ovr,
		"eff": eff, "boosts": boost_list
	}

func update_best_lineup() -> void:
	for i in range(player_instances.size()):
		if player_instances[i]["status"] == "roster":
			player_instances[i]["status"] = "bench"
	lineup_slots.clear()

	var all_slots := []
	all_slots.append_array(LINEUP_SLOTS["offense"])
	all_slots.append_array(LINEUP_SLOTS["defense"])
	all_slots.append_array(LINEUP_SLOTS["special"])

	var used := {}
	for slot in all_slots:
		var best_idx := -1
		var best_ovr := -1
		for i in range(player_instances.size()):
			var inst: Dictionary = player_instances[i]
			if inst["status"] != "bench" or used.has(inst["id"]):
				continue
			var tpl: Dictionary = player_by_id.get(inst["templateId"], {})
			if not slot_accepts(slot, tpl.get("position", "")):
				continue
			if int(tpl.get("baseOvr", 0)) > best_ovr:
				best_ovr = int(tpl.get("baseOvr", 0))
				best_idx = i
		if best_idx >= 0:
			player_instances[best_idx]["status"] = "roster"
			var pid: String = player_instances[best_idx]["id"]
			used[pid] = true
			lineup_slots[slot] = pid

	recompute_ovr()
	save_game()
	toast_emitted.emit("Best Lineup Updated", "Team OVR is now %d!" % computed_ovr["team"], false)
	state_changed.emit()

func swap_lineup_slot(slot_key: String, new_inst_id: String) -> void:
	var old_id: String = lineup_slots.get(slot_key, "")
	for i in range(player_instances.size()):
		if player_instances[i]["id"] == old_id:
			player_instances[i]["status"] = "bench"
		elif player_instances[i]["id"] == new_inst_id:
			player_instances[i]["status"] = "roster"
			lineup_slots[slot_key] = new_inst_id
	recompute_ovr()
	save_game()
	state_changed.emit()

func is_upgrade_over_lineup(tpl: Dictionary) -> bool:
	var pos: String = tpl.get("position", "")
	var new_ovr := int(tpl.get("baseOvr", 0))
	for unit in LINEUP_SLOTS.keys():
		for slot in LINEUP_SLOTS[unit]:
			if slot_accepts(slot, pos):
				var cur := get_instance(lineup_slots.get(slot, ""))
				if cur.is_empty(): return true
				var cur_tpl: Dictionary = player_by_id.get(cur["templateId"], {})
				if new_ovr > int(cur_tpl.get("baseOvr", 0)): return true
	return false

func quicksell_items(player_ids: Array, col_ids: Array) -> int:
	var total := 0
	for i in range(player_instances.size()):
		if player_instances[i]["id"] in player_ids and player_instances[i]["status"] == "bench":
			var tpl: Dictionary = player_by_id.get(player_instances[i]["templateId"], {})
			total += int(tpl.get("quicksellCoins", 100))
			player_instances[i]["status"] = "quicksold"
	for cid in col_ids:
		var qty := int(collectibles_inv.get(cid, 0))
		if qty > 0:
			collectibles_inv[cid] = qty - 1
			total += int(collectible_by_id.get(cid, {}).get("quicksellCoins", 100))
	if total > 0:
		profile["coins"] = int(profile["coins"]) + total
		toast_emitted.emit("Quicksold", "Earned %d Coins." % total, false)
	save_game()
	state_changed.emit()
	return total

# --- Packs ---
func _refresh_promo() -> void:
	var period := 48*3600
	var round_id := floori(Time.get_unix_time_from_system()/period)
	var featured := players.filter(func(card): return card.programName=="TOTW" and card.tier=="elite")
	if featured.is_empty(): return
	for i in range(featured.size()):
		var start := round_id+posmod(i-round_id,featured.size())
		featured[i].availableFrom = start*period
		featured[i].availableUntil = (start+1)*period

func available(item: Dictionary) -> bool:
	var now := int(Time.get_unix_time_from_system())
	return now>=int(item.get("availableFrom",0)) and now<int(item.get("availableUntil",item.get("expiresAt",4102444800)))

func set_locked(item: Dictionary) -> bool:
	var prog: Dictionary = set_progress.get(item.id,{})
	return not available(item) or (not item.isRepeatable and prog.get("done",0)>0) or prog.get("readyAt",0)>Time.get_unix_time_from_system()

func eligible_players(item: Dictionary) -> Array:
	var result := []
	for inst in player_instances:
		if inst.status!="bench": continue
		var tpl: Dictionary = player_by_id[inst.templateId]
		if item.get("reqTeam","")!="" and tpl.teamAbbr!=item.reqTeam: continue
		if item.get("reqId","")!="" and tpl.id!=item.reqId: continue
		if item.get("reqTier","")!="" and tpl.tier!=item.reqTier: continue
		result.append(inst)
	result.sort_custom(func(a,b): return player_by_id[a.templateId].baseOvr < player_by_id[b.templateId].baseOvr)
	return result

func purchase_pack(pack_id: String, cash: bool) -> String:
	for pack in packs:
		if pack.id!=pack_id or not available(pack): continue
		var key := "cash" if cash else "coins"
		var cost := int(pack.costCash if cash else pack.costCoins)
		if cost<=0 or profile[key]<cost: break
		profile[key] -= cost
		var receipt := seal_pack(pack_id)
		state_changed.emit()
		return receipt
	return ""

func seal_pack(pack_id: String, unlocks_at: int = 0) -> String:
	var receipt := "%d_%d" % [Time.get_ticks_msec(),randi()]
	if not profile.has("unopened"): profile.unopened = []
	profile.unopened.append({"id":receipt,"pack":pack_id,"unlocksAt":unlocks_at})
	save_game()
	return receipt

func open_sealed(receipt: String) -> Array:
	for item in profile.get("unopened",[]):
		if item.id!=receipt or item.unlocksAt>Time.get_unix_time_from_system(): continue
		profile.unopened.erase(item)
		var items := open_pack(item.pack,false,true)
		if items.is_empty():
			profile.unopened.append(item)
			save_game()
		return items
	return []

# One card at random: first the tier, by these odds, then a player. Within a tier every point
# of overall makes a card rarer, so an 81 turns up far more often than an 89.
const RARER := {"bronze":.93,"silver":.8,"gold":.74,"elite":.55}
func draw_card(odds: Dictionary, programs: Array = []) -> Dictionary:
	var tier := ""
	var roll := randf()
	for key in odds:
		tier = key
		roll -= float(odds[key])
		if roll<0: break
	var tiers := ["elite","master"] if tier=="elite" else [tier]
	var pool := players.filter(func(c): return c.tier in tiers and not c.get("setOnly",false) and c.programName!="Starter" and available(c) and (programs.is_empty() or c.programName in programs))
	if pool.is_empty(): return draw_card(odds)
	var total := 0.0
	var weights := []
	for card in pool:
		total += pow(RARER[tier],int(card.baseOvr)%10 if card.tier!="master" else 8+int(card.baseOvr)-98)
		weights.append(total)
	return pool[mini(pool.size()-1,weights.bsearch(randf()*total))]

# What a card is worth on the open market. Six points of overall triple the price.
static func card_value(tpl: Dictionary) -> int:
	return int(snappedf(250.0*pow(1.2,int(tpl.baseOvr)-60),50))

# How good the other side is. Opponents improve as the user's team does, at half the pace, so
# a better lineup always helps but never makes the game a walkover. Later weeks are harder.
func rival_ovr(extra: int = 0) -> int:
	return clampi(roundi(70.0+(int(computed_ovr.team)-61)*.5)+extra,66,97)

func open_pack(pack_id: String, use_cash: bool, free: bool = false) -> Array:
	if not free:
		var receipt := purchase_pack(pack_id,use_cash)
		return open_sealed(receipt) if receipt!="" else []
	var pack_def := {}
	for pack in packs:
		if pack.id==pack_id: pack_def = pack
	if pack_def.is_empty(): return []
	_refresh_promo()
	var pulled: Array = []
	for group in pack_def.odds:
		for n in int(group[0]):
			# The first card is the headliner, and comes from the pack's own programs if it has any.
			var pick := draw_card(group[1],pack_def.get("programs",[]) if pulled.is_empty() else [])
			var inst := {"id": "inst_%d_%d" % [Time.get_ticks_msec(), randi()], "templateId": pick["id"], "status": "bench"}
			player_instances.append(inst)
			pulled.append({"kind": "player", "inst": inst, "tpl": pick})

	for _t in range(int(pack_def.get("trophyCount", 0))):
		var r2 := randf()
		var tid := "trophy_elite" if r2 < 0.004 else ("trophy_gold" if r2 < 0.065 else ("trophy_silver" if r2 < 0.35 else "trophy_bronze"))
		collectibles_inv[tid] = int(collectibles_inv.get(tid, 0)) + 1
		pulled.append({"kind": "collectible", "templateId": tid})

	_inc_achievement("daily_pack", 1)
	track("","packs",1)
	AudioFX.play_sfx("pack_rip")
	save_game()
	state_changed.emit()
	return pulled

# --- Milestones ---
func track(mode: String, what: String, amount: int) -> void:
	if amount<=0: return
	var stats: Dictionary = profile.get_or_add("stats",{})
	mode = "event" if mode=="liveEvent" else mode
	for key in [what if mode=="" else mode+"_"+what,"any_"+what]:
		stats[key] = int(stats.get(key,0))+amount
	for set_def in sets:
		for i in EARN.get(set_def.id,[]).size(): _pay_milestone(set_def,i+1)

func earn_route(set_def: Dictionary, slot: int) -> Array:
	var routes: Array = EARN.get(set_def.id,[])
	return routes[slot-1] if slot<=routes.size() else []

# Progress for a milestone slot: {done, goal, paid}. Empty for every other kind of route.
func milestone(set_def: Dictionary, slot: int) -> Dictionary:
	var route := earn_route(set_def,slot)
	if route.size()!=2 or not route[1] is int: return {}
	var mark: Dictionary = profile.get("milestones",{}).get("%s:%d" % [set_def.id,slot],{})
	var done := int(profile.get("stats",{}).get(route[0],0))-int(mark.get("base",0))
	return {"done":clampi(done,0,route[1]),"goal":route[1],"paid":mark.get("paid",false)}

func _pay_milestone(set_def: Dictionary, slot: int) -> void:
	var state := milestone(set_def,slot)
	if state.is_empty() or state.paid or state.done<state.goal: return
	if not set_def.isRepeatable and set_progress.get(set_def.id,{}).get("done",0)>0: return
	var marks: Dictionary = profile.get_or_add("milestones",{})
	var mark: Dictionary = marks.get_or_add("%s:%d" % [set_def.id,slot],{})
	mark.paid = true
	var prize := ""
	if set_def.reqKind=="collectible":
		collectibles_inv[set_def.reqId] = int(collectibles_inv.get(set_def.reqId,0))+1
		prize = collectible_by_id[set_def.reqId].title
	else:
		var card: Dictionary = draw_card({set_def.reqTier:1.0})
		player_instances.append({"id":"inst_%d_%d" % [Time.get_ticks_msec(),randi()],"templateId":card.id,"status":"bench"})
		prize = "%s %s" % [card.firstName,card.lastName]
	_fresh_awards.append(prize+" earned")
	save_game()

# Claiming a repeatable set starts its milestones over from today's totals.
func _reset_milestones(set_def: Dictionary) -> void:
	if not set_def.isRepeatable: return
	var marks: Dictionary = profile.get_or_add("milestones",{})
	for i in EARN.get(set_def.id,[]).size():
		var route: Array = EARN[set_def.id][i]
		var state := milestone(set_def,i+1)
		if state.is_empty() or not state.paid: continue
		marks["%s:%d" % [set_def.id,i+1]] = {"base":int(profile.get("stats",{}).get(route[0],0)),"paid":false}

func take_awards() -> Array:
	var list := _fresh_awards
	_fresh_awards = []
	return list

# --- Sets ---
func slot_set_item(set_def: Dictionary, slot_idx: int, player_id: String = "") -> bool:
	if set_locked(set_def): return false
	if slot_idx < 1 or slot_idx > int(set_def["reqCount"]): return false
	var sid: String = set_def["id"]
	var prog: Dictionary = set_progress.get(sid, {"slots": {}, "done": 0})
	if not set_def.get("isRepeatable", true) and int(prog["done"]) > 0:
		return false
	if prog["slots"].has(str(slot_idx)):
		return false
	if set_def["reqKind"] == "collectible":
		var cid: String = set_def["reqId"]
		if int(collectibles_inv.get(cid, 0)) > 0:
			collectibles_inv[cid] = int(collectibles_inv[cid]) - 1
			prog["slots"][str(slot_idx)] = {"kind": "collectible", "id": cid}
			set_progress[sid] = prog
			save_game()
			return true
	else:
		for inst in eligible_players(set_def):
			if player_id!="" and inst.id!=player_id: continue
			inst.status = "setLocked"
			prog.slots[str(slot_idx)] = {"kind":"player","id":inst.id}
			set_progress[sid] = prog
			save_game()
			return true
	return false

func auto_add_set(set_def: Dictionary) -> void:
	for idx in range(1, int(set_def["reqCount"]) + 1):
		slot_set_item(set_def, idx)

func unslot_set(set_def: Dictionary, slot_idx: int) -> void:
	var sid: String = set_def["id"]
	var prog: Dictionary = set_progress.get(sid, {"slots": {}, "done": 0})
	var key := str(slot_idx)
	if not prog["slots"].has(key): return
	var item = prog["slots"][key]
	if item["kind"] == "collectible":
		collectibles_inv[item["id"]] = int(collectibles_inv.get(item["id"], 0)) + 1
	else:
		for i in range(player_instances.size()):
			if player_instances[i]["id"] == item["id"]:
				player_instances[i]["status"] = "bench"
	prog["slots"].erase(key)
	set_progress[sid] = prog
	save_game()

func claim_set(set_def: Dictionary) -> void:
	var sid: String = set_def["id"]
	var prog: Dictionary = set_progress.get(sid, {"slots": {}, "done": 0})
	if set_locked(set_def) or prog.slots.size()!=int(set_def.reqCount):
		return
	for key in prog["slots"].keys():
		var item = prog["slots"][key]
		if item["kind"] == "player":
			for i in range(player_instances.size()):
				if player_instances[i]["id"] == item["id"]:
					player_instances[i]["status"] = "quicksold"
	prog.readyAt = int(Time.get_unix_time_from_system())+int(set_def.get("cooldown",0))
	prog["slots"] = {}
	prog["done"] = int(prog["done"]) + 1
	set_progress[sid] = prog
	_reset_milestones(set_def)
	_inc_achievement("master_sets_3", 1)
	var prize: String = set_def.get("rewardCollectibleId","")
	award_rewards(int(set_def["rewardCoins"]), 0, 150, prize, set_def.get("rewardPlayerId", ""))
	if prize!="": pack_reveal_ready.emit(set_def.title,[{"kind":"collectible","templateId":prize}])
	if not set_def.get("rewardPackId", "").is_empty():
		var pulled := open_pack(set_def["rewardPackId"], false, true)
		pack_reveal_ready.emit(set_def["title"], pulled)
	elif not set_def.get("rewardPlayerId", "").is_empty():
		var tpl = player_by_id.get(set_def["rewardPlayerId"], {})
		pack_reveal_ready.emit(set_def["title"], [{"kind": "player", "inst": player_instances.back(), "tpl": tpl}])
	AudioFX.play_sfx("elite_pull")

# --- Auctions ---
func refresh_auction_market() -> void:
	var now_sec := int(Time.get_unix_time_from_system())
	var batch: bool = now_sec>=profile.get("nextMarket",0)
	if batch: profile.nextMarket = now_sec + 300
	for lot in auction_listings:
		if lot.status!="active": continue
		if lot.expiresAt<=now_sec:
			lot.status = "expired" if lot.highestBidder=="" else "sold"
			continue
		if not batch: continue
		# Nobody bids more than about what the card is worth.
		var ask := float(lot.startPrice)/card_value(player_by_id[lot.templateId]) if lot.seller=="local" else 1.0
		if lot.seller=="local" and lot.highestBidder=="" and randf()<clampf(.5-.35*ask,0,.3):
			lot.highestBidder = "bot"
			lot.currentBid = lot.startPrice
		elif lot.highestBidder=="local" and lot.currentBid+250<lot.buyNowPrice and randf()<.23:
			_outbid(lot)
		elif lot.seller!="local" and lot.highestBidder=="" and randf()<.45:
			lot.status = "expired"
	auction_listings = auction_listings.filter(func(lot): return lot.status=="active" or (not lot.claimed and (lot.seller=="local" or lot.highestBidder=="local")) or lot.expiresAt>now_sec and lot.get("outbid",false))
	var active_count := 0
	for lot in auction_listings:
		if lot["status"] == "active": active_count += 1
	var auctionables := players.filter(func(x): return x.get("isAuctionable", true))
	while active_count < 14 and not auctionables.is_empty():
		var tpl = auctionables[randi() % auctionables.size()]
		var base := card_value(tpl)
		var bin := int(float(base) * randf_range(1.15, 1.55))
		auction_listings.append({
			"id": "ah_%d_%d" % [now_sec, randi()],
			"seller": "bot-market",
			"templateId": tpl["id"],
			"startPrice": base,
			"currentBid": base if randf() < 0.5 else 0,
			"buyNowPrice": bin,
			"highestBidder": "",
			"expiresAt": now_sec + randi_range(1800, 14400),
			"status": "active",
			"claimed": false,
		})
		active_count += 1
	save_game()
	market_refreshed.emit()

func _outbid(lot: Dictionary) -> void:
	if lot.highestBidder!="local": return
	profile.coins += int(lot.currentBid)
	lot.highestBidder = "bot"
	lot.currentBid += 250
	lot.outbid = true
	toast_emitted.emit("Outbid","Your bid has been refunded.",true)

func bid_auction(lot_id: String, amt: int) -> void:
	_purchase(lot_id,amt,false)

func buy_now_auction(lot_id: String) -> void:
	_purchase(lot_id,0,true)

func _purchase(lot_id: String, amt: int, buy: bool) -> void:
	for lot in auction_listings:
		if lot.id!=lot_id or lot.seller=="local" or lot.status!="active" or lot.expiresAt<=Time.get_unix_time_from_system(): continue
		if buy: amt = int(lot.buyNowPrice)
		elif amt<lot.startPrice or amt<=lot.currentBid or amt>=lot.buyNowPrice: return
		var cost := amt-(int(lot.currentBid) if lot.highestBidder=="local" else 0)
		if profile.coins<cost:
			toast_emitted.emit("Insufficient coins","You need %d more coins." % (cost-profile.coins),true)
			return
		profile.coins -= cost
		lot.currentBid = amt
		lot.highestBidder = "local"
		lot.outbid = false
		if buy:
			lot.status = "sold"
			claim_auction(lot.id)
		else:
			toast_emitted.emit("Leading bid","%d coins held until settlement." % amt,false)
			save_game()
			state_changed.emit()
		return

func claim_auction(lot_id: String) -> void:
	for lot in auction_listings:
		if lot.id!=lot_id or lot.status=="active" or lot.claimed: continue
		var message := "Player returned to your bench."
		if lot.seller=="local":
			var inst := get_instance(lot.instId)
			if inst.get("status")!="auction": return
			inst.status = "bench"
			if lot.status=="sold":
				inst.status = "sold"
				var payout := floori(lot.currentBid*.9)
				profile.coins += payout
				message = "%d coins credited after 10%% tax." % payout
		elif lot.highestBidder=="local" and lot.status=="sold":
			player_instances.append({"id":"won_"+lot.id,"templateId":lot.templateId,"status":"bench"})
			message = "Player added to your bench."
		else: return
		lot.claimed = true
		toast_emitted.emit("Auction settled",message,false)
		save_game()
		state_changed.emit()
		return

func post_auction(inst_id: String, start_p: int, bin_p: int, hours: int) -> bool:
	if hours not in [4,8,12,24] or start_p < 100 or bin_p <= start_p: return false
	for i in range(player_instances.size()):
		if player_instances[i]["id"] == inst_id and player_instances[i]["status"] == "bench":
			if not player_by_id[player_instances[i].templateId].get("isAuctionable",true): return false
			player_instances[i]["status"] = "auction"
			var now_sec := int(Time.get_unix_time_from_system())
			auction_listings.push_front({
				"id": "ah_%d_%d" % [now_sec, randi()],
				"seller": "local",
				"instId": inst_id,
				"templateId": player_instances[i]["templateId"],
				"startPrice": start_p,
				"currentBid": 0,
				"buyNowPrice": bin_p,
				"highestBidder": "",
				"expiresAt": now_sec + hours * 3600,
				"status": "active",
				"claimed": false,
			})
			toast_emitted.emit("Auction Posted", "Listed for %dh." % hours, false)
			save_game()
			state_changed.emit()
			return true
	return false

# --- Modes & Achievements ---
func complete_live_event(ev: Dictionary, won: bool, pass_yds: int, rush_yds: int) -> void:
	_inc_achievement("gp_yards_500", pass_yds)
	if won:
		var first_win: bool = not (ev["id"] in completed_event_ids)
		if first_win: completed_event_ids.append(ev["id"])
		var coins := int(ev["firstWinCoins"]) if first_win else int(ev["repeatCoins"])
		# A program's own collectible comes once a day. After that the same win pays a Bronze Trophy.
		var item: String = ev.get("rewardCollectibleId", "")
		if item.begins_with("col_"):
			var today := Time.get_date_string_from_system()
			var paid: Dictionary = profile.get_or_add("collectedOn",{})
			if paid.get(ev.id,"")==today: item = "trophy_bronze"
			paid[ev.id] = today
		award_rewards(coins, 0, int(ev["xpReward"]), item)
		_inc_achievement("daily_event", 1)
		track("event","win",1)
		if first_win and not ev.get("rewardPackId", "").is_empty():
			var items := open_pack(ev["rewardPackId"], false, true)
			pack_reveal_ready.emit(ev["title"] + " Reward", items)
	else:
		award_rewards(100, 0, 25)
	save_game()

func record_call(play: Dictionary) -> void:
	var history: Array = profile.get("history",[])
	history.push_front(play.id)
	if history.size()>10: history.pop_back()
	profile.history = history
	save_game()

func toggle_gameplan(play_id: String) -> void:
	if play_id in gameplan_play_ids:
		gameplan_play_ids.erase(play_id)
	elif gameplan_play_ids.size() < 5:
		gameplan_play_ids.append(play_id)
	save_game()
	state_changed.emit()

func start_h2h_match(opp_name: String, abbr: String, ovr: int) -> Dictionary:
	var m := {
		"id": "h2h_%d_%d" % [Time.get_unix_time_from_system(), randi()],
		"opponentName": opp_name,
		"teamAbbr": abbr,
		"ovr": ovr,
		"userScore": 0,
		"oppScore": 0,
		"drive": 1,
		"fanStakes": maxi(1500, int(computed_ovr["team"]) * 80),
		"counters": ["play_fb_dive", "play_seam_678"],
		"status": "active",
	}
	h2h_matches.push_front(m)
	save_game()
	state_changed.emit()
	return m

func complete_h2h_drive(match_id: String, points: int) -> void:
	for i in range(h2h_matches.size()):
		if h2h_matches[i]["id"] == match_id and h2h_matches[i].status=="active":
			h2h_matches[i]["userScore"] = int(h2h_matches[i]["userScore"]) + points
			var call: Dictionary = plays.filter(func(play): return play.category in ["Run","Short Pass","Long Pass","Play Action"]).pick_random()
			record_call(call)
			var opp_pts: int = int([3,7].pick_random()) if randf()<(.12 if call.id in gameplan_play_ids else .35) else 0
			h2h_matches[i]["oppScore"] = int(h2h_matches[i]["oppScore"]) + opp_pts
			h2h_matches[i]["drive"] = int(h2h_matches[i]["drive"]) + 2
			if int(h2h_matches[i]["drive"]) > 6:
				h2h_matches[i]["status"] = "completed"
				var won := int(h2h_matches[i]["userScore"]) >= int(h2h_matches[i]["oppScore"])
				if won: track("h2h","win",1)
				var delta := int(h2h_matches[i]["fanStakes"]) if won else -int(h2h_matches[i]["fanStakes"] / 2)
				var promoted := int(profile.fans)<10000000 and int(profile.fans)+delta>=10000000
				profile["fans"] = maxi(0, int(profile["fans"]) + delta)
				if promoted and not profile.get("hofReward",false):
					profile.hofReward = true
					collectibles_inv.col_h2h_master = int(collectibles_inv.get("col_h2h_master",0))+1
				award_rewards(2500 if won else 500, 0, 120)
			_inc_achievement("daily_drive", 1)
			_inc_achievement("h2h_hof", 0, int(profile["fans"]))
			save_game()
			state_changed.emit()
			return

func start_new_season() -> void:
	var next_num := int(season_campaign.get("seasonNumber", 0)) + 1
	var opps := teams.filter(func(x): return x["abbr"] != profile["favoriteTeam"])
	opps.shuffle()
	var games := []
	for w in range(1, 17):
		var opp = opps[(w - 1) % opps.size()]
		games.append({"id": "sn_%d_%d" % [next_num, w], "week": w, "label": "Week %d" % w, "oppAbbr": opp["abbr"], "userScore": 0, "cpuScore": 0, "quarter": 1, "clock": 180, "yardline": 25, "down": 1, "ytg": 10, "status": "pending"})
	season_campaign = {"seasonNumber": next_num, "userTeam": profile["favoriteTeam"], "currentWeek": 1, "wins": 0, "losses": 0, "status": "regular", "games": games}
	save_game()
	state_changed.emit()

func save_season_progress(g_data: Dictionary) -> void:
	var games: Array = season_campaign.get("games", [])
	for i in range(games.size()):
		if games[i]["id"] == g_data["id"]:
			g_data["status"] = "in_progress"
			games[i] = g_data
			season_campaign["games"] = games
			save_game()
			state_changed.emit()
			return

func complete_season_game(g_data: Dictionary, pass_yds: int, rush_yds: int) -> void:
	var games: Array = season_campaign.get("games", [])
	for i in range(games.size()):
		if games[i]["id"] == g_data["id"]:
			g_data["status"] = "final"
			games[i] = g_data
			if int(g_data["userScore"]) == int(g_data["cpuScore"]):
				season_campaign["ties"] = int(season_campaign.get("ties",0)) + 1
				award_rewards(900, 0, 80)
			elif int(g_data["userScore"]) > int(g_data["cpuScore"]):
				season_campaign["wins"] = int(season_campaign["wins"]) + 1
				track("season","win",1)
				award_rewards(1500, 0, 120)
			else:
				season_campaign["losses"] = int(season_campaign["losses"]) + 1
				award_rewards(450, 0, 50)
			season_campaign["currentWeek"] = int(season_campaign["currentWeek"]) + 1
			if int(season_campaign["currentWeek"]) > games.size():
				if int(season_campaign["wins"]) >= 8:
					season_campaign["status"] = "completed"
					award_rewards(15000, 100, 500, "col_season_master")
					_inc_achievement("season_sb", 1)
				else:
					season_campaign["status"] = "eliminated"
			season_campaign["games"] = games
			if not league.is_empty():
				league["passYds"] = int(league.get("passYds", 0)) + pass_yds
				league["rushYds"] = int(league.get("rushYds", 0)) + rush_yds
			save_game()
			state_changed.emit()
			return

func create_league(l_name: String) -> void:
	league = {
		"name": "Gridiron Legends" if l_name.strip_edges().is_empty() else l_name.strip_edges(),
		"members": [
			{"name": profile["displayName"], "abbr": profile["favoriteTeam"], "ovr": computed_ovr["team"], "lvl": profile["level"], "drivesLeft": 3},
			{"name": "Squadsnipers", "abbr": "LV", "ovr": 92, "lvl": 46, "drivesLeft": 2},
			{"name": "SeahawkSpeed", "abbr": "SEA", "ovr": 95, "lvl": 29, "drivesLeft": 1},
		],
		"chat": [{"sender": "System", "body": "League active! Spin an LvL Tournament anytime."}],
		"tourney": {},
		"passYds": 4200,
		"rushYds": 2800,
	}
	save_game()
	state_changed.emit()

func spin_lvl_tourney() -> void:
	if league.is_empty(): return
	league["tourney"] = {"rival": "CHS Elite", "userScore": 16, "rivalScore": 14, "drivesLeft": 3, "status": "active"}
	save_game()
	state_changed.emit()

func complete_lvl_drive(pts: int) -> void:
	var t: Dictionary = league.get("tourney", {})
	if t.is_empty(): return
	t["userScore"] = int(t["userScore"]) + pts
	t["drivesLeft"] = maxi(0, int(t["drivesLeft"]) - 1)
	if int(t["drivesLeft"]) == 0:
		t["status"] = "finished"
		award_rewards(5000 if int(t["userScore"]) >= int(t["rivalScore"]) else 1500, 0, 200, "trophy_gold")
	league["tourney"] = t
	save_game()
	state_changed.emit()

func send_league_chat(msg: String) -> void:
	if league.is_empty() or msg.strip_edges().is_empty(): return
	league["chat"].append({"sender": profile["displayName"], "body": msg.strip_edges()})
	save_game()
	state_changed.emit()

func claim_all_inbox() -> void:
	var c := 0
	var m := 0
	for i in range(inbox.size()):
		if not inbox[i]["claimed"] and not inbox[i]["newsOnly"]:
			inbox[i]["claimed"] = true
			c += int(inbox[i]["coins"])
			m += int(inbox[i]["cash"])
	award_rewards(c, m, 0)

func claim_achievement(ach_id: String) -> void:
	for i in range(achievements.size()):
		if achievements[i]["id"] == ach_id and not achievements[i]["claimed"] and int(achievements[i]["current"]) >= int(achievements[i]["target"]):
			achievements[i]["claimed"] = true
			award_rewards(int(achievements[i]["coins"]), int(achievements[i]["cash"]), 100, "", achievements[i].get("playerId", ""))
			AudioFX.play_sfx("elite_pull")
			return

func _inc_achievement(ach_id: String, delta: int = 0, exact: int = -1) -> void:
	for i in range(achievements.size()):
		if achievements[i]["id"] == ach_id:
			if exact >= 0:
				achievements[i]["current"] = maxi(int(achievements[i]["current"]), exact)
			else:
				achievements[i]["current"] = int(achievements[i]["current"]) + delta

func h2h_division_name() -> String:
	var f := int(profile.get("fans", 0))
	if f >= 10000000: return "Hall of Fame"
	if f >= 5500000: return "All-Madden I"
	if f >= 2000000: return "All-Pro I"
	if f >= 200000: return "Pro I"
	if f >= 25000: return "Pro III"
	if f >= 10000: return "Rookie I"
	return "Rookie III"
