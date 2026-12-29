extends Control

signal exit_requested

var sim: Node3D
var context: Dictionary = {}

var _usr_abbr_lbl: Label
var _usr_score_lbl: Label
var _cpu_abbr_lbl: Label
var _cpu_score_lbl: Label
var _qtr_lbl: Label
var _clock_lbl: Label
var _dn_lbl: Label
var _playclock_lbl: Label
var _drill_lbl: Label
var _usr_crest: TextureRect
var _cpu_crest: TextureRect

var _banner_panel: PanelContainer
var _banner_lbl: Label

var _playcall_modal: PanelContainer
var _play_tab: String = "Suggested" # Suggested | Play Type | Formation
var _sub_cat: String = ""
var _flip_pending: bool = false
var _help_visible: bool = false
var _pc_title_lbl: Label
var _pc_back_btn: Button
var _pc_flip_chk: PanelContainer
var _pc_help_lbl: Label
var _pc_tab_btns: Dictionary = {}
var _pc_grid: GridContainer
var _pc_dnd_lbl: Label
var _pc_pers_lbl: Label

var _presnap_bar: HBoxContainer
var _qb_bar: HBoxContainer
var _runner_bar: HBoxContainer
var _stick_base: Control
var _stick_knob: PanelContainer
var _stick_dragging: bool = false

var _name_layer: Control
var _name_pool: Array = []
var _rec_buttons: Dictionary = {}
var _rec_layer: Control

var _kick_overlay: VBoxContainer
var _kick_wedge: Control
var _playover_panel: PanelContainer
var _playover_title: Label
var _playover_sub: Label

var _pause_modal: PanelContainer
var _rewards_modal: PanelContainer

func bind_match(field_node: Node3D, match_ctx: Dictionary) -> void:
	sim = field_node
	context = match_ctx
	sim.phase_changed.connect(_on_phase_changed)
	sim.banner_triggered.connect(_on_banner)
	sim.game_ended.connect(_on_game_ended)
	sim.projected_receivers_updated.connect(_on_receivers_projected)
	if sim.has_signal("player_names_projected"):
		sim.player_names_projected.connect(_on_player_names_projected)

func set_playcall_mode(mode_name: String, sub_category: String = "") -> void:
	_play_tab = mode_name
	_sub_cat = sub_category
	_refresh_playcall_ui()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_playcall_modal()
	_build_kicking_overlay()
	_build_playover_modal()
	_build_pause_modal()
	_on_phase_changed(sim.phase if sim else "playbook")

func _process(_delta: float) -> void:
	if not sim: return
	_usr_abbr_lbl.text = sim.user_team.get("abbr", "USR")
	_usr_score_lbl.text = str(sim.user_score)
	_cpu_abbr_lbl.text = sim.cpu_team.get("abbr", "CPU")
	_cpu_score_lbl.text = str(sim.cpu_score)
	if _usr_crest.texture == null:
		_usr_crest.texture = ThemeFactory.get_tex("res://assets/teams/" + str(sim.user_team.get("id", "kc")) + ".png")
	if _cpu_crest.texture == null:
		_cpu_crest.texture = ThemeFactory.get_tex("res://assets/teams/" + str(sim.cpu_team.get("id", "dal")) + ".png")
	_qtr_lbl.text = _ord(sim.quarter) + " QTR"
	_clock_lbl.text = "%d:%02d" % [int(sim.clock_sec / 60), sim.clock_sec % 60]
	_dn_lbl.text = "%s & %d  ·  %d YD" % [_ord(sim.down), sim.ytg, sim.ball_yardline]
	_playclock_lbl.text = ":25"
	if sim.mode_kind == "liveEvent":
		_drill_lbl.visible = true
		_drill_lbl.text = "ATT %d/%d · %s" % [sim.drill_attempt, sim.drill_max, sim.event_def.get("challengeType", "").to_upper()]
	else:
		_drill_lbl.visible = false
	if is_instance_valid(_pc_dnd_lbl):
		_pc_dnd_lbl.text = "%s & %d" % [_ord(sim.down), sim.ytg]

