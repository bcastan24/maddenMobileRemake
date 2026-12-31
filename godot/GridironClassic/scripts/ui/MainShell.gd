extends Control

const ROUTES := [
	["LIVE EVENTS",  ThemeFactory.C_MODE_EVENTS],
	["HEAD TO HEAD", ThemeFactory.C_MODE_H2H],
	["SEASON",       ThemeFactory.C_MODE_SEASON],
	["LEAGUES",      ThemeFactory.C_MODE_LEAGUES],
	["MY TEAM",      Color(0,0,0,0)],
	["MY ITEMS",     Color(0,0,0,0)],
	["SETS",         Color(0,0,0,0)],
	["STORE",        Color(0,0,0,0)],
	["AUCTIONS",     Color(0,0,0,0)],
	["GAMEPLAN",     Color(0,0,0,0)],
	["INBOX & NEWS", Color(0,0,0,0)],
	["TROPHY ROOM",  Color(0,0,0,0)],
	["SETTINGS",     Color(0,0,0,0)],
]

var _active_route: String = "LIVE EVENTS"
var _drawer_open: bool = false

var _onboarding_node: Control
var _shell_root: Control
var _content_slot: Control
var _drawer_panel: PanelContainer
var _drawer_scrim: ColorRect

var _ratings: HBoxContainer
var _hud_title: Label
var _hud_stripe: ColorRect
var _hud_stam_lbl: Label
var _hud_stam_bar: ProgressBar
var _hud_coins: Label
var _resources: HBoxContainer
var _hud_cash: Label
var _hud_ovr: Label
var _hud_crest: TextureRect

var _lineup_view: Control
var _store_view: Control
var _modes_view: Control

var _pack_overlay: PanelContainer
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _active_gameplay: Node

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_shell()
	GameStore.state_changed.connect(_refresh_shell)
	GameStore.market_refreshed.connect(func():
		if not is_instance_valid(_hud_coins): return
		_hud_coins.text = ThemeFactory.with_commas(GameStore.profile.coins)
		if _active_route=="AUCTIONS" and _shell_root.visible and not _store_view.busy(): _store_view.show_auctions())
	GameStore.toast_emitted.connect(_show_toast)
	GameStore.pack_reveal_ready.connect(_show_pack_reveal)
	_refresh_shell()
	if "--verify-shots" in OS.get_cmdline_user_args():
		_capture_visual_shots()

