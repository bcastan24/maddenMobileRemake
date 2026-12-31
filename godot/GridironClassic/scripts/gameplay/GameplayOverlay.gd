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
var _objective: PanelContainer
var _usr_crest: TextureRect
var _cpu_crest: TextureRect

var _touchdown_strip: PanelContainer
var _banner_panel: PanelContainer
var _banner_lbl: Label

var _playcall_modal: PanelContainer
const Playbook := preload("res://scripts/gameplay/Playbook.gd")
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

var _presnap_bar: Control
var _down_marker: Control
var _skill_report: PanelContainer
var _skill_stat: Label
var _rating_meter: ProgressBar
var _flip_button: Button
var _book_button: Button
var _play_art: Button
var _qb_bar: HBoxContainer
var _runner_bar: Control
var _scramble_bar: Control
var _scramble_button: Button
var _slide_button: Button
var _def_bar: Control
var _stick_base: Control
var _stick_knob: PanelContainer
var _banner_timer: Timer
var _stick_zone: Control
var _stick_home: Rect2 # Resting place, relative to the lower-left corner.
var _stick_center := Vector2.ZERO
var _stick_touch := -1 # Finger that owns the stick, or -1.
var _switch_button: Button

var _name_layer: Control
var _name_pool: Array = []
var _rec_buttons: Dictionary = {}
var _rec_layer: Control

var _kick_overlay: VBoxContainer
var _kick_wedge: Control
var _aim_dragging := false
var _playover_panel: PanelContainer
var _playover_title: Label
var _playover_sub: Label
var _playover_next: Button
var _playover_two: Button
var _timeout_button: Button
var _presnap_timeout: Button
var _usr_pips: HBoxContainer
var _cpu_pips: HBoxContainer
var _dive_button: Button
var _shed_button: Button
var _shed_meter: _ShedMeter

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

func _situation() -> String:
	if sim.conversion!="": return {"choice":"CONVERSION","kick":"EXTRA POINT","two":"TWO-POINT TRY"}[sim.conversion]
	var goal: bool = sim.ball_yardline+sim.ytg>=100
	return "%s & %s · %d YD" % [_ord(sim.down),"GOAL" if goal else str(sim.ytg),sim.ball_yardline]

func set_playcall_mode(mode_name: String, sub_category: String = "") -> void:
	_play_tab = mode_name
	_sub_cat = sub_category
	_refresh_playcall_ui()

func _ready() -> void:
	if sim == null:
		var field := get_parent().get_parent() as Node3D
		if field and field.has_method("configure_match"):
			if field.user_team.is_empty(): field.configure_match({})
			bind_match(field, {})
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_banner_timer = Timer.new()
	_banner_timer.one_shot = true
	_banner_timer.timeout.connect(func(): _banner_panel.hide(); _skill_report.hide())
	add_child(_banner_timer)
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
	_qtr_lbl.text = _ord(sim.quarter) + (" · DEF" if sim.is_defense_turn else "")
	_clock_lbl.text = "%02d:%02d" % [int(sim.clock_sec / 60), sim.clock_sec % 60]
	_dn_lbl.text = _situation()
	_playclock_lbl.text = ":%02d" % ceili(sim.play_clock) if sim.phase in ["playbook","huddleBreak","preSnap"] or sim.phase=="playOver" and sim.clock_running else "--"
	for side in 2:
		var pips: Array = (_cpu_pips if side else _usr_pips).get_children()
		for i in pips.size(): pips[i].modulate.a = 1.0 if i<sim.timeouts[side] else .18
	var may_stop: bool = sim.can_call_timeout()
	# With the clock already stopped the button stays out of the way; the pause menu still has it.
	_timeout_button.visible = may_stop and (sim.clock_running or sim._clock_hold>0)
	_timeout_button.text = "TIMEOUT (%d)" % sim.timeouts[0]
	_presnap_timeout.visible = may_stop and sim.phase=="preSnap" and (sim.clock_running or sim._clock_hold>0)
	_presnap_timeout.text = "TIMEOUT (%d)" % sim.timeouts[0]
	_refresh_shed()
	if _down_marker.visible: _down_marker.queue_redraw()
	if sim.mode_kind == "liveEvent":
		_drill_lbl.visible = true
		_drill_lbl.text = sim.objective_text()
		_objective.visible = sim.phase in ["playbook","huddleBreak","preSnap","kickingWedge","playOver"]
		_qtr_lbl.visible = not sim.one_on_one()
		_clock_lbl.visible = not sim.one_on_one()
		if sim.one_on_one(): _dn_lbl.text = "TRY %d OF %d" % [sim.drill_attempt,sim.drill_max]
	else:
		_objective.visible = false
	if is_instance_valid(_pc_dnd_lbl):
		_pc_dnd_lbl.text = "%s & %d" % [_ord(sim.down), sim.ytg]