func _build_hud() -> void:
	# Floating Player Last-Name Tags Layer (below passing icons)
	_name_layer = Control.new()
	_name_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_layer)
	for _i in range(6):
		var nl := ThemeFactory.make_label("", 11, Color.WHITE, false, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.visible = false
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_layer.add_child(nl)
		_name_pool.append(nl)

	# Projected Receiver Translucent Glass Circles Layer (S22 fidelity)
	_rec_layer = Control.new()
	_rec_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rec_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rec_layer)

	var r_specs := [
		["WR1", "Y", ThemeFactory.C_PASS_Y],
		["TE",  "X", ThemeFactory.C_PASS_X],
		["WR2", "B", ThemeFactory.C_PASS_B],
		["HB",  "A", ThemeFactory.C_PASS_A],
		["FB",  "LB", ThemeFactory.C_PASS_LB],
	]
	for rs in r_specs:
		var role: String = rs[0]
		var col: Color = rs[2]
		var btn := Button.new()
		btn.text = rs[1]
		btn.visible = false
		btn.custom_minimum_size = Vector2(38, 38)
		btn.size = Vector2(38, 38)
		var sb_closed := ThemeFactory.make_flat(Color(0.04, 0.05, 0.09, 0.72), col, 2, 19)
		var sb_open := ThemeFactory.make_flat(Color(col.r, col.g, col.b, 0.28), Color.WHITE, 3, 19)
		btn.add_theme_stylebox_override("normal", sb_closed)
		btn.add_theme_stylebox_override("hover", sb_open)
		btn.add_theme_stylebox_override("pressed", sb_open)
		btn.add_theme_color_override("font_color", col)
		btn.add_theme_font_override("font", ThemeFactory.font_display)
		btn.add_theme_font_size_override("font_size", 19)
		var drag_start := {"pos": Vector2.ZERO}
		btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton:
				if ev.pressed: drag_start["pos"] = ev.position
				elif sim.phase == "liveQB":
					var d: Vector2 = ev.position - drag_start["pos"]
					sim.throw_pass(role, d.length() < 18.0, d)
		)
		_rec_layer.add_child(btn)
		_rec_buttons[role] = {"btn": btn, "sb_closed": sb_closed, "sb_open": sb_open}

	# Top S22 Broadcast Scoreboard Bar
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 10; top_bar.offset_right = -10; top_bar.offset_top = 6; top_bar.offset_bottom = 44
	top_bar.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_top_hud.png", 6))
	add_child(top_bar)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top_bar.add_child(top)

	var pause_b := ThemeFactory.make_button("||", "metallic", 14)
	pause_b.custom_minimum_size = Vector2(36, 30)
	pause_b.pressed.connect(func(): _pause_modal.visible = true)
	top.add_child(pause_b)

	var brand := ThemeFactory.make_label("GRIDIRON 16", 15, ThemeFactory.C_WARNING_TEXT, true, true)
	top.add_child(brand)

	_usr_crest = TextureRect.new()
	_usr_crest.custom_minimum_size = Vector2(24, 24)
	_usr_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_usr_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(_usr_crest)
	_usr_abbr_lbl = ThemeFactory.make_label("USR", 15, Color.WHITE, true, true)
	_usr_score_lbl = ThemeFactory.make_label("0", 18, Color.WHITE, true, true)
	top.add_child(_usr_abbr_lbl); top.add_child(_usr_score_lbl)
	top.add_child(_make_timeout_pips())

	top.add_child(ThemeFactory.make_label("vs", 11, ThemeFactory.C_MUTED))

	_cpu_crest = TextureRect.new()
	_cpu_crest.custom_minimum_size = Vector2(24, 24)
	_cpu_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cpu_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(_cpu_crest)
	_cpu_abbr_lbl = ThemeFactory.make_label("CPU", 15, Color.WHITE, true, true)
	_cpu_score_lbl = ThemeFactory.make_label("0", 18, Color.WHITE, true, true)
	top.add_child(_cpu_abbr_lbl); top.add_child(_cpu_score_lbl)
	top.add_child(_make_timeout_pips())

	var spacer := Control.new(); spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL; spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	_drill_lbl = ThemeFactory.make_label("", 12, ThemeFactory.C_SUCCESS_TEXT, false, true)
	top.add_child(_drill_lbl)

	_qtr_lbl = ThemeFactory.make_label("1st QTR", 13, Color.WHITE, true, true)
	_clock_lbl = ThemeFactory.make_label("1:30", 15, ThemeFactory.C_WARNING_TEXT, true, true)
	_dn_lbl = ThemeFactory.make_label("1st & 10 · 25 YD", 14, Color.WHITE, true, true)
	_playclock_lbl = ThemeFactory.make_label(":25", 13, ThemeFactory.C_DANGER_TEXT, true, true)
	for n in [_qtr_lbl, _clock_lbl, _dn_lbl, _playclock_lbl]:
		top.add_child(n)

	# Action Popup Banner (CATCH! / COUNTERED! / TOUCHDOWN!)
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -130; _banner_panel.offset_right = 130; _banner_panel.offset_top = 54; _banner_panel.offset_bottom = 92
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_lbl = ThemeFactory.make_label("TOUCHDOWN!", 22, Color.BLACK, true, false)
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_panel.add_child(_banner_lbl)
	add_child(_banner_panel)

	# Left Analog Stick Zone
	_stick_base = Control.new()
	_stick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_base.offset_left = 22; _stick_base.offset_top = -124; _stick_base.offset_right = 122; _stick_base.offset_bottom = -24
	var stick_bg := Panel.new()
	stick_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stick_bg.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.45), 2, 50))
	stick_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.add_child(stick_bg)
	_stick_knob = PanelContainer.new()
	_stick_knob.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_MODAL_CHROME, Color.WHITE, 1, 19))
	_stick_knob.size = Vector2(38, 38)
	_stick_knob.position = Vector2(31, 31)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.add_child(_stick_knob)
	_stick_base.gui_input.connect(_on_stick_input)
	add_child(_stick_base)

	# Pre-Snap Bar (Bottom Right)
	_presnap_bar = HBoxContainer.new()
	_presnap_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_presnap_bar.offset_left = -330; _presnap_bar.offset_top = -64; _presnap_bar.offset_right = -18; _presnap_bar.offset_bottom = -18
	_presnap_bar.add_theme_constant_override("separation", 10)
	_presnap_bar.alignment = BoxContainer.ALIGNMENT_END
	var fl_b := ThemeFactory.make_button("FLIP", "metallic", 14, ThemeFactory.C_WARNING)
	fl_b.pressed.connect(func(): sim.flip_play())
	var pb_b := ThemeFactory.make_button("PLAYBOOK", "metallic", 14)
	pb_b.pressed.connect(func(): sim.next_play())
	var sn_b := ThemeFactory.make_button("SNAP BALL", "success", 16)
	sn_b.pressed.connect(func(): sim.snap_ball())
	_presnap_bar.add_child(pb_b); _presnap_bar.add_child(fl_b); _presnap_bar.add_child(sn_b)
	add_child(_presnap_bar)

	# Live QB Bar
	_qb_bar = HBoxContainer.new()
	_qb_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_qb_bar.offset_left = -280; _qb_bar.offset_top = -64; _qb_bar.offset_right = -18; _qb_bar.offset_bottom = -18
	_qb_bar.alignment = BoxContainer.ALIGNMENT_END
	var ta_b := ThemeFactory.make_button("THROW AWAY", "danger", 15)
	ta_b.pressed.connect(func(): sim.throw_ball_away())
	_qb_bar.add_child(ta_b)
	add_child(_qb_bar)

	# Live Runner Bar
	_runner_bar = HBoxContainer.new()
	_runner_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_runner_bar.offset_left = -340; _runner_bar.offset_top = -64; _runner_bar.offset_right = -18; _runner_bar.offset_bottom = -18
	_runner_bar.add_theme_constant_override("separation", 8)
	_runner_bar.alignment = BoxContainer.ALIGNMENT_END
	for mv in ["JUKE", "SPIN", "TRUCK"]:
		var m_btn := ThemeFactory.make_button(mv, "primary" if mv != "TRUCK" else "metallic", 14, ThemeFactory.C_WARNING if mv == "TRUCK" else Color(0,0,0,0))
		m_btn.pressed.connect(func(): sim.trigger_skill_move(mv))
		_runner_bar.add_child(m_btn)
	add_child(_runner_bar)

