extends Control

signal launch_gameplay(ctx: Dictionary)
signal route_requested(route_name: String)

var _show_events_carousel: bool = true
var _selected_event_id: String = "ev_daily_warmup"
var _league_sub: String = "Hub"

func show_screen(route_name: String) -> void:
	for c in get_children():
		c.queue_free()
	match route_name:
		"LIVE EVENTS": _build_live_events()
		"HEAD TO HEAD": _build_h2h()
		"GAMEPLAN": _build_gameplan()
		"SEASON": _build_seasons()
		"LEAGUES": _build_leagues()
		"INBOX & NEWS": _build_inbox()
		"TROPHY ROOM": _build_trophy_room()
		"SETTINGS": _build_settings()

# --- S05 / S06 LIVE EVENTS MAP + ELEVATED CARD CAROUSEL ---
func _build_live_events() -> void:
	var bg := TextureRect.new()
	bg.texture = ThemeFactory.get_tex("res://assets/ui/map_usa_events.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var visible_evs := GameStore.live_events.filter(func(e): return not e.get("isTutorial", false))

	# Map Pin Layer
	var pin_layer := Control.new()
	pin_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pin_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pin_layer)

	for ev in visible_evs:
		var done: bool = (ev["id"] in GameStore.completed_event_ids)
		var locked := int(GameStore.profile["level"]) < int(ev["minLevel"])
		var btn := ThemeFactory.make_button(("🔒 " if locked else ("✓ " if done else "🏈 ")) + ev["programName"], "metallic" if locked else ("success" if done else "primary"), 11, ThemeFactory.C_MODE_EVENTS)
		btn.custom_minimum_size = Vector2(126, 30)
		btn.anchor_left = float(ev["mapX"]) / 100.0
		btn.anchor_right = float(ev["mapX"]) / 100.0
		btn.anchor_top = float(ev["mapY"]) / 100.0 * 0.56
		btn.anchor_bottom = float(ev["mapY"]) / 100.0 * 0.56
		btn.offset_left = -63; btn.offset_right = 63; btn.offset_top = -15; btn.offset_bottom = 15
		btn.pressed.connect(func(): _selected_event_id = ev["id"]; _show_events_carousel = true; _build_live_events())
		pin_layer.add_child(btn)

	# Bottom Carousel Toggle + Horizontal Cards
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14; v.offset_right = -14; v.offset_top = 10; v.offset_bottom = -10
	add_child(v)

	var top_r := HBoxContainer.new()
	var pill := PanelContainer.new(); pill.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.04, 0.05, 0.08, 0.85), ThemeFactory.C_MODE_EVENTS, 1, 2))
	pill.add_child(ThemeFactory.make_label("%d ACTIVE LIVE EVENTS" % visible_evs.size(), 12, ThemeFactory.C_MODE_EVENTS))
	top_r.add_child(pill)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top_r.add_child(sp)
	var tog := ThemeFactory.make_button("HIDE CARDS" if _show_events_carousel else "SHOW CARDS", "metallic", 12, ThemeFactory.C_MODE_EVENTS)
	tog.pressed.connect(func(): _show_events_carousel = not _show_events_carousel; _build_live_events())
	top_r.add_child(tog)
	v.add_child(top_r)

	var sp2 := Control.new(); sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL; sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(sp2)

	if _show_events_carousel:
		var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 174)
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12)
		sc.add_child(row); v.add_child(sc)
		for ev in visible_evs:
			var is_done: bool = (ev["id"] in GameStore.completed_event_ids)
			var is_locked := int(GameStore.profile["level"]) < int(ev["minLevel"])
			var is_sel: bool = (ev["id"] == _selected_event_id)
			var card := PanelContainer.new(); card.custom_minimum_size = Vector2(276, 160)
			card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.1, 0.13, 0.94), ThemeFactory.C_MODE_EVENTS if is_sel else ThemeFactory.C_BORDER, 2 if is_sel else 1, 3))
			var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 5)

			var hr := HBoxContainer.new(); hr.add_theme_constant_override("separation", 8)
			var crest := TextureRect.new(); crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % ev["cpuTeamAbbr"])
			crest.custom_minimum_size = Vector2(28, 28); crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hr.add_child(crest)
			var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_child(ThemeFactory.make_label(ev["title"].to_upper(), 14, Color.WHITE, true))
			tv.add_child(ThemeFactory.make_label("%s · %dM LEFT" % [ev["programName"].to_upper(), int(ev["expiresMinutes"])], 10, ThemeFactory.C_MODE_EVENTS))
			hr.add_child(tv)
			if is_done: hr.add_child(ThemeFactory.make_label("✓", 16, ThemeFactory.C_SUCCESS_TEXT))
			cv.add_child(hr)

			var dl := ThemeFactory.make_label(ev["description"], 11, ThemeFactory.C_MUTED); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dl.custom_minimum_size = Vector2(0, 38)
			cv.add_child(dl)

			var br := HBoxContainer.new()
			br.add_child(ThemeFactory.make_label("LOCKED LV %d" % int(ev["minLevel"]) if is_locked else ("+%d COINS" % int(ev["firstWinCoins"])), 11, ThemeFactory.C_DANGER_TEXT if is_locked else ThemeFactory.C_SUCCESS_TEXT))
			var bsp := Control.new(); bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; br.add_child(bsp)
			var cost := int(ev["staminaCost"])
			var pb := ThemeFactory.make_button("PLAY · %d STAM" % cost, "metallic" if is_locked else "success", 12)
			pb.disabled = is_locked or int(GameStore.profile["stamina"]) < cost
			pb.pressed.connect(func():
				if GameStore.spend_stamina(cost):
					launch_gameplay.emit({"kind": "liveEvent", "event": ev})
			)
			br.add_child(pb); cv.add_child(br); card.add_child(cv); row.add_child(card)