func _build_hud() -> void:
	var safe := ThemeFactory.get_safe_margins(Vector2(1280, 720))

	# Floating Player Last-Name Tags Layer (S22 bold crisp names)
	_name_layer = Control.new()
	_name_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_layer)
	for _i in range(6):
		var nl := ThemeFactory.make_label("", 18, Color.WHITE, false, true)
		nl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
		nl.add_theme_constant_override("outline_size", 3)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.visible = false
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_layer.add_child(nl)
		_name_pool.append(nl)

	# The whole left side steers. This sits below the buttons, so they win where they overlap.
	_stick_zone = Control.new()
	_stick_zone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stick_zone.anchor_right = .46
	_stick_zone.offset_top = safe["top"]+66
	_stick_zone.gui_input.connect(_on_stick_input.bind(_stick_zone))
	add_child(_stick_zone)

	# Projected Receiver Glossy Translucent Glass Circles Layer (S22 fidelity)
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
		btn.custom_minimum_size = Vector2(72, 72)
		btn.size = btn.custom_minimum_size
		var sb_closed := ThemeFactory.make_flat(Color(0.04, 0.05, 0.08, 0.46), col, 2, 36)
		var sb_open := ThemeFactory.make_flat(Color(0.02, 0.02, 0.04, 0.96), col, 3, 36)
		btn.add_theme_stylebox_override("normal", sb_closed)
		btn.add_theme_stylebox_override("hover", sb_open)
		btn.add_theme_stylebox_override("pressed", sb_open)
		btn.add_theme_color_override("font_color", col)
		btn.add_theme_font_override("font", ThemeFactory.font_display)
		btn.add_theme_font_size_override("font_size", 40)
		var drag_start := {"pos": Vector2.ZERO}
		btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton or ev is InputEventScreenTouch:
				if ev.pressed:
					drag_start.time = Time.get_ticks_msec()
					drag_start["pos"] = ev.global_position if ev is InputEventMouseButton else btn.get_global_transform_with_canvas() * ev.position
				elif sim.phase == "liveQB":
					var end: Vector2 = ev.global_position if ev is InputEventMouseButton else btn.get_global_transform_with_canvas() * ev.position
					var d: Vector2 = end - drag_start["pos"]
					sim.throw_pass(role,Time.get_ticks_msec()-int(drag_start.get("time",0))<180,d)
		)
		_rec_layer.add_child(btn)
		_rec_buttons[role] = {"btn": btn, "sb_closed": sb_closed, "sb_open": sb_open}

	# Top S22 Broadcast Scoreboard Bar (Safe-Area inset!)
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = safe["left"]; top_bar.offset_right = -safe["right"]
	top_bar.offset_top = safe["top"] + 4; top_bar.offset_bottom = safe["top"] + 62
	top_bar.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_top_hud.png", 6))
	add_child(top_bar)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	top_bar.add_child(top)

	var brand := ThemeFactory.make_label("GRIDIRON 16", 24, Color("#E2E8F0"), true, true)
	brand.custom_minimum_size.x = 186
	top.add_child(brand)

	_usr_crest = TextureRect.new()
	_usr_crest.custom_minimum_size = Vector2(68, 44)
	_usr_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_usr_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crest_panel(top, _usr_crest, sim.user_team if sim else {})
	_usr_abbr_lbl = ThemeFactory.make_label("USR", 15, Color.WHITE, true, true)
	_usr_score_lbl = ThemeFactory.make_label("0", 26, Color.WHITE, true, true)
	top.add_child(_usr_abbr_lbl); top.add_child(_usr_score_lbl)
	_usr_pips = _make_timeout_pips()
	top.add_child(_usr_pips)

	top.add_child(ThemeFactory.make_label("|", 14, ThemeFactory.C_BORDER))

	_cpu_crest = TextureRect.new()
	_cpu_crest.custom_minimum_size = Vector2(68, 44)
	_cpu_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cpu_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crest_panel(top, _cpu_crest, sim.cpu_team if sim else {})
	_cpu_abbr_lbl = ThemeFactory.make_label("CPU", 15, Color.WHITE, true, true)
	_cpu_score_lbl = ThemeFactory.make_label("0", 26, Color.WHITE, true, true)
	top.add_child(_cpu_abbr_lbl); top.add_child(_cpu_score_lbl)
	_cpu_pips = _make_timeout_pips()
	top.add_child(_cpu_pips)

	var spacer := Control.new(); spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL; spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	# The event's goal sits on its own strip so it is always clear what counts.
	_objective = PanelContainer.new()
	_objective.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_objective.offset_top = safe["top"] + 60
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective.visible = false
	_objective.z_index = 5
	_objective.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0b0d12ee"), ThemeFactory.C_MODE_EVENTS, 2, 3))
	_drill_lbl = ThemeFactory.make_label("", 22, Color.WHITE, true, true)
	_objective.add_child(_drill_lbl)
	add_child(_objective)

	_qtr_lbl = ThemeFactory.make_label("1st", 19, Color.WHITE, true, true)
	_clock_lbl = ThemeFactory.make_label("01:30", 23, ThemeFactory.C_WARNING_TEXT, true, true)
	_dn_lbl = ThemeFactory.make_label("1st & 10 · 25 YD", 18, Color.WHITE, true, true)
	_playclock_lbl = ThemeFactory.make_label(":25", 14, ThemeFactory.C_DANGER_TEXT, true, true)
	for n in [_qtr_lbl, _clock_lbl, _dn_lbl, _playclock_lbl]:
		top.add_child(n)

	var pause_b := ThemeFactory.make_button("||", "light", 14)
	pause_b.custom_minimum_size = Vector2(38, 30)
	pause_b.pressed.connect(func(): sim.paused = true; _refresh_pause(); _pause_modal.visible = true)
	top.add_child(pause_b)

	# Action Popup Banner (TOUCHDOWN! / SACKED! / CATCH!)
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -140; _banner_panel.offset_right = 140; _banner_panel.offset_top = safe["top"] + 54; _banner_panel.offset_bottom = safe["top"] + 94
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_lbl = ThemeFactory.make_label("TOUCHDOWN!", 22, Color.BLACK, true, false)
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_panel.add_child(_banner_lbl)
	add_child(_banner_panel)
	_touchdown_strip = PanelContainer.new()
	_touchdown_strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_touchdown_strip.offset_top = safe["top"]
	_touchdown_strip.offset_bottom = safe["top"]+68
	_touchdown_strip.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#0b2039"),Color("#728baa"),2,0))
	var td := ThemeFactory.make_label("T  O  U  C  H  D  O  W  N",34,Color.WHITE,true)
	td.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_touchdown_strip.add_child(td)
	_touchdown_strip.hide()
	add_child(_touchdown_strip)

	# Left Translucent Dark-Glass Analog Stick (S22 fidelity + iOS Safe-Area inset!)
	_stick_base = Control.new()
	_stick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	var sl: float = float(safe["left"]) + 65.0
	var sb: float = float(safe["bottom"]) + 52.0
	_stick_base.offset_left = sl; _stick_base.offset_top = -(sb + 172.0)
	_stick_base.offset_right = sl + 172.0; _stick_base.offset_bottom = -sb
	_stick_home = Rect2(sl,-(sb+172.0),172,172)
	var stick_bg := Panel.new()
	stick_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stick_bg.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.02, 0.03, 0.05, 0.42), Color(1, 1, 1, 0.38), 2, 86))
	stick_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.add_child(stick_bg)
	_stick_knob = PanelContainer.new()
	_stick_knob.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.09, 0.12, 0.92), Color(0.85, 0.88, 0.92, 0.88), 2, 50))
	_stick_knob.size = Vector2(100, 100)
	_stick_knob.position = Vector2(36, 36)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.add_child(_stick_knob)
	_stick_base.gui_input.connect(_on_stick_input.bind(_stick_base))
	add_child(_stick_base)

	var sr: float = float(safe["right"]) + 16.0
	_presnap_bar = Control.new()
	_presnap_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_presnap_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_presnap_bar)
	_down_marker = _DownMarker.new()
	_down_marker.field = sim
	_down_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_down_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_presnap_bar.add_child(_down_marker)
	_play_art = _round_action(_presnap_bar,"X O\nO X",sr+52,sb+136,106)
	_play_art.tooltip_text = "Show or hide play routes"
	_play_art.pressed.connect(func(): sim._route_group.visible = not sim._route_group.visible)
	var snap := _round_action(_presnap_bar,"SNAP",sr+175,sb,130)
	_on_touch(snap,func(): sim.snap_ball())
	# Clear of SNAP and the play-art toggle, which share this corner before the snap.
	_switch_button = _round_action(_presnap_bar,"SWITCH",sr+175,sb+142,108)
	_on_touch(_switch_button,func(): sim.switch_defender())
	var book := ThemeFactory.make_button("PLAYBOOK","metallic",15)
	book.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	book.offset_left = -sr-147
	book.offset_right = -sr-8
	book.offset_top = -sb-67
	book.offset_bottom = -sb-15
	book.pressed.connect(func(): sim.next_play())
	_presnap_bar.add_child(book)
	var flip := ThemeFactory.make_button("FLIP","metallic",15)
	_flip_button = flip
	_book_button = book
	flip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	flip.offset_left = -sr-147
	flip.offset_right = -sr-8
	flip.offset_top = -sb-127
	flip.offset_bottom = -sb-75
	flip.pressed.connect(func(): sim.flip_play())
	_presnap_bar.add_child(flip)
	_presnap_timeout = ThemeFactory.make_button("TIMEOUT","metallic",15)
	_presnap_timeout.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_presnap_timeout.offset_left = -sr-460
	_presnap_timeout.offset_right = -sr-322
	_presnap_timeout.offset_top = -sb-60
	_presnap_timeout.offset_bottom = -sb-8
	_presnap_timeout.visible = false
	_on_touch(_presnap_timeout,func(): sim.call_timeout())
	_presnap_bar.add_child(_presnap_timeout)
	_skill_report = PanelContainer.new()
	_skill_report.position = Vector2(safe["left"]+20,106)
	_skill_report.custom_minimum_size = Vector2(315,112)
	_skill_report.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#100e12e4"),Color("#99999c"),2,0))
	_skill_report.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_report.hide()
	add_child(_skill_report)
	_skill_stat = ThemeFactory.make_label("",23,Color.WHITE,true)
	var ratings := VBoxContainer.new()
	ratings.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_report.add_child(ratings)
	_skill_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ratings.add_child(_skill_stat)
	_rating_meter = ProgressBar.new()
	_rating_meter.show_percentage = false
	_rating_meter.custom_minimum_size.y = 10
	_rating_meter.add_theme_stylebox_override("background",ThemeFactory.make_flat(Color("#a22c27")))
	_rating_meter.add_theme_stylebox_override("fill",ThemeFactory.make_flat(Color("#7fce41")))
	ratings.add_child(_rating_meter)

	# Live QB Circular Throw Away Button (S22 dark glass round button)
	_qb_bar = HBoxContainer.new()
	_qb_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_qb_bar.offset_left = -(sr + 120.0); _qb_bar.offset_top = -(sb + 188.0); _qb_bar.offset_right = -sr; _qb_bar.offset_bottom = -(sb + 94.0)
	_qb_bar.alignment = BoxContainer.ALIGNMENT_END
	var ta_b := Button.new()
	ta_b.text = "THROW\nAWAY"
	ta_b.custom_minimum_size = Vector2(94, 94)
	ta_b.add_theme_stylebox_override("normal", ThemeFactory.make_flat(Color(0.05, 0.06, 0.09, 0.72), Color(1, 1, 1, 0.65), 2, 47))
	ta_b.add_theme_color_override("font_color", Color.WHITE)
	ta_b.add_theme_font_override("font", ThemeFactory.font_body)
	ta_b.add_theme_font_size_override("font_size", 16)
	_on_touch(ta_b,func(): sim.throw_ball_away())
	_qb_bar.add_child(ta_b)
	add_child(_qb_bar)

	_scramble_bar = Control.new()
	_scramble_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scramble_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_scramble_bar)
	_scramble_button = _round_action(_scramble_bar,"SCRAMBLE",sr+150,sb,138)
	_on_touch(_scramble_button,func(): sim.toggle_scramble())
	_slide_button = _round_action(_scramble_bar,"SLIDE",sr+8,sb+98,116)
	_on_touch(_slide_button,func(): sim.slide())
	sim.scramble_changed.connect(func(_on): _refresh_qb_controls())

	_runner_bar = Control.new()
	_runner_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_runner_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_runner_bar)
	var skill := _round_action(_runner_bar,"SKILL MOVE",sr+150,sb,138)
	skill.tooltip_text = "Tap to juke. Swipe up to truck, sideways to spin, down to stiff arm."
	var start := {"point":Vector2.ZERO}
	skill.gui_input.connect(func(event):
		if event is InputEventMouseButton or event is InputEventScreenTouch:
			if event.pressed:
				start.point = event.position
			elif sim.phase == "liveRunner":
				var swipe: Vector2 = event.position-start.point
				sim.trigger_skill_move("TRUCK" if swipe.y < -28 else ("STIFF ARM" if swipe.y>28 else ("SPIN" if absf(swipe.x)>28 else "JUKE"))))
	_def_bar = Control.new()
	_def_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_def_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_def_bar)
	var switch := _round_action(_def_bar,"SWITCH",sr+45,sb+145,108)
	_on_touch(switch,func(): sim.switch_defender())
	var dive := _round_action(_def_bar,"DIVE HIT",sr+150,sb,138)
	_on_touch(dive,func(): sim.defense_action("DIVE"))
	_dive_button = dive
	# Takes the place of DIVE HIT while a blocker has hold of him.
	_shed_button = _round_action(_def_bar,"SKILL MOVE",sr+150,sb,138)
	_shed_button.visible = false
	_on_touch(_shed_button,func(): sim.shed_block())
	_shed_meter = _ShedMeter.new()
	_shed_meter.field = sim
	_shed_meter.size = Vector2(270,124)
	_shed_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shed_meter.visible = false
	add_child(_shed_meter)
	sim.shed_graded.connect(func(timing,won): _shed_meter.grade(timing,won))
	var swat := _round_action(_def_bar,"SWAT",sr+30,sb,96)
	_on_touch(swat,func(): sim.defense_action("SWAT"))