func _make_timeout_pips() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	for _i in range(3):
		var p := Panel.new()
		p.custom_minimum_size = Vector2(3, 12)
		p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_WARNING, Color.TRANSPARENT, 0, 1))
		hb.add_child(p)
	return hb

func _on_stick_input(ev: InputEvent) -> void:
	var center := Vector2(50, 50)
	if ev is InputEventMouseButton:
		_stick_dragging = ev.pressed
		if not _stick_dragging:
			_stick_knob.position = center - Vector2(19, 19)
			sim.stick_vec = Vector2.ZERO
	elif (ev is InputEventMouseMotion or ev is InputEventScreenDrag) and _stick_dragging:
		var delta: Vector2 = ev.position - center
		if delta.length() > 38.0: delta = delta.normalized() * 38.0
		_stick_knob.position = center + delta - Vector2(19, 19)
		sim.stick_vec = delta / 38.0

# --- S21 / S21b AUTHENTIC PLAYCALL MODAL ---
func _build_playcall_modal() -> void:
	_playcall_modal = PanelContainer.new()
	_playcall_modal.set_anchors_preset(Control.PRESET_CENTER)
	_playcall_modal.offset_left = -380; _playcall_modal.offset_right = 380
	_playcall_modal.offset_top = -196; _playcall_modal.offset_bottom = 196
	_playcall_modal.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	add_child(_playcall_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_playcall_modal.add_child(vbox)

	# S21 Header Bar: [<<] TITLE | Suggested | Play Type | Formation | FLIP [ ] | [?]
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	_pc_back_btn = ThemeFactory.make_button("<<", "light", 14)
	_pc_back_btn.custom_minimum_size = Vector2(36, 30)
	_pc_back_btn.pressed.connect(func(): _sub_cat = ""; _refresh_playcall_ui())
	hdr.add_child(_pc_back_btn)

	_pc_title_lbl = ThemeFactory.make_label("PLAYCALL", 23, ThemeFactory.C_ON_MODAL, true)
	hdr.add_child(_pc_title_lbl)

	var sp1 := Control.new(); sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp1)

	for tb in ["Suggested", "Play Type", "Formation"]:
		var b := ThemeFactory.make_button(tb, "light", 12)
		b.custom_minimum_size = Vector2(0, 30)
		b.pressed.connect(func():
			_play_tab = tb
			_sub_cat = ""
			_refresh_playcall_ui()
		)
		hdr.add_child(b)
		_pc_tab_btns[tb] = b

	var flip_panel := PanelContainer.new()
	flip_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#CBD5E1"), ThemeFactory.C_BORDER_INPUT, 1, 3))
	flip_panel.custom_minimum_size = Vector2(74, 30)
	var flip_row := HBoxContainer.new()
	flip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	flip_row.add_theme_constant_override("separation", 6)
	flip_row.add_child(ThemeFactory.make_label("FLIP", 12, ThemeFactory.C_ON_MODAL, true))
	_pc_flip_chk = PanelContainer.new()
	_pc_flip_chk.custom_minimum_size = Vector2(14, 14)
	_pc_flip_chk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flip_row.add_child(_pc_flip_chk)
	flip_panel.add_child(flip_row)
	var flip_btn := Button.new()
	flip_btn.flat = true
	flip_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flip_btn.pressed.connect(func(): _flip_pending = not _flip_pending; _refresh_playcall_ui())
	flip_panel.add_child(flip_btn)
	hdr.add_child(flip_panel)

	var qbtn := ThemeFactory.make_button("?", "light", 13)
	qbtn.custom_minimum_size = Vector2(30, 30)
	qbtn.pressed.connect(func(): _help_visible = not _help_visible; _pc_help_lbl.visible = _help_visible)
	hdr.add_child(qbtn)
	vbox.add_child(hdr)

	_pc_help_lbl = ThemeFactory.make_label("Orange = Primary route | Yellow = Secondary routes | White = O-Line/RB | Toggle FLIP to mirror formation.", 11, ThemeFactory.C_ACCENT)
	_pc_help_lbl.visible = false
	vbox.add_child(_pc_help_lbl)

	# 3-Column Scrollable Grid (Stencils in Play Type / Formation OR Play Diagrams)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 272)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pc_grid = GridContainer.new()
	_pc_grid.columns = 3
	_pc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pc_grid.add_theme_constant_override("h_separation", 8)
	_pc_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_pc_grid)
	vbox.add_child(scroll)

	# Footer Row: Down & Distance + Yardage Ruler + ★ OFFENSE PERSONNEL (S21b)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	var dnd_box := PanelContainer.new()
	dnd_box.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
	_pc_dnd_lbl = ThemeFactory.make_label("1st & 10", 12, Color.WHITE, true)
	dnd_box.add_child(_pc_dnd_lbl)
	foot.add_child(dnd_box)

	var ruler := TextureRect.new()
	ruler.texture = ThemeFactory.get_tex("res://assets/ui/yardage_ruler.png")
	ruler.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ruler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ruler.custom_minimum_size = Vector2(0, 24)
	foot.add_child(ruler)

	var pers_box := PanelContainer.new()
	pers_box.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 2))
	_pc_pers_lbl = ThemeFactory.make_label("★ OFFENSE PERSONNEL  |  1 RB  1 TE  3 WR", 11, ThemeFactory.C_WARNING_TEXT, true)
	pers_box.add_child(_pc_pers_lbl)
	foot.add_child(pers_box)
	vbox.add_child(foot)

	_refresh_playcall_ui()

