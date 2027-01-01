extends Control

signal launch_gameplay(ctx: Dictionary)
signal route_requested(route_name: String)

var _show_events_carousel: bool = true
var _selected_event_id: String = "ev_daily_warmup"
var _match_popup: Control
var _league_sub: String = "Hub"

var _events := []
var _second := -1

func _process(_delta: float) -> void:
	var now := int(Time.get_unix_time_from_system())
	if now==_second or not is_visible_in_tree() or _events.is_empty(): return
	_second = now
	for row in _events:
		var ev: Dictionary = row[0]
		var interval := maxi(60,int(ev.expiresMinutes)*60)
		var rem := interval-now%interval
		row[1].text = "%s   /   %02d:%02d:%02d LEFT" % [ev.programName.to_upper(),int(rem/3600),int(rem/60)%60,rem%60]
		row[2].disabled = GameStore.profile.level<ev.minLevel or GameStore.profile.stamina<ev.staminaCost

var _plan_scroll := 0
var _plan_view: ScrollContainer

func show_screen(route_name: String) -> void:
	_events.clear()
	_second = -1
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
	bg.modulate = Color("#ab8480")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var map := Control.new()
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.clip_contents = true
	add_child(map)
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(layer)
	layer.add_child(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.gui_input.connect(func(event):
		if event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			layer.position = (layer.position+event.relative).clamp(map.size*(1.0-layer.scale.x),Vector2.ZERO)
		elif event is InputEventMagnifyGesture:
			_zoom_map(layer,event.factor,event.position)
		elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_map(layer,1.18 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.18,event.position))

	var visible_evs := GameStore.live_events.filter(func(e): return not e.get("isTutorial", false))

	# Map Pin Layer
	var pin_layer := Control.new()
	pin_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pin_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(pin_layer)

	for ev in visible_evs:
		var done: bool = (ev["id"] in GameStore.completed_event_ids)
		var locked := int(GameStore.profile["level"]) < int(ev["minLevel"])
		var btn := ThemeFactory.make_button(("LOCKED  " if locked else ("DONE  " if done else "")) + ev["programName"], "metallic", 13)
		btn.icon = ThemeFactory.get_tex("res://assets/teams/%s.png" % ev["cpuTeamAbbr"])
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 36)
		var accent := Color("#319be0")
		if ev.programName=="Ultimate Freeze": accent = Color("#83edf7")
		elif ev.programName=="Domination": accent = Color("#e43f37")
		elif ev.programName!="Daily Warm-Up": accent = Color("#eeb23b")
		btn.add_theme_stylebox_override("normal", ThemeFactory.make_flat(Color("#19171b"),accent,4 if ev.id==_selected_event_id else 2,2))
		btn.custom_minimum_size = Vector2(176, 48)
		btn.anchor_left = float(ev["mapX"]) / 100.0
		btn.anchor_right = float(ev["mapX"]) / 100.0
		btn.anchor_top = float(ev["mapY"]) / 100.0 * (0.42 if _show_events_carousel else 1.0)
		btn.anchor_bottom = float(ev["mapY"]) / 100.0 * (0.42 if _show_events_carousel else 1.0)
		btn.offset_left = -88; btn.offset_right = 88; btn.offset_top = -24; btn.offset_bottom = 24
		btn.pressed.connect(func(): _selected_event_id = ev["id"]; _show_events_carousel = true; show_screen("LIVE EVENTS"))
		pin_layer.add_child(btn)

	# Bottom Carousel Toggle + Horizontal Cards (Safe-Area inset for iPhone notches/home bar)
	var safe := ThemeFactory.get_safe_margins(get_viewport_rect().size)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = safe["left"] + 6; v.offset_right = -safe["right"] - 6; v.offset_top = 10; v.offset_bottom = -safe["bottom"] - 6
	add_child(v)

	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_r := HBoxContainer.new()
	var pill := PanelContainer.new(); pill.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.04, 0.05, 0.08, 0.85), ThemeFactory.C_MODE_EVENTS, 1, 2))
	pill.add_child(ThemeFactory.make_label("%d ACTIVE LIVE EVENTS" % visible_evs.size(), 12, ThemeFactory.C_MODE_EVENTS))
	top_r.add_child(pill)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top_r.add_child(sp)
	for factor in [.8,1.25]:
		var zoom := ThemeFactory.make_button("+" if factor>1 else "−","metallic",21)
		zoom.custom_minimum_size = Vector2(46,44)
		zoom.pressed.connect(func(): _zoom_map(layer,factor,map.size*.5))
		top_r.add_child(zoom)
	var tog := ThemeFactory.make_button("HIDE CARDS" if _show_events_carousel else "SHOW CARDS", "metallic", 12, ThemeFactory.C_MODE_EVENTS)
	tog.pressed.connect(func(): _show_events_carousel = not _show_events_carousel; show_screen("LIVE EVENTS"))
	top_r.add_child(tog)
	v.add_child(top_r)

	var sp2 := Control.new(); sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL; sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(sp2)

	if _show_events_carousel:
		var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 446)
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12)
		sc.add_child(row); v.add_child(sc)
		for ev in visible_evs:
			var is_done: bool = (ev["id"] in GameStore.completed_event_ids)
			var is_locked := int(GameStore.profile["level"]) < int(ev["minLevel"])
			var is_sel: bool = (ev["id"] == _selected_event_id)
			var card := PanelContainer.new(); card.custom_minimum_size = Vector2(374, 410 if is_sel else 360)
			card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0c0b0f"), ThemeFactory.C_MODE_EVENTS if is_sel else ThemeFactory.C_BORDER, 2 if is_sel else 1, 3))
			var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 5)

			var art := PanelContainer.new()
			var picture := StyleBoxTexture.new()
			picture.texture = ThemeFactory.get_tex("res://assets/ui/stadium_backdrop_bg.png")
			art.add_theme_stylebox_override("panel",picture)
			art.custom_minimum_size.y = 172 if is_sel else 126
			var duel := HBoxContainer.new()
			duel.alignment = BoxContainer.ALIGNMENT_CENTER
			duel.add_theme_constant_override("separation",14)
			for team in [GameStore.profile["favoriteTeam"],ev["cpuTeamAbbr"]]:
				if duel.get_child_count(): duel.add_child(ThemeFactory.make_label("VS",39,Color.WHITE,true,true))
				var logo := TextureRect.new()
				logo.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % team)
				logo.custom_minimum_size = Vector2(130,112)
				logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				duel.add_child(logo)
			art.add_child(duel)
			cv.add_child(art)
			var hr := HBoxContainer.new(); hr.add_theme_constant_override("separation", 8)
			var crest := TextureRect.new(); crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % ev["cpuTeamAbbr"])
			crest.custom_minimum_size = Vector2(48, 48); crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hr.add_child(crest)
			var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_child(ThemeFactory.make_label(ev["title"].to_upper(), 21, Color.WHITE, true))
			var timer := ThemeFactory.make_label(ev.programName.to_upper(),14,ThemeFactory.C_MODE_EVENTS)
			tv.add_child(timer)
			hr.add_child(tv)
			if is_done: 
				var done_mark := ThemeFactory.make_icon("check",26)
				done_mark.modulate = ThemeFactory.C_SUCCESS_TEXT
				hr.add_child(done_mark)
			cv.add_child(hr)

			var dl := ThemeFactory.make_label(ev["description"], 15, ThemeFactory.C_MUTED); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dl.custom_minimum_size = Vector2(0, 64)
			dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cv.add_child(dl)

			var br := HBoxContainer.new()
			br.add_child(ThemeFactory.make_label("LOCKED LV %d" % int(ev["minLevel"]) if is_locked else ("%s  +%d C   +%d XP" % ["REPEAT" if is_done else "1ST WIN",ev.repeatCoins if is_done else ev.firstWinCoins,ev.xpReward]), 11, ThemeFactory.C_DANGER_TEXT if is_locked else ThemeFactory.C_SUCCESS_TEXT))
			var bsp := Control.new(); bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; br.add_child(bsp)
			var cost := int(ev["staminaCost"])
			var pb := ThemeFactory.make_button("PLAY · %d STAM" % cost, "metallic" if is_locked else "success", 12)
			pb.disabled = is_locked or int(GameStore.profile["stamina"]) < cost
			pb.pressed.connect(func():
				if GameStore.spend_stamina(cost):
					launch_gameplay.emit({"kind": "liveEvent", "event": ev})
			)
			_events.append([ev,timer,pb])
			pb.custom_minimum_size = Vector2(136, 46)
			br.add_child(pb); cv.add_child(br); card.add_child(cv); row.add_child(card)
			if is_sel: sc.call_deferred("ensure_control_visible", card)