func _review_frame(name_key: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://shots/"+name_key+".png")

func _capture_visual_shots() -> void:
	seed(2016)
	var out_dir := ProjectSettings.globalize_path("user://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/01_splash.png")

	# Complete onboarding and capture Live Events, Lineup, Store, Pack Reveal, Playcall, and 3D Gameplay
	_onboarding_node._account_modal.show()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/16_login.png")
	GameStore.sign_in("Guest")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/17_name.png")
	GameStore.set_display_name("MM16_CHAMP")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/18_select.png")
	GameStore.select_favorite_team("KC")
	GameStore.profile["onboardingStep"] = "complete"
	GameStore.profile["coins"] = 250000
	GameStore.state_changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/02_live_events.png")

	_modes_view._show_events_carousel = false
	_navigate("LIVE EVENTS")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/24_map.png")
	_modes_view._show_events_carousel = true
	_navigate("MY TEAM")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/03_lineup.png")

	_toggle_drawer(true)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/19_drawer.png")
	_toggle_drawer(false)
	for unit in ["defense","special"]:
		_lineup_view._unit = unit
		_lineup_view.show_lineup()
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out_dir + "/" + unit + ".png")
	_navigate("STORE")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/04_store.png")

	_store_view._pack_preview(GameStore.packs[3],false)
	await _review_frame("51_preview")
	var before_purchase: int = GameStore.profile.coins
	_store_view.find_child("OpenPack",true,false).pressed.emit()
	await get_tree().create_timer(.32).timeout
	assert(_pack_overlay.visible and GameStore.profile.coins==before_purchase-GameStore.packs[3].costCoins)
	print("Verified store confirmation and pack rip")
	if _pack_overlay.visible:
		await get_tree().create_timer(.55).timeout
		get_viewport().get_texture().get_image().save_png(out_dir + "/20_backs.png")
		# Reveal all cards inside overlay for screenshot inspection
		for h in _pack_overlay.find_children("*", "Control", true, false):
			if h.get_child_count() == 2 and h.get_child(1) is Button and h.get_child(1).text.begins_with("TAP"):
				h.get_child(0).visible = true
				h.get_child(1).visible = false
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out_dir + "/07_pack_reveal.png")
		_pack_overlay.visible = false

	# Fixture cards are confined to the non-saving screenshot run.
	for item in GameStore.player_by_id.values():
		GameStore.player_instances.append({"id":"test_"+item["id"],"templateId":item["id"],"status":"bench"})
	_navigate("MY TEAM")
	_lineup_view._unit = "offense"
	_lineup_view.show_lineup()
	_lineup_view._open_swap_modal("HB")
	await _review_frame("27_swap")
	_lineup_view._open_swap_modal("HB",GameStore.get_instance("test_uf_bo_99"))
	await _review_frame("28_compare")
	GameStore.update_best_lineup()
	_toast_panel.hide()
	for unit in ["offense","defense"]:
		_lineup_view._unit = unit
		_lineup_view.show_lineup()
		await _review_frame("promo_"+unit)
	_navigate("MY ITEMS")
	_lineup_view._open_inspector(GameStore.get_instance("test_uf_bo_99"))
	await _review_frame("48_inspect")
	_lineup_view._inspect_modal.find_child("FlipCard",true,false).pressed.emit()
	await get_tree().create_timer(.25).timeout
	await _review_frame("49_attributes")
	_navigate("GAMEPLAN")
	await _review_frame("50_gameplan")
	_navigate("AUCTIONS")
	_store_view._open_sell_modal()
	await _review_frame("29_sale")
	_store_view._sell_modal.hide()
	_store_view._open_search()
	await _review_frame("30_search")
	_store_view._search_page(true)
	await _review_frame("31_positions")
	_store_view._filters = {"positions":["HB"],"ovrlow":"80","ovrhigh":"99"}
	assert(_store_view._matches_lot(GameStore.player_by_id["uf_bo_99"],{"buyNowPrice":500}))
	assert(not _store_view._matches_lot(GameStore.player_by_id["b_qb_1"],{"buyNowPrice":500}))
	_store_view._filters = {"name":"no matching names here"}
	_store_view.show_auctions()
	await get_tree().process_frame
	assert(not _store_view._matches_lot(GameStore.player_by_id["uf_bo_99"],{"buyNowPrice":500}))
	_store_view._filters = {}
	print("Verified rating, position and name filters")
	var showcase := []
	for id in ["b_hb_1","s_hb_1","trophy_silver","cl16_morris_83","col_domination","uf_bo_99"]:
		if GameStore.player_by_id.has(id):
			showcase.append({"kind":"player","tpl":GameStore.player_by_id[id]})
		else: showcase.append({"kind":"collectible","templateId":id})
	_show_pack_reveal("LEGENDS PACK",showcase)
	await get_tree().process_frame
	for button in _pack_overlay.find_children("*","Button",true,false):
		if button.text == "REVEAL ALL": button.pressed.emit()
	await get_tree().create_timer(.55).timeout
	await _review_frame("32_collectibles")
	_pack_overlay.hide()
	GameStore.start_new_season()
	GameStore.create_league("Gridiron Legends")
	for route in ["AUCTIONS", "HEAD TO HEAD", "LEAGUES", "SEASON", "SETS"]:
		_navigate(route)
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out_dir + "/" + route + ".png")
	_store_view._open_set_detail(GameStore.sets[0])
	await _review_frame("33_set")
	GameStore.collectibles_inv["col_domination"] = 3
	GameStore.slot_set_item(GameStore.sets[2],2)
	_store_view._open_set_detail(GameStore.sets[2])
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/21_detail.png")
	GameStore.spin_lvl_tourney()
	_modes_view._league_sub = "LvL"
	_navigate("LEAGUES")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/25_tourney.png")
	_modes_view._league_sub = "Hub"
	_navigate("LEAGUES")
	_toggle_drawer(true)
	await _review_frame("34_league_menu")
	_toggle_drawer(false)
	_navigate("HEAD TO HEAD")
	var match_data := GameStore.start_h2h_match("Legion12", "SEA", 86)
	_modes_view._show_h2h_popup(_modes_view._match_popup, match_data)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/12_matchup.png")
	_launch_3d_match({"kind": "liveEvent", "event": {"challengeType": "passingDrill"}})
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/05_3d_playcall.png")

	var hud := _active_gameplay.get_node("GameplayHUDLayer/GameplayOverlay")
	hud.set_playcall_mode("Play Type")
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/08_playcall_types.png")

	hud.set_playcall_mode("Play Type", "Run")
	await _review_frame("35_run")
	hud.set_playcall_mode("Play Type", "Long Pass")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/15_long_pass.png")
	var pass_plays := GameStore.plays.filter(func(p): return p.get("shortTag", "") == "PASS")
	var chosen_play: Dictionary = pass_plays[0] if not pass_plays.is_empty() else GameStore.plays[0]
	_active_gameplay.select_play(chosen_play, true)
	await get_tree().create_timer(1.05).timeout
	await _review_frame("36_presnap")
	hud._play_art.pressed.emit()
	await get_tree().create_timer(.65).timeout
	assert(_active_gameplay._cam.position.y > 14)
	await _review_frame("47_routes")
	hud._play_art.pressed.emit()
	await get_tree().create_timer(.5).timeout
	_active_gameplay.snap_ball()
	await get_tree().create_timer(1.12).timeout
	get_viewport().get_texture().get_image().save_png(out_dir + "/06_3d_gameplay.png")

	var pocket: AnimationPlayer = _active_gameplay._player_nodes["o_qb"].get_node("AnimationPlayer")
	assert(pocket.current_animation == "QB_Set")
	await _review_frame("42_pocket")
	_active_gameplay.throw_pass("WR1", true)
	await get_tree().create_timer(0.22).timeout
	assert(_active_gameplay.phase == "ballInAir")
	var passer: AnimationPlayer = _active_gameplay._player_nodes["o_qb"].get_node("AnimationPlayer")
	assert(passer.current_animation == "QB_Throw")
	get_viewport().get_texture().get_image().save_png(out_dir + "/11_pass.png")
	await get_tree().create_timer(float(_active_gameplay.ball_state["dur"])*.54).timeout
	assert(_active_gameplay.ball_state["z"] > 3 and _active_gameplay.phase == "ballInAir")
	await _review_frame("43_lob")
	await get_tree().create_timer(float(_active_gameplay.ball_state["dur"])*.36).timeout
	await _review_frame("44_arrival")
	print("Verified pocket stance, release and flight")

	# Capture Handoff sequence mid-mesh (Run Play)
	_active_gameplay.queue_free()
	await get_tree().process_frame
	_launch_3d_match({"kind": "liveEvent", "event": {"challengeType": "rushingDrill"}})
	await get_tree().process_frame
	var run_plays := GameStore.plays.filter(func(p): return p.id == "play_hb_dive_wk")
	if not run_plays.is_empty():
		_active_gameplay.select_play(run_plays[0], true)
		while _active_gameplay.phase == "huddleBreak": await get_tree().process_frame
		_active_gameplay.snap_ball()
		await get_tree().create_timer(0.28).timeout
		get_viewport().get_texture().get_image().save_png(out_dir + "/09_3d_handoff.png")

		while _active_gameplay.phase == "liveHandoff": await get_tree().process_frame
		assert(_active_gameplay.phase == "liveRunner")
		var runner: Dictionary = _active_gameplay._find_ball_carrier()
		assert(runner["role"] == "HB")
		var start_x := float(runner["x"])
		_active_gameplay.stick_vec = Vector2(0.4, -0.8)
		_active_gameplay.trigger_skill_move("JUKE")
		assert(is_equal_approx(start_x, float(runner["x"])))
		await get_tree().create_timer(0.26).timeout
		assert(float(runner["x"]) > start_x)
		get_viewport().get_texture().get_image().save_png(out_dir + "/13_runner.png")
		var rb_anim: AnimationPlayer = _active_gameplay._player_nodes["o_hb"].get_node("AnimationPlayer")
		assert(rb_anim.current_animation == "Cut")
		print("Verified throw, handoff, juke animation and runner movement")

		# Freeze the actual running pose for the low sideline reference.
		_active_gameplay.set_physics_process(false)
		_active_gameplay.get_node("GameplayHUDLayer").visible = false
		var athlete: Node3D = _active_gameplay._player_nodes["o_hb"]
		var camera: Camera3D = _active_gameplay._cam
		camera.position = athlete.position + Vector3(2.6, .86, 1.25)
		camera.look_at(athlete.position + Vector3.UP)
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out_dir + "/14_close.png")
		_active_gameplay.get_node("GameplayHUDLayer").visible = true
		_active_gameplay.set_physics_process(true)

		# Put the runner inside the ten for the goal-line camera check.
		runner["y"] = 94.0
		runner["x"] = 9.0
		var pursuit: Dictionary = _active_gameplay._find_player("LB2")
		pursuit["x"] = 3.0
		pursuit["y"] = 98.0
		_active_gameplay.stick_vec = Vector2(0,-1)
		await get_tree().create_timer(.45).timeout
		await _review_frame("37_rush")
		var tackler: Dictionary = _active_gameplay._find_player("LB2")
		tackler["x"] = runner["x"]
		tackler["y"] = runner["y"]+.6
		tackler.vx = 0.0
		tackler.vy = -4.0
		tackler.stunned = 0.0
		tackler.ratings.TAK = 99
		await get_tree().create_timer(.39).timeout
		assert(_active_gameplay.phase == "tackling")
		await _review_frame("38_tackle")
		await get_tree().create_timer(1.0).timeout
		assert(_active_gameplay.phase != "tackling")
		print("Verified play preview and post-contact progression")
	# Capture Defense Playbook & Defense Field Mode
	_active_gameplay.queue_free()
	await get_tree().process_frame
	_launch_3d_match({"kind":"season","game":GameStore.season_campaign.games[0]})
	await get_tree().process_frame
	_active_gameplay.is_defense_turn = true
	_active_gameplay.next_play()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/10_defense_playbook.png")

	_active_gameplay.select_play(_active_gameplay._default_play())
	await get_tree().create_timer(.96).timeout
	_active_gameplay.snap_ball()
	await get_tree().create_timer(.25).timeout
	assert(_active_gameplay._player_nodes.has(_active_gameplay._controlled_def_id))
	await _review_frame("39_defense")
	_active_gameplay.queue_free()
	await get_tree().process_frame
	_launch_3d_match({"kind":"season","game":GameStore.season_campaign.games[0],"kickReturn":true})
	await get_tree().create_timer(.9).timeout
	assert(_active_gameplay.phase == "returnFlight")
	await _review_frame("40_return")
	while _active_gameplay.phase == "returnFlight": await get_tree().process_frame
	assert(_active_gameplay.phase == "liveRunner" and _active_gameplay._find_ball_carrier()["role"] == "HB")
	print("Verified defensive assignment and kickoff reception")
	var kr: Dictionary = _active_gameplay._find_ball_carrier()
	var kr_anim: AnimationPlayer = _active_gameplay._player_nodes[kr["id"]].get_node("AnimationPlayer")
	for defender in _active_gameplay.players_state:
		if not defender["isOffense"]: defender["y"] = 32.0
	kr["y"] = 78.0
	_active_gameplay.stick_vec = Vector2(.2,-.8)
	_active_gameplay.trigger_skill_move("SPIN")
	await get_tree().create_timer(.24).timeout
	assert(kr_anim.current_animation == "Spin")
	await get_tree().create_timer(.56).timeout
	_active_gameplay.trigger_skill_move("TRUCK")
	await get_tree().create_timer(.21).timeout
	assert(kr_anim.current_animation == "Truck")
	await _review_frame("45_truck")
	kr["y"] = 99.9
	var before_score: int = _active_gameplay.user_score
	await get_tree().create_timer(1.44).timeout
	assert(_active_gameplay.phase == "touchdown" and kr_anim.current_animation == "Salute")
	await _review_frame("46_score")
	await get_tree().create_timer(1.58).timeout
	assert(_active_gameplay.user_score == before_score+6 and _active_gameplay.phase != "touchdown")
	print("Verified spin, truck, touchdown animation and single score")
	_active_gameplay.queue_free()
	await get_tree().process_frame
	var kick_event: Dictionary = GameStore.live_events.filter(func(ev): return ev.get("challengeType") == "fgDrill")[0]
	_launch_3d_match({"kind":"liveEvent", "event":kick_event})
	await get_tree().process_frame
	_active_gameplay.select_play({"id":"play_fg", "category":"Special Teams", "name":"Field Goal"})
	await get_tree().create_timer(.5).timeout
	await _review_frame("41_formation")
	_active_gameplay.snap_ball()
	await _review_frame("22_kick")
	_active_gameplay.kick_aim_deg = 24.0
	_active_gameplay.perform_swipe_kick(1.0)
	while _active_gameplay.phase == "kickFlight": await get_tree().process_frame
	assert(_active_gameplay.user_score == 0 and _active_gameplay.phase == "preSnap")
	print("Verified wide kick and retry")
	_active_gameplay.select_play({"id":"play_fg", "category":"Special Teams", "name":"Field Goal"})
	_active_gameplay.snap_ball()
	_active_gameplay.perform_swipe_kick(1.0)
	await get_tree().create_timer(.75).timeout
	assert(_active_gameplay.phase == "kickFlight" and _active_gameplay.ball_state["z"] > 3.1)
	get_viewport().get_texture().get_image().save_png(out_dir + "/26_flight.png")
	while _active_gameplay.phase == "kickFlight": await get_tree().process_frame
	assert(_active_gameplay.user_score == 3 and _active_gameplay.phase == "gameEnded")
	print("Verified field goal flight and score")
	get_viewport().get_texture().get_image().save_png(out_dir + "/23_rewards.png")
	_active_gameplay.queue_free()
	for sound in AudioFX.get_children():
		if sound is AudioStreamPlayer:
			sound.stop()
	# Let the mixer release the last scoring sound before the capture process exits.
	await get_tree().create_timer(.25).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()