# --- S16 / S16b HEAD TO HEAD MAP + MATCHUP POPUP ---
func _build_h2h() -> void:
	var bg := TextureRect.new()
	bg.texture = ThemeFactory.get_tex("res://assets/ui/map_usa_h2h.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var popup_holder := Control.new(); popup_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); popup_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(popup_holder)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 14; hbox.offset_right = -14; hbox.offset_top = 12; hbox.offset_bottom = -12
	add_child(hbox)

	# Left Division & Matches Panel
	var lv := VBoxContainer.new(); lv.custom_minimum_size = Vector2(260, 0); lv.add_theme_constant_override("separation", 8)
	var dp := PanelContainer.new(); dp.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.09, 0.12, 0.92), ThemeFactory.C_MODE_H2H, 2, 3))
	var dv := VBoxContainer.new()
	dv.add_child(ThemeFactory.make_label(GameStore.h2h_division_name().to_upper(), 18, ThemeFactory.C_WARNING_TEXT, true))
	dv.add_child(ThemeFactory.make_label("%d FANS" % int(GameStore.profile["fans"]), 13, Color.WHITE))
	dp.add_child(dv); lv.add_child(dp)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var mv := VBoxContainer.new(); mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mv.add_theme_constant_override("separation", 6)
	for m in GameStore.h2h_matches:
		var mb := ThemeFactory.make_button("%s (%d-%d) D%d/6" % [m["opponentName"], int(m["userScore"]), int(m["oppScore"]), mini(6, int(m["drive"]))], "metallic", 12)
		mb.pressed.connect(func(): _show_h2h_popup(popup_holder, m))
		mv.add_child(mb)
	sc.add_child(mv); lv.add_child(sc); hbox.add_child(lv)

	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; hbox.add_child(sp)

	# Right 4-Button Rail (STRATEGY, RIVALS, FRIENDS, LEADERS)
	var rail := VBoxContainer.new(); rail.alignment = BoxContainer.ALIGNMENT_CENTER; rail.add_theme_constant_override("separation", 8)
	var sb := ThemeFactory.make_button("STRATEGY", "metallic", 12); sb.custom_minimum_size = Vector2(96, 48)
	sb.pressed.connect(func(): route_requested.emit("GAMEPLAN"))
	var rb := ThemeFactory.make_button("NEW RIVAL", "danger", 12); rb.custom_minimum_size = Vector2(96, 48)
	rb.pressed.connect(func():
		var picks := [["Patriots99","NE",84],["Legion12","SEA",86],["BayBoss","SF",81],["KansasKing","KC",88]]
		var pk = picks[randi() % picks.size()]
		var m := GameStore.start_h2h_match(pk[0], pk[1], pk[2])
		_show_h2h_popup(popup_holder, m)
	)
	var fb := ThemeFactory.make_button("FRIENDS", "metallic", 12); fb.custom_minimum_size = Vector2(96, 48)
	fb.pressed.connect(func(): GameStore.toast_emitted.emit("H2H Rivals", "Division rivals synced locally offline.", false))
	var lb := ThemeFactory.make_button("LEADERS", "metallic", 12); lb.custom_minimum_size = Vector2(96, 48)
	lb.pressed.connect(func(): GameStore.toast_emitted.emit("Hall of Fame", "Target: 10,000,000 Fans.", false))
	rail.add_child(sb); rail.add_child(rb); rail.add_child(fb); rail.add_child(lb)
	hbox.add_child(rail)