func _refresh_playcall_ui() -> void:
	_pc_back_btn.visible = not _sub_cat.is_empty()
	_pc_title_lbl.text = _sub_cat.to_upper() if not _sub_cat.is_empty() else "PLAYCALL"
	_pc_flip_chk.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_WARNING if _flip_pending else ThemeFactory.C_ON_MODAL, ThemeFactory.C_BORDER_INPUT, 1, 2))

	for tb in _pc_tab_btns.keys():
		var b: Button = _pc_tab_btns[tb]
		var act: bool = (str(tb) == _play_tab)
		b.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_ACCENT if act else Color("#CBD5E1"), ThemeFactory.C_BORDER_INPUT, 1, 3))
		b.add_theme_color_override("font_color", Color.WHITE if act else ThemeFactory.C_ON_MODAL)

	for c in _pc_grid.get_children():
		c.queue_free()

	if _play_tab == "Play Type" and _sub_cat.is_empty():
		var rec_cat := "Run" if (sim and sim.ytg <= 4) else ("Long Pass" if (sim and sim.down >= 3 and sim.ytg >= 8) else "Short Pass")
		for cat in ["Run", "Short Pass", "Long Pass", "Play Action", "Special Teams"]:
			var cnt := GameStore.plays.filter(func(p): return p.get("category", "") == cat).size()
			_add_category_stencil_card(cat, "%d PLAYS" % cnt, cat == rec_cat, false)
		return

	if _play_tab == "Formation" and _sub_cat.is_empty():
		var seen_forms: Dictionary = {}
		for p in GameStore.plays:
			var f: String = p.get("formation", "Singleback")
			seen_forms[f] = int(seen_forms.get(f, 0)) + 1
		for f in seen_forms.keys():
			_add_category_stencil_card(f, "%d PLAYS" % int(seen_forms[f]), f == "Singleback", true)
		return

	var pool := GameStore.plays.filter(func(p):
		if _play_tab == "Suggested": return p.get("isSuggested", false)
		if _play_tab == "Play Type": return p.get("category", "") == _sub_cat
		return p.get("formation", "") == _sub_cat
	)
	for p in pool:
		_add_play_diagram_card(p)