# Button.pressed only follows the first finger down, which is usually on the stick.
func _on_touch(b: Button, action: Callable) -> void:
	b.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch and ev.pressed: action.call())

func _round_action(parent: Control, title: String, right: float, bottom: float, diameter: float) -> Button:
	var b := Button.new()
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = -right-diameter
	b.offset_right = -right
	b.offset_top = -bottom-diameter
	b.offset_bottom = -bottom
	b.text = title
	var normal := ThemeFactory.make_flat(Color(.04,.035,.04,.77),Color(.88,.88,.9,.82),2,int(diameter/2))
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",normal)
	b.add_theme_stylebox_override("pressed",ThemeFactory.make_flat(Color("#303c45"), Color.WHITE,3,int(diameter/2)))
	b.add_theme_font_override("font",ThemeFactory.font_display)
	b.add_theme_font_size_override("font_size",22)
	if title in ["SKILL MOVE","DIVE HIT","SWITCH","SCRAMBLE","SLIDE"]:
		b.text = ""
		var symbol := _ActionIcon.new()
		symbol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		symbol.caption = title
		symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(symbol)
	parent.add_child(b)
	return b

func _crest_panel(top: HBoxContainer, crest: TextureRect, team: Dictionary) -> void:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color(team.get("primaryHex","#13275b")),Color("#080709"),3,0))
	plate.add_child(crest)
	top.add_child(plate)

func _make_timeout_pips() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	for _i in range(3):
		var p := Panel.new()
		p.custom_minimum_size = Vector2(5, 16)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color.WHITE, Color.TRANSPARENT, 0, 1))
		hb.add_child(p)
	return hb

func _stick_curve(offset: Vector2) -> Vector2:
	return offset.normalized()*clampf((offset.length()/56.0-.10)/.65,0,1)

func _on_stick_input(ev: InputEvent, source: Control) -> void:
	# Touch only: the emulated mouse belongs to whichever finger landed first.
	if ev is InputEventScreenTouch:
		if ev.pressed and _stick_touch == -1:
			_stick_touch = ev.index
			var at: Vector2 = source.get_global_transform()*ev.position
			_stick_center = _stick_base.get_global_rect().get_center()
			if at.distance_to(_stick_center) > 86.0:
				_stick_center = at
				_stick_base.global_position = at-_stick_base.size*.5
			_steer(at)
		elif not ev.pressed and ev.index == _stick_touch:
			_release_stick()
	elif ev is InputEventScreenDrag and ev.index == _stick_touch:
		_steer(source.get_global_transform()*ev.position)

func _steer(at: Vector2) -> void:
	var offset := (at-_stick_center).limit_length(56.0)
	_stick_knob.position = Vector2(36,36)+offset
	sim.stick_vec = _stick_curve(offset)

func _release_stick() -> void:
	_stick_touch = -1
	_stick_base.offset_left = _stick_home.position.x
	_stick_base.offset_top = _stick_home.position.y
	_stick_base.offset_right = _stick_home.end.x
	_stick_base.offset_bottom = _stick_home.end.y
	_stick_knob.position = Vector2(36,36)
	if sim: sim.stick_vec = Vector2.ZERO

# --- S21 / S21b AUTHENTIC PLAYCALL MODAL ---
func _build_playcall_modal() -> void:
	_playcall_modal = PanelContainer.new()
	_playcall_modal.set_anchors_preset(Control.PRESET_CENTER)
	_playcall_modal.offset_left = -448; _playcall_modal.offset_right = 448
	_playcall_modal.offset_top = -273; _playcall_modal.offset_bottom = 315
	_playcall_modal.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	add_child(_playcall_modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_playcall_modal.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	_pc_back_btn = ThemeFactory.make_button("<<", "light", 14)
	_pc_back_btn.custom_minimum_size = Vector2(36, 30)
	_pc_back_btn.pressed.connect(func(): _sub_cat = ""; _refresh_playcall_ui())
	hdr.add_child(_pc_back_btn)

	_pc_title_lbl = ThemeFactory.make_label("PLAYCALL", 32, ThemeFactory.C_ON_MODAL, true)
	hdr.add_child(_pc_title_lbl)

	var sp1 := Control.new(); sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp1)

	for tb in ["Suggested", "Play Type", "Formation"]:
		var b := ThemeFactory.make_button(tb, "light", 12)
		b.custom_minimum_size = Vector2(116, 42)
		b.add_theme_font_size_override("font_size", 16)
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

	_pc_help_lbl = ThemeFactory.make_label("Red = Primary route | Yellow = Secondary routes | White = O-Line/RB | Toggle FLIP to mirror formation.", 11, ThemeFactory.C_ACCENT)
	_pc_help_lbl.visible = false
	vbox.add_child(_pc_help_lbl)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 272)
	scroll.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#100e12"), Color.BLACK, 4, 0))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pc_grid = GridContainer.new()
	_pc_grid.columns = 3
	_pc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pc_grid.add_theme_constant_override("h_separation", 8)
	_pc_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_pc_grid)
	vbox.add_child(scroll)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	var dnd_box := PanelContainer.new()
	dnd_box.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#E2E8F0"), ThemeFactory.C_BORDER_INPUT, 1, 2))
	_pc_dnd_lbl = ThemeFactory.make_label("1st & 10", 12, ThemeFactory.C_ON_MODAL, true)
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
	_pc_pers_lbl = ThemeFactory.make_label("OFFENSE PERSONNEL  |  1 RB  1 TE  3 WR", 11, ThemeFactory.C_WARNING_TEXT, true)
	pers_box.add_child(_pc_pers_lbl)
	foot.add_child(pers_box)
	vbox.add_child(foot)

	_refresh_playcall_ui()