func _show_h2h_popup(holder: Control, m: Dictionary) -> void:
	for c in holder.get_children(): c.queue_free()
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -265; card.offset_right = 265; card.offset_top = -125; card.offset_bottom = 125
	card.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var hdr := HBoxContainer.new()
	hdr.add_child(ThemeFactory.make_label("HEAD-TO-HEAD MATCHUP", 19, ThemeFactory.C_ON_MODAL, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var xb := ThemeFactory.make_button("X", "danger", 12); xb.pressed.connect(func(): for c in holder.get_children(): c.queue_free())
	hdr.add_child(xb); v.add_child(hdr)

	var mid := HBoxContainer.new(); mid.alignment = BoxContainer.ALIGNMENT_CENTER; mid.add_theme_constant_override("separation", 18)
	var uh := TextureRect.new(); uh.texture = ThemeFactory.get_tex("res://assets/teams/helmet_%s.png" % GameStore.profile["favoriteTeam"])
	uh.custom_minimum_size = Vector2(72, 72); uh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; uh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var oh := TextureRect.new(); oh.texture = ThemeFactory.get_tex("res://assets/teams/helmet_%s.png" % m["teamAbbr"])
	oh.custom_minimum_size = Vector2(72, 72); oh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; oh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; oh.flip_h = true
	mid.add_child(uh)
	mid.add_child(ThemeFactory.make_label("%d - %d" % [int(m["userScore"]), int(m["oppScore"])], 28, ThemeFactory.C_ON_MODAL, true))
	mid.add_child(oh)
	v.add_child(mid)

	var bot := HBoxContainer.new()
	bot.add_child(ThemeFactory.make_label("DRIVE %d/6 · ±%d FANS" % [mini(6, int(m["drive"])), int(m["fanStakes"])], 12, ThemeFactory.C_ACCENT))
	var sp2 := Control.new(); sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bot.add_child(sp2)
	if m["status"] == "active":
		var pb := ThemeFactory.make_button("PLAY · 1 STAM", "success", 15)
		pb.pressed.connect(func():
			if GameStore.spend_stamina(1):
				launch_gameplay.emit({"kind": "h2h", "match": m})
		)
		bot.add_child(pb)
	v.add_child(bot); card.add_child(v); holder.add_child(card)

# --- S17 DEFENSIVE GAMEPLAN ---
func _build_gameplan() -> void:
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 16; v.offset_right = -16; v.offset_top = 12; v.offset_bottom = -12
	v.add_theme_constant_override("separation", 10); add_child(v)
	v.add_child(ThemeFactory.make_label("DEFENSIVE GAMEPLAN (%d/5 ARMED)" % GameStore.gameplan_play_ids.size(), 22, Color.WHITE, true))
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for p in GameStore.plays:
		if p["category"] == "Special Teams": continue
		var armed: bool = (p["id"] in GameStore.gameplan_play_ids)
		var b := ThemeFactory.make_button(("🛡 " if armed else "") + p["name"], "danger" if armed else "metallic", 13)
		b.custom_minimum_size = Vector2(220, 48)
		b.pressed.connect(func(): GameStore.toggle_gameplan(p["id"]); _build_gameplan())
		g.add_child(b)

# --- S18 SEASONS HUB ---
func _build_seasons() -> void:
	var bg := TextureRect.new(); bg.texture = ThemeFactory.get_tex("res://assets/ui/stadium_backdrop_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(bg)

	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 18; v.offset_right = -18; v.offset_top = 14; v.offset_bottom = -14
	v.add_theme_constant_override("separation", 14); add_child(v)

	if GameStore.season_campaign.is_empty():
		var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
		var card := PanelContainer.new(); card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.1, 0.13, 0.92), ThemeFactory.C_MODE_SEASON, 2, 4))
		var cv := VBoxContainer.new(); cv.alignment = BoxContainer.ALIGNMENT_CENTER; cv.add_theme_constant_override("separation", 10)
		cv.add_child(ThemeFactory.make_label("START 16-GAME NFL SEASON", 26, Color.WHITE, true))
		var kb := ThemeFactory.make_button("KICKOFF SEASON 1", "success", 17)
		kb.pressed.connect(func(): GameStore.start_new_season(); _build_seasons())
		cv.add_child(kb); card.add_child(cv); v.add_child(card)
		var sp2 := Control.new(); sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp2)
		return

	var camp: Dictionary = GameStore.season_campaign
	var games: Array = camp.get("games", [])
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 68)
	var strip := HBoxContainer.new(); strip.add_theme_constant_override("separation", 6)
	for g_item in games:
		var is_cur := int(g_item["week"]) == int(camp["currentWeek"])
		var b := ThemeFactory.make_button("W%d %s" % [int(g_item["week"]), g_item["oppAbbr"]], "success" if is_cur else "metallic", 11)
		b.custom_minimum_size = Vector2(72, 54)
		strip.add_child(b)
	sc.add_child(strip); v.add_child(sc)

	var cur_idx := clampi(int(camp["currentWeek"]) - 1, 0, games.size() - 1)
	var cg: Dictionary = games[cur_idx]
	var stage := PanelContainer.new(); stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.1, 0.13, 0.90), ThemeFactory.C_BORDER, 2, 4))
	var sh := HBoxContainer.new(); sh.alignment = BoxContainer.ALIGNMENT_CENTER; sh.add_theme_constant_override("separation", 36)

	var h1 := TextureRect.new(); h1.texture = ThemeFactory.get_tex("res://assets/teams/helmet_%s.png" % camp["userTeam"])
	h1.custom_minimum_size = Vector2(118, 118); h1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; h1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var h2 := TextureRect.new(); h2.texture = ThemeFactory.get_tex("res://assets/teams/helmet_%s.png" % cg["oppAbbr"])
	h2.custom_minimum_size = Vector2(118, 118); h2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; h2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; h2.flip_h = true

	var cv2 := VBoxContainer.new(); cv2.alignment = BoxContainer.ALIGNMENT_CENTER; cv2.add_theme_constant_override("separation", 8)
	cv2.add_child(ThemeFactory.make_label("SEASON %d · WEEK %d (%d-%d)" % [int(camp["seasonNumber"]), int(camp["currentWeek"]), int(camp["wins"]), int(camp["losses"])], 14, ThemeFactory.C_MODE_SEASON))
	cv2.add_child(ThemeFactory.make_label("TODAY'S GAME: %s vs %s" % [camp["userTeam"], cg["oppAbbr"]], 24, Color.WHITE, true))
	var pb := ThemeFactory.make_button("RESUME" if cg["status"] == "in_progress" else "PLAY GAME · 1 STAM", "success", 17)
	pb.pressed.connect(func():
		if cg["status"] == "in_progress" or GameStore.spend_stamina(1):
			launch_gameplay.emit({"kind": "season", "game": cg})
	)
	cv2.add_child(pb)
	sh.add_child(h1); sh.add_child(cv2); sh.add_child(h2)
	stage.add_child(sh); v.add_child(stage)

