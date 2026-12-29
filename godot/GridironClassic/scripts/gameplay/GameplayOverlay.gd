extends Control

signal exit_requested

var sim: Node3D
var context: Dictionary = {}

var _score_lbl: Label
var _clock_lbl: Label
var _drill_lbl: Label
var _banner_panel: PanelContainer
var _banner_lbl: Label

var _playcall_modal: PanelContainer
var _play_tab: String = "Suggested"
var _play_cat: String = "Short Pass"
var _play_grid: GridContainer

var _presnap_bar: HBoxContainer
var _qb_bar: HBoxContainer
var _runner_bar: HBoxContainer
var _stick_base: Control
var _stick_knob: PanelContainer
var _stick_dragging: bool = false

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
	_score_lbl.text = "%s %d  -  %d %s" % [sim.user_team.get("abbr", "USR"), sim.user_score, sim.cpu_score, sim.cpu_team.get("abbr", "CPU")]
	_clock_lbl.text = "Q%d  %d:%02d  ·  %s & %d  ·  %d YD" % [sim.quarter, int(sim.clock_sec / 60), sim.clock_sec % 60, _dn(sim.down), sim.ytg, sim.ball_yardline]
	if sim.mode_kind == "liveEvent":
		_drill_lbl.visible = true
		_drill_lbl.text = "ATT %d/%d · %s" % [sim.drill_attempt, sim.drill_max, sim.event_def.get("challengeType", "").to_upper()]
	else:
		_drill_lbl.visible = false

func _build_hud() -> void:
	# Projected Receivers Layer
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
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 1)
		box.visible = false
		var btn := Button.new()
		btn.text = rs[1]
		btn.custom_minimum_size = Vector2(36, 36)
		var sb := ThemeFactory.make_flat(rs[2], Color.WHITE, 2, 18)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_color_override("font_color", Color.BLACK)
		btn.add_theme_font_override("font", ThemeFactory.font_display)
		btn.add_theme_font_size_override("font_size", 18)
		var drag_start := {"pos": Vector2.ZERO}
		btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton:
				if ev.pressed: drag_start["pos"] = ev.position
				elif sim.phase == "liveQB":
					var d: Vector2 = ev.position - drag_start["pos"]
					sim.throw_pass(role, d.length() < 18.0, d)
		)
		var tag := ThemeFactory.make_label(role, 10, Color.WHITE, false, true)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(btn)
		box.add_child(tag)
		_rec_layer.add_child(box)
		_rec_buttons[role] = {"box": box, "btn": btn, "tag": tag}

	# Top Broadcast Bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12; top.offset_right = -12; top.offset_top = 8; top.offset_bottom = 44
	top.add_theme_constant_override("separation", 10)
	add_child(top)

	var pause_b := ThemeFactory.make_button("||", "metallic", 14)
	pause_b.custom_minimum_size = Vector2(38, 34)
	pause_b.pressed.connect(func(): _pause_modal.visible = true)
	top.add_child(pause_b)

	var sc_panel := PanelContainer.new()
	sc_panel.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_top_hud.png", 6))
	_score_lbl = ThemeFactory.make_label("KC 0 - 0 DAL", 15, Color.WHITE, false, true)
	sc_panel.add_child(_score_lbl)
	top.add_child(sc_panel)

	var cl_panel := PanelContainer.new()
	cl_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.05, 0.06, 0.08, 0.88), ThemeFactory.C_BORDER, 1, 2))
	_clock_lbl = ThemeFactory.make_label("Q1 1:30 · 1st & 10", 13, ThemeFactory.C_WARNING_TEXT, false, true)
	cl_panel.add_child(_clock_lbl)
	top.add_child(cl_panel)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	_drill_lbl = ThemeFactory.make_label("", 13, ThemeFactory.C_SUCCESS_TEXT, false, true)
	top.add_child(_drill_lbl)

	# Action Popup Banner (CATCH! / COUNTERED! / TOUCHDOWN!)
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -120; _banner_panel.offset_right = 120; _banner_panel.offset_top = 56; _banner_panel.offset_bottom = 94
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_lbl = ThemeFactory.make_label("TOUCHDOWN!", 22, Color.BLACK, true, false)
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_panel.add_child(_banner_lbl)
	add_child(_banner_panel)

	# Left Analog Stick Zone (Control container so 38x38 knob is never stretched)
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