func _process(_delta: float) -> void:
	if is_instance_valid(_hud_stam_lbl):
		var cur := int(GameStore.profile.get("stamina", 20))
		var mx := int(GameStore.profile.get("staminaMax", 20))
		_hud_stam_lbl.text = "STAMINA   %d/%d   %s" % [cur, mx, GameStore.stamina_timer_text()]
		_hud_stam_bar.max_value = mx
		_hud_stam_bar.value = cur

func _build_shell() -> void:
	# 1. Authenticated Main Shell (Top Resource HUD + Content + Sidebar Drawer)
	_shell_root = Control.new()
	_shell_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shell_root)

	var main_v := VBoxContainer.new()
	main_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_v.add_theme_constant_override("separation", 0)
	_shell_root.add_child(main_v)

	var safe := ThemeFactory.get_safe_margins(get_viewport_rect().size)

	# Gunmetal Top HUD (full-width background, interactive controls inset inside safe area)
	var hud_panel := PanelContainer.new()
	hud_panel.custom_minimum_size = Vector2(0, 60)
	var sb_hud := ThemeFactory.make_9patch("res://assets/ui/chrome_top_hud.png", 6)
	sb_hud.content_margin_top = safe.top
	sb_hud.content_margin_left = safe["left"]
	sb_hud.content_margin_right = safe["right"]
	hud_panel.add_theme_stylebox_override("panel", sb_hud)
	var hud_h := HBoxContainer.new()
	hud_h.add_theme_constant_override("separation", 12)
	var menu_b := _icon_button("menu")
	menu_b.pressed.connect(func(): _toggle_drawer(not _drawer_open))
	hud_h.add_child(menu_b)

	_hud_title = ThemeFactory.make_label("LIVE EVENTS", 28, Color.WHITE, true, true)
	hud_h.add_child(_hud_title)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hud_h.add_child(sp)

	var stam_v := VBoxContainer.new(); stam_v.custom_minimum_size = Vector2(142, 0); stam_v.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud_stam_lbl = ThemeFactory.make_label("STAMINA", 15, Color("#e2e0e3"), true)
	_hud_stam_bar = ProgressBar.new(); _hud_stam_bar.custom_minimum_size = Vector2(0, 6); _hud_stam_bar.show_percentage = false
	_hud_stam_bar.add_theme_stylebox_override("fill",ThemeFactory.make_flat(Color("#f5c518")))
	_hud_stam_bar.add_theme_stylebox_override("background",ThemeFactory.make_flat(Color("#3a3b40")))
	stam_v.add_child(_hud_stam_lbl); stam_v.add_child(_hud_stam_bar)
	_resources = HBoxContainer.new()
	_resources.add_theme_constant_override("separation",16)
	var stamina := ThemeFactory.make_resource("flame","")
	stamina.get_child(1).free()
	stamina.add_child(stam_v)
	var coins := ThemeFactory.make_resource("coin","COINS")
	var cash := ThemeFactory.make_resource("cash","CASH")
	_hud_coins = coins.find_child("Amount",true,false)
	_hud_cash = cash.find_child("Amount",true,false)
	for item in [stamina,coins,cash]: _resources.add_child(item)
	hud_h.add_child(_resources)

	_hud_crest = TextureRect.new(); _hud_crest.custom_minimum_size = Vector2(46, 46); _hud_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _hud_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hud_ovr = ThemeFactory.make_label("61 OVR", 18, ThemeFactory.C_ACCENT_TEXT)
	hud_h.add_child(_hud_crest); hud_h.add_child(_hud_ovr)
	_ratings = HBoxContainer.new()
	_ratings.add_theme_constant_override("separation", 16)
	for unit in ["OFFENSE", "DEFENSE", "SPECIAL"]:
		var rating := ThemeFactory.make_label(unit, 19, Color("#e2e0e3"), true, true)
		rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rating.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rating.custom_minimum_size.x = 100
		_ratings.add_child(VSeparator.new())
		_ratings.add_child(rating)
	hud_h.add_child(_ratings)
	_hud_ovr.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_ovr.custom_minimum_size.y = 44
	_hud_ovr.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			var totals := GameStore.computed_ovr
			_show_toast("TEAM RATINGS","OFFENSE  %d     DEFENSE  %d     SPECIAL  %d" % [totals.off,totals.def,totals.st],false))

	for util in [["mail", "INBOX & NEWS"], ["trophy", "TROPHY ROOM"], ["gear", "SETTINGS"]]:
		var ub := _icon_button(util[0])
		ub.pressed.connect(func(): _navigate(util[1]))
		hud_h.add_child(ub)
	hud_panel.add_child(hud_h)
	main_v.add_child(hud_panel)
	_hud_stripe = ColorRect.new()
	_hud_stripe.custom_minimum_size = Vector2(0, 3)
	main_v.add_child(_hud_stripe)

	# Content Slot
	_content_slot = Control.new()
	_content_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var content := MarginContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("margin_bottom",int(safe.bottom))
	content.add_child(_content_slot)
	main_v.add_child(content)

	var lb_script = load("res://scripts/ui/LineupBinderView.gd")
	_lineup_view = Control.new(); _lineup_view.set_script(lb_script); _lineup_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lineup_view.route_requested.connect(_navigate)
	_content_slot.add_child(_lineup_view)

	var st_script = load("res://scripts/ui/StoreSetsAuctionView.gd")
	_store_view = Control.new(); _store_view.set_script(st_script); _store_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_store_view.route_requested.connect(_navigate)
	_store_view.event_requested.connect(func(id: String):
		_modes_view._selected_event_id = id
		_modes_view._show_events_carousel = true
		_navigate("LIVE EVENTS"))
	_content_slot.add_child(_store_view)

	var md_script = load("res://scripts/ui/ModesHubViews.gd")
	_modes_view = Control.new(); _modes_view.set_script(md_script); _modes_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modes_view.route_requested.connect(_navigate)
	_modes_view.launch_gameplay.connect(_launch_3d_match)
	_content_slot.add_child(_modes_view)

	# Sidebar Scrim & 216px Drawer (S03)
	_drawer_scrim = ColorRect.new(); _drawer_scrim.color = Color(0, 0, 0, 0.55); _drawer_scrim.visible = false
	_drawer_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_scrim.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _toggle_drawer(false))
	_shell_root.add_child(_drawer_scrim)

	_drawer_panel = PanelContainer.new(); _drawer_panel.visible = false
	_drawer_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_drawer_panel.offset_left = safe["left"]
	_drawer_panel.offset_bottom = -safe.bottom
	_drawer_panel.offset_top = 62 + safe.top; _drawer_panel.offset_right = safe["left"] + 316
	_drawer_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	_shell_root.add_child(_drawer_panel)

	# 2. Onboarding & Splash View
	var sp_script = load("res://scripts/ui/SplashAndOnboarding.gd")
	_onboarding_node = Control.new(); _onboarding_node.set_script(sp_script); _onboarding_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_onboarding_node.launch_intro_drill.connect(func():
		var tut = GameStore.live_events[0]
		_launch_3d_match({"kind": "liveEvent", "event": tut})
	)
	add_child(_onboarding_node)

	# 3. Pack Reveal Overlay (S12)
	_pack_overlay = PanelContainer.new(); _pack_overlay.visible = false
	_pack_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pack_overlay.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#050912"), Color("#22242b"), 2, 0))
	add_child(_pack_overlay)

	# 4. Toast Banner
	_toast_panel = PanelContainer.new(); _toast_panel.visible = false
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_panel.offset_left = -330; _toast_panel.offset_top = 56; _toast_panel.offset_right = -14; _toast_panel.offset_bottom = 104
	_toast_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_SUCCESS_TEXT, 2, 3))
	_toast_lbl = ThemeFactory.make_label("", 12, Color.WHITE)
	_toast_panel.add_child(_toast_lbl)
	add_child(_toast_panel)