func _refresh_playcall_ui() -> void:
	var on_def: bool = (sim != null) and sim.is_defense_turn
	_pc_back_btn.visible = not _sub_cat.is_empty()
	_pc_title_lbl.text = (_sub_cat.to_upper() if not _sub_cat.is_empty() else ("DEFENSE PLAYCALL" if on_def else "PLAYCALL"))
	_pc_pers_lbl.text = "%s  |  %s" % (["PERSONNEL",Playbook.personnel(_sub_cat)] if _play_tab=="Formation" and _sub_cat!="" else ["DEFENSE","PICK A FORMATION"]) if on_def else "OFFENSE PERSONNEL  |  1 RB  1 TE  3 WR"
	_pc_flip_chk.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_WARNING if _flip_pending else ThemeFactory.C_ON_MODAL, ThemeFactory.C_BORDER_INPUT, 1, 2))

	for tb in _pc_tab_btns.keys():
		var b: Button = _pc_tab_btns[tb]
		var act: bool = (str(tb) == _play_tab)
		b.add_theme_stylebox_override("normal", ThemeFactory.make_flat(Color("#edeaec"), ThemeFactory.C_BORDER_INPUT, 1, 0))
		b.visible = _sub_cat.is_empty()
		b.add_theme_color_override("font_color", ThemeFactory.C_ON_MODAL if act else Color("#89858a"))

	for c in _pc_grid.get_children():
		c.queue_free()

	var side_plays: Array = sim.callable_plays() if sim else []

	if _play_tab == "Play Type" and _sub_cat.is_empty():
		if on_def:
			var due := "Run Stop" if sim.ytg<=2 else ("Zone" if sim.ytg>=8 else "Man")
			for f in ["Man", "Zone", "Blitz", "Run Stop"]:
				var cnt := side_plays.filter(func(p): return p.get("callType", "") == f).size()
				if cnt > 0: _add_category_stencil_card(f, "%d PLAYS" % cnt, f == due, true)
			return
		var rec_cat := "Run" if (sim and sim.ytg <= 4) else ("Long Pass" if (sim and sim.down >= 3 and sim.ytg >= 8) else "Short Pass")
		for cat in ["Run", "Short Pass", "Long Pass", "Play Action", "Special Teams"]:
			var cnt := side_plays.filter(func(p): return p.get("category", "") == cat).size()
			if cnt > 0: _add_category_stencil_card(cat, "%d PLAYS" % cnt, cat == rec_cat, false)
		return

	if _play_tab == "Formation" and _sub_cat.is_empty():
		var seen_forms: Dictionary = {}
		for p in side_plays:
			var f: String = p.get("formation", "Singleback")
			seen_forms[f] = int(seen_forms.get(f, 0)) + 1
		if on_def:
			for f in Playbook.FRONTS:
				if seen_forms.has(f): _add_front_card(f,int(seen_forms[f]))
			return
		for f in seen_forms.keys():
			_add_category_stencil_card(f, "%d PLAYS" % int(seen_forms[f]), f == seen_forms.keys()[0], true)
		return

	var pool := side_plays.filter(func(p):
		if _play_tab == "Suggested": return p.get("isSuggested", false)
		if _play_tab == "Play Type": return p.get("callType" if on_def else "category", "") == _sub_cat
		return p.get("formation", "") == _sub_cat
	)
	for p in pool:
		_add_play_diagram_card(p)

