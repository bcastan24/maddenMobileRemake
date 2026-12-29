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

var _hud_title: Label
var _hud_stripe: ColorRect
var _hud_stam_lbl: Label
var _hud_stam_bar: ProgressBar
var _hud_coins: Label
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
	GameStore.toast_emitted.connect(_show_toast)
	GameStore.pack_reveal_ready.connect(_show_pack_reveal)
	_refresh_shell()
	if "--verify-shots" in OS.get_cmdline_user_args():
		_capture_visual_shots()

func _capture_visual_shots() -> void:
	var out_dir := "C:/Users/messi/.gemini/antigravity/brain/fbbd3d98-7d1f-4290-abaa-d3e78278656d/scratch/shots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/01_splash.png")

	# Complete onboarding and capture Live Events, Lineup, Store, Pack Reveal, Playcall, and 3D Gameplay
	GameStore.sign_in("Guest")
	GameStore.set_display_name("MM16_CHAMP")
	GameStore.select_favorite_team("KC")
	GameStore.profile["onboardingStep"] = "complete"
	GameStore.profile["coins"] = 250000
	GameStore.state_changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/02_live_events.png")

	_navigate("MY TEAM")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/03_lineup.png")

	_navigate("STORE")
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/04_store.png")

	var pulled := GameStore.open_pack("pack_legends", false)
	if not pulled.is_empty():
		_show_pack_reveal("LEGENDS PACK", pulled)
		await get_tree().process_frame
		# Reveal all cards inside overlay for screenshot inspection
		for h in _pack_overlay.find_children("*", "Control", true, false):
			if h.get_child_count() == 2 and h.get_child(1) is Button and h.get_child(1).text.begins_with("TAP"):
				h.get_child(0).visible = true
				h.get_child(1).visible = false
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out_dir + "/07_pack_reveal.png")
		_pack_overlay.visible = false

	_launch_3d_match({"kind": "liveEvent", "event": GameStore.live_events[1]})
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/05_3d_playcall.png")

	var hud := _active_gameplay.get_node("GameplayHUDLayer/GameplayOverlay")
	hud.set_playcall_mode("Play Type")
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/08_playcall_types.png")

	var pass_plays := GameStore.plays.filter(func(p): return p.get("shortTag", "") == "PASS")
	var chosen_play: Dictionary = pass_plays[0] if not pass_plays.is_empty() else GameStore.plays[0]
	_active_gameplay.select_play(chosen_play, true)
	await get_tree().process_frame
	_active_gameplay.snap_ball()
	await get_tree().create_timer(0.55).timeout
	get_viewport().get_texture().get_image().save_png(out_dir + "/06_3d_gameplay.png")
	_active_gameplay.queue_free()
	get_tree().quit()