# --- S19 / S20 LEAGUES ---
func _build_leagues() -> void:
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 16; v.offset_right = -16; v.offset_top = 12; v.offset_bottom = -12
	v.add_theme_constant_override("separation", 10); add_child(v)

	if GameStore.league.is_empty():
		var name_in := LineEdit.new(); name_in.text = "Gridiron Legends"; name_in.custom_minimum_size = Vector2(280, 38)
		name_in.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 2, 2))
		name_in.add_theme_color_override("font_color", Color.WHITE)
		var cb := ThemeFactory.make_button("CREATE / JOIN LEAGUE", "success", 15)
		cb.pressed.connect(func(): GameStore.create_league(name_in.text); _build_leagues())
		v.add_child(ThemeFactory.make_label("JOIN OR CREATE A LEAGUE", 22, Color.WHITE, true))
		v.add_child(name_in); v.add_child(cb)
		return

	var lg: Dictionary = GameStore.league
	var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation", 8)
	for sb in ["Hub", "LvL", "Chat"]:
		var b := ThemeFactory.make_button(sb, "primary" if _league_sub == sb else "metallic", 13, ThemeFactory.C_MODE_LEAGUES)
		b.pressed.connect(func(): _league_sub = sb; _build_leagues())
		bar.add_child(b)
	bar.add_child(ThemeFactory.make_label(lg["name"].to_upper(), 16, ThemeFactory.C_MODE_LEAGUES))
	v.add_child(bar)

	if _league_sub == "Hub":
		var grid := GridContainer.new(); grid.columns = 4; grid.add_theme_constant_override("h_separation", 10)
		for t in [["LEAGUE INFO", "Members: %d" % lg["members"].size()], ["CHAMPIONSHIPS", "Internal Bracket"], ["LvL TOURNAMENT", "3-Drive War"], ["LEAGUE CHAT", "%d Messages" % lg["chat"].size()]]:
			var b := ThemeFactory.make_button(t[0] + "\n" + t[1], "metallic", 14, ThemeFactory.C_MODE_LEAGUES)
			b.custom_minimum_size = Vector2(240, 140)
			b.pressed.connect(func(): _league_sub = "Chat" if t[0] == "LEAGUE CHAT" else "LvL"; _build_leagues())
			grid.add_child(b)
		v.add_child(grid)
	elif _league_sub == "LvL":
		var tr: Dictionary = lg.get("tourney", {})
		if tr.is_empty():
			var spb := ThemeFactory.make_button("SPIN LvL TOURNAMENT", "success", 16)
			spb.pressed.connect(func(): GameStore.spin_lvl_tourney(); _build_leagues())
			v.add_child(spb)
		else:
			v.add_child(ThemeFactory.make_label("%s: %d  VS  %s: %d  (DRIVES LEFT: %d)" % [lg["name"].to_upper(), int(tr["userScore"]), tr["rival"].to_upper(), int(tr["rivalScore"]), int(tr["drivesLeft"])], 18, ThemeFactory.C_WARNING_TEXT, true))
			if int(tr["drivesLeft"]) > 0:
				var plb := ThemeFactory.make_button("PLAY LvL DRIVE", "success", 15)
				plb.pressed.connect(func(): launch_gameplay.emit({"kind": "lvl", "tourney": tr}))
				v.add_child(plb)
	else:
		for msg in lg["chat"]:
			v.add_child(ThemeFactory.make_label("%s: %s" % [msg["sender"], msg["body"]], 13, Color.WHITE))
		var ci := LineEdit.new(); ci.placeholder_text = "Message league..."; ci.custom_minimum_size = Vector2(360, 34)
		var snd := ThemeFactory.make_button("SEND", "primary", 13)
		snd.pressed.connect(func(): GameStore.send_league_chat(ci.text); _build_leagues())
		var cr := HBoxContainer.new(); cr.add_child(ci); cr.add_child(snd); v.add_child(cr)