func _add_category_stencil_card(title: String, count_txt: String, suggested: bool, is_form: bool) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(250, 190)
	card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0A0C10"), ThemeFactory.C_WARNING if suggested else ThemeFactory.C_BORDER, 2 if suggested else 1, 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var pose := _PlaySilhouette.new()
	pose.category = title
	pose.recommended = suggested
	pose.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pose)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#302c33"), Color.TRANSPARENT, 0, 0))
	var bot := HBoxContainer.new()
	var name_label := ThemeFactory.make_label(title.to_upper(), 19, Color.WHITE, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot.add_child(name_label)
	bot.add_child(ThemeFactory.make_label(count_txt, 16, ThemeFactory.C_MUTED, true))
	bar.add_child(bot)
	v.add_child(bar)
	card.add_child(v)

	var hit := Button.new(); hit.flat = true; hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.pressed.connect(func():
		_sub_cat = title
		_refresh_playcall_ui()
	)
	card.add_child(hit)
	_pc_grid.add_child(card)

# A defensive front: the men where they really line up, and who they are.
func _add_front_card(form: String, count: int) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(250,190)
	card.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#0A0C10"),ThemeFactory.C_BORDER,1,2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",0)
	var diag := _PlayDiagramDraw.new()
	diag.play_def = {"formation":form}
	diag.close_up = true
	diag.is_def = true
	diag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(diag)
	for line in [[form.to_upper(),21,Color.WHITE,"%d PLAYS" % count],[Playbook.personnel(form),17,ThemeFactory.C_WARNING_TEXT,""]]:
		var row := HBoxContainer.new()
		var left := ThemeFactory.make_label(line[0],line[1],line[2],true)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(left)
		row.add_child(ThemeFactory.make_label(line[3],16,ThemeFactory.C_MUTED,true))
		v.add_child(row)
	card.add_child(v)
	var hit := Button.new()
	hit.flat = true
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.pressed.connect(func():
		_sub_cat = form
		_refresh_playcall_ui())
	card.add_child(hit)
	_pc_grid.add_child(card)

func _add_play_diagram_card(p: Dictionary) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(250, 153)
	card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0A0C10"), ThemeFactory.C_BORDER, 1, 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)

	var diag := _PlayDiagramDraw.new()
	diag.play_def = p
	diag.flipped = _flip_pending
	diag.is_def = (p.get("category", "") == "Defense")
	diag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diag.custom_minimum_size = Vector2(228, 94)
	diag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(diag)

	# Clean S21 Bottom Row: PLAY NAME (left) | PASS / RUN / DEF / BLITZ (right)
	var bot_r := HBoxContainer.new()
	bot_r.add_child(ThemeFactory.make_label(p["name"].to_upper(), 17, Color.WHITE, false, true))
	if diag.is_def:
		# Say which front it comes from, so calls can be told apart by formation.
		var front := ThemeFactory.make_label(p.formation.to_upper(),14,ThemeFactory.C_WARNING_TEXT,true)
		front.position = Vector2(8,4)
		diag.add_child(front)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bot_r.add_child(sp)
	var stag: String = p.get("shortTag", "PASS")
	var tag_col := ThemeFactory.C_DANGER_TEXT if stag == "BLITZ" else (ThemeFactory.C_SUCCESS_TEXT if stag == "RUN" else ThemeFactory.C_ACCENT_TEXT)
	bot_r.add_child(ThemeFactory.make_label(stag, 16, tag_col, false, true))
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#2d292d"),Color.TRANSPARENT,0,0))
	strip.add_child(bot_r)
	v.add_child(strip)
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
	_kick_overlay.offset_top = -585; _kick_overlay.offset_bottom = -64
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
	_kick_wedge.custom_minimum_size = Vector2(656, 438)
	_kick_wedge.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton or ev is InputEventScreenTouch:
			_aim_dragging = ev.pressed
			if not ev.pressed and sim.kick_power_fill > 0.2:
				sim.perform_swipe_kick(sim.kick_power_fill)
		elif (ev is InputEventMouseMotion or ev is InputEventScreenDrag) and _aim_dragging:
			if ev.relative.length() > 0.15:
				sim.kick_aim_deg = clampf(sim.kick_aim_deg + ev.relative.x * 0.25, -26.0, 26.0)
				if ev.relative.y < 0.0:
					sim.kick_power_fill = clampf(sim.kick_power_fill + (-ev.relative.y) / 225.0, 0.0, 1.0)
				_kick_wedge.queue_redraw()
	)
	for btn in [al,ar]:
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.custom_minimum_size = Vector2(174,64)
		btn.add_theme_font_size_override("font_size",18)
		btn.add_theme_stylebox_override("normal",ThemeFactory.make_flat(Color(.12,.045,.04,.66),Color.WHITE,1,0))
	row.add_child(al); row.add_child(_kick_wedge); row.add_child(ar)
	_kick_overlay.add_child(row)
	var hint := ThemeFactory.make_label("DRAG SIDEWAYS TO AIM · SWIPE UP ON WEDGE TO KICK", 12, ThemeFactory.C_WARNING_TEXT, false, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kick_overlay.add_child(hint)
	add_child(_kick_overlay)

func _build_playover_modal() -> void:
	_playover_panel = PanelContainer.new()
	_playover_panel.set_anchors_preset(Control.PRESET_CENTER)
	_playover_panel.offset_left = -290; _playover_panel.offset_right = 290; _playover_panel.offset_top = -70; _playover_panel.offset_bottom = 70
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
	_playover_next = nb
	_playover_two = ThemeFactory.make_button("GO FOR TWO","primary",15)
	_playover_two.pressed.connect(func(): sim.choose_conversion("two"))
	_timeout_button = ThemeFactory.make_button("TIMEOUT","metallic",15)
	_timeout_button.pressed.connect(func(): sim.call_timeout())
	var choices := HBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.add_theme_constant_override("separation",12)
	for b in [nb,_playover_two,_timeout_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choices.add_child(b)
	v.add_child(_playover_title); v.add_child(_playover_sub); v.add_child(choices)
	_playover_panel.add_child(v)
	add_child(_playover_panel)

var _pause_teams := []
var _pause_state: Label
var _pause_timeout: Button
var _pause_note: Label

func _build_pause_modal() -> void:
	_pause_modal = PanelContainer.new()
	_pause_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_modal.visible = false
	_pause_modal.z_index = 20
	_pause_modal.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color(0,0,0,.72)))
	var center := CenterContainer.new()
	_pause_modal.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820,0)
	var sb := ThemeFactory.make_flat(Color("#14161c"),ThemeFactory.C_BORDER,2,6)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel",sb)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",14)
	panel.add_child(v)
	var title := ThemeFactory.make_label("GAME PAUSED",34,Color.WHITE,true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	# Score, situation and the timeouts each side has left.
	var board := HBoxContainer.new()
	board.add_theme_constant_override("separation",14)
	v.add_child(board)
	_pause_state = ThemeFactory.make_label("",23,ThemeFactory.C_WARNING_TEXT,true)
	_pause_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_state.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in 2:
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(270,0)
		box.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#0b0c10"),ThemeFactory.C_BORDER,1,4))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation",4)
		box.add_child(col)
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation",14)
		var logo := TextureRect.new()
		logo.custom_minimum_size = Vector2(72,72)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var score := ThemeFactory.make_label("0",52,Color.WHITE,true,true)
		line.add_child(logo)
		line.add_child(score)
		col.add_child(line)
		var pips := HBoxContainer.new()
		pips.alignment = BoxContainer.ALIGNMENT_CENTER
		pips.add_theme_constant_override("separation",6)
		for i in 3:
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(46,12)
			pip.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#ffd84a"),Color.TRANSPARENT,0,3))
			pips.add_child(pip)
		col.add_child(pips)
		var left := ThemeFactory.make_label("",19,Color.WHITE,true)
		left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(left)
		_pause_teams.append({"logo":logo,"score":score,"pips":pips,"left":left})
		board.add_child(box)
		if side==0: board.add_child(_pause_state)

	var button := func(text: String, look: String, action: Callable) -> Button:
		var b := ThemeFactory.make_button(text,look,25)
		b.custom_minimum_size = Vector2(0,78)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(action)
		return b
	var resume := func(): _pause_modal.visible = false; sim.paused = false
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",14)
	top.add_child(button.call("RESUME","success",resume))
	_pause_timeout = button.call("CALL TIMEOUT","primary",func():
		sim.call_timeout()
		_refresh_pause())
	top.add_child(_pause_timeout)
	v.add_child(top)
	_pause_note = ThemeFactory.make_label("",17,ThemeFactory.C_MUTED,true)
	_pause_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_pause_note)
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation",14)
	if context.get("kind")=="season":
		out.add_child(button.call("SAVE & EXIT","metallic",func():
			var sg: Dictionary = context["game"].duplicate(true)
			sg.merge(sim.snapshot(),true)
			GameStore.save_season_progress(sg)
			exit_requested.emit()))
	out.add_child(button.call("QUIT TO HUB","danger",func(): exit_requested.emit()))
	v.add_child(out)
	add_child(_pause_modal)

func _refresh_pause() -> void:
	var clubs := [sim.user_team,sim.cpu_team]
	var points := [sim.user_score,sim.cpu_score]
	var timed: bool = sim._timed()
	for side in 2:
		var row: Dictionary = _pause_teams[side]
		row.logo.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % clubs[side].get("abbr","KC"))
		row.score.text = str(points[side])
		row.pips.visible = timed
		row.left.visible = timed
		row.left.text = "%d TIMEOUT%s LEFT" % [sim.timeouts[side],"" if sim.timeouts[side]==1 else "S"]
		for i in 3: row.pips.get_child(i).modulate.a = 1.0 if i<sim.timeouts[side] else .16
	var period := "OVERTIME" if sim.quarter>4 else "QUARTER %d" % sim.quarter
	_pause_state.text = ("%s\n%02d:%02d\n" % [period,sim.clock_sec/60,sim.clock_sec%60] if timed else "")+_situation()
	_pause_timeout.visible = timed
	_pause_note.visible = timed
	_pause_timeout.disabled = not sim.can_call_timeout()
	_pause_timeout.text = "CALL TIMEOUT (%d)" % sim.timeouts[0]
	if sim.timeouts[0]==0: _pause_note.text = "YOU ARE OUT OF TIMEOUTS"
	elif _pause_timeout.disabled: _pause_note.text = "TIMEOUTS CAN BE CALLED BETWEEN PLAYS"
	else: _pause_note.text = "THE CLOCK IS RUNNING" if sim.clock_running or sim._clock_hold>0 else "THE CLOCK IS ALREADY STOPPED"

# Everything the quarterback can press follows from two facts: the phase, and whether the
# scramble switch is on. Receiver buttons follow the same switch through the field's projection.
func _refresh_qb_controls() -> void:
	var passer: bool = sim.phase=="liveQB" and not sim.is_defense_turn
	_qb_bar.visible = passer and not sim.scrambling
	_scramble_button.visible = passer
	_slide_button.visible = sim.can_slide()
	var lit := ThemeFactory.make_flat(Color("#b7791f") if sim.scrambling else Color(.04,.035,.04,.77),Color("#ffe08a") if sim.scrambling else Color(.88,.88,.9,.82),4 if sim.scrambling else 2,69)
	for state in ["normal","hover","pressed"]: _scramble_button.add_theme_stylebox_override(state,lit)
	if sim.scrambling:
		for role in _rec_buttons: _rec_buttons[role].btn.visible = false

# The meter floats over the defender for as long as he is blocked, and long enough after a
# press for the grade to be read.
func _refresh_shed() -> void:
	var held: bool = sim.locked_up()
	_dive_button.visible = not held
	_shed_button.visible = held
	_shed_meter.held = held
	_shed_meter.visible = held or _shed_meter.reading()
	if not _shed_meter.visible: return
	var me: Dictionary = sim._my_defender()
	var above: Vector3 = sim._world_pos(me.x,me.y,2.7)
	if sim._cam.is_position_behind(above): return
	var at: Vector2 = sim._cam.unproject_position(above)-Vector2(135,124)
	var vs := get_viewport_rect().size
	_shed_meter.position = Vector2(clampf(at.x,20,vs.x-290),clampf(at.y,80,vs.y-240))
	_shed_meter.queue_redraw()