func _zoom_map(layer: Control,factor: float,center: Vector2) -> void:
	var old := layer.scale.x
	var zoom := clampf(old*factor,1,2.1)
	layer.scale = Vector2.ONE*zoom
	layer.position = (center+(layer.position-center)*zoom/old).clamp(layer.size*(1.0-zoom),Vector2.ZERO)

# --- S16 / S16b HEAD TO HEAD MAP + MATCHUP POPUP ---
func _build_h2h() -> void:
	var bg := TextureRect.new()
	bg.texture = ThemeFactory.get_tex("res://assets/ui/map_usa_h2h.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var map_mat := ShaderMaterial.new()
	map_mat.shader = Shader.new()
	map_mat.shader.code = """
		shader_type canvas_item;
		void fragment() {
			vec3 c = texture(TEXTURE,UV).rgb;
			float light = c.r*.34 + c.g*.44;
			COLOR = vec4(mix(vec3(light),c,smoothstep(.52,.92,c.r)),1.);
		}
	"""
	bg.material = map_mat
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_match_popup = Control.new()
	_match_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_match_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE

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
		var mb := ThemeFactory.make_button("%s (%d-%d) D%d/3" % [m["opponentName"], int(m["userScore"]), int(m["oppScore"]), mini(3,ceili(float(m.drive)/2))], "metallic", 12)
		mb.pressed.connect(func(): _show_h2h_popup(_match_popup, m))
		mv.add_child(mb)
	sc.add_child(mv); lv.add_child(sc); hbox.add_child(lv)

	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; hbox.add_child(sp)

	# Right 4-Button Rail (STRATEGY, RIVALS, FRIENDS, LEADERS)
	var rail := VBoxContainer.new(); rail.alignment = BoxContainer.ALIGNMENT_CENTER; rail.add_theme_constant_override("separation", 8)
	var sb := ThemeFactory.make_button("STRATEGY", "metallic", 12); sb.custom_minimum_size = Vector2(96, 48)
	sb.pressed.connect(func(): route_requested.emit("GAMEPLAN"))
	var rb := ThemeFactory.make_button("NEW RIVAL", "danger", 12); rb.custom_minimum_size = Vector2(96, 48)
	rb.pressed.connect(func():
		var picks := [["Patriots99","NE",2],["Legion12","SEA",4],["BayBoss","SF",0],["KansasKing","KC",6]]
		var pk = picks[randi() % picks.size()]
		var m := GameStore.start_h2h_match(pk[0], pk[1], GameStore.rival_ovr(pk[2]))
		_show_h2h_popup(_match_popup, m)
	)
	var fb := ThemeFactory.make_button("FRIENDS", "metallic", 12); fb.custom_minimum_size = Vector2(96, 48)
	fb.pressed.connect(func(): GameStore.toast_emitted.emit("H2H Rivals", "Division rivals synced locally offline.", false))
	var lb := ThemeFactory.make_button("LEADERS", "metallic", 12); lb.custom_minimum_size = Vector2(96, 48)
	lb.pressed.connect(func(): GameStore.toast_emitted.emit("Hall of Fame", "Target: 10,000,000 Fans.", false))
	rail.add_child(sb); rail.add_child(rb); rail.add_child(fb); rail.add_child(lb)
	hbox.add_child(rail)

	# Local rivals remain available before the first drive is created.
	for rival in [["SEA","Legion12",4,0.28,0.21],["NE","Patriots99",2,0.78,0.31],["SF","BayBoss",0,0.24,0.58],["KC","KansasKing",6,0.54,0.51]]:
		var pin := ThemeFactory.make_button("%s   %d OVR" % [rival[1], GameStore.rival_ovr(rival[2])], "metallic", 13, ThemeFactory.C_MODE_H2H)
		pin.icon = ThemeFactory.get_tex("res://assets/teams/%s.png" % rival[0])
		pin.expand_icon = true
		pin.add_theme_constant_override("icon_max_width", 40)
		pin.anchor_left = rival[3]
		pin.anchor_top = rival[4]
		pin.anchor_right = rival[3]
		pin.anchor_bottom = rival[4]
		pin.offset_left = -92
		pin.offset_right = 92
		pin.offset_top = -25
		pin.offset_bottom = 25
		pin.pressed.connect(func():
			for existing in GameStore.h2h_matches:
				if existing["opponentName"] == rival[1] and existing["status"] == "active":
					_show_h2h_popup(_match_popup, existing)
					return
			var match_data := GameStore.start_h2h_match(rival[1], rival[0], GameStore.rival_ovr(rival[2]))
			_show_h2h_popup(_match_popup, match_data)
		)
		add_child(pin)
	add_child(_match_popup)

func _show_h2h_popup(holder: Control, m: Dictionary) -> void:
	for c in holder.get_children(): c.queue_free()
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -371; card.offset_right = 371; card.offset_top = -169; card.offset_bottom = 169
	card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0d0a10"),Color("#dfdae0"),6,0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	var hdr := HBoxContainer.new()
	hdr.add_child(ThemeFactory.make_label("%s    ·    %s    ·    %d OVR" % [m["opponentName"],m["teamAbbr"],m["ovr"]],26,Color.WHITE,true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var xb := ThemeFactory.make_button("X", "light", 16)
	xb.custom_minimum_size = Vector2(72,64)
	xb.add_theme_font_size_override("font_size",26)
	xb.pressed.connect(func(): card.queue_free())
	hdr.add_child(xb); v.add_child(hdr)
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var duel := PanelContainer.new()
	var turf := StyleBoxTexture.new()
	turf.texture = ThemeFactory.get_tex("res://assets/ui/stadium_backdrop_bg.png")
	duel.add_theme_stylebox_override("panel",turf)
	var helmets := HBoxContainer.new()
	for team in [GameStore.profile["favoriteTeam"],m["teamAbbr"]]:
		var rival := helmets.get_child_count() > 0
		if rival: helmets.add_child(ThemeFactory.make_label("%d - %d" % [m["userScore"],m["oppScore"]],39,Color.WHITE,true,true))
		helmets.add_child(ThemeFactory.helmet(team,rival,Vector2(160,160)))
	duel.add_child(helmets)
	mid.add_child(duel)
	var rewards := VBoxContainer.new()
	rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards.add_child(ThemeFactory.make_label("   REWARDS",21,Color.WHITE,true))
	rewards.add_child(ThemeFactory.make_label("   +%d FANS ON WIN" % m["fanStakes"],23,ThemeFactory.C_SUCCESS_TEXT,true))
	rewards.add_child(ThemeFactory.make_label("   +120 XP ON COMPLETION",22,ThemeFactory.C_ACCENT_TEXT,true))
	mid.add_child(rewards)
	v.add_child(mid)
	var bot := HBoxContainer.new()
	bot.add_child(ThemeFactory.make_label("DRIVE %d / 3" % mini(3,ceili(float(m.drive)/2)),24,Color.WHITE,true))
	var sp2 := Control.new(); sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bot.add_child(sp2)
	if m["status"] == "active":
		var pb := ThemeFactory.make_button("PLAY      ·      1 STAM", "metallic", 20, ThemeFactory.C_ACCENT_TEXT)
		pb.custom_minimum_size = Vector2(275,58)
		pb.pressed.connect(func():
			if GameStore.spend_stamina(1):
				launch_gameplay.emit({"kind": "h2h", "match": m})
		)
		bot.add_child(pb)
	v.add_child(bot); card.add_child(v); holder.add_child(card)

# --- S17 DEFENSIVE GAMEPLAN ---
func _build_gameplan() -> void:
	var safe := ThemeFactory.get_safe_margins(get_viewport_rect().size)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = safe["left"] + 8; v.offset_right = -safe["right"] - 8; v.offset_top = 12; v.offset_bottom = -safe["bottom"] - 8
	v.add_theme_constant_override("separation", 10); add_child(v)
	v.add_child(ThemeFactory.make_label("DEFENSIVE GAMEPLAN (%d/5 ARMED)" % GameStore.gameplan_play_ids.size(), 22, Color.WHITE, true))
	var recent := HBoxContainer.new()
	var recent_scroll := ScrollContainer.new()
	recent_scroll.custom_minimum_size.y = 70
	recent_scroll.add_child(recent)
	v.add_child(ThemeFactory.make_label("LAST 10 OPPONENT CALLS   /   TAP TO TOGGLE A COUNTER",16,ThemeFactory.C_MUTED,true))
	v.add_child(recent_scroll)
	var history: Array = GameStore.profile.get("history",[])
	if history.is_empty(): recent.add_child(ThemeFactory.make_label("Play defense or complete a head-to-head drive to see recent calls.",18,Color.WHITE))
	for id in history:
		for play in GameStore.plays:
			if play.id==id: recent.add_child(_counter(play))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var book := VBoxContainer.new()
	book.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(book)
	for category in ["Run","Short Pass","Long Pass","Play Action"]:
		book.add_child(ThemeFactory.make_label(category.to_upper(),18,Color.WHITE,true))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		book.add_child(grid)
		for play in GameStore.plays:
			if play.category==category: grid.add_child(_counter(play))
	# Arming a counter redraws the page; stay where the player had scrolled to.
	if _plan_scroll>0: _restore_scroll(sc,_plan_scroll)
	_plan_scroll = 0
	_plan_view = sc

func _restore_scroll(sc: ScrollContainer, to: int) -> void:
	for wait in 2: await get_tree().process_frame
	if is_instance_valid(sc): sc.scroll_vertical = to

func _counter(play: Dictionary) -> Button:
	var armed := GameStore.gameplan_play_ids.has(play.id)
	var btn := ThemeFactory.make_button(("ARMED   " if armed else "")+play.name,"success" if armed else "metallic",16)
	btn.custom_minimum_size = Vector2(200,48)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.disabled = not armed and GameStore.gameplan_play_ids.size()>=5
	btn.pressed.connect(func():
		_plan_scroll = _plan_view.scroll_vertical if is_instance_valid(_plan_view) else 0
		GameStore.toggle_gameplan(play.id)
		show_screen("GAMEPLAN"))
	return btn

# --- S18 SEASONS HUB ---
func _build_seasons() -> void:
	var bg := TextureRect.new(); bg.texture = ThemeFactory.get_tex("res://assets/ui/stadium_backdrop_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(bg)

	var safe_s := ThemeFactory.get_safe_margins(get_viewport_rect().size)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = safe_s["left"] + 10; v.offset_right = -safe_s["right"] - 10; v.offset_top = 14; v.offset_bottom = -safe_s["bottom"] - 8
	v.add_theme_constant_override("separation", 14); add_child(v)

	if GameStore.season_campaign.is_empty():
		var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
		var card := PanelContainer.new(); card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.1, 0.13, 0.92), ThemeFactory.C_MODE_SEASON, 2, 4))
		var cv := VBoxContainer.new(); cv.alignment = BoxContainer.ALIGNMENT_CENTER; cv.add_theme_constant_override("separation", 10)
		cv.add_child(ThemeFactory.make_label("START 16-GAME NFL SEASON", 26, Color.WHITE, true))
		var kb := ThemeFactory.make_button("KICKOFF SEASON 1", "success", 26)
		kb.custom_minimum_size.y = 84
		kb.pressed.connect(func(): GameStore.start_new_season(); show_screen("SEASON"))
		cv.add_child(kb); card.add_child(cv); v.add_child(card)
		var sp2 := Control.new(); sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp2)
		return

	var camp: Dictionary = GameStore.season_campaign
	var games: Array = camp.get("games", [])
	var current := clampi(int(camp["currentWeek"]),1,games.size())
	var over: bool = camp.get("status","regular")!="regular"
	# Zero, or a week left over from a longer season, means the one being played now.
	var week := _season_week if _season_week in range(1,games.size()+1) else current
	_season_week = 0
	var go := func(to: int) -> void:
		_season_week = to
		show_screen("SEASON")

	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 104)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var strip := HBoxContainer.new(); strip.add_theme_constant_override("separation", 8)
	for g_item in games:
		strip.add_child(_week_button(g_item,int(g_item.week)==week,int(g_item.week)==current and not over,go))
	sc.add_child(strip); v.add_child(sc)
	_scroll_across(sc,strip,week-1)

	var cg: Dictionary = games[week-1]
	var stage := PanelContainer.new(); stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.02, 0.01, 0.03, 0.60), ThemeFactory.C_BORDER, 2, 4))
	var sh := HBoxContainer.new(); sh.alignment = BoxContainer.ALIGNMENT_CENTER; sh.add_theme_constant_override("separation", 30)
	var h1 := ThemeFactory.helmet(camp["userTeam"],false,Vector2(330,330))
	var h2 := ThemeFactory.helmet(cg["oppAbbr"],true,Vector2(330,330))

	var final: bool = cg["status"]=="final"
	var ahead: bool = week>current
	var cv2 := VBoxContainer.new(); cv2.alignment = BoxContainer.ALIGNMENT_CENTER; cv2.add_theme_constant_override("separation", 10)
	cv2.custom_minimum_size.x = 430
	var centered := func(text: String, px: int, tint: Color, digits := false) -> void:
		var l := ThemeFactory.make_label(text,px,tint,true,digits)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv2.add_child(l)
	var record := "%d-%d%s" % [int(camp["wins"]),int(camp["losses"]),"-%d" % int(camp["ties"]) if camp.get("ties",0)>0 else ""]
	centered.call("SEASON %d   /   RECORD %s" % [int(camp["seasonNumber"]),record],18,ThemeFactory.C_MODE_SEASON)
	var teams := "%s vs %s" % [camp["userTeam"],cg["oppAbbr"]]
	centered.call("WEEK %d   /   %s" % [week,teams],28,Color.WHITE)
	if ahead: centered.call("NOT PLAYED YET",30,ThemeFactory.C_MUTED)
	else: centered.call("%d  -  %d" % [cg["userScore"],cg["cpuScore"]],58,Color.WHITE,true)
	if final:
		var margin := int(cg["userScore"])-int(cg["cpuScore"])
		var result := "FINAL%s   /   %s" % [" (OT)" if int(cg.get("quarter",4))>4 else "","WIN" if margin>0 else ("LOSS" if margin<0 else "TIE")]
		centered.call(result,30,_result_color(cg))
	elif not ahead:
		var game_info := PanelContainer.new()
		game_info.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#171417"),ThemeFactory.C_BORDER,1,0))
		var details := VBoxContainer.new()
		details.add_child(ThemeFactory.make_label("%s     %02d:%02d     ·     DOWN %d     ·     %d TO GO" % ["OT" if int(cg["quarter"])>4 else "Q%d" % cg["quarter"],int(cg["clock"]/60),int(cg["clock"])%60,cg["down"],cg["ytg"]],18,Color.WHITE))
		details.add_child(HSeparator.new())
		details.add_child(ThemeFactory.make_label("WIN AND EARN",21,Color.WHITE,true))
		details.add_child(ThemeFactory.make_label("1,500 COINS   +   120 XP",21,ThemeFactory.C_WARNING_TEXT,true))
		game_info.add_child(details)
		cv2.add_child(game_info)
	var big := func(text: String, look: String, action: Callable) -> void:
		var b := ThemeFactory.make_button(text,look,20)
		b.custom_minimum_size.y = 60
		b.pressed.connect(action)
		cv2.add_child(b)
	if over:
		centered.call("SEASON COMPLETE" if camp["status"]=="completed" else "SEASON OVER   /   8 WINS NEEDED",22,ThemeFactory.C_WARNING_TEXT)
		big.call("START SEASON %d" % (int(camp["seasonNumber"])+1),"success",func(): GameStore.start_new_season(); show_screen("SEASON"))
	elif week!=current:
		big.call("BACK TO CURRENT WEEK","primary",func(): show_screen("SEASON"))
	elif cg["status"]=="in_progress":
		big.call("RESUME GAME","success",func(): launch_gameplay.emit({"kind":"season","game":cg,"startDefense":false}))
	else:
		big.call("PLAY OFFENSE   ·   1 STAMINA","success",func():
			if GameStore.spend_stamina(1): launch_gameplay.emit({"kind":"season","game":cg,"startDefense":false}))
		big.call("PLAY DEFENSE   ·   FREE","primary",func(): launch_gameplay.emit({"kind":"season","game":cg,"startDefense":true}))
		big.call("RETURN OPENING KICK   ·   1 STAMINA","metallic",func():
			if GameStore.spend_stamina(1): launch_gameplay.emit({"kind":"season","game":cg,"kickReturn":true}))
	sh.add_child(h1); sh.add_child(cv2); sh.add_child(h2)
	stage.add_child(sh); v.add_child(stage)