# --- S04 / S25 / S26 INBOX, TROPHY ROOM & SETTINGS ---
func _build_inbox() -> void:
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 16; v.offset_right = -16; v.offset_top = 12; v.add_theme_constant_override("separation", 10); add_child(v)
	var hdr := HBoxContainer.new()
	hdr.add_child(ThemeFactory.make_label("INBOX & GAME NEWS", 20, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var cab := ThemeFactory.make_button("CLAIM ALL REWARDS", "success", 13)
	cab.pressed.connect(func(): GameStore.claim_all_inbox(); _build_inbox())
	hdr.add_child(cab); v.add_child(hdr)
	for item in GameStore.inbox:
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_BORDER, 1, 3))
		var pv := VBoxContainer.new()
		pv.add_child(ThemeFactory.make_label(item["title"].to_upper() + (" (CLAIMED)" if item["claimed"] else ""), 14, ThemeFactory.C_WARNING_TEXT))
		pv.add_child(ThemeFactory.make_label(item["body"], 12, ThemeFactory.C_MUTED))
		p.add_child(pv); v.add_child(p)

func _build_trophy_room() -> void:
	var sc := ScrollContainer.new(); sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(sc)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10)
	var pad := MarginContainer.new(); pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pad.add_theme_constant_override("margin_left", 16); pad.add_theme_constant_override("margin_right", 16); pad.add_theme_constant_override("margin_top", 12)
	pad.add_child(v); sc.add_child(pad)
	v.add_child(ThemeFactory.make_label("TROPHY CASE & ACHIEVEMENTS", 22, Color.WHITE, true))
	for a in GameStore.achievements:
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_BORDER, 1, 3))
		var h := HBoxContainer.new()
		var av := VBoxContainer.new(); av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		av.add_child(ThemeFactory.make_label(a["title"].to_upper(), 14, Color.WHITE))
		av.add_child(ThemeFactory.make_label("%s (%d/%d)" % [a["description"], mini(int(a["current"]), int(a["target"])), int(a["target"])], 11, ThemeFactory.C_MUTED))
		h.add_child(av)
		var ready: bool = int(a["current"]) >= int(a["target"]) and not a["claimed"]
		var cb := ThemeFactory.make_button("COMPLETED" if a["claimed"] else ("CLAIM +%d" % int(a["coins"]) if ready else "IN PROGRESS"), "success" if ready else "metallic", 12)
		cb.disabled = not ready
		cb.pressed.connect(func(): GameStore.claim_achievement(a["id"]); _build_trophy_room())
		h.add_child(cb); p.add_child(h); v.add_child(p)