func _on_phase_changed(p: String) -> void:
	var on_def: bool = (sim != null and sim.is_defense_turn)
	_touchdown_strip.visible = p == "touchdown"
	if p in ["playbook", "preSnap", "gameEnded","touchdown"]:
		_banner_timer.stop()
		_banner_panel.hide()
	_playcall_modal.visible = (p == "playbook")
	if p == "playbook":
		_sub_cat = ""
		_refresh_playcall_ui()
	_presnap_bar.visible = (p == "preSnap")
	_flip_button.visible = sim.selected_play.get("id") != "play_fg" and not sim.one_on_one()
	_book_button.visible = sim._fixed_play().is_empty()
	_play_art.visible = p == "preSnap" and sim.selected_play.get("id") != "play_fg" and not sim.one_on_one()
	_stick_base.modulate.a = .64 if p == "preSnap" else 1.0
	if p != "liveRunner": _skill_report.hide()
	_refresh_qb_controls()
	_runner_bar.visible = (not on_def and p == "liveRunner")
	_def_bar.visible = (on_def and p in ["liveHandoff", "liveQB", "ballInAir", "liveRunner"])
	_switch_button.visible = on_def
	# Stay up through handoffs and passes so a held thumb is already steering the next runner.
	_stick_base.visible = p in ["huddleBreak","preSnap","liveHandoff","liveQB","ballInAir","liveRunner","returnFlight"]
	_stick_zone.visible = _stick_base.visible
	if not _stick_base.visible: _release_stick()
	_kick_overlay.visible = (p == "kickingWedge")
	_aim_dragging = false
	if _kick_overlay.visible: _kick_wedge.queue_redraw()
	_playover_panel.visible = (p == "playOver")
	if p == "playOver":
		_playover_title.text = sim.play_over_msg.to_upper()
		_playover_sub.text = "Try %d of %d" % [sim.drill_attempt,sim.drill_max] if sim.one_on_one() else (sim.play_over_sub if sim.play_over_sub!="" else _situation())
		_playover_next.text = "KICK EXTRA POINT" if sim.conversion=="choice" else "NEXT PLAY"
		_playover_two.visible = sim.conversion=="choice"
	if on_def or p not in ["liveQB", "preSnap"]:
		for k in _rec_buttons.keys():
			_rec_buttons[k]["btn"].visible = false

func _on_receivers_projected(map: Dictionary) -> void:
	var vs := get_viewport_rect().size
	var safe := ThemeFactory.get_safe_margins(vs)
	for role in _rec_buttons.keys():
		var entry: Dictionary = _rec_buttons[role]
		var btn: Button = entry["btn"]
		if map.has(role):
			var info = map[role]
			var pt: Vector2 = info["pos"] if info is Dictionary else info
			var is_open: bool = bool(info.get("open", false)) if info is Dictionary else false
			btn.visible = true
			btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if sim.phase == "preSnap" else Control.MOUSE_FILTER_STOP
			btn.position = Vector2(clampf(pt.x - 36, safe["left"] + 8, vs.x - safe["right"] - 80), clampf(pt.y - 68, safe["top"] + 62, vs.y - safe["bottom"] - 120))
			if sim.phase == "preSnap":
				btn.position.y = minf(btn.position.y, _play_art.global_position.y - 85.0)
			# Never on top of the quarterback's own buttons.
			if sim.phase=="liveQB":
				for own in [_scramble_button,_qb_bar]:
					var box: Rect2 = own.get_global_rect()
					if box.intersects(Rect2(btn.position,btn.size)): btn.position.y = box.position.y-btn.size.y-6
			btn.modulate.a = 1.0 if is_open or sim.phase == "preSnap" else 0.64
			btn.add_theme_stylebox_override("normal", entry["sb_open"] if is_open else entry["sb_closed"])
		else:
			btn.visible = false

func _on_player_names_projected(entries: Array) -> void:
	var vs := get_viewport_rect().size
	var show_names: bool = (sim != null) and (sim.phase in ["preSnap", "liveHandoff", "liveQB", "ballInAir", "liveRunner"])
	for i in range(_name_pool.size()):
		var lbl: Label = _name_pool[i]
		if show_names and i < entries.size():
			var e: Dictionary = entries[i]
			var pt: Vector2 = e["pos"]
			lbl.text = str(e.get("name", ""))
			lbl.visible = true
			lbl.position = Vector2(clampf(pt.x - 44, 16, vs.x - 100), clampf(pt.y + 4, 52, vs.y - 34))
			lbl.custom_minimum_size = Vector2(88, 18)
		else:
			lbl.visible = false

func _on_banner(txt: String, is_danger: bool) -> void:
	if sim.phase == "touchdown": return
	if txt in ["JUKE","SPIN","TRUCK","STIFF ARM"]:
		var carrier: Dictionary = sim._find_ball_carrier()
		var key: String = {"TRUCK":"TRK","JUKE":"JKM","SPIN":"SPM","STIFF ARM":"SFA"}[txt]
		var rating := int(carrier.ratings[key])
		_rating_meter.value = rating
		_skill_stat.text = "%s   /   %s\n%s   ·   %d %s" % [txt,sim._move_result,carrier.displayName,rating,key]
		_skill_report.show()
		_banner_timer.start(.9)
		return
	_skill_report.hide()
	_banner_lbl.text = txt
	_banner_lbl.add_theme_color_override("font_color", Color.WHITE if is_danger else Color.BLACK)
	_banner_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_DANGER if is_danger else ThemeFactory.C_WARNING, Color.WHITE, 2, 3))
	_banner_panel.visible = true
	_banner_timer.start(1.25)

func _on_game_ended(won: bool) -> void:
	_on_phase_changed("gameEnded")
	if _rewards_modal: return
	_rewards_modal = PanelContainer.new()
	_rewards_modal.set_anchors_preset(Control.PRESET_CENTER)
	_rewards_modal.offset_left = -456; _rewards_modal.offset_right = 456; _rewards_modal.offset_top = -242; _rewards_modal.offset_bottom = 258
	_rewards_modal.add_theme_stylebox_override("panel", ThemeFactory.make_9patch("res://assets/ui/chrome_modal_light.png", 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var hdr := HBoxContainer.new()
	hdr.add_child(ThemeFactory.make_label("MY GAME REWARDS", 34, ThemeFactory.C_ON_MODAL, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var tied: bool = sim.mode_kind=="season" and sim.user_score==sim.cpu_score
	var wl := ThemeFactory.make_label("TIE" if tied else "WIN" if won else "LOSS", 16, Color.WHITE, true)
	var wlp := PanelContainer.new()
	wlp.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SUCCESS if won else ThemeFactory.C_DANGER, Color.WHITE, 1, 2))
	wlp.add_child(wl)
	hdr.add_child(wlp)
	v.add_child(hdr)

	var board := PanelContainer.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#101012"), Color("#393339"), 3, 0))
	var results := VBoxContainer.new()
	results.alignment = BoxContainer.ALIGNMENT_CENTER
	results.add_theme_constant_override("separation", 14)
	board.add_child(results)
	v.add_child(board)
	if sim.mode_kind == "liveEvent":
		var ev: Dictionary = sim.event_def
		var first := not GameStore.completed_event_ids.has(ev.get("id", ""))
		var coins := int(ev.get("firstWinCoins" if first else "repeatCoins",0)) if won else 100
		var xp := int(ev.get("xpReward",0)) if won else 25
		if ev.get("isTutorial",false):
			coins = 2500
			xp = 150
		for entry in [["COINS", "coins", coins, ThemeFactory.C_WARNING_TEXT], ["XP", "xp", xp, ThemeFactory.C_SUCCESS_TEXT]]:
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			for label in [entry[0], str(GameStore.profile.get(entry[1],0)), "+", str(entry[2])]:
				var val := ThemeFactory.make_label(label, 30, entry[3], true)
				val.custom_minimum_size.x = 146
				val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				row.add_child(val)
			results.add_child(row)
	var ruler := TextureRect.new()
	ruler.texture = ThemeFactory.get_tex("res://assets/ui/yardage_ruler.png")
	ruler.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ruler.custom_minimum_size = Vector2(0, 26)
	results.add_child(ruler)
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 24)
	for team in [sim.user_team,sim.cpu_team]:
		if stats.get_child_count() > 0:
			stats.add_child(ThemeFactory.make_label("%d   VS   %d" % [sim.user_score,sim.cpu_score],36,Color.WHITE,true))
		var crest := TextureRect.new()
		crest.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % team["abbr"])
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest.custom_minimum_size = Vector2(100,82)
		stats.add_child(crest)
		stats.add_child(ThemeFactory.make_label(team["name"].to_upper(), 26, Color.WHITE, true))
	results.add_child(stats)
	var totals := ThemeFactory.make_label("PASS   %d YD           RUSH   %d YD" % [sim.drill_pass_yds,sim.drill_rush_yds],20,ThemeFactory.C_MUTED,true)
	totals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results.add_child(totals)
	for award in GameStore.take_awards():
		var earned := ThemeFactory.make_label("MILESTONE COMPLETE     "+award.to_upper(),22,ThemeFactory.C_SUCCESS_TEXT,true)
		earned.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		results.add_child(earned)
	var cb := ThemeFactory.make_button("CONTINUE", "light", 20)
	cb.custom_minimum_size.y = 58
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
				sg["userScore"] = sim.user_score; sg["cpuScore"] = sim.cpu_score; sg["quarter"] = sim.quarter
				GameStore.complete_season_game(sg, sim.drill_pass_yds, sim.drill_rush_yds)
			"lvl": GameStore.complete_lvl_drive(sim.user_score)
		exit_requested.emit()
	)
	v.add_child(cb)

	_rewards_modal.add_child(v)
	add_child(_rewards_modal)