# Drawn from artwork: the phone's fonts have no glyphs for these symbols.
func _icon_button(icon: String) -> Button:
	var b := ThemeFactory.make_button("", "metallic", 14)
	b.icon = ThemeFactory.icon_tex(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(48, 46)
	return b

func _refresh_shell() -> void:
	if is_instance_valid(_active_gameplay) and not _active_gameplay.is_queued_for_deletion(): return
	var in_app: bool = GameStore.is_authenticated and GameStore.profile.get("onboardingStep", "") == "complete"
	_onboarding_node.visible = not in_app
	_shell_root.visible = in_app
	if in_app:
		_hud_coins.text = ThemeFactory.with_commas(int(GameStore.profile.get("coins", 0)))
		_hud_cash.text = ThemeFactory.with_commas(int(GameStore.profile.get("cash", 0)))
		_hud_ovr.text = "%d OVR · LV %d" % [int(GameStore.computed_ovr.get("team", 61)), int(GameStore.profile.get("level", 1))]
		_hud_crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % GameStore.profile.get("favoriteTeam", "KC"))
		_navigate(_active_route)

func _navigate(route_name: String) -> void:
	_active_route = route_name
	_toggle_drawer(false)
	var lineup := route_name == "MY TEAM"
	_hud_title.text = "MANAGE LINEUP" if lineup else route_name
	_ratings.visible = lineup
	_resources.visible = not lineup
	if lineup:
		var units := ["OFFENSE", "DEFENSE", "SPECIAL"]
		for i in range(3):
			var key: String = ["off", "def", "st"][i]
			_ratings.get_child(i * 2 + 1).text = "%d\n%s" % [GameStore.computed_ovr.get(key, 0), units[i]]
	var stripe_col := ThemeFactory.C_BORDER
	for r in ROUTES:
		if r[0] == route_name and r[1].a > 0.01:
			stripe_col = r[1]
	_hud_stripe.color = stripe_col

	_lineup_view.visible = false
	_store_view.visible = false
	_modes_view.visible = false
	match route_name:
		"MY TEAM": _lineup_view.visible = true; _lineup_view.show_lineup()
		"MY ITEMS": _lineup_view.visible = true; _lineup_view.show_binder()
		"STORE": _store_view.visible = true; _store_view.show_store()
		"SETS": _store_view.visible = true; _store_view.show_sets()
		"AUCTIONS": _store_view.visible = true; _store_view.show_auctions()
		_: _modes_view.visible = true; _modes_view.show_screen(route_name)