var _season_week := 0

func _result_color(game: Dictionary) -> Color:
	var margin := int(game["userScore"])-int(game["cpuScore"])
	return ThemeFactory.C_SUCCESS_TEXT if margin>0 else (ThemeFactory.C_DANGER_TEXT if margin<0 else ThemeFactory.C_WARNING_TEXT)

# One week in the strip: number, opponent, and how it went. The week being played now has a
# yellow flag on it whichever week is being looked at.
func _week_button(game: Dictionary, picked: bool, now: bool, go: Callable) -> Button:
	var b := Button.new()
	b.name = "Week%d" % int(game.week)
	b.custom_minimum_size = Vector2(116,92)
	var face := Color("#1d5c34") if now else (Color("#2b2f38") if picked else Color("#15161b"))
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state,ThemeFactory.make_flat(face,Color.WHITE if picked else Color("#4a4d57"),3 if picked else 1,3))
	b.pressed.connect(func(): go.call(int(game.week)))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation",0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var outcome := "UPCOMING"
	var tint := ThemeFactory.C_MUTED
	if game.status=="final":
		var margin := int(game.userScore)-int(game.cpuScore)
		outcome = "%s %d-%d" % ["W" if margin>0 else ("L" if margin<0 else "T"),game.userScore,game.cpuScore]
		tint = _result_color(game)
	elif now:
		outcome = "THIS WEEK"
		tint = Color("#ffd84a")
	for line in [["WEEK %d" % int(game.week),16,Color("#c9cbd2")],[game.oppAbbr,24,Color.WHITE],[outcome,16,tint]]:
		var l := ThemeFactory.make_label(line[0],line[1],line[2],true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	if now:
		var flag := ColorRect.new()
		flag.color = Color("#ffd84a")
		flag.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		flag.offset_bottom = 7
		flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(flag)
	return b

func _scroll_across(sc: ScrollContainer, strip: Control, index: int) -> void:
	for wait in 2: await get_tree().process_frame
	if not is_instance_valid(sc): return
	var tile: Control = strip.get_child(index)
	sc.scroll_horizontal = int(tile.position.x+tile.size.x*.5-sc.size.x*.5)

# --- S19 / S20 LEAGUES ---
func _build_leagues() -> void:
	ThemeFactory.add_stadium(self)
	var safe_l := ThemeFactory.get_safe_margins(get_viewport_rect().size)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = safe_l["left"] + 8; v.offset_right = -safe_l["right"] - 8; v.offset_top = 12; v.offset_bottom = -safe_l["bottom"] - 8
	v.add_theme_constant_override("separation", 10); add_child(v)

	if GameStore.league.is_empty():
		var name_in := LineEdit.new(); name_in.text = "Gridiron Legends"; name_in.custom_minimum_size = Vector2(280, 38)
		name_in.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 2, 2))
		name_in.add_theme_color_override("font_color", Color.WHITE)
		var cb := ThemeFactory.make_button("CREATE / JOIN LEAGUE", "success", 15)
		cb.pressed.connect(func(): GameStore.create_league(name_in.text); show_screen("LEAGUES"))
		v.add_child(ThemeFactory.make_label("JOIN OR CREATE A LEAGUE", 22, Color.WHITE, true))
		v.add_child(name_in); v.add_child(cb)
		return

	var lg: Dictionary = GameStore.league
	var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation", 8)
	for sb in ["Hub", "LvL", "Chat"]:
		var b := ThemeFactory.section_tab(sb, _league_sub == sb)
		b.pressed.connect(func(): _league_sub = sb; show_screen("LEAGUES"))
		bar.add_child(b)
	bar.add_child(ThemeFactory.make_label(lg["name"].to_upper(), 16, ThemeFactory.C_MODE_LEAGUES))
	v.add_child(bar)

	if _league_sub == "Hub":
		var grid := GridContainer.new(); grid.columns = 4; grid.add_theme_constant_override("h_separation", 10)
		for t in [["LEAGUE INFO", "Members", "%d / 32" % lg["members"].size(), "Roster"], ["CHAMPIONSHIPS", "Rushing yards", str(lg["rushYds"]), "LvL"], ["LvL TOURNAMENT", "Passing yards", str(lg["passYds"]), "LvL"], ["LEAGUE CHAT", "Messages", str(lg["chat"].size()), "Chat"]]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(286, 448)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_stylebox_override("normal",ThemeFactory.make_flat(Color("#0d0a0d"),ThemeFactory.C_BORDER,2,0))
			var art := VBoxContainer.new()
			art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			art.offset_left = 10
			art.offset_right = -10
			art.offset_bottom = -10
			var emblem := _LeagueEmblem.new()
			emblem.kind = t[3]
			emblem.custom_minimum_size.y = 256
			if t[3] == "Roster" or t[0] == "LvL TOURNAMENT":
				emblem.team = ThemeFactory.get_tex("res://assets/teams/%s.png" % GameStore.profile["favoriteTeam"])
			art.add_child(emblem)
			art.add_child(ThemeFactory.make_label(t[0],26,Color.WHITE,true))
			var info := ThemeFactory.make_label(lg["name"] if t[3]=="Roster" else ("Open league chat" if t[3]=="Chat" else "Compete in a league tournament"),16,ThemeFactory.C_MUTED)
			info.size_flags_vertical = Control.SIZE_EXPAND_FILL
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			art.add_child(info)
			art.add_child(HSeparator.new())
			art.add_child(ThemeFactory.make_label("%s     %s" % [t[1],t[2]],19,Color.WHITE,true))
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for child in art.get_children(): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(art)
			b.pressed.connect(func(): _league_sub = t[3]; show_screen("LEAGUES"))
			grid.add_child(b)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(grid)
	elif _league_sub == "Roster":
		_add_members(v,lg)
	elif _league_sub == "LvL":
		var tr: Dictionary = lg.get("tourney", {})
		if tr.is_empty():
			var spb := ThemeFactory.make_button("SPIN LvL TOURNAMENT", "success", 16)
			spb.pressed.connect(func(): GameStore.spin_lvl_tourney(); show_screen("LEAGUES"))
			v.add_child(spb)
		else:
			v.add_child(ThemeFactory.make_label("%s: %d  VS  %s: %d  (DRIVES LEFT: %d)" % [lg["name"].to_upper(), int(tr["userScore"]), tr["rival"].to_upper(), int(tr["rivalScore"]), int(tr["drivesLeft"])], 18, ThemeFactory.C_WARNING_TEXT, true))
			_add_members(v,lg)
			if int(tr["drivesLeft"]) > 0:
				var plb := ThemeFactory.make_button("PLAY LvL DRIVE", "success", 15)
				plb.pressed.connect(func(): launch_gameplay.emit({"kind": "lvl", "tourney": tr}))
				v.add_child(plb)
	else:
		for msg in lg["chat"]:
			v.add_child(ThemeFactory.make_label("%s: %s" % [msg["sender"], msg["body"]], 13, Color.WHITE))
		var ci := LineEdit.new(); ci.placeholder_text = "Message league..."; ci.custom_minimum_size = Vector2(360, 34)
		var snd := ThemeFactory.make_button("SEND", "primary", 13)
		snd.pressed.connect(func(): GameStore.send_league_chat(ci.text); show_screen("LEAGUES"))
		var cr := HBoxContainer.new(); cr.add_child(ci); cr.add_child(snd); v.add_child(cr)