func _ord(d: int) -> String:
	return "1st" if d == 1 else ("2nd" if d == 2 else ("3rd" if d == 3 else "4th"))

# Compact monochrome player artwork for play type and formation tiles.
class _PlaySilhouette extends Control:
	var category: String
	var recommended: bool
	func _draw() -> void:
		var pass_pose := category in ["Short Pass", "Long Pass", "Play Action"]
		var kick := category == "Special Teams"
		var ink := Color("#f2eff3")
		draw_set_transform(size * .5, 0, Vector2.ONE * minf(size.y/123.0, size.x/172.0))
		var hip := Vector2(-6,7)
		var neck := Vector2(6,-26)
		if kick or pass_pose: neck.x = -12
		var limbs := [
			[hip,Vector2(-28,27),Vector2(-51,41)],
			[hip,Vector2(22,14),Vector2(14,48)],
			[neck,Vector2(-24,-16),Vector2(-40,1)],
			[neck,Vector2(21,-6),Vector2(39,-24)]
		]
		if pass_pose:
			limbs[2] = [neck,Vector2(-38,-27),Vector2(-34,-51)]
			limbs[3] = [neck,Vector2(13,-22),Vector2(32,-31)]
			draw_set_transform(size*.5,0,Vector2.ONE * minf(size.y/123.0,size.x/172.0))
			if category == "Long Pass": draw_line(Vector2(-39,-52),Vector2(-27,-52),ink,10,true)
		if category == "Short Pass":
			limbs[2] = [neck,Vector2(-28,-21),Vector2(-7,-13)]
			limbs[3] = [neck,Vector2(14,-28),Vector2(55,-26)]
		if category == "Play Action":
			limbs[2] = [neck,Vector2(-28,-7),Vector2(-1,0)]
			limbs[3] = [neck,Vector2(12,-7),Vector2(30,4)]
		if kick:
			limbs[1] = [hip,Vector2(22,-4),Vector2(50,-25)]
			limbs[0] = [hip,Vector2(-10,28),Vector2(-7,51)]
		for i in limbs.size():
			var limb: Array = limbs[i]
			var width := 16.0 if i < 2 else 12.0
			draw_line(limb[0],limb[1],ink,width,true)
			draw_circle(limb[1],width*.49,ink)
			draw_line(limb[1],limb[2],ink,width*.73,true)
			draw_circle(limb[2],width*.37,ink)
			if i<2: draw_line(limb[2],limb[2]+Vector2(9,1),ink,7,true)
		draw_line(hip,neck,ink,29,true)
		draw_circle(hip,14,ink)
		draw_circle(neck,18,ink)
		draw_circle(neck+Vector2(6,-19),12,ink)
		draw_set_transform(Vector2.ZERO)
		if recommended:
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(72,0), Vector2(0,72)]),Color("#ffda36"))
			draw_set_transform(Vector2(10,52),-PI/4)
			draw_string(ThemeFactory.font_display,Vector2.ZERO,"SUGGESTED",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.BLACK)

class _PlayDiagramDraw extends Control:
	var play_def: Dictionary = {}
	var flipped: bool = false
	var is_def: bool = false
	var close_up := false # Just the men near the ball, larger, to compare fronts.
	func _draw() -> void:
		var w := size.x; var h := size.y
		var los_y := h * (0.72 if is_def else 0.66)
		draw_line(Vector2(6, los_y), Vector2(w - 6, los_y), Color(1, 1, 1, 0.32), 1.2)
		var wide := w/(22.0 if close_up else 44.0)
		var deep := 5.6 if close_up else 2.15
		var dot := 6.0 if close_up else 3.8
		var line_gap := wide*2.0 if close_up else 9.0
		for ox in [-2, -1, 1, 2]:
			draw_circle(Vector2(w * 0.5 + ox*line_gap, los_y + (8.0 if close_up else 5.0)), 4.0 if close_up else 2.3, Color.WHITE)
		draw_rect(Rect2(w * 0.5 - 2.6, los_y + 2.4, 5.2, 5.2), Color.WHITE)
		if not is_def:
			draw_circle(Vector2(w * 0.5, los_y + 14.0), 2.1, Color.WHITE)

		var flip_s := -1.0 if flipped else 1.0
		var routes: Dictionary = play_def.get("routes", {})
		for role in (Playbook.FRONT if is_def else Playbook.BASE):
			var pts: Array = routes.get(role,[])
			var at: Vector2 = Playbook.front_spot(play_def.get("formation",""),role) if is_def else Playbook.offense_spot(play_def.get("formation",""),role)
			var sx := w*.5+at.x*wide*flip_s
			var sy := los_y-at.y*deep+(-2.0 if is_def else 5.0)
			if close_up:
				# Corners split out wide sit at the edges, safeties along the top.
				sx = clampf(sx,dot+2,w-dot-2)
				sy = maxf(sy,dot+2)
			if is_def:
				# Linemen are squares, linebackers yellow, defensive backs blue.
				match Playbook.unit(play_def.get("formation",""),role):
					"DL": draw_rect(Rect2(sx-dot*.9,sy-dot*.9,dot*1.8,dot*1.8),Color("#ff7a5c"))
					"LB": draw_circle(Vector2(sx,sy),dot,Color("#ffd84a"))
					_: draw_circle(Vector2(sx,sy),dot,Color("#6cc7ff"))
			else: draw_circle(Vector2(sx, sy), 2.3, Color.WHITE)
			if pts.is_empty(): continue

			var cur := Vector2(sx, sy)
			var col: Color
			if is_def:
				col = Color("#EF4444") if float(pts[0][1]) < 0 else Color("#38BDF8")
			else:
				var is_pri: bool = (role == play_def.get("primaryTarget", ""))
				col = Color("#EF4444") if is_pri else (Color.WHITE if play_def.get("shortTag") == "RUN" else Color("#c6be48"))
			for pt in pts:
				var nxt := Vector2(clampf(sx + float(pt[0]) * wide * flip_s, 8, w - 8), clampf(los_y - float(pt[1]) * 2.15, 6, h - 6))
				draw_line(cur, nxt, col, 2.2, true)
				cur = nxt
			if pts.size() >= 1:
				var prev_pt := Vector2(sx, sy)
				if pts.size() >= 2:
					var pp = pts[pts.size() - 2]
					prev_pt = Vector2(clampf(sx + float(pp[0]) * wide * flip_s, 8, w - 8), clampf(los_y - float(pp[1]) * 2.15, 6, h - 6))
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
		var fan := PackedVector2Array([apex])
		for degree in range(-135,-44):
			fan.append(apex + Vector2.from_angle(deg_to_rad(degree))*rad)
		draw_colored_polygon(fan,Color(.035,.35,.12,.85))
		for j in range(6):
			draw_arc(apex,rad-j,deg_to_rad(-135),deg_to_rad(-45),64,Color("#c0c0b9"),2,true)
		draw_arc(apex, rad, deg_to_rad(-135), deg_to_rad(-45), 32, ThemeFactory.C_MODAL_CHROME, 2.5)
		draw_line(apex, apex + Vector2.from_angle(deg_to_rad(-135)) * rad, ThemeFactory.C_MODAL_CHROME, 2.0)
		draw_line(apex, apex + Vector2.from_angle(deg_to_rad(-45)) * rad, ThemeFactory.C_MODAL_CHROME, 2.0)
		if sim_ref:
			var ang := deg_to_rad(-90.0 + sim_ref.kick_aim_deg)
			draw_line(apex, apex + Vector2.from_angle(ang) * rad, Color.WHITE, 5.0)
			var tip := apex + Vector2.from_angle(ang) * (rad+23)
			draw_set_transform(tip,ang+PI*.5,Vector2(.58,1))
			draw_circle(Vector2.ZERO,24,Color("#efece1"))
			for step in range(-12,13,6):
				draw_line(Vector2(-7,step),Vector2(7,step),Color("#433831"),2)
			draw_set_transform(Vector2.ZERO)
			if sim_ref.kick_power_fill > 0.05:
				draw_line(apex, apex + Vector2.from_angle(ang) * (rad * sim_ref.kick_power_fill), ThemeFactory.C_SUCCESS_TEXT, 7.0)