func _toggle_drawer(open: bool) -> void:
	_drawer_open = open
	_drawer_scrim.visible = open
	_drawer_panel.visible = open
	if open:
		for c in _drawer_panel.get_children(): c.queue_free()
		var wrap := VBoxContainer.new(); wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); wrap.add_theme_constant_override("separation", 0)
		# S03 Header Block: Team Crest + OVR Box + Name + Level/XP
		var hdr := PanelContainer.new()
		hdr.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_BORDER, 1, 0))
		var hh := HBoxContainer.new(); hh.add_theme_constant_override("separation", 8)
		var cr := TextureRect.new(); cr.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % GameStore.profile.get("favoriteTeam", "KC"))
		cr.custom_minimum_size = Vector2(44, 44); cr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; cr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hh.add_child(cr)
		var hv := VBoxContainer.new(); hv.add_theme_constant_override("separation", 0)
		hv.add_child(ThemeFactory.make_label("%s  ·  %d OVR" % [GameStore.profile.get("displayName", "COACH"), int(GameStore.computed_ovr.get("team", 61))], 12, Color.WHITE))
		hv.add_child(ThemeFactory.make_label("LV %d  (%d/%d XP)" % [int(GameStore.profile.get("level", 1)), int(GameStore.profile.get("xp", 0)), int(GameStore.profile.get("level", 1)) * 250 + 250], 10, ThemeFactory.C_SUCCESS_TEXT))
		hh.add_child(hv); hdr.add_child(hh); wrap.add_child(hdr)

		var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var dv := VBoxContainer.new(); dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; dv.add_theme_constant_override("separation", 2)
		for r in ROUTES:
			var is_act: bool = (r[0] == _active_route)
			var b := ThemeFactory.make_button(r[0], "light" if is_act else "metallic", 13)
			b.custom_minimum_size = Vector2(0, 58)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 19)
			var normal := ThemeFactory.make_flat(Color("#0a090b") if is_act else Color("#262427"),Color("#373438"),1,0)
			normal.content_margin_left = 30
			b.add_theme_stylebox_override("normal",normal)
			b.add_theme_color_override("font_color",Color.WHITE)
			if r[1].a > 0.01:
				var stripe := ColorRect.new(); stripe.color = r[1]; stripe.custom_minimum_size = Vector2(5, 0)
				stripe.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); b.add_child(stripe)
			b.pressed.connect(func(): _navigate(r[0]))
			dv.add_child(b)
		sc.add_child(dv); wrap.add_child(sc); _drawer_panel.add_child(wrap)