# --- S04 / S25 / S26 INBOX, TROPHY ROOM & SETTINGS ---
func _build_inbox() -> void:
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 16; v.offset_right = -16; v.offset_top = 12; v.add_theme_constant_override("separation", 10); add_child(v)
	var hdr := HBoxContainer.new()
	hdr.add_child(ThemeFactory.make_label("INBOX & GAME NEWS", 20, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var cab := ThemeFactory.make_button("CLAIM ALL REWARDS", "success", 13)
	cab.pressed.connect(func(): GameStore.claim_all_inbox(); show_screen("INBOX & NEWS"))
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
		cb.pressed.connect(func(): GameStore.claim_achievement(a["id"]); show_screen("TROPHY ROOM"))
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

func _add_members(container: VBoxContainer, league: Dictionary) -> void:
	for member in league["members"]:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#171419"),ThemeFactory.C_BORDER,1,0))
		var strip := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(100,78)
		icon.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % member["abbr"])
		strip.add_child(icon)
		for txt in [member["name"],"LV %d" % member["lvl"], "%d OVR" % member["ovr"]]:
			var stat := ThemeFactory.make_label(str(txt),23,Color.WHITE,true)
			stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			strip.add_child(stat)
		row.add_child(strip)
		container.add_child(row)

class _LeagueEmblem extends Control:
	var team: Texture2D
	var kind: String
	func _draw() -> void:
		var c := size*.5
		if team:
			draw_texture_rect(team,Rect2(c-Vector2(115,115),Vector2(230,230)),false)
		elif kind == "Chat":
			draw_rect(Rect2(c-Vector2(85,52),Vector2(170,102)),Color.LIGHT_GRAY)
			draw_colored_polygon(PackedVector2Array([c+Vector2(-55,46),c+Vector2(-55,81),c+Vector2(-12,46)]),Color.LIGHT_GRAY)
			for i in [-1,0,1]: draw_circle(c+Vector2(40*i,0),10,Color("#29272a"))
		else:
			for side in [-1,1]: draw_arc(c+Vector2(side*45,-40),39,0,TAU,40,Color.LIGHT_GRAY,10,true)
			draw_rect(Rect2(c-Vector2(56,87),Vector2(112,56)),Color.WHITE)
			draw_circle(c-Vector2(0,32),56,Color.WHITE)
			draw_line(c,c+Vector2(0,58),Color.WHITE,18)
			draw_rect(Rect2(c+Vector2(-47,56),Vector2(94,16)),Color.LIGHT_GRAY)