func _add_category_stencil_card(title: String, count_txt: String, suggested: bool, is_form: bool) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(215, 118)
	card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0F1319"), ThemeFactory.C_WARNING if suggested else ThemeFactory.C_BORDER, 2 if suggested else 1, 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	if suggested:
		var sg := PanelContainer.new()
		sg.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_WARNING, Color.WHITE, 0, 2))
		sg.add_child(ThemeFactory.make_label("SUGGESTED", 10, Color.BLACK, true))
		top.add_child(sg)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(sp)
	top.add_child(ThemeFactory.make_label(count_txt, 10, ThemeFactory.C_MUTED, true))
	v.add_child(top)

	var ic := CenterContainer.new(); ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var st_lbl := ThemeFactory.make_label(title.to_upper(), 22, Color.WHITE, true, true)
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ic.add_child(st_lbl)
	v.add_child(ic)

	var bot := ThemeFactory.make_label("FORMATION PLAYS" if is_form else "TAP TO VIEW PLAYBOOK", 10, ThemeFactory.C_ACCENT_TEXT if suggested else ThemeFactory.C_MUTED)
	bot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(bot)
	card.add_child(v)

	var hit := Button.new(); hit.flat = true; hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.pressed.connect(func():
		_sub_cat = title
		_refresh_playcall_ui()
	)
	card.add_child(hit)
	_pc_grid.add_child(card)

