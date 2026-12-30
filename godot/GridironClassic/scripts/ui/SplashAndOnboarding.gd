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

	var safe := ThemeFactory.get_safe_margins(get_viewport_rect().size)
	var title := VBoxContainer.new()
	title.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	title.offset_left = -595 - safe["right"]
	title.offset_right = -68 - safe["right"]
	title.offset_top = -204
	title.offset_bottom = 182
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation", -12)
	add_child(title)
	for line in [["GRIDIRON", 112, Color.WHITE], ["MOBILE CLASSIC", 66, Color("#f54435")]]:
		var word := ThemeFactory.make_label(line[0], line[1], line[2], true, true)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_child(word)
	var space := Control.new()
	space.custom_minimum_size.y = 68
	title.add_child(space)
	var tap_btn := ThemeFactory.make_button("TAP TO PLAY", "metallic", 28)
	tap_btn.custom_minimum_size = Vector2(310, 64)
	tap_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tap_btn.add_theme_stylebox_override("normal", ThemeFactory.make_flat(Color(0.02, 0.05, 0.09, 0.36), Color("#94c4e9"), 1, 0))
	tap_btn.pressed.connect(func(): GameStore.sign_in("Guest"))
	title.add_child(tap_btn)
	var acc_btn := ThemeFactory.make_button("SELECT AN ACCOUNT", "metallic", 16, ThemeFactory.C_ACCENT)
	acc_btn.position = Vector2(safe["left"] + 24, safe["top"] + 22)
	acc_btn.custom_minimum_size = Vector2(214, 48)
	acc_btn.pressed.connect(func(): _account_modal.visible = true)
	add_child(acc_btn)

	# S01b Light-Framed SELECT AN ACCOUNT Modal
	var shade := ColorRect.new()
	shade.color = Color(0,0,0,.52)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	add_child(shade)
	_account_modal = PanelContainer.new()
	_account_modal.visibility_changed.connect(func(): shade.visible = _account_modal.visible)
	_account_modal.visible = false
	_account_modal.set_anchors_preset(Control.PRESET_CENTER)
	_account_modal.offset_left = -380; _account_modal.offset_right = 380; _account_modal.offset_top = -145; _account_modal.offset_bottom = 145
	_account_modal.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	var mh := HBoxContainer.new()
	mh.add_child(ThemeFactory.make_label("SELECT AN ACCOUNT", 32, ThemeFactory.C_ON_MODAL, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mh.add_child(sp)
	var xb := ThemeFactory.make_button("X", "danger", 13); xb.custom_minimum_size = Vector2(32, 28)
	xb.pressed.connect(func(): _account_modal.visible = false)
	mh.add_child(xb)
	mv.add_child(mh)

	_uid_input = LineEdit.new()
	_uid_input.placeholder_text = "Optional: Coach Name / Local UID..."
	_uid_input.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
	_uid_input.add_theme_color_override("font_color", Color.WHITE)
	_uid_input.custom_minimum_size.y = 60
	var login := PanelContainer.new()
	login.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#0d0c0f"),Color.TRANSPARENT,0,0))
	login.add_child(ThemeFactory.make_label("LOG IN TO CONTINUE",24,Color.WHITE,true))
	mv.add_child(login)
	mv.add_child(_uid_input)

	var mb := HBoxContainer.new(); mb.add_theme_constant_override("separation", 10)
	var gb := ThemeFactory.make_button("CREATE GUEST ACCOUNT", "primary", 14)
	gb.pressed.connect(func(): GameStore.sign_in("Guest"))
	var lb := ThemeFactory.make_button("LINK LOCAL PROFILE", "success", 14)
	lb.pressed.connect(func():
		if not _uid_input.text.strip_edges().is_empty(): GameStore.set_display_name(_uid_input.text)
		GameStore.sign_in("Linked")
	)
	for action in [gb,lb]:
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.custom_minimum_size.y = 62
		action.add_theme_font_size_override("font_size",19)
		mb.add_child(action)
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
	hdr.add_child(ThemeFactory.make_label("SELECT YOUR TEAM", 24, Color.WHITE, true, true))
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
	_team_grid.columns = GameStore.teams.size()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_team_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_team_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_team_grid.add_theme_constant_override("h_separation", 8)
	_team_grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(_team_grid)
	outer.add_child(sc)

	var foot := HBoxContainer.new()
	foot.add_child(ThemeFactory.make_label("Swipe to browse teams", 13, ThemeFactory.C_MUTED))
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

	var sorted_teams := GameStore.teams.duplicate()
	sorted_teams.sort_custom(func(a,b): return a["name"] < b["name"])
	for t in sorted_teams:
		var abbr: String = t["abbr"]
		var is_sel := (abbr == _selected_abbr)
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(286, 458)
		var col := Color(t["primaryHex"])
		col.a = 1.0
		tile.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#090709"), ThemeFactory.C_WARNING_TEXT if is_sel else ThemeFactory.C_BORDER, 2 if is_sel else 1, 3))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var crest := TextureRect.new()
		crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % abbr)
		crest.custom_minimum_size = Vector2(240, 294)
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var team_bg := PanelContainer.new()
		team_bg.add_theme_stylebox_override("panel",ThemeFactory.make_flat(col, Color.TRANSPARENT,0,0))
		team_bg.add_child(crest)
		v.add_child(team_bg)
		v.add_child(ThemeFactory.make_label(t["city"].to_upper(), 19, ThemeFactory.C_MUTED, true))
		var nl := ThemeFactory.make_label(t["name"].to_upper(), 30, Color.WHITE, true, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(nl)
		var choose := ThemeFactory.make_button("SELECTED" if is_sel else "SELECT", "metallic", 18, ThemeFactory.C_ACCENT_TEXT)
		choose.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(choose)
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