func _process(_delta: float) -> void:
	if is_instance_valid(_hud_stam_lbl):
		var cur := int(GameStore.profile.get("stamina", 20))
		var mx := int(GameStore.profile.get("staminaMax", 20))
		_hud_stam_lbl.text = "STAM %d/%d (%s)" % [cur, mx, GameStore.stamina_timer_text()]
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

	# Gunmetal Top HUD
	var hud_panel := PanelContainer.new()
	hud_panel.custom_minimum_size = Vector2(0, 48)
	hud_panel.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_top_hud.png", 6))
	var hud_h := HBoxContainer.new()
	hud_h.add_theme_constant_override("separation", 12)
	var menu_b := ThemeFactory.make_button("☰", "metallic", 16)
	menu_b.custom_minimum_size = Vector2(40, 34)
	menu_b.pressed.connect(func(): _toggle_drawer(not _drawer_open))
	hud_h.add_child(menu_b)

	_hud_title = ThemeFactory.make_label("LIVE EVENTS", 22, Color.WHITE, true, true)
	hud_h.add_child(_hud_title)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hud_h.add_child(sp)

	var stam_v := VBoxContainer.new(); stam_v.custom_minimum_size = Vector2(142, 0); stam_v.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud_stam_lbl = ThemeFactory.make_label("STAM 20/20", 11, ThemeFactory.C_WARNING_TEXT)
	_hud_stam_bar = ProgressBar.new(); _hud_stam_bar.custom_minimum_size = Vector2(0, 6); _hud_stam_bar.show_percentage = false
	stam_v.add_child(_hud_stam_lbl); stam_v.add_child(_hud_stam_bar)
	hud_h.add_child(stam_v)

	_hud_coins = ThemeFactory.make_label("25,000 C", 13, ThemeFactory.C_WARNING_TEXT)
	_hud_cash = ThemeFactory.make_label("350 $", 13, ThemeFactory.C_SUCCESS_TEXT)
	hud_h.add_child(_hud_coins); hud_h.add_child(_hud_cash)

	_hud_crest = TextureRect.new(); _hud_crest.custom_minimum_size = Vector2(26, 26); _hud_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _hud_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hud_ovr = ThemeFactory.make_label("61 OVR", 13, ThemeFactory.C_ACCENT_TEXT)
	hud_h.add_child(_hud_crest); hud_h.add_child(_hud_ovr)

	for util in [["✉", "INBOX & NEWS"], ["🏆", "TROPHY ROOM"], ["⚙", "SETTINGS"]]:
		var ub := ThemeFactory.make_button(util[0], "metallic", 14)
		ub.custom_minimum_size = Vector2(34, 34)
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
	main_v.add_child(_content_slot)

	var lb_script = load("res://scripts/ui/LineupBinderView.gd")
	_lineup_view = Control.new(); _lineup_view.set_script(lb_script); _lineup_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lineup_view.route_requested.connect(_navigate)
	_content_slot.add_child(_lineup_view)

	var st_script = load("res://scripts/ui/StoreSetsAuctionView.gd")
	_store_view = Control.new(); _store_view.set_script(st_script); _store_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_store_view.route_requested.connect(_navigate)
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
	_drawer_panel.offset_top = 48; _drawer_panel.offset_right = 224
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
	_pack_overlay.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.03, 0.04, 0.06, 0.94), ThemeFactory.C_WARNING_TEXT, 2, 0))
	add_child(_pack_overlay)

	# 4. Toast Banner
	_toast_panel = PanelContainer.new(); _toast_panel.visible = false
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_panel.offset_left = -330; _toast_panel.offset_top = 56; _toast_panel.offset_right = -14; _toast_panel.offset_bottom = 104
	_toast_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_SUCCESS_TEXT, 2, 3))
	_toast_lbl = ThemeFactory.make_label("", 12, Color.WHITE)
	_toast_panel.add_child(_toast_lbl)
	add_child(_toast_panel)

func _refresh_shell() -> void:
	var in_app: bool = GameStore.is_authenticated and GameStore.profile.get("onboardingStep", "") == "complete"
	_onboarding_node.visible = not in_app
	_shell_root.visible = in_app
	if in_app:
		_hud_coins.text = "%d C" % int(GameStore.profile.get("coins", 0))
		_hud_cash.text = "%d $" % int(GameStore.profile.get("cash", 0))
		_hud_ovr.text = "%d OVR · LV %d" % [int(GameStore.computed_ovr.get("team", 61)), int(GameStore.profile.get("level", 1))]
		_hud_crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % GameStore.profile.get("favoriteTeam", "KC"))
		_navigate(_active_route)