func _add_play_diagram_card(p: Dictionary) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(215, 118)
	card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0E1218"), ThemeFactory.C_BORDER, 1, 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)

	var diag := _PlayDiagramDraw.new()
	diag.play_def = p
	diag.flipped = _flip_pending
	diag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diag.custom_minimum_size = Vector2(198, 82)
	diag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(diag)

	var bot_r := HBoxContainer.new()
	bot_r.add_child(ThemeFactory.make_label(p["name"].to_upper(), 12, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bot_r.add_child(sp)
	bot_r.add_child(ThemeFactory.make_label(p.get("formation", "").to_upper() + " · " + p["shortTag"], 9, ThemeFactory.C_WARNING_TEXT if p["shortTag"] == "RUN" else ThemeFactory.C_ACCENT_TEXT, true))
	v.add_child(bot_r)
	card.add_child(v)

	var hit := Button.new(); hit.flat = true; hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.pressed.connect(func():
		sim.play_flipped = _flip_pending
		sim.select_play(p, true, true)
	)
	card.add_child(hit)
	_pc_grid.add_child(card)

func _build_kicking_overlay() -> void:
	_kick_overlay = VBoxContainer.new()
	_kick_overlay.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_kick_overlay.offset_top = -185; _kick_overlay.offset_bottom = -16
	_kick_overlay.alignment = BoxContainer.ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var al := ThemeFactory.make_button("<<< AIM L", "metallic", 13)
	al.pressed.connect(func(): sim.kick_aim_deg = clampf(sim.kick_aim_deg - 4.0, -25.0, 25.0); _kick_wedge.queue_redraw())
	var ar := ThemeFactory.make_button("AIM R >>>", "metallic", 13)
	ar.pressed.connect(func(): sim.kick_aim_deg = clampf(sim.kick_aim_deg + 4.0, -25.0, 25.0); _kick_wedge.queue_redraw())
	_kick_wedge = _FanKickWedgeDraw.new()
	_kick_wedge.sim_ref = sim
	_kick_wedge.custom_minimum_size = Vector2(230, 130)
	_kick_wedge.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseMotion or ev is InputEventScreenDrag:
			if ev.relative.length() > 1.0:
				sim.kick_aim_deg = clampf(sim.kick_aim_deg + ev.relative.x * 0.25, -26.0, 26.0)
				if ev.relative.y < -3.0:
					sim.kick_power_fill = clampf(sim.kick_power_fill + (-ev.relative.y) / 90.0, 0.0, 1.0)
				_kick_wedge.queue_redraw()
		elif ev is InputEventMouseButton and not ev.pressed and sim.kick_power_fill > 0.2:
			sim.perform_swipe_kick(sim.kick_power_fill)
	)
	row.add_child(al); row.add_child(_kick_wedge); row.add_child(ar)
	_kick_overlay.add_child(row)
	var hint := ThemeFactory.make_label("DRAG SIDEWAYS TO AIM · SWIPE UP ON WEDGE TO KICK", 12, ThemeFactory.C_WARNING_TEXT, false, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kick_overlay.add_child(hint)
	add_child(_kick_overlay)

func _build_playover_modal() -> void:
	_playover_panel = PanelContainer.new()
	_playover_panel.set_anchors_preset(Control.PRESET_CENTER)
	_playover_panel.offset_left = -200; _playover_panel.offset_right = 200; _playover_panel.offset_top = -70; _playover_panel.offset_bottom = 70
	_playover_panel.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	_playover_title = ThemeFactory.make_label("PLAY OVER", 20, ThemeFactory.C_ON_MODAL, true)
	_playover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_playover_sub = ThemeFactory.make_label("", 13, ThemeFactory.C_ACCENT)
	_playover_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var nb := ThemeFactory.make_button("NEXT PLAY", "success", 15)
	nb.pressed.connect(func(): sim.next_play())
	v.add_child(_playover_title); v.add_child(_playover_sub); v.add_child(nb)
	_playover_panel.add_child(v)
	add_child(_playover_panel)

func _build_pause_modal() -> void:
	_pause_modal = PanelContainer.new()
	_pause_modal.set_anchors_preset(Control.PRESET_CENTER)
	_pause_modal.offset_left = -240; _pause_modal.offset_right = 240; _pause_modal.offset_top = -140; _pause_modal.offset_bottom = 140
	_pause_modal.visible = false
	_pause_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var h := HBoxContainer.new()
	h.add_child(ThemeFactory.make_label("GAME PAUSED", 20, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sp)
	var res := ThemeFactory.make_button("RESUME", "success", 14)
	res.pressed.connect(func(): _pause_modal.visible = false)
	h.add_child(res)
	v.add_child(h)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var brow := HBoxContainer.new(); brow.add_theme_constant_override("separation", 10)
	if context.get("kind") == "season":
		var sv := ThemeFactory.make_button("SAVE & EXIT SEASON GAME", "primary", 14)
		sv.pressed.connect(func():
			var sg: Dictionary = context["game"].duplicate(true)
			sg["userScore"] = sim.user_score; sg["cpuScore"] = sim.cpu_score; sg["quarter"] = sim.quarter
			sg["clock"] = sim.clock_sec; sg["yardline"] = sim.ball_yardline; sg["down"] = sim.down; sg["ytg"] = sim.ytg
			GameStore.save_season_progress(sg)
			exit_requested.emit()
		)
		brow.add_child(sv)
	var qt := ThemeFactory.make_button("QUIT TO HUB", "danger", 14)
	qt.pressed.connect(func(): exit_requested.emit())
	brow.add_child(qt)
	v.add_child(brow)
	_pause_modal.add_child(v)
	add_child(_pause_modal)

func _on_phase_changed(p: String) -> void:
	_playcall_modal.visible = (p == "playbook")
	if p == "playbook":
		_refresh_playcall_ui()
	_presnap_bar.visible = (p == "preSnap")
	_qb_bar.visible = (p == "liveQB")
	_runner_bar.visible = (p == "liveRunner")
	_stick_base.visible = (p in ["liveQB", "liveRunner"])
	_kick_overlay.visible = (p == "kickingWedge")
	_playover_panel.visible = (p == "playOver")
	if p == "playOver":
		_playover_title.text = sim.play_over_msg.to_upper()
		_playover_sub.text = "%s & %d · %d YD" % [_ord(sim.down), sim.ytg, sim.ball_yardline]
	if p not in ["liveQB", "preSnap"]:
		for k in _rec_buttons.keys():
			_rec_buttons[k]["btn"].visible = false

func _on_receivers_projected(map: Dictionary) -> void:
	var vs := get_viewport_rect().size
	for role in _rec_buttons.keys():
		var entry: Dictionary = _rec_buttons[role]
		var btn: Button = entry["btn"]
		if map.has(role):
			var info = map[role]
			var pt: Vector2 = info["pos"] if info is Dictionary else info
			var is_open := bool(info.get("open", false)) if info is Dictionary else false
			btn.visible = true
			btn.position = Vector2(clampf(pt.x - 19, 18, vs.x - 58), clampf(pt.y - 26, 50, vs.y - 96))
			btn.add_theme_stylebox_override("normal", entry["sb_open"] if is_open else entry["sb_closed"])
		else:
			btn.visible = false

func _on_player_names_projected(entries: Array) -> void:
	var vs := get_viewport_rect().size
	var show_names: bool = (sim != null) and (sim.phase in ["preSnap", "liveQB", "ballInAir", "liveRunner"])
	for i in range(_name_pool.size()):
		var lbl: Label = _name_pool[i]
		if show_names and i < entries.size():
			var e: Dictionary = entries[i]
			var pt: Vector2 = e["pos"]
			lbl.text = str(e.get("name", ""))
			lbl.visible = true
			lbl.position = Vector2(clampf(pt.x - 40, 8, vs.x - 88), clampf(pt.y + 4, 48, vs.y - 34))
			lbl.custom_minimum_size = Vector2(80, 16)
		else:
			lbl.visible = false

func _on_banner(txt: String, is_danger: bool) -> void:
	_banner_lbl.text = txt
	_banner_lbl.add_theme_color_override("font_color", Color.WHITE if is_danger else Color.BLACK)
	_banner_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_DANGER if is_danger else ThemeFactory.C_WARNING, Color.WHITE, 2, 3))
	_banner_panel.visible = true
	await get_tree().create_timer(1.25).timeout
	if is_instance_valid(_banner_panel):
		_banner_panel.visible = false

func _on_game_ended(won: bool) -> void:
	_on_phase_changed("gameEnded")
	if _rewards_modal: return
	_rewards_modal = PanelContainer.new()
	_rewards_modal.set_anchors_preset(Control.PRESET_CENTER)
	_rewards_modal.offset_left = -250; _rewards_modal.offset_right = 250; _rewards_modal.offset_top = -135; _rewards_modal.offset_bottom = 135
	_rewards_modal.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var hdr := HBoxContainer.new()
	hdr.add_child(ThemeFactory.make_label("MY GAME REWARDS", 22, ThemeFactory.C_ON_MODAL, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var wl := ThemeFactory.make_label("WIN" if won else "LOSS", 16, Color.WHITE, true)
	var wlp := PanelContainer.new()
	wlp.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SUCCESS if won else ThemeFactory.C_DANGER, Color.WHITE, 1, 2))
	wlp.add_child(wl)
	hdr.add_child(wlp)
	v.add_child(hdr)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 14)
	stats.add_child(ThemeFactory.make_label("FINAL: %s %d - %d %s" % [sim.user_team.get("abbr",""), sim.user_score, sim.cpu_score, sim.cpu_team.get("abbr","")], 16, ThemeFactory.C_ON_MODAL, true))
	stats.add_child(ThemeFactory.make_label("PASS: %d YD" % sim.drill_pass_yds, 13, ThemeFactory.C_ACCENT))
	stats.add_child(ThemeFactory.make_label("RUSH: %d YD" % sim.drill_rush_yds, 13, ThemeFactory.C_SUCCESS))
	v.add_child(stats)

	var cb := ThemeFactory.make_button("CONTINUE", "success", 16)
	cb.pressed.connect(func():
		match sim.mode_kind:
			"liveEvent":
				if sim.event_def.get("isTutorial", false):
					GameStore.complete_tutorial_drill()
				else:
					GameStore.complete_live_event(sim.event_def, won, sim.drill_pass_yds, sim.drill_rush_yds)
			"h2h": GameStore.complete_h2h_drive(sim.h2h_match["id"], sim.user_score)
			"season":
				var sg: Dictionary = sim.season_game.duplicate(true)
				sg["userScore"] = sim.user_score; sg["cpuScore"] = sim.cpu_score
				GameStore.complete_season_game(sg, sim.drill_pass_yds, sim.drill_rush_yds)
			"lvl": GameStore.complete_lvl_drive(sim.user_score)
		exit_requested.emit()
	)
	v.add_child(cb)

	var ruler := TextureRect.new()
	ruler.texture = ThemeFactory.get_tex("res://assets/ui/yardage_ruler.png")
	ruler.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ruler.custom_minimum_size = Vector2(0, 24)
	v.add_child(ruler)

	_rewards_modal.add_child(v)
	add_child(_rewards_modal)

