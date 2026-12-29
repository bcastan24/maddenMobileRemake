extends Control

signal launch_intro_drill

var _account_modal: PanelContainer
var _uid_input: LineEdit
var _name_input: LineEdit
var _selected_abbr: String = "KC"
var _team_grid: GridContainer
var _chosen_label: Label
var _chosen_crest: TextureRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameStore.state_changed.connect(rebuild)
	rebuild()

func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	if not GameStore.is_authenticated:
		_build_splash()
	else:
		var step: String = GameStore.profile.get("onboardingStep", "enterName")
		match step:
			"enterName": _build_enter_name()
			"pickTeam": _build_pick_team()
			"starterPack": _build_welcome_pack()
			"introDrill": _build_intro_drill()

func _build_splash() -> void:
	var bg := TextureRect.new()
	bg.texture = ThemeFactory.get_tex("res://assets/ui/splash_hero_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.06, 0.38)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 48; hbox.offset_right = -48; hbox.offset_top = 36; hbox.offset_bottom = -36
	hbox.add_theme_constant_override("separation", 36)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(hbox)

	# Cover Star OBJ #13 Card Showcase
	var left_v := VBoxContainer.new()
	left_v.alignment = BoxContainer.ALIGNMENT_CENTER
	left_v.add_theme_constant_override("separation", 12)
	var obj_tpl: Dictionary = GameStore.player_by_id.get("mm_obj_99", {})
	if not obj_tpl.is_empty():
		var card := ThemeFactory.make_player_card(obj_tpl, 99, false, Vector2(158, 218))
		left_v.add_child(card)
	hbox.add_child(left_v)

	# Right Branding & TAP TO PLAY
	var right_v := VBoxContainer.new()
	right_v.alignment = BoxContainer.ALIGNMENT_CENTER
	right_v.add_theme_constant_override("separation", 10)
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.05, 0.06, 0.09, 0.85), ThemeFactory.C_WARNING_TEXT, 1, 2))
	tag.add_child(ThemeFactory.make_label("2015-16 CLASSIC 3D ENGINE · METAL", 12, ThemeFactory.C_WARNING_TEXT))
	right_v.add_child(tag)

	right_v.add_child(ThemeFactory.make_label("GRIDIRON\nMOBILE CLASSIC", 44, Color.WHITE, true, true))
	right_v.add_child(ThemeFactory.make_label("32 NFL Franchises · Real Player Cutouts · Rigged 3D Stadium · Offline Save", 14, Color.WHITE, false, true))

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	var tap_btn := ThemeFactory.make_button("TAP TO PLAY", "success", 20)
	tap_btn.custom_minimum_size = Vector2(210, 48)
	tap_btn.pressed.connect(func(): GameStore.sign_in("Guest"))
	var acc_btn := ThemeFactory.make_button("SELECT AN ACCOUNT", "light", 15, ThemeFactory.C_ACCENT)
	acc_btn.custom_minimum_size = Vector2(190, 48)
	acc_btn.pressed.connect(func(): _account_modal.visible = true)
	btn_row.add_child(tap_btn); btn_row.add_child(acc_btn)
	right_v.add_child(btn_row)
	hbox.add_child(right_v)

	# S01b Light-Framed SELECT AN ACCOUNT Modal
	_account_modal = PanelContainer.new()
	_account_modal.visible = false
	_account_modal.set_anchors_preset(Control.PRESET_CENTER)
	_account_modal.offset_left = -220; _account_modal.offset_right = 220; _account_modal.offset_top = -110; _account_modal.offset_bottom = 110
	_account_modal.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	var mh := HBoxContainer.new()
	mh.add_child(ThemeFactory.make_label("SELECT AN ACCOUNT", 20, ThemeFactory.C_ON_MODAL, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mh.add_child(sp)
	var xb := ThemeFactory.make_button("X", "danger", 13); xb.custom_minimum_size = Vector2(32, 28)
	xb.pressed.connect(func(): _account_modal.visible = false)
	mh.add_child(xb)
	mv.add_child(mh)

	_uid_input = LineEdit.new()
	_uid_input.placeholder_text = "Optional: Coach Name / Local UID..."
	_uid_input.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
	_uid_input.add_theme_color_override("font_color", Color.WHITE)
	mv.add_child(_uid_input)

	var mb := HBoxContainer.new(); mb.add_theme_constant_override("separation", 10)
	var gb := ThemeFactory.make_button("CREATE GUEST ACCOUNT", "primary", 14)
	gb.pressed.connect(func(): GameStore.sign_in("Guest"))
	var lb := ThemeFactory.make_button("LINK LOCAL PROFILE", "success", 14)
	lb.pressed.connect(func():
		if not _uid_input.text.strip_edges().is_empty(): GameStore.set_display_name(_uid_input.text)
		GameStore.sign_in("Linked")
	)
	mb.add_child(gb); mb.add_child(lb)
	mv.add_child(mb)
	_account_modal.add_child(mv)
	add_child(_account_modal)

func _build_stadium_backdrop() -> void:
	var bg := TextureRect.new()
	bg.texture = ThemeFactory.get_tex("res://assets/ui/stadium_backdrop_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.06, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

func _build_enter_name() -> void:
	_build_stadium_backdrop()
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -220; card.offset_right = 220; card.offset_top = -105; card.offset_bottom = 105
	card.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(ThemeFactory.make_label("ENTER A NAME", 22, ThemeFactory.C_ON_MODAL, true))
	v.add_child(ThemeFactory.make_label("Shown on Head-to-Head drives, Leagues, and Season records (max 14).", 12, ThemeFactory.C_BORDER_INPUT))
	_name_input = LineEdit.new()
	_name_input.max_length = 14
	_name_input.placeholder_text = "TYPE COACH NAME (E.G. GRIDIRON_16)"
	_name_input.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 2, 2))
	_name_input.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(_name_input)
	var cb := ThemeFactory.make_button("CONTINUE", "success", 16)
	cb.pressed.connect(func(): GameStore.set_display_name(_name_input.text))
	v.add_child(cb)
	card.add_child(v)
	add_child(card)

func _build_pick_team() -> void:
	_build_stadium_backdrop()
	var outer := VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 24; outer.offset_right = -24; outer.offset_top = 18; outer.offset_bottom = -18
	outer.add_theme_constant_override("separation", 12)
	add_child(outer)

	var hdr := HBoxContainer.new()
	hdr.add_child(ThemeFactory.make_label("SELECT YOUR TEAM (ALL 32 NFL FRANCHISES)", 24, Color.WHITE, true, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	_chosen_crest = TextureRect.new()
	_chosen_crest.custom_minimum_size = Vector2(36, 36)
	_chosen_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chosen_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chosen_label = ThemeFactory.make_label("", 18, ThemeFactory.C_WARNING_TEXT, true, true)
	hdr.add_child(_chosen_crest); hdr.add_child(_chosen_label)
	outer.add_child(hdr)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_team_grid = GridContainer.new()
	_team_grid.columns = 8
	_team_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_team_grid.add_theme_constant_override("h_separation", 8)
	_team_grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(_team_grid)
	outer.add_child(sc)

	var foot := HBoxContainer.new()
	foot.add_child(ThemeFactory.make_label("Seeds 30 starter players for your franchise + 25,000 Coins", 13, ThemeFactory.C_MUTED))
	var sp2 := Control.new(); sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; foot.add_child(sp2)
	var go_b := ThemeFactory.make_button("CLAIM FRANCHISE", "success", 17)
	go_b.pressed.connect(func(): GameStore.select_favorite_team(_selected_abbr))
	foot.add_child(go_b)
	outer.add_child(foot)

	_refresh_team_tiles()

func _refresh_team_tiles() -> void:
	for c in _team_grid.get_children():
		c.queue_free()
	var chosen: Dictionary = GameStore.team_by_abbr.get(_selected_abbr, GameStore.teams[0])
	_chosen_label.text = "%s %s" % [chosen["city"].to_upper(), chosen["name"].to_upper()]
	_chosen_crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % _selected_abbr)

	for t in GameStore.teams:
		var abbr: String = t["abbr"]
		var is_sel := (abbr == _selected_abbr)
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(118, 94)
		var col := Color(t["primaryHex"])
		col.a = 0.72 if is_sel else 0.42
		tile.add_theme_stylebox_override("panel", ThemeFactory.make_flat(col, ThemeFactory.C_WARNING_TEXT if is_sel else ThemeFactory.C_BORDER, 2 if is_sel else 1, 3))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var crest := TextureRect.new()
		crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % abbr)
		crest.custom_minimum_size = Vector2(46, 46)
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		v.add_child(crest)
		var nl := ThemeFactory.make_label(t["name"].to_upper(), 12, Color.WHITE, false, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nl)
		tile.add_child(v)
		var hit := Button.new(); hit.flat = true; hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.pressed.connect(func():
			AudioFX.play_sfx("click")
			_selected_abbr = abbr
			_refresh_team_tiles()
		)
		tile.add_child(hit)
		_team_grid.add_child(tile)

func _build_welcome_pack() -> void:
	_build_stadium_backdrop()
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_CENTER)
	h.offset_left = -290; h.offset_right = 290; h.offset_top = -125; h.offset_bottom = 125
	h.add_theme_constant_override("separation", 28)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(h)

	var foil_btn := TextureButton.new()
	foil_btn.texture_normal = ThemeFactory.get_tex("res://assets/packs/pack_welcome_foil.png")
	foil_btn.ignore_texture_size = true
	foil_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	foil_btn.custom_minimum_size = Vector2(180, 236)
	foil_btn.pressed.connect(func(): GameStore.complete_starter_pack())
	h.add_child(foil_btn)

	var r := VBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	var callout := PanelContainer.new()
	callout.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_WARNING, Color.WHITE, 1, 2))
	callout.add_child(ThemeFactory.make_label("! TAP PACK TO REVEAL", 13, Color.BLACK))
	r.add_child(callout)
	r.add_child(ThemeFactory.make_label("YOUR WELCOME PACK IS READY", 24, Color.WHITE, true, true))
	r.add_child(ThemeFactory.make_label("Includes 2 Gold Stars + 3 Silver Players for your squad!", 13, ThemeFactory.C_MUTED))
	var ob := ThemeFactory.make_button("OPEN WELCOME PACK", "success", 17)
	ob.pressed.connect(func(): GameStore.complete_starter_pack())
	r.add_child(ob)
	h.add_child(r)

func _build_intro_drill() -> void:
	_build_stadium_backdrop()
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -240; card.offset_right = 240; card.offset_top = -110; card.offset_bottom = 110
	card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	v.add_child(ThemeFactory.make_label("TRAINING CAMP 3D INTRO DRILL", 24, Color.WHITE, true))
	v.add_child(ThemeFactory.make_label("Tap receiver icons (Y/X/B/A) for lob passes, or drag for bullet leads!", 13, ThemeFactory.C_MUTED))
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 14)
	var sb := ThemeFactory.make_button("START 3D DRILL", "success", 16)
	sb.pressed.connect(func(): launch_intro_drill.emit())
	var sk := ThemeFactory.make_button("SKIP TUTORIAL", "metallic", 15)
	sk.pressed.connect(func(): GameStore.complete_tutorial_drill())
	row.add_child(sb); row.add_child(sk)
	v.add_child(row)
	card.add_child(v)
	add_child(card)