func _show_pack_reveal(title: String, items: Array) -> void:
	for c in _pack_overlay.get_children(): c.queue_free()
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 18)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 24; v.offset_right = -24
	var heading := ThemeFactory.make_label(title.to_upper(), 31, Color.WHITE, true, true)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_top_hud.png", 6))
	strip.custom_minimum_size.y = 64
	strip.add_child(heading)
	v.add_child(strip)
	var instructions := PanelContainer.new()
	instructions.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color.BLACK, ThemeFactory.C_BORDER, 2, 0))
	var hint := ThemeFactory.make_label("Tap each item to reveal. Swipe to scroll.", 20, Color("#b7b4b6"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions.add_child(hint)
	v.add_child(instructions)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 320
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 18)
	scroll.add_child(cards_row)
	var card_size := Vector2(216, 284)
	for idx in range(items.size()):
		var it = items[idx]
		var holder := Control.new(); holder.custom_minimum_size = card_size
		holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var back := ThemeFactory.make_button("TAP TO REVEAL", "metallic", 20, ThemeFactory.C_ACCENT_TEXT)
		back.icon = ThemeFactory.get_tex("res://assets/teams/%s.png" % GameStore.profile.get("favoriteTeam", "KC"))
		back.expand_icon = true
		back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		back.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		back.add_theme_constant_override("icon_max_width", 132)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var front: Control
		if it["kind"] == "player":
			front = ThemeFactory.make_player_card(it["tpl"], -1, GameStore.is_upgrade_over_lineup(it["tpl"]), card_size)
		else:
			var col = GameStore.collectible_by_id.get(it["templateId"], {})
			front = ThemeFactory.make_collectible_card(col,card_size)
		front.visible = false
		back.pressed.connect(func():
			back.visible = false
			front.pivot_offset = card_size * 0.5
			front.scale.x = 0.04
			front.visible = true
			front.create_tween().tween_property(front, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if it["kind"] == "player" and it["tpl"]["tier"] in ["elite", "master"]:
				AudioFX.play_sfx("elite_pull")
				front.modulate = Color(2.4,1.35,.65)
				front.create_tween().tween_property(front,"modulate",Color.WHITE,.37)
		)
		holder.add_child(front); holder.add_child(back)
		cards_row.add_child(holder)
		holder.modulate.a = 0
		var fan := holder.create_tween()
		fan.tween_interval(.035*idx)
		fan.tween_property(holder,"modulate:a",1.0,.12)

	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_CENTER; bot.add_theme_constant_override("separation", 14)
	var rev_all := ThemeFactory.make_button("REVEAL ALL", "primary", 14)
	rev_all.pressed.connect(func():
		for h in cards_row.get_children():
			if h.get_child(1).visible: h.get_child(1).pressed.emit()
	)
	var sets := ThemeFactory.make_button("GO TO SETS", "metallic", 18, ThemeFactory.C_ACCENT_TEXT)
	sets.visible = false
	sets.pressed.connect(func(): _pack_overlay.hide(); _navigate("SETS"))
	for holder in cards_row.get_children():
		holder.get_child(1).hidden.connect(func():
			if cards_row.get_children().all(func(h): return not h.get_child(1).visible):
				rev_all.hide()
				sets.show()
		)
	var upd := ThemeFactory.make_button("UPDATE TEAM", "success", 14)
	upd.pressed.connect(func(): GameStore.update_best_lineup(); _pack_overlay.visible = false; _navigate("MY TEAM"))
	var cont := ThemeFactory.make_button("CONTINUE", "metallic", 14)
	cont.pressed.connect(func(): _pack_overlay.visible = false)
	for action in [rev_all, sets, upd, cont]:
		action.custom_minimum_size = Vector2(296, 58)
		action.add_theme_font_size_override("font_size", 19)
		bot.add_child(action)
	v.add_child(bot); _pack_overlay.add_child(v); _pack_overlay.visible = true

func _show_toast(title: String, body: String, is_warn: bool) -> void:
	_toast_lbl.text = "%s: %s" % [title.to_upper(), body]
	_toast_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_WARNING_TEXT if is_warn else ThemeFactory.C_SUCCESS_TEXT, 2, 3))
	_toast_panel.visible = true
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(_toast_panel): _toast_panel.visible = false

func _launch_3d_match(ctx: Dictionary) -> void:
	var scene_res: PackedScene = load("res://scenes/Gameplay3D.tscn")
	var inst := scene_res.instantiate()
	inst.configure_match(ctx)
	var hud = inst.get_node("GameplayHUDLayer/GameplayOverlay")
	hud.bind_match(inst, ctx)
	hud.exit_requested.connect(func():
		if is_instance_valid(_active_gameplay):
			_active_gameplay.queue_free()
			_active_gameplay = null
			for award in GameStore.take_awards(): _show_toast("Milestone complete",award,false)
		_shell_root.visible = (GameStore.profile.get("onboardingStep", "") == "complete")
		_onboarding_node.visible = not _shell_root.visible
		_refresh_shell()
	)
	_shell_root.visible = false
	_onboarding_node.visible = false
	get_tree().root.add_child(inst)
	_active_gameplay = inst