func _ord(d: int) -> String:
	return "1st" if d == 1 else ("2nd" if d == 2 else ("3rd" if d == 3 else "4th"))

class _PlayDiagramDraw extends Control:
	var play_def: Dictionary = {}
	var flipped: bool = false
	func _draw() -> void:
		var w := size.x; var h := size.y
		var los_y := h * 0.66
		draw_line(Vector2(6, los_y), Vector2(w - 6, los_y), Color(1, 1, 1, 0.35), 1.2)
		# 5 O-Line circles + Center white square (S21 fidelity)
		for ox in [-18, -9, 9, 18]:
			draw_circle(Vector2(w * 0.5 + ox, los_y + 5.0), 2.4, Color.WHITE)
		draw_rect(Rect2(w * 0.5 - 2.6, los_y + 2.4, 5.2, 5.2), Color.WHITE)
		draw_circle(Vector2(w * 0.5, los_y + 14.0), 2.2, Color.WHITE)

		var flip_s := -1.0 if flipped else 1.0
		var routes: Dictionary = play_def.get("routes", {})
		for role in routes.keys():
			var pts: Array = routes[role]
			if pts.is_empty(): continue
			var base_x_off := -0.34 if role == "WR1" else (0.34 if role == "WR2" else (0.17 if role == "TE" else -0.05))
			var sx := w * (0.5 + base_x_off * flip_s)
			var sy := los_y + (16.0 if role == "HB" else 5.0)
			draw_circle(Vector2(sx, sy), 2.3, Color.WHITE)

			var cur := Vector2(sx, sy)
			var is_pri: bool = (role == play_def.get("primaryTarget", ""))
			var col := Color("#EF4444") if is_pri else (Color("#38BDF8") if role == "TE" else Color("#FACC15"))
			for pt in pts:
				var nxt := Vector2(clampf(sx + float(pt[0]) * 3.1 * flip_s, 8, w - 8), clampf(sy - float(pt[1]) * 2.15, 6, h - 6))
				draw_line(cur, nxt, col, 2.2, true)
				cur = nxt
			# Draw crisp filled arrowhead at route tip
			if pts.size() >= 1:
				var prev_pt := Vector2(sx, sy)
				if pts.size() >= 2:
					var pp = pts[pts.size() - 2]
					prev_pt = Vector2(clampf(sx + float(pp[0]) * 3.1 * flip_s, 8, w - 8), clampf(sy - float(pp[1]) * 2.15, 6, h - 6))
				var dir := (cur - prev_pt)
				if dir.length() > 2.0:
					dir = dir.normalized()
					var perp := Vector2(-dir.y, dir.x)
					var tip := cur + dir * 4.5
					var tri := PackedVector2Array([tip, cur + perp * 3.4 - dir * 1.5, cur - perp * 3.4 - dir * 1.5])
					draw_colored_polygon(tri, col)

class _FanKickWedgeDraw extends Control:
	var sim_ref: Node3D
	func _draw() -> void:
		var apex := Vector2(size.x * 0.5, size.y - 6.0)
		var rad := size.y * 0.88
		draw_arc(apex, rad, deg_to_rad(-135), deg_to_rad(-45), 32, ThemeFactory.C_MODAL_CHROME, 2.5)
		draw_line(apex, apex + Vector2.from_angle(deg_to_rad(-135)) * rad, ThemeFactory.C_MODAL_CHROME, 2.0)
		draw_line(apex, apex + Vector2.from_angle(deg_to_rad(-45)) * rad, ThemeFactory.C_MODAL_CHROME, 2.0)
		if sim_ref:
			var ang := deg_to_rad(-90.0 + sim_ref.kick_aim_deg)
			draw_line(apex, apex + Vector2.from_angle(ang) * rad, Color.WHITE, 3.0)
			if sim_ref.kick_power_fill > 0.05:
				draw_line(apex, apex + Vector2.from_angle(ang) * (rad * sim_ref.kick_power_fill), ThemeFactory.C_SUCCESS_TEXT, 7.0)