class _ActionIcon extends Control:
	var caption: String
	func _draw() -> void:
		var ink := Color("#e6e5e1")
		draw_set_transform(size*.5,0,Vector2.ONE*size.x/140)
		if caption == "SWITCH":
			for side in [-1,1]:
				draw_circle(Vector2(side*16,-25),12,ink)
				draw_line(Vector2(side*16,-9),Vector2(side*16,19),ink,22)
		elif caption == "SLIDE":
			draw_circle(Vector2(-30,-28),11,ink)
			draw_line(Vector2(-24,-13),Vector2(-8,10),ink,20)
			for bend in [[-8,12,18,8,44,14],[-6,8,14,-8,20,14],[-26,-8,-38,6,-44,18]]:
				draw_polyline(PackedVector2Array([Vector2(bend[0],bend[1]),Vector2(bend[2],bend[3]),Vector2(bend[4],bend[5])]),ink,9,true)
		else:
			draw_circle(Vector2(14,-40),11,ink)
			draw_line(Vector2(5,-28),Vector2(-10,1),ink,22)
			for coords in [[-10,0,12,0,2,25],[-10,0,-26,14,-43,22],[4,-24,-18,-29,-31,-14],[6,-21,17,-8,34,-19]]:
				draw_polyline(PackedVector2Array([Vector2(coords[0],coords[1]),Vector2(coords[2],coords[3]),Vector2(coords[4],coords[5])]),ink,9,true)
		draw_string(ThemeFactory.font_display,Vector2(-60,46),caption,HORIZONTAL_ALIGNMENT_CENTER,120,19,ink)

class _ShedMeter extends Control:
	const COLORS := {"PERFECT":"#7df9ff","GOOD":"#58d35a","EARLY":"#f2c230","LATE":"#f2c230","WAY TOO EARLY":"#f0503c","WAY TOO LATE":"#f0503c"}
	var field: Node3D
	var held := false
	var _timing := ""
	var _won := false
	var _until := 0
	func grade(timing: String, won: bool) -> void:
		_timing = timing
		_won = won
		_until = Time.get_ticks_msec()+950
		queue_redraw()
	func reading() -> bool:
		return Time.get_ticks_msec()<_until
	func _draw() -> void:
		var bar := Rect2(8,58,size.x-16,20)
		var font: Font = ThemeFactory.font_display
		var write := func(at_y: float, text: String, px: int, tint: Color) -> void:
			for pass_ in 2: draw_string(font,Vector2(0,at_y)+Vector2(2,2)*(1-pass_),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,tint if pass_ else Color.BLACK)
		if held:
			var at := func(t: float) -> float: return bar.position.x+bar.size.x*clampf(t,0,1)
			var peak: float = field.SHED_PEAK
			draw_rect(bar.grow(4),Color("#0b0c10e6"))
			draw_rect(bar,Color("#7d231c"))
			for zone in [[field.SHED_OK,"#d9a520"],[field.shed_window(),"#3fbf4a"],[field.perfect_window(),"#c9fdff"]]:
				draw_rect(Rect2(at.call(peak-zone[0]),bar.position.y,bar.size.x*zone[0]*2,bar.size.y),Color(zone[1]))
			var x: float = at.call(field.shed_meter())
			draw_rect(Rect2(x-3,bar.position.y-7,6,bar.size.y+14),Color.WHITE)
			# Leverage won so far, one box for each good press this blocker takes.
			var need: float = field.shed_need()
			var boxes := ceili(need-.12)
			var wide := minf(56,(size.x-16)/boxes-5)
			var from := (size.x-boxes*(wide+5)+5)*.5
			for i in boxes:
				var box := Rect2(from+i*(wide+5),84,wide,11)
				draw_rect(box.grow(2),Color("#0b0c10e6"))
				draw_rect(Rect2(box.position,Vector2(wide*clampf(field.leverage()/need*boxes-i,0,1),11)),Color("#58d35a"))
			var rated: Array = field.shed_matchup()
			write.call(116.0,"YOU %d   VS   BLOCKER %d" % rated,19,Color.WHITE)
		if reading():
			write.call(28.0,_timing+("!" if _timing in ["PERFECT","GOOD"] else ""),30,Color(COLORS[_timing]))
			write.call(47.0,"BLOCK SHED" if _won else ("GAINING LEVERAGE" if _timing in ["PERFECT","GOOD","EARLY","LATE"] else "LOST LEVERAGE"),16,Color.WHITE)

class _DownMarker extends Control:
	var field: Node3D
	func _draw() -> void:
		if not field or field.phase != "preSnap" or field.is_defense_turn or field.selected_play.get("id") == "play_fg": return
		if field._route_group.visible or field.one_on_one(): return
		var cam: Camera3D = field._cam
		var top := cam.unproject_position(field._world_pos(3.9,field.ball_yardline+1,.04))
		var foot := cam.unproject_position(field._world_pos(3.9,field.ball_yardline-5,.04))
		var dir := foot-top
		var len_y := clampf(dir.length(),165,183)
		draw_set_transform(top,(dir.angle()-PI*.5)*.55)
		var pts := PackedVector2Array([Vector2(0,-30),Vector2(51,2),Vector2(51,len_y),Vector2(0,len_y-29),Vector2(-51,len_y),Vector2(-51,2),Vector2(0,-30)])
		draw_colored_polygon(pts,Color("#101015ec"))
		draw_polyline(pts,Color(field.user_team["primaryHex"]),9,true)
		draw_polyline(pts,Color.WHITE,2,true)
		draw_string(ThemeFactory.font_display,Vector2(-45,44),str(field.down)+["ST","ND","RD","TH"][clampi(field.down-1,0,3)],HORIZONTAL_ALIGNMENT_CENTER,90,32,Color.WHITE)
		draw_string(ThemeFactory.font_display,Vector2(-45,87),"GOAL" if field.ball_yardline+field.ytg>=100 else "& "+str(field.ytg),HORIZONTAL_ALIGNMENT_CENTER,90,34,Color.WHITE)
		draw_line(Vector2(-39,98),Vector2(39,98),Color.WHITE,2)
		draw_string(ThemeFactory.font_display,Vector2(-45,128),":%02d" % ceili(field.play_clock),HORIZONTAL_ALIGNMENT_CENTER,90,24,Color.WHITE)