func _navigate(route_name: String) -> void:
	_active_route = route_name
	_toggle_drawer(false)
	_hud_title.text = route_name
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
		cr.custom_minimum_size = Vector2(34, 34); cr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; cr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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
			b.custom_minimum_size = Vector2(0, 34)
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
	var revealed := {}
	var cards_row := HBoxContainer.new(); cards_row.alignment = BoxContainer.ALIGNMENT_CENTER; cards_row.add_theme_constant_override("separation", 16)

	var render_cards := func():
		for c in cards_row.get_children(): c.queue_free()
		for idx in range(items.size()):
			var it = items[idx]
			if revealed.has(idx):
				if it["kind"] == "player":
					var tpl: Dictionary = it["tpl"]
					cards_row.add_child(ThemeFactory.make_player_card(tpl, -1, GameStore.is_upgrade_over_lineup(tpl), Vector2(124, 172)))
				else:
					var col: Dictionary = GameStore.collectible_by_id.get(it["templateId"], {})
					var p := PanelContainer.new(); p.custom_minimum_size = Vector2(124, 172)
					p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.TIER_COLORS.get(col.get("tier","gold"), Color.WHITE), 2, 4))
					p.add_child(ThemeFactory.make_label(col.get("title", "Trophy").to_upper(), 14, Color.WHITE))
					cards_row.add_child(p)
			else:
				var back := ThemeFactory.make_button("TAP CARD #%d" % (idx + 1), "metallic", 13, ThemeFactory.C_WARNING)
				back.custom_minimum_size = Vector2(124, 172)
				back.pressed.connect(func():
					revealed[idx] = true
					AudioFX.play_sfx("elite_pull")
					# Redraw via deferred helper
				)
				cards_row.add_child(back)

	# Build simple immediate interactive reveal row
	v.add_child(ThemeFactory.make_label(title.to_upper() + " — TAP CARDS TO REVEAL!", 26, ThemeFactory.C_WARNING_TEXT, true))
	v.add_child(cards_row)
	for idx in range(items.size()):
		var it = items[idx]
		var holder := Control.new(); holder.custom_minimum_size = Vector2(124, 172)
		var back := ThemeFactory.make_button("TAP\n#%d" % (idx + 1), "metallic", 15, ThemeFactory.C_WARNING)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var front: Control
		if it["kind"] == "player":
			front = ThemeFactory.make_player_card(it["tpl"], -1, GameStore.is_upgrade_over_lineup(it["tpl"]), Vector2(124, 172))
		else:
			var col = GameStore.collectible_by_id.get(it["templateId"], {})
			var fp := PanelContainer.new(); fp.custom_minimum_size = Vector2(124, 172)
			fp.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_WARNING_TEXT, 2, 4))
			fp.add_child(ThemeFactory.make_label(col.get("title", "TROPHY").to_upper(), 13, Color.WHITE))
			front = fp
		front.visible = false
		back.pressed.connect(func():
			back.visible = false; front.visible = true
			if it["kind"] == "player" and it["tpl"]["tier"] in ["elite", "master"]: AudioFX.play_sfx("elite_pull")
		)
		holder.add_child(front); holder.add_child(back)
		cards_row.add_child(holder)

	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_CENTER; bot.add_theme_constant_override("separation", 14)
	var rev_all := ThemeFactory.make_button("REVEAL ALL", "primary", 14)
	rev_all.pressed.connect(func():
		for h in cards_row.get_children():
			h.get_child(0).visible = true
			h.get_child(1).visible = false
		AudioFX.play_sfx("elite_pull")
	)
	var upd := ThemeFactory.make_button("UPDATE TEAM", "success", 14)
	upd.pressed.connect(func(): GameStore.update_best_lineup(); _pack_overlay.visible = false; _navigate("MY TEAM"))
	var cont := ThemeFactory.make_button("CONTINUE", "metallic", 14)
	cont.pressed.connect(func(): _pack_overlay.visible = false)
	bot.add_child(rev_all); bot.add_child(upd); bot.add_child(cont)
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
		_shell_root.visible = (GameStore.profile.get("onboardingStep", "") == "complete")
		_onboarding_node.visible = not _shell_root.visible
		_refresh_shell()
	)
	_shell_root.visible = false
	_onboarding_node.visible = false
	get_tree().root.add_child(inst)
	_active_gameplay = inst