func _build_playcall_modal() -> void:
	_playcall_modal = PanelContainer.new()
	_playcall_modal.set_anchors_preset(Control.PRESET_CENTER)
	_playcall_modal.offset_left = -340; _playcall_modal.offset_right = 340
	_playcall_modal.offset_top = -175; _playcall_modal.offset_bottom = 175
	_playcall_modal.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	add_child(_playcall_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_playcall_modal.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr.add_child(ThemeFactory.make_label("PLAYCALL", 22, ThemeFactory.C_ON_MODAL, true))
	for tb in ["Suggested", "Run", "Short Pass", "Long Pass", "Play Action", "Special Teams"]:
		var b := ThemeFactory.make_button(tb, "light", 11)
		b.custom_minimum_size = Vector2(0, 28)
		b.pressed.connect(func():
			if tb == "Suggested": _play_tab = "Suggested"
			else: _play_tab = "Cat"; _play_cat = tb
			_refresh_play_grid()
		)
		hdr.add_child(b)
	vbox.add_child(hdr)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 225)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_play_grid = GridContainer.new()
	_play_grid.columns = 3
	_play_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_grid.add_theme_constant_override("h_separation", 8)
	_play_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_play_grid)
	vbox.add_child(scroll)

	# Yardage Ruler + Personnel Footer
	var ruler := TextureRect.new()
	ruler.texture = ThemeFactory.get_tex("res://assets/ui/yardage_ruler.png")
	ruler.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ruler.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(ruler)

	_refresh_play_grid()

func _refresh_play_grid() -> void:
	for c in _play_grid.get_children():
		c.queue_free()
	var pool := GameStore.plays.filter(func(p):
		if _play_tab == "Suggested": return p.get("isSuggested", false)
		return p.get("category", "") == _play_cat
	)
	for p in pool:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(196, 98)
		card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		var top_r := HBoxContainer.new()
		top_r.add_child(ThemeFactory.make_label(p["name"].to_upper(), 12, Color.WHITE))
		var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top_r.add_child(sp)
		top_r.add_child(ThemeFactory.make_label(p["shortTag"], 10, ThemeFactory.C_WARNING_TEXT if p["shortTag"] == "RUN" else ThemeFactory.C_ACCENT_TEXT))
		v.add_child(top_r)

		# Vector Route Chalkboard Canvas
		var diag := _PlayDiagramDraw.new()
		diag.play_def = p
		diag.custom_minimum_size = Vector2(180, 62)
		diag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(diag)
		card.add_child(v)

		var hit := Button.new()
		hit.flat = true
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.pressed.connect(func(): sim.select_play(p, true))
		card.add_child(hit)
		_play_grid.add_child(card)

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
	_presnap_bar.visible = (p == "preSnap")
	_qb_bar.visible = (p == "liveQB")
	_runner_bar.visible = (p == "liveRunner")
	_stick_base.visible = (p in ["liveQB", "liveRunner"])
	_kick_overlay.visible = (p == "kickingWedge")
	_playover_panel.visible = (p == "playOver")
	if p == "playOver":
		_playover_title.text = sim.play_over_msg.to_upper()
		_playover_sub.text = "%s & %d · %d YD" % [_dn(sim.down), sim.ytg, sim.ball_yardline]
	if p not in ["liveQB", "preSnap"]:
		for k in _rec_buttons.keys():
			_rec_buttons[k]["box"].visible = false

func _on_receivers_projected(map: Dictionary) -> void:
	var vs := get_viewport_rect().size
	for role in _rec_buttons.keys():
		var entry: Dictionary = _rec_buttons[role]
		if map.has(role):
			var pt: Vector2 = map[role]
			entry["box"].visible = true
			entry["box"].position = Vector2(clampf(pt.x - 18, 20, vs.x - 60), clampf(pt.y - 24, 52, vs.y - 90))
		else:
			entry["box"].visible = false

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

func _dn(d: int) -> String:
	return "1st" if d == 1 else ("2nd" if d == 2 else ("3rd" if d == 3 else "4th"))

class _PlayDiagramDraw extends Control:
	var play_def: Dictionary = {}
	func _draw() -> void:
		var w := size.x; var h := size.y
		var los_y := h * 0.65
		draw_line(Vector2(6, los_y), Vector2(w - 6, los_y), Color(1, 1, 1, 0.25), 1.0)
		for ox in [-18, -9, 9, 18]:
			draw_circle(Vector2(w * 0.5 + ox, los_y + 5), 2.2, Color.WHITE)
		draw_rect(Rect2(w * 0.5 - 2.5, los_y + 2.5, 5, 5), Color.WHITE)
		var routes: Dictionary = play_def.get("routes", {})
		for role in routes.keys():
			var pts: Array = routes[role]
			if pts.is_empty(): continue
			var sx := w * (0.16 if role == "WR1" else (0.84 if role == "WR2" else (0.67 if role == "TE" else 0.46)))
			var sy := los_y + (13.0 if role == "HB" else 4.0)
			var cur := Vector2(sx, sy)
			var col := ThemeFactory.C_DANGER_TEXT if role == play_def.get("primaryTarget", "") else ThemeFactory.C_WARNING_TEXT
			for pt in pts:
				var nxt := Vector2(clampf(sx + float(pt[0]) * 3.0, 6, w - 6), clampf(sy - float(pt[1]) * 2.1, 4, h - 4))
				draw_line(cur, nxt, col, 2.2, true)
				cur = nxt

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