func _build_settings() -> void:
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 18; v.offset_right = -18; v.offset_top = 14; v.add_theme_constant_override("separation", 12); add_child(v)
	v.add_child(ThemeFactory.make_label("SETTINGS & LOCAL PROFILE (%s · UID %s)" % [GameStore.profile["displayName"], GameStore.profile["uid"]], 20, Color.WHITE, true))
	var prefs: Dictionary = GameStore.profile.get("prefs", {})
	for key in [["autoSprint", "Auto-Sprint Ball Carrier"], ["cameraWide", "Wide 3D Broadcast Camera"], ["useSkillBtn", "On-Screen Skill Move Buttons"]]:
		var chk := CheckButton.new(); chk.text = key[1]; chk.button_pressed = bool(prefs.get(key[0], true))
		chk.toggled.connect(func(val): GameStore.profile["prefs"][key[0]] = val; GameStore.save_game())
		v.add_child(chk)
	var sfx_s := HSlider.new(); sfx_s.min_value = 0.0; sfx_s.max_value = 1.0; sfx_s.step = 0.05; sfx_s.value = AudioFX.sfx_volume; sfx_s.custom_minimum_size = Vector2(260, 24)
	sfx_s.value_changed.connect(func(val): AudioFX.sfx_volume = val; GameStore.profile["prefs"]["sfxVolume"] = val; GameStore.save_game())
	v.add_child(ThemeFactory.make_label("SFX & WHISTLE VOLUME", 13, ThemeFactory.C_MUTED)); v.add_child(sfx_s)
