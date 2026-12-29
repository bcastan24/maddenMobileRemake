extends Node3D

signal phase_changed(new_phase: String)
signal banner_triggered(text_str: String, is_danger: bool)
signal game_ended(won: bool)
signal projected_receivers_updated(map: Dictionary)
signal player_names_projected(entries: Array)

var mode_kind: String = "liveEvent" # liveEvent | h2h | season | lvl
var event_def: Dictionary = {}
var h2h_match: Dictionary = {}
var season_game: Dictionary = {}
var lvl_tourney: Dictionary = {}

var user_team: Dictionary = {}
var cpu_team: Dictionary = {}
var offense_ovr: int = 75
var defense_ovr: int = 74
var countered_ids: Array = []

var is_defense_turn: bool = false
var _controlled_def_id: String = "d_lb2"

var phase: String = "playbook" # playbook | preSnap | liveHandoff | liveQB | ballInAir | liveRunner | tackling | kickingWedge | playOver | gameEnded
var play_over_msg: String = ""
var user_score: int = 0
var cpu_score: int = 0
var quarter: int = 1
var clock_sec: int = 90
var ball_yardline: int = 25
var down: int = 1
var ytg: int = 10

var selected_play: Dictionary = {}
var play_flipped: bool = false
var was_countered: bool = false
var play_film: Array = []

var drill_attempt: int = 1
var drill_max: int = 4
var drill_completions: int = 0
var drill_pass_yds: int = 0
var drill_rush_yds: int = 0

var kick_aim_deg: float = 0.0
var kick_power_fill: float = 0.0

var stick_vec: Vector2 = Vector2.ZERO
var wide_camera: bool = true
var auto_sprint: bool = true

var players_state: Array = []
var ball_state: Dictionary = {"x": 0.0, "y": 25.0, "z": 1.2, "sx": 0.0, "sy": 25.0, "tx": 0.0, "ty": 35.0, "p": 0.0, "dur": 0.65, "lob": false, "target": ""}

var _player_nodes: Dictionary = {}
var _ball_node: Node3D
var _carrier_ring: MeshInstance3D
var _target_ring: MeshInstance3D
var _los_bar: MeshInstance3D
var _fd_bar: MeshInstance3D
var _route_group: Node3D
var _cam: Camera3D
var _scoreboard: Label3D
var _last_board_state := Vector3i(-1, -1, -1)
var _move_time := 0.0
var _move_duration := .38
var _spin_start := 0.0
var _spin_side := 1.0
var _score_time := 0.0
var _score_reason := ""
const RELEASE_TIME := .22
const TOUCHDOWN_TIME := 2.85
var _move_dir := Vector2.ZERO
var _move_kind := ""
var _player_scene: PackedScene
var _stadium_scene: PackedScene

var _elapsed_play: float = 0.0
var _handoff_t: float = 0.0
var _tackle_t: float = 0.0
var _tackle_result: Dictionary = {}
var _cpu_throw_t: float = 0.0
var _cpu_is_run: bool = false
var _clock_accum: float = 0.0
var _skill_cd: float = 0.0
var _cam_shake: float = 0.0

var _opening_return := false
var _return_time := 0.0
var play_clock := 25.0

func configure_match(ctx: Dictionary) -> void:
	_opening_return = ctx.get("kickReturn",false)
	mode_kind = ctx.get("kind", "liveEvent")
	user_team = GameStore.team_by_abbr.get(GameStore.profile.get("favoriteTeam", "KC"), GameStore.teams[0])
	offense_ovr = int(GameStore.computed_ovr.get("off", 75))
	defense_ovr = int(GameStore.computed_ovr.get("def", 75))
	is_defense_turn = bool(ctx.get("startDefense", false))

	var cpu_abbr := "DAL"
	match mode_kind:
		"liveEvent":
			event_def = ctx.get("event", {})
			cpu_abbr = event_def.get("cpuTeamAbbr", "DAL")
			var ct: String = event_def.get("challengeType", "passingDrill")
			quarter = 4
			clock_sec = 60 if ct == "comeback" else 90
			ball_yardline = 65 if ct == "comeback" else (72 if ct == "fgDrill" else 30)
			user_score = 14 if ct == "comeback" else 0
			cpu_score = 20 if ct == "comeback" else 0
			drill_max = 2 if ct == "fgDrill" else 4
		"h2h":
			h2h_match = ctx.get("match", {})
			cpu_abbr = h2h_match.get("teamAbbr", "NE")
			countered_ids = h2h_match.get("counters", [])
			clock_sec = 120
			ball_yardline = 25
		"season":
			season_game = ctx.get("game", {})
			cpu_abbr = season_game.get("oppAbbr", "SF")
			user_score = int(season_game.get("userScore", 0))
			cpu_score = int(season_game.get("cpuScore", 0))
			quarter = int(season_game.get("quarter", 1))
			clock_sec = int(season_game.get("clock", 90))
			ball_yardline = int(season_game.get("yardline", 25))
			down = int(season_game.get("down", 1))
			ytg = int(season_game.get("ytg", 10))
		"lvl":
			lvl_tourney = ctx.get("tourney", {})
			cpu_abbr = "BAL"
			countered_ids = ["play_fb_dive", "play_seam_678"]
			clock_sec = 120
			ball_yardline = 25

	cpu_team = GameStore.team_by_abbr.get(cpu_abbr, GameStore.teams[1])
	wide_camera = bool(GameStore.profile.get("prefs", {}).get("cameraWide", true))
	auto_sprint = bool(GameStore.profile.get("prefs", {}).get("autoSprint", true))

func _ready() -> void:
	_build_environment_and_lights()
	_build_stadium_and_turf()
	_player_scene = load("res://assets/models/player_rigged.glb")
	if _opening_return and mode_kind == "season" and not is_defense_turn:
		_begin_return()
	else:
		select_play(_default_play(), false)
	AudioFX.set_crowd_active(true)

func _exit_tree() -> void:
	AudioFX.set_crowd_active(false)

func _default_play() -> Dictionary:
	if is_defense_turn:
		var dp := GameStore.plays.filter(func(p): return p.get("category", "") == "Defense")
		if not dp.is_empty(): return dp[0]
	return GameStore.plays[3] if GameStore.plays.size() > 3 else GameStore.plays[0]

func _build_environment_and_lights() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("#13284D")
	mat.sky_horizon_color = Color("#3D6BA6")
	mat.ground_bottom_color = Color("#0D1C10")
	mat.ground_horizon_color = Color("#244A2C")
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#999fa8")
	env.ambient_light_energy = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.42
	we.environment = env
	add_child(we)

	# Warm golden stadium directional sun angled cleanly behind broadcast camera so jersey fronts/backs light evenly
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 162, 0)
	sun.light_color = Color("#FFF9EB")
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	add_child(sun)

	for sx in [-42.0, 42.0]:
		for sz in [-44.0, 44.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(sx, 31.0, sz)
			l.omni_range = 92.0
			l.light_energy = 1.65
			l.light_color = Color("#FFF4E0")
			add_child(l)

	_cam = Camera3D.new()
	_cam.fov = 54.0
	_cam.position = Vector3(0, 10.6, -ball_yardline + 60.0 + 13.5)
	_cam.rotation_degrees = Vector3(-23.0, 0.0, 0.0)
	_cam.current = true
	add_child(_cam)

func _build_stadium_and_turf() -> void:
	_stadium_scene = load("res://assets/models/stadium_bowl.glb")
	if _stadium_scene:
		var stad = _stadium_scene.instantiate()
		add_child(stad)
	_build_sidelines()
	_build_scoreboard()

	# 2K Turf Plane
	var turf_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(54.0, 120.0)
	# Grade the grass separately so the painted lines and midfield crest stay neutral.
	var tm := ShaderMaterial.new()
	tm.shader = Shader.new()
	tm.shader.code = """
		shader_type spatial;
		uniform sampler2D field : source_color, filter_linear_mipmap_anisotropic;
		void fragment() {
			vec3 texel = texture(field, UV).rgb;
			float grass = smoothstep(0.01, 0.06, texel.g - max(texel.r, texel.b));
			float noise = fract(sin(dot(floor(UV * vec2(1944.,4320.)),vec2(12.9898,78.233))) * 43758.5453);
			vec3 turf = vec3(0.76, 0.91, 0.31) * texel.g * (0.93 + 0.14 * noise);
			ALBEDO = mix(texel * 0.81, turf * 0.88, grass);
			ROUGHNESS = 1.0;
			SPECULAR = 0.08;
		}
	"""
	tm.set_shader_parameter("field", ThemeFactory.get_tex("res://assets/textures/field_turf_2k.png"))
	pm.material = tm
	turf_mi.mesh = pm
	add_child(turf_mi)

	# Painted Team Endzones & Field Goalposts
	for side_cfg in [
		{"z": 55.0, "gp_z": 60.0, "hex": user_team.get("primaryHex", "#E31837")},
		{"z": -55.0, "gp_z": -60.0, "hex": cpu_team.get("primaryHex", "#00338D")},
	]:
		var ez := MeshInstance3D.new()
		var ep := PlaneMesh.new()
		ep.size = Vector2(50.5, 9.6)
		var em := StandardMaterial3D.new()
		var col := Color(side_cfg["hex"])
		em.albedo_color = col
		ep.material = em
		ez.mesh = ep
		ez.position = Vector3(0, 0.02, side_cfg["z"])
		add_child(ez)
		var team := user_team if ez.position.z > 0 else cpu_team
		var lettering := Label3D.new()
		lettering.text = str(team.get("name","")).to_upper()
		lettering.font = ThemeFactory.font_display
		lettering.font_size = 160
		lettering.pixel_size = minf(.052, 44.0 / maxf(1,lettering.font.get_string_size(lettering.text,HORIZONTAL_ALIGNMENT_LEFT,-1,160).x))
		lettering.modulate = Color.WHITE if col.get_luminance() < .65 else Color("#17223b")
		lettering.outline_size = 5
		lettering.position = ez.position + Vector3.UP * .055
		lettering.rotation_degrees = Vector3(-90,180 if ez.position.z > 0 else 0,0)
		add_child(lettering)
		_spawn_goalpost(Vector3(0, 0, side_cfg["gp_z"]))

	_los_bar = _make_field_bar(Color("#273bba"), 0.25)
	_fd_bar = _make_field_bar(Color("#f4931e"), 0.25)

	_route_group = Node3D.new()
	add_child(_route_group)

	_carrier_ring = _make_ring(Color("#29b467"), .86)
	_target_ring = _make_ring(Color("#38BDF8"), 1.3)
	_target_ring.visible = false

	_ball_node = Node3D.new()
	var fb_mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.115
	sm.height = 0.34
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#7A3E1D")
	fm.roughness = 0.48
	sm.material = fm
	fb_mi.mesh = sm
	fb_mi.rotation_degrees = Vector3(90, 0, 0)
	_ball_node.add_child(fb_mi)
	add_child(_ball_node)

func _make_field_bar(col: Color, width_z: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(50.5, 0.03, width_z)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.35
	bm.material = m
	mi.mesh = bm
	mi.position = Vector3(0, 0.03, 0)
	add_child(mi)
	return mi

func _make_ring(col: Color, rad: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = rad * 0.935
	tm.outer_radius = rad
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = .55
	tm.material = m
	mi.mesh = tm
	mi.position = Vector3(0, 0.05, 0)
	add_child(mi)
	return mi

func _world_pos(x: float, y: float, height: float = 0.0) -> Vector3:
	return Vector3(x, height, 50.0 - y)

func select_play(play: Dictionary, enter_presnap: bool = true, keep_flip: bool = false) -> void:
	selected_play = play
	play_clock = 25.0
	_elapsed_play = 0.0
	_move_time = 0.0
	_ball_node.rotation = Vector3.ZERO
	_skill_cd = 0.0
	if not keep_flip:
		play_flipped = false
	was_countered = false
	if is_defense_turn:
		var def_r: String = play.get("defRole", "LB2")
		_controlled_def_id = "d_" + def_r.replace("MLB","LB").to_lower()
	_setup_formation(play)
	if not enter_presnap:
		phase = "playbook"
		phase_changed.emit(phase)
		return
	if play.get("id", "") == "play_fg":
		kick_aim_deg = 0.0
		kick_power_fill = 0.0
		phase = "preSnap"
		for c in _route_group.get_children(): c.queue_free()
		var kicker := _find_player("QB")
		kicker["x"] = 1.75
		kicker["y"] = ball_yardline - 9.4
		kicker["hasBall"] = false
		var holder := _find_player("HB")
		holder["x"] = -.72
		holder["y"] = ball_yardline - 7.0
		ball_state["y"] = ball_yardline - 7.0
		ball_state["z"] = .19
		_ball_node.rotation.x = PI/2
	elif play.get("id", "") == "play_punt":
		var punted := maxi(20, 100 - mini(90, ball_yardline + 42))
		play_film.append({"name": "Punt", "yards": 42, "countered": false, "summary": "42 yd punt pinned at %d" % punted})
		AudioFX.play_sfx("kick")
		_simulate_cpu_or_end_drive()
		return
	else:
		phase = "preSnap"
	phase_changed.emit(phase)

func flip_play() -> void:
	if phase != "preSnap" or selected_play.get("id") == "play_fg": return
	play_flipped = not play_flipped
	_setup_formation(selected_play)

func snap_ball() -> void:
	if phase != "preSnap": return
	if selected_play.get("id") == "play_fg":
		phase = "kickingWedge"
		phase_changed.emit(phase)
		return
	for c in _route_group.get_children():
		c.queue_free()
	_elapsed_play = 0.0
	_clock_accum = 0.0
	was_countered = (not is_defense_turn) and (selected_play.get("id", "") in countered_ids)
	AudioFX.play_sfx("snap")
	if was_countered:
		banner_triggered.emit("COUNTERED!", true)

	if is_defense_turn:
		# CPU Offense snap (mixes CPU Run handoffs and Pass plays!)
		_cpu_is_run = randf() < 0.42
		_cpu_throw_t = randf_range(1.6, 2.8)
		if _cpu_is_run:
			_handoff_t = 0.0
			phase = "liveHandoff"
		else:
			phase = "liveQB"
	elif selected_play.get("category", "") == "Run":
		# Real Choreographed QB -> HB Handoff Sequence!
		_handoff_t = 0.0
		phase = "liveHandoff"
	else:
		phase = "liveQB"
	phase_changed.emit(phase)

func switch_defender() -> void:
	if not is_defense_turn or phase not in ["preSnap", "liveHandoff", "liveQB", "ballInAir", "liveRunner"]:
		return
	var tx := float(ball_state["tx"] if phase == "ballInAir" else ball_state["x"])
	var ty := float(ball_state["ty"] if phase == "ballInAir" else ball_state["y"])
	var best_id := _controlled_def_id
	var best_d := 999.0
	for p in players_state:
		if not p["isOffense"] and p["id"] != _controlled_def_id:
			var dist := Vector2(p["x"] - tx, p["y"] - ty).length()
			if dist < best_d:
				best_d = dist
				best_id = p["id"]
	_controlled_def_id = best_id

func defense_action(kind: String) -> void:
	if not is_defense_turn or _skill_cd > 0.0:
		return
	_skill_cd = 0.65
	for i in range(players_state.size()):
		if players_state[i]["id"] == _controlled_def_id:
			if kind == "DIVE":
				var bc := _find_ball_carrier()
				var tgt := Vector2(float(bc.get("x", ball_state["x"])) - players_state[i]["x"], float(bc.get("y", ball_state["y"])) - players_state[i]["y"])
				var d := tgt.normalized() if tgt.length() > 0.1 else Vector2(0, -1)
				players_state[i]["x"] += d.x * 2.8
				players_state[i]["y"] += d.y * 2.8
				_play_anim(_controlled_def_id, "Tackle")
				banner_triggered.emit("HIT STICK!", false)
			elif kind == "SWAT" and phase == "ballInAir":
				_play_anim(_controlled_def_id, "Catch")
				banner_triggered.emit("SWAT!", false)
			return

func throw_pass(role: String, is_lob: bool, lead: Vector2 = Vector2.ZERO) -> void:
	if phase != "liveQB" or is_defense_turn: return
	var qb := _find_player("QB")
	var tgt := _find_player(role)
	if qb.is_empty() or tgt.is_empty(): return
	_play_anim("o_qb", "QB_Throw")

	var lead_x := clampf(lead.x * 0.08, -6.0, 6.0)
	var lead_y := clampf(-lead.y * 0.08, -2.0, 8.0)
	var distance := Vector2(tgt["x"]-qb["x"],tgt["y"]-qb["y"]).length()
	var duration := clampf(.34 + distance / 25.0,.68,1.78) if is_lob else clampf(.19 + distance / 34.0,.36,1.05)
	var t_lead := minf(1.5, duration + RELEASE_TIME - .08)
	ball_state = {
		"x": qb["x"], "y": qb["y"], "z": 2.0,
		"sx": qb["x"], "sy": qb["y"],
		"tx": clampf(tgt["x"] + tgt["vx"] * t_lead + lead_x, -24.0, 24.0),
		"ty": minf(108.0, tgt["y"] + tgt["vy"] * t_lead + lead_y),
		"p": 0.0, "release": RELEASE_TIME, "dur": duration, "lob": is_lob, "target": tgt["id"]
	}
	for i in range(players_state.size()):
		players_state[i]["hasBall"] = false
	phase = "ballInAir"
	phase_changed.emit(phase)

func throw_ball_away() -> void:
	if phase == "liveQB" and not is_defense_turn:
		_end_play(0, false, false, "Thrown away")

func trigger_skill_move(move_name: String) -> void:
	if is_defense_turn or (phase != "liveRunner" and phase != "liveQB") or _skill_cd > 0.0:
		return
	_skill_cd = 0.75
	banner_triggered.emit(move_name, false)
	_move_kind = move_name
	_move_duration = .38 if move_name == "JUKE" else .46
	_move_time = _move_duration
	var carrier := _find_ball_carrier()
	var side := signf(stick_vec.x) if absf(stick_vec.x) > 0.15 else (-1.0 if float(carrier.get("x", 0)) > 0 else 1.0)
	_spin_side = side
	if _player_nodes.has(carrier.get("id")):
		_spin_start = _player_nodes[carrier["id"]].rotation.y
	match move_name:
		"JUKE": _move_dir = Vector2(side * 6.5, 0)
		"SPIN": _move_dir = Vector2(side * 3.7,1.3)
		_: _move_dir = Vector2(0,3.4)

var _kick_time := 0.0

func perform_swipe_kick(pwr: float) -> void:
	if phase != "kickingWedge": return
	kick_power_fill = clampf(pwr, 0.2, 1.0)
	_kick_time = 0.0
	phase = "kickFlight"
	phase_changed.emit(phase)
	_play_anim("o_qb", "Kick")

func _advance_kick(delta: float) -> void:
	var before := _kick_time
	_kick_time += delta
	if _kick_time < .18: return
	if before < .18: AudioFX.play_sfx("kick")
	var dist_yds := (100 - ball_yardline) + 17
	# Match the wedge scale to the width between the uprights.
	var carry := kick_power_fill * 68.0
	var reach := minf(float(dist_yds),carry)
	var progress := minf(1.0,(_kick_time-.18)/1.48)
	var distance := reach*progress
	ball_state["x"] = distance / dist_yds * (kick_aim_deg/11.5)*3.08
	ball_state["y"] = ball_yardline-7.0+distance
	ball_state["z"] = .19 + (distance/carry)*(1.0-distance/carry)*carry*.92
	_ball_node.rotation.x += delta*15.0
	if progress < 1.0: return
	var good: bool = absf(ball_state["x"]) <= 3.08 and float(ball_state["z"]) >= 3.1 and carry >= dist_yds
	if good:
		user_score += 3
		AudioFX.play_sfx("cheer")
		banner_triggered.emit("IT'S GOOD!", false)
		play_film.append({"name": "Field Goal", "yards": dist_yds, "countered": false, "summary": "%d yd FG is GOOD!" % dist_yds})
	else:
		banner_triggered.emit("NO GOOD!", true)
		play_film.append({"name": "Field Goal", "yards": 0, "countered": false, "summary": "%d yd FG MISSED!" % dist_yds})

	if mode_kind == "liveEvent" and event_def.get("challengeType", "") == "fgDrill":
		if good:
			phase = "gameEnded"; game_ended.emit(true)
		elif drill_attempt >= drill_max:
			phase = "gameEnded"; game_ended.emit(false)
		else:
			drill_attempt += 1; phase = "playbook"; phase_changed.emit(phase)
	else:
		_simulate_cpu_or_end_drive()

func next_play() -> void:
	phase = "playbook"
	phase_changed.emit(phase)

func _physics_process(delta: float) -> void:
	if phase == "preSnap":
		play_clock = maxf(0,play_clock-delta)
		if play_clock == 0.0: snap_ball()
	elif phase == "returnFlight":
		_step_return(delta)
	var board_state := Vector3i(user_score, cpu_score, clock_sec)
	if board_state != _last_board_state:
		_last_board_state = board_state
		_scoreboard.text = "%02d    %02d:%02d    %02d" % [user_score, int(clock_sec/60), clock_sec%60, cpu_score]
	if _skill_cd > 0.0: _skill_cd = maxf(0.0, _skill_cd - delta)
	if _cam_shake > 0.0: _cam_shake = maxf(0.0, _cam_shake - delta * 2.5)

	_move_time = maxf(0.0, _move_time - delta)
	_sync_3d_visuals(delta)
	if phase == "touchdown":
		_step_touchdown(delta)
		return
	if phase == "kickFlight":
		_advance_kick(delta)
		return

	if phase == "tackling":
		_tackle_t += delta
		# Keep the spot at first contact while the pair slides to a stop.
		if _tackle_result.has("momentum"):
			var shift: Vector2 = _tackle_result["momentum"] * delta * maxf(0,1.0-_tackle_t/.44)
			for participant in [_tackle_result["runner"],_tackle_result["defender"]]:
				participant["x"] = clampf(participant["x"]+shift.x,-26.5,26.5)
				participant["y"] += shift.y
			ball_state["x"] = _tackle_result["runner"]["x"]
			ball_state["y"] = _tackle_result["runner"]["y"]
		if _tackle_t >= .82:
			_end_play(_tackle_result["yards"], _tackle_result["td"], _tackle_result["turnover"], _tackle_result["reason"])
		return

	if phase not in ["liveHandoff", "liveQB", "ballInAir", "liveRunner"]:
		return

	_elapsed_play += delta
	_clock_accum += delta
	if _clock_accum >= 1.0:
		_clock_accum -= 1.0
		if clock_sec > 0: clock_sec -= 1

	# Choreographed Handoff Phase (0.56s QB turn + HB burst + ball mesh)
	if phase == "liveHandoff":
		_handoff_t += delta
		var flip_h := -1.0 if play_flipped else 1.0
		var mesh_x := -0.4 * flip_h
		var blend := 1.0 - exp(-9.0 * delta)
		var mesh_y := float(ball_yardline) - 3.6
		for i in range(players_state.size()):
			var p = players_state[i]
			if p["role"] == "QB":
				p["x"] = lerpf(p["x"], mesh_x + 0.72 * flip_h, blend)
				p["y"] = lerpf(p["y"], mesh_y - 0.3, blend)
				p["hasBall"] = (_handoff_t < 0.34)
			elif p["role"] == "HB":
				p["x"] = lerpf(p["x"], mesh_x, blend)
				p["y"] = lerpf(p["y"], mesh_y, blend)
				p["hasBall"] = (_handoff_t >= 0.34)
			elif p["isOffense"] and not str(p["role"]).begins_with("OL"):
				# WR block/clear out
				p["y"] = minf(104.0, p["y"] + 4.0 * delta)
				p["vy"] = 4.0
			elif not p["isOffense"]:
				_step_defender(i, delta, mesh_x, mesh_y, 0.9)
			players_state[i] = p
		var qb_p := _find_player("QB")
		var hb_p := _find_player("HB")
		var t_blend := clampf((_handoff_t - 0.12) / 0.30, 0.0, 1.0)
		ball_state["x"] = lerpf(float(qb_p.get("x", 0.0)), float(hb_p.get("x", 0.0)), t_blend)
		ball_state["y"] = lerpf(float(qb_p.get("y", float(ball_yardline) - 3.5)), float(hb_p.get("y", float(ball_yardline) - 3.5)), t_blend)
		ball_state["z"] = 1.15
		if _handoff_t >= 0.56:
			phase = "liveRunner"
			phase_changed.emit(phase)
		return

	var flip_s := -1.0 if play_flipped else 1.0
	var pocket_lock := 0.35 if was_countered else 2.6
	if selected_play.get("id") == "kick_return": pocket_lock = 0.0

	for i in range(players_state.size()):
		var p = players_state[i]
		if is_defense_turn and p["id"] == _controlled_def_id:
			# User directly steers active Defender!
			var spd_u := 6.8 + (float(p["spd"]) - 70.0) * 0.075
			p["vx"] = stick_vec.x * spd_u
			p["vy"] = -stick_vec.y * spd_u
			p["x"] = clampf(p["x"] + p["vx"] * delta, -26.5, 26.5)
			p["y"] = clampf(p["y"] + p["vy"] * delta, 1.0, 104.0)
		elif p["hasBall"]:
			if is_defense_turn:
				# CPU Ball Carrier AI
				var spd_c := 5.8 + (float(cpu_team.get("ovr", 76)) - 70.0) * 0.06
				if phase == "liveQB":
					# CPU QB 3-yard dropback & pocket drift
					var tgt_qb_y := float(ball_yardline) - 5.5
					if p["y"] > tgt_qb_y:
						p["vy"] = -4.2; p["y"] += p["vy"] * delta
					else:
						p["vy"] = 0.0; p["vx"] = sin(_elapsed_play * 2.0) * 1.1; p["x"] += p["vx"] * delta
				else:
					p["vx"] = sin(_elapsed_play * 1.6) * 1.8
					p["vy"] = spd_c
					p["x"] = clampf(p["x"] + p["vx"] * delta, -24.0, 24.0)
					p["y"] = clampf(p["y"] + p["vy"] * delta, 1.0, 104.0)
			else:
				if phase == "liveQB" and _elapsed_play < 0.48 and stick_vec.length() < 0.15:
					# Natural automatic QB Dropback!
					p["vx"] = 0.0; p["vy"] = -4.4
					p["y"] = clampf(p["y"] + p["vy"] * delta, 1.0, 104.0)
				else:
					var spd := 6.2 + (float(p["spd"]) - 70.0) * 0.075 + (1.2 if auto_sprint else 0.0)
					var desired := Vector2(stick_vec.x, -stick_vec.y).limit_length() * spd
					if _move_time > 0:
						desired += _move_dir * sin(PI * _move_time / _move_duration)
					var velocity := Vector2(p["vx"], p["vy"]).move_toward(desired, delta * (62.0 if _move_time > 0 else 36.0))
					p["vx"] = velocity.x
					p["vy"] = velocity.y
					p["x"] = clampf(p["x"] + p["vx"] * delta, -26.5, 26.5)
					p["y"] = clampf(p["y"] + p["vy"] * delta, 1.0, 104.0)
			if phase == "liveQB" and float(p["y"]) > ball_yardline:
				phase = "liveRunner"
				phase_changed.emit(phase)
			ball_state["x"] = p["x"] + 0.25
			ball_state["y"] = p["y"]
			ball_state["z"] = 1.18
		elif p["isOffense"] and selected_play.get("id") == "kick_return":
			# Return blockers advance from their lanes instead of retreating to the old line.
			var lead := _find_player("HB")
			p["vy"] = clampf((float(lead["y"])+8.0-p["y"])*1.6,0,7.3)
			p["y"] = minf(105,p["y"]+delta*p["vy"])
		elif p["isOffense"] and str(p["role"]).begins_with("OL"):
			var tgt_y := float(ball_yardline) - (1.6 if phase == "liveQB" else -0.4)
			p["vy"] = (tgt_y - p["y"]) * 2.5
			p["vx"] = 0.0
			p["y"] += p["vy"] * delta
		elif phase == "ballInAir" and p["id"] == ball_state["target"]:
			# Break off the route to meet the lead pass, within running speed.
			var gap := Vector2(ball_state["tx"] - p["x"], ball_state["ty"] - p["y"])
			var remaining := maxf(delta, float(ball_state["release"]) + (1.0 - float(ball_state["p"])) * float(ball_state["dur"]))
			var pursuit := (gap / remaining).limit_length(7.2 + (float(p["spd"]) - 70.0) * 0.075)
			p["vx"] = pursuit.x
			p["vy"] = pursuit.y
			p["x"] += pursuit.x * delta
			p["y"] += pursuit.y * delta
			if remaining < 0.19 and gap.length() < 2.1:
				_play_anim(p["id"], "Catch")
		elif p["isOffense"] and not p["routes"].is_empty():
			p["vx"] = 0.0
			p["vy"] = 0.0
			var idx := int(p["wpIdx"])
			if idx < p["routes"].size():
				var wp = p["routes"][idx]
				var spd_r := 5.9 + (float(p["spd"]) - 70.0) * 0.075
				var tx: float = p["startX"] + float(wp[0]) * flip_s
				var ty: float = float(ball_yardline) + float(wp[1])
				var dir := Vector2(clampf(tx, -25, 25) - p["x"], minf(ty, 104) - p["y"])
				if dir.length() < 0.7:
					p["wpIdx"] = idx + 1
				else:
					dir = dir.normalized()
					p["vx"] = dir.x * spd_r
					p["vy"] = dir.y * spd_r
					p["x"] = clampf(p["x"] + p["vx"] * delta, -25.0, 25.0)
					p["y"] = minf(104.0, p["y"] + p["vy"] * delta)
		elif not p["isOffense"]:
			var carrier := _find_ball_carrier()
			var tx := float(carrier.get("x", ball_state["tx"] if phase == "ballInAir" else 0.0))
			var ty := float(carrier.get("y", ball_state["ty"] if phase == "ballInAir" else float(ball_yardline)))
			# Keep coverage downfield until the pass or scramble.
			if phase == "liveQB":
				var assignment: String = {"CB1":"WR1", "CB2":"WR2", "LB1":"HB", "LB3":"TE", "S1":"WR1", "S2":"WR2"}.get(p["role"], "")
				if assignment != "":
					var mark := _find_player(assignment)
					var deep := str(p["role"]).begins_with("S")
					tx = float(mark["x"]) * (0.65 if deep else 1.0)
					ty = float(mark["y"]) + (8.0 if deep else 1.9)
			_step_defender(i, delta, tx, ty, pocket_lock)
		players_state[i] = p

	# CPU QB throw trigger when user plays Defense
	if is_defense_turn and phase == "liveQB" and _elapsed_play >= _cpu_throw_t:
		var cand_roles := ["WR1", "WR2", "TE", "HB"]
		var tgt := _find_player(cand_roles.pick_random())
		var qb := _find_player("QB")
		if not qb.is_empty() and not tgt.is_empty():
			_play_anim("o_qb", "QB_Throw")
			ball_state = {
				"x": qb["x"], "y": qb["y"], "z": 2.0,
				"sx": qb["x"], "sy": qb["y"],
				"tx": clampf(tgt["x"] + tgt["vx"] * 0.45, -24.0, 24.0),
				"ty": minf(105.0, tgt["y"] + tgt["vy"] * 0.45),
				"p": 0.0, "release": RELEASE_TIME, "dur": 0.55, "lob": false, "target": tgt["id"]
			}
			for j in range(players_state.size()):
				players_state[j]["hasBall"] = false
			phase = "ballInAir"
			phase_changed.emit(phase)
			return

	# Update WR open flags
	for i in range(players_state.size()):
		if players_state[i]["isOffense"]:
			var min_d := 99.0
			for d in players_state:
				if not d["isOffense"]:
					min_d = minf(min_d, Vector2(d["x"] - players_state[i]["x"], d["y"] - players_state[i]["y"]).length())
			players_state[i]["isOpen"] = min_d > 2.3

	# Ball flight
	if phase == "ballInAir":
		if ball_state["release"] > 0:
			ball_state["release"] = maxf(0.0,ball_state["release"]-delta)
			# Launch from the throwing hand at the end of the windup.
			var release := _ball_node.position
			ball_state["sx"] = release.x
			ball_state["sy"] = 50.0-release.z
			ball_state["sz"] = release.y
			return
		ball_state["p"] = minf(1.0, float(ball_state["p"]) + delta / float(ball_state["dur"]))
		var pr := float(ball_state["p"])
		ball_state["x"] = lerpf(ball_state["sx"], ball_state["tx"], pr)
		ball_state["y"] = lerpf(ball_state["sy"], ball_state["ty"], pr)
		var apex := clampf(float(ball_state["dur"])*4.1,2.9,7.2) if ball_state["lob"] else 1.5
		ball_state["z"] = lerpf(ball_state["sz"],1.85,pr) + 4.0*apex*pr*(1.0-pr)
		if pr >= 1.0:
			_resolve_pass_arrival()
		return

	# Spot the play before any post-contact motion.
	var bc := _find_ball_carrier()
	if not bc.is_empty():
		if float(bc["y"]) >= 100.0:
			_start_touchdown("TOUCHDOWN!")
			return
		if absf(bc["x"]) >= 26.45:
			AudioFX.play_sfx("whistle")
			_end_play(roundi(bc["y"])-ball_yardline,false,false,"Out of bounds")
			return
		for d in players_state:
			if not d["isOffense"] and d.get("stunned",0) <= 0:
				var dist := Vector2(d["x"] - bc["x"], d["y"] - bc["y"]).length()
				if dist < 1.05:
					# A braced runner can shrug off one grazing contact per truck.
					if _move_kind == "TRUCK" and _move_time > .09 and _move_time < .38 and absf(d["x"]-bc["x"]) > .48:
						_move_time = 0
						d["x"] += signf(d["x"]-bc["x"])*1.15
						_play_anim(d["id"],"Tackle_Fall")
						d["stunned"] = .56
						AudioFX.play_sfx("hit")
						continue
					_cam_shake = 0.38
					AudioFX.play_sfx("hit")
					AudioFX.play_sfx("whistle")
					_play_anim(d["id"], "Tackle")
					_play_anim(bc["id"], "Tackle_Fall")
					var gained := int(round(bc["y"])) - ball_yardline
					var is_sack := (phase == "liveQB" and gained < 0)
					var lbl := "SACKED!" if is_sack else ("GOOD STOP!" if is_defense_turn and gained < 4 else "TACKLED!")
					banner_triggered.emit(lbl, (not is_defense_turn and gained < 0))
					_tackle_t = 0.0
					_tackle_result = {"yards": gained, "td": false, "turnover": false, "reason": ("Sacked (%d yd)" % gained) if is_sack else ("Tackled after %d yd" % gained)}
					_tackle_result["runner"] = bc
					_tackle_result["defender"] = d
					_tackle_result["momentum"] = (Vector2(bc["vx"],bc["vy"])*.58 + Vector2(d["vx"],d["vy"])*.42).limit_length(4.1)
					var facing := Vector2(bc["x"]-d["x"],bc["y"]-d["y"])
					if facing.length_squared() > .001:
						_player_nodes[d["id"]].rotation.y = atan2(-facing.x,facing.y)
					phase = "tackling"
					phase_changed.emit(phase)
					return

func _step_defender(i: int, delta: float, tx: float, ty: float, pocket_lock: float) -> void:
	var p = players_state[i]
	if p.get("stunned",0.0) > 0:
		p["stunned"] -= delta
		p["vx"] = 0.0
		p["vy"] = 0.0
		return
	var is_dl := str(p["role"]).begins_with("DL")
	var blocked := is_dl and _elapsed_play < pocket_lock
	p["vx"] = 0.0
	p["vy"] = 0.0
	if blocked:
		var blocker := _find_player({"DL1":"OL1", "DL2":"OL2", "DL3":"OL4", "DL4":"OL5"}[p["role"]])
		var leverage := sin(_elapsed_play * 5.0 + i) * .22
		p["vx"] = clampf((blocker["x"]+leverage-p["x"])*5.0,-3.2,3.2)
		p["vy"] = clampf((float(blocker["y"]) + 0.86 - float(p["y"])) * 6.0, -4.0, 2.0)
		p["x"] += p["vx"] * delta
		p["y"] += p["vy"] * delta
	else:
		var spd_d := 5.15 + (float(p["spd"]) - 70.0) * 0.06 + (1.7 if was_countered else 0.0)
		var dvec := Vector2(tx - p["x"], ty - p["y"])
		# Defenders react to release before breaking on the landing point.
		if phase == "ballInAir" and float(ball_state["p"]) * float(ball_state["dur"]) < 0.18:
			spd_d *= 0.3
		if dvec.length() > 0.2:
			dvec = dvec.normalized()
			p["vx"] = dvec.x * spd_d
			p["vy"] = dvec.y * spd_d
			p["x"] += p["vx"] * delta
			p["y"] += p["vy"] * delta
	players_state[i] = p

func _resolve_pass_arrival() -> void:
	var tid: String = ball_state.get("target", "")
	for i in range(players_state.size()):
		if players_state[i]["id"] == tid:
			var wr = players_state[i]
			if Vector2(wr["x"] - ball_state["tx"], wr["y"] - ball_state["ty"]).length() > 1.55:
				AudioFX.play_sfx("whistle")
				banner_triggered.emit("INCOMPLETE!", not is_defense_turn)
				_end_play(0, false, false, "Pass out of reach")
				return
			var near := 99.0
			for d in players_state:
				if not d["isOffense"]:
					near = minf(near, Vector2(d["x"] - wr["x"], d["y"] - wr["y"]).length())
			var prob := 0.92 if near > 2.3 else (0.72 if near > 1.2 else 0.42)
			var roll := randf()
			if is_defense_turn and near < 1.8 and roll > 0.55:
				AudioFX.play_sfx("cheer")
				AudioFX.play_sfx("whistle")
				_play_anim(_controlled_def_id, "Catch")
				banner_triggered.emit("PICKED OFF!" if roll > 0.80 else "BROKEN UP!", false)
				_tackle_t = 0.0
				_tackle_result = {"yards": 0, "td": false, "turnover": (roll > 0.80), "reason": "INTERCEPTED!" if roll > 0.80 else "Pass Deflected!"}
				phase = "tackling"
				phase_changed.emit(phase)
				return
			if roll <= prob:
				players_state[i]["hasBall"] = true
				if not is_defense_turn: drill_completions += 1
				_play_anim(tid, "Catch")
				if players_state[i]["y"] >= 100.0:
					_start_touchdown("TOUCHDOWN PASS!")
				else:
					AudioFX.play_sfx("cheer")
					banner_triggered.emit("CATCH!",false)
					phase = "liveRunner"
					phase_changed.emit(phase)
			elif near < 1.3 and roll > 0.88:
				AudioFX.play_sfx("whistle")
				banner_triggered.emit("INTERCEPTED!", not is_defense_turn)
				_end_play(0, false, true, "INTERCEPTED!")
			else:
				AudioFX.play_sfx("whistle")
				banner_triggered.emit("INCOMPLETE!", not is_defense_turn)
				_end_play(0, false, false, "Incomplete pass")
			return

func _start_touchdown(reason: String) -> void:
	_score_reason = reason
	_score_time = 0.0
	_move_time = 0.0
	phase = "touchdown"
	phase_changed.emit(phase)
	AudioFX.play_sfx("cheer")
	banner_triggered.emit("CPU TOUCHDOWN!" if is_defense_turn else "TOUCHDOWN!",is_defense_turn)

func _step_touchdown(delta: float) -> void:
	_score_time += delta
	for p in players_state:
		var speed := Vector2(p["vx"],p["vy"]).move_toward(Vector2.ZERO,delta*(9.5 if p["hasBall"] else 15.0))
		p["vx"] = speed.x
		p["vy"] = speed.y
		p["x"] = clampf(p["x"]+speed.x*delta,-26.3,26.3)
		p["y"] = minf(108.0,p["y"]+speed.y*delta)
		if p["hasBall"]:
			ball_state["x"] = p["x"]
			ball_state["y"] = p["y"]
			if _score_time >= .97 and _score_time-delta < .97:
				_play_anim(p["id"],"Salute")
	if _score_time >= TOUCHDOWN_TIME:
		_end_play(100-ball_yardline,true,false,_score_reason)

func _end_play(yards: int, td: bool, turnover: bool, reason: String) -> void:
	var pname: String = selected_play.get("name", "Play")
	if not is_defense_turn and selected_play.get("id") != "kick_return":
		if selected_play.get("category", "") == "Run": drill_rush_yds += maxi(0, yards)
		else: drill_pass_yds += maxi(0, yards)
	play_film.append({"name": pname, "yards": yards, "countered": was_countered, "summary": reason})

	if td:
		if is_defense_turn: cpu_score += 7
		else: user_score += 7
		ball_yardline = 25; down = 1; ytg = 10
		_finish_or_advance(reason, true, false)
		return
	if selected_play.get("id") == "kick_return":
		ball_yardline = clampi(ball_yardline+yards,1,99)
		down = 1
		ytg = mini(10,100-ball_yardline)
		_finish_or_advance("Return to the %d" % ball_yardline,false,false)
		return
	if turnover:
		_finish_or_advance(reason, false, true)
		return

	ball_yardline = clampi(ball_yardline + yards, 1, 99)
	if yards >= ytg:
		down = 1
		ytg = mini(10, 100 - ball_yardline)
	else:
		down += 1
		ytg = maxi(1, ytg - yards)
	if down > 4:
		_finish_or_advance("Turnover on downs", false, true)
	else:
		_finish_or_advance(reason, false, false)

func _finish_or_advance(msg: String, td: bool, turnover: bool) -> void:
	match mode_kind:
		"liveEvent":
			var ct: String = event_def.get("challengeType", "")
			if ct == "passingDrill" and drill_completions >= 2:
				phase = "gameEnded"; game_ended.emit(true); return
			if ct == "rushingDrill" and drill_rush_yds >= 30:
				phase = "gameEnded"; game_ended.emit(true); return
			if ct in ["oklahoma", "comeback"] and td:
				phase = "gameEnded"; game_ended.emit(true); return
			if turnover or drill_attempt >= drill_max:
				phase = "gameEnded"; game_ended.emit(false); return
			drill_attempt += 1
		"h2h", "lvl":
			if td or turnover:
				phase = "gameEnded"; game_ended.emit(td); return
		"season":
			if td or turnover:
				_simulate_cpu_or_end_drive(); return
			elif clock_sec == 0:
				if quarter < 4:
					quarter += 1; clock_sec = 90
					msg = "End of Q%d" % (quarter - 1)
				else:
					phase = "gameEnded"; game_ended.emit(user_score >= cpu_score); return
	play_over_msg = msg
	phase = "playOver"
	phase_changed.emit(phase)

func _simulate_cpu_or_end_drive() -> void:
	if mode_kind in ["h2h", "lvl"]:
		phase = "gameEnded"; game_ended.emit(user_score > 0); return
	if mode_kind == "season":
		# Toggle playable Offense <-> Defense possession in Season!
		is_defense_turn = not is_defense_turn
		ball_yardline = 25; down = 1; ytg = 10
		if clock_sec <= 0 and quarter >= 4:
			phase = "gameEnded"; game_ended.emit(user_score >= cpu_score)
		else:
			if clock_sec <= 0: quarter += 1; clock_sec = 90
			play_over_msg = "YOUR DEFENSE ON FIELD!" if is_defense_turn else "YOUR OFFENSE POSSESSION!"
			select_play(_default_play(), false)
			phase = "playOver"
			phase_changed.emit(phase)
	else:
		phase = "gameEnded"; game_ended.emit(user_score > cpu_score)

func _play_anim(pid: String, anim: String) -> void:
	if _player_nodes.has(pid):
		var ap: AnimationPlayer = _player_nodes[pid].get_node_or_null("AnimationPlayer")
		if not ap or not ap.has_animation(anim) or ap.current_animation == anim:
			return
		var actions := ["QB_Throw", "Catch", "Tackle", "Tackle_Fall", "Kick", "Cut", "Truck", "Spin", "Salute"]
		if ap.is_playing() and ap.current_animation in actions and anim not in actions:
			return
		if anim not in actions and not anim.begins_with("Handoff"):
			ap.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
		ap.speed_scale = 1.0
		ap.play(anim, 0.065 if anim in actions else 0.12)

func _sync_3d_visuals(delta: float) -> void:
	var rec_map := {}
	var name_entries: Array = []
	_carrier_ring.visible = false

	for p in players_state:
		var node: Node3D = _player_nodes.get(p["id"])
		if not node: continue
		node.position = _world_pos(p["x"], p["y"], 0.0)
		var spd := Vector2(p["vx"], p["vy"]).length()
		# The rig faces local -Z. Keep the quarterback looking downfield on the drop.
		if phase != "tackling":
			if p["hasBall"] and _move_kind == "SPIN" and _move_time > 0:
				node.rotation.y = _spin_start - _spin_side * TAU * smoothstep(0.0,1.0,1.0-_move_time/_move_duration)
			elif p["role"] == "QB" and phase in ["liveQB", "ballInAir"]:
				node.rotation.y = lerp_angle(node.rotation.y, 0.0, 1.0 - exp(-18.0 * delta))
			elif str(p["role"]).begins_with("DL") and selected_play.get("id") != "kick_return" and _elapsed_play < 2.2 and p["id"] != _controlled_def_id:
				node.rotation.y = PI
			elif spd > 0.35 and not str(p["role"]).begins_with("OL"):
				node.rotation.y = lerp_angle(node.rotation.y, atan2(-p["vx"], p["vy"]), 1.0 - exp(-16.0 * delta))

		var ap: AnimationPlayer = node.get_node_or_null("AnimationPlayer")
		if ap and phase != "tackling":
			if phase == "liveRunner" and p["hasBall"] and _move_time > 0.0:
				_play_anim(p["id"],{"JUKE":"Cut","TRUCK":"Truck","SPIN":"Spin"}[_move_kind])
			elif phase in ["preSnap", "playbook","kickingWedge"]:
				if str(p["role"]).begins_with("OL") or str(p["role"]).begins_with("DL"):
					_play_anim(p["id"], "PreSnap_OL")
				elif p["role"] == "QB":
					_play_anim(p["id"], "PreSnap_QB")
				else:
					_play_anim(p["id"], "PreSnap")
			elif phase == "liveHandoff":
				if p["role"] == "QB": _play_anim(p["id"], "Handoff_Give")
				elif p["role"] == "HB": _play_anim(p["id"], "Handoff_Take")
				elif str(p["role"]).begins_with("OL"): _play_anim(p["id"], "OL_Block")
				else: _play_anim(p["id"], "Run")
			elif phase == "liveQB" and p["role"] == "QB":
				_play_anim(p["id"], "QB_Dropback" if spd > .55 else "QB_Set")
			elif (str(p["role"]).begins_with("OL") or (str(p["role"]).begins_with("DL") and p["id"] != _controlled_def_id)) and selected_play.get("id") != "kick_return" and _elapsed_play < 2.2:
				_play_anim(p["id"], "OL_Block")
			elif spd > 0.45:
				_play_anim(p["id"], "Run_Carrier" if p["hasBall"] else "Run")
				if ap.current_animation in ["Run", "Run_Carrier"]:
					ap.speed_scale = clampf(spd / 6.25, 0.68, 1.32)
			else:
				_play_anim(p["id"], "Idle")
				ap.speed_scale = 1.0

		if is_defense_turn and p["id"] == _controlled_def_id:
			_carrier_ring.visible = true
			_carrier_ring.position = _world_pos(p["x"], p["y"], 0.06)
		elif (not is_defense_turn) and p["hasBall"]:
			_carrier_ring.visible = true
			_carrier_ring.position = _world_pos(p["x"], p["y"], 0.06)

		if (not is_defense_turn) and p["isOffense"] and p["role"] in ["WR1", "WR2", "TE", "HB", "FB"] and _cam:
			var wpos := _world_pos(p["x"], p["y"], 2.35)
			if not _cam.is_position_behind(wpos):
				rec_map[p["role"]] = {"pos": _cam.unproject_position(wpos), "open": bool(p.get("isOpen", false)), "name": str(p.get("displayName", p["role"]))}
		if ((not is_defense_turn and p["isOffense"]) or (is_defense_turn and p["id"] == _controlled_def_id)) and p["role"] in ["QB", "WR1", "WR2", "TE", "HB", "FB", "LB1", "LB2", "LB3", "S1", "S2", "CB1"] and _cam:
			if phase != "liveQB" and not (phase == "preSnap" and _route_group.visible) and not p["hasBall"] and p["id"] != _controlled_def_id: continue
			var feet_pos := _world_pos(p["x"], p["y"], -0.15)
			if not _cam.is_position_behind(feet_pos):
				name_entries.append({"pos": _cam.unproject_position(feet_pos), "name": str(p.get("displayName", p["role"])), "hasBall": bool(p.get("hasBall", false))})

	if not is_defense_turn and (phase == "liveQB" or (phase == "preSnap" and _route_group.visible)):
		projected_receivers_updated.emit(rec_map)
	else:
		projected_receivers_updated.emit({})
	player_names_projected.emit(name_entries)

	_ball_node.position = _world_pos(ball_state["x"], ball_state["y"], ball_state["z"])
	var winding_up: bool = phase == "ballInAir" and ball_state.get("release",0.0) > 0
	if phase in ["liveRunner", "liveQB", "tackling","touchdown"] or winding_up:
		var holder := _find_player("QB") if winding_up else _find_ball_carrier()
		if not holder.is_empty() and _player_nodes.has(holder["id"]):
			var model: Node3D = _player_nodes[holder["id"]]
			var grip: Node3D = model.get_meta("grip", null)
			if grip:
				_ball_node.global_position = grip.global_position
	if phase == "preSnap" and selected_play.get("id") != "play_fg":
		_ball_node.position = _world_pos(0,ball_yardline-.22,.16)
	elif phase in ["liveHandoff","liveQB"] and _elapsed_play < .16:
		var snap := clampf(_elapsed_play/.16,0,1)
		_ball_node.position = _world_pos(0,ball_yardline-.22,.16).lerp(_ball_node.position,snap)
		_ball_node.position.y += .24*sin(PI*snap)
	if phase == "ballInAir" and not winding_up:
		_ball_node.rotation.z += delta * 18.0
		_target_ring.visible = true
		_target_ring.position = _world_pos(ball_state["tx"], ball_state["ty"], 0.07)
	else:
		_target_ring.visible = false

	_los_bar.position = _world_pos(0.0, float(ball_yardline), 0.03)
	_fd_bar.position = _world_pos(0.0, float(mini(100, ball_yardline + ytg)), 0.03)

	var kicking := phase in ["kickingWedge","kickFlight"]
	if phase in ["returnFlight","touchdown"] or selected_play.get("id") == "kick_return":
		_los_bar.visible = false
		_fd_bar.visible = false
	else:
		_los_bar.visible = not kicking
		_fd_bar.visible = not kicking
	if _cam and kicking:
		var travelled := float(ball_state["y"]) - (ball_yardline - 7.0)
		_cam.position = _world_pos(.35, ball_yardline-12.2 + travelled*.78, 2.3 + float(ball_state["z"])*.64)
		_cam.look_at(_world_pos(float(ball_state["x"]),float(ball_state["y"])+6.0, maxf(1.45,float(ball_state["z"]))))
		return
	if _cam:
		var sx := (randf() - 0.5) * _cam_shake * 0.9
		var sy := (randf() - 0.5) * _cam_shake * 0.9
		var focus := Vector2(float(ball_state["x"]),float(ball_state["y"]))
		var elevation := 10.5 if wide_camera else 8.6
		var behind := 13.2 if wide_camera else 11.0
		var angle := -23.0
		if phase == "returnFlight":
			focus = Vector2(0,6)
			elevation = 14.5
			behind = 17.0
			angle = -21.0
		elif phase == "preSnap":
			elevation = 7.7
			behind = 12.2
			angle = -21.0
			if selected_play.get("id") == "play_fg":
				behind = 11.0
				elevation = 4.3
				angle = -11.0
			elif _route_group.visible:
				elevation = 14.6
				behind = 19.2
				angle = -26.0
		elif phase == "liveQB":
			# Open the pocket view over the first three steps, then follow lateral drift.
			var drop := smoothstep(0.0,.84,_elapsed_play)
			focus.x *= .62
			elevation = lerpf(7.7,12.4 if wide_camera else 10.8,drop)
			behind = lerpf(12.2,14.5 if wide_camera else 12.6,drop)
			angle = lerpf(-21.0,-23.5,drop)
		elif phase == "ballInAir":
			var progress := float(ball_state["p"])
			var arc := sin(PI*progress)
			var lob: bool = ball_state["lob"]
			var travel := Vector2(ball_state["tx"]-ball_state["sx"],ball_state["ty"]-ball_state["sy"])
			focus += travel * minf(.12,1.0-progress) * smoothstep(0.0,.24,progress)
			elevation = lerpf(10.8,8.6,progress) + arc*(4.0 if lob else 1.45)
			behind = lerpf(12.6,10.6,progress) + arc*2.2
			angle = lerpf(-23.5,-30.0,progress) + arc*(8.0 if lob else 3.0)
		elif phase == "touchdown":
			var settle := smoothstep(.1,2.45,_score_time)
			elevation = lerpf(8.1,4.65,settle)
			behind = lerpf(9.4,6.3,settle)
			angle = lerpf(-29.0,-30.5,settle)
			focus.x += (1.0 if focus.x > 0 else -1.0)*settle*1.15
		elif phase in ["liveRunner","tackling","liveHandoff"]:
			var runner := _find_ball_carrier()
			# Leave more field visible inside the sideline during a sweep.
			focus.x = focus.x*.86 + clampf(float(runner.get("vx",0))*.095,-.68,.68)
			elevation = 9.45 if wide_camera else 8.1
			behind = 10.6 if wide_camera else 9.4
			if phase == "tackling":
				var close := smoothstep(.02,.52,_tackle_t)
				focus.x = lerpf(focus.x,float(ball_state["x"]),close)
				elevation -= 1.65*close
				behind -= 1.55*close
			angle = -29.0
		else:
			focus.x *= .55
		var cam_tgt := _world_pos(focus.x+sx,focus.y-behind,elevation+sy)
		var damping := 12.0 if phase == "ballInAir" else (5.4 if phase in ["liveRunner","touchdown"] else 8.0)
		var ease := 1.0-exp(-damping*delta)
		_cam.position = _cam.position.lerp(cam_tgt,ease)
		_cam.rotation_degrees.x = lerpf(_cam.rotation_degrees.x,angle,ease)
		_cam.rotation.y = lerp_angle(_cam.rotation.y,0,ease)

func _begin_return() -> void:
	ball_yardline = 6
	selected_play = {"id":"kick_return","name":"Kickoff Return","category":"Special Teams"}
	_setup_formation(selected_play)
	for i in players_state.size():
		var p: Dictionary = players_state[i]
		p["hasBall"] = false
		if p["role"] == "HB":
			p["x"] = 0.0
			p["y"] = 6.0
		elif p["isOffense"]:
			p["x"] = (i%5-2)*7.5
			p["y"] = 14.0+floorf(i/5.0)*10.0
		else:
			p["x"] = (i-16)*4.5
			p["y"] = 65.0
	phase = "returnFlight"
	phase_changed.emit(phase)
	AudioFX.play_sfx("kick")

func _step_return(delta: float) -> void:
	_return_time += delta
	var t := minf(_return_time/2.9,1.0)
	ball_state["y"] = lerpf(65,6,t)
	ball_state["z"] = 1.6+sin(PI*t)*15
	for p in players_state:
		if not p["isOffense"]:
			p["vy"] = -7.6
			p["y"] += delta*p["vy"]
	if t > .94: _play_anim("o_hb","Catch")
	if t >= 1.0:
		_find_player("HB")["hasBall"] = true
		phase = "liveRunner"
		phase_changed.emit(phase)

func _setup_formation(play: Dictionary) -> void:
	for k in _player_nodes.keys():
		_player_nodes[k].queue_free()
	_player_nodes.clear()

	var los := float(ball_yardline)
	var flip := -1.0 if play_flipped else 1.0
	var routes: Dictionary = play.get("routes", {})

	var specs := [
		["o_qb", "QB", true, 0.0, los - (1.8 if play.get("category", "") == "Run" else 4.2), true, 15],
		["o_hb", "HB", true, -1.6 * flip, los - 6.6, false, 10],
		["o_wr1", "WR1", true, -15.0 * flip, los - 0.5, false, 13],
		["o_wr2", "WR2", true, 15.0 * flip, los - 0.5, false, 84],
		["o_te", "TE", true, 6.5 * flip, los - 0.8, false, 87],
		["o_ol1", "OL1", true, -4.0, los - 0.4, false, 71],
		["o_ol2", "OL2", true, -2.0, los - 0.4, false, 65],
		["o_ol3", "OL3", true, 0.0, los - 0.3, false, 52],
		["o_ol4", "OL4", true, 2.0, los - 0.4, false, 70],
		["o_ol5", "OL5", true, 4.0, los - 0.4, false, 76],
		["o_fb", "FB", true, 1.8 * flip, los - 4.4, false, 44],
		["d_dl1", "DL1", false, -3.5, los + 1.0, false, 95],
		["d_dl2", "DL2", false, -1.0, los + 1.0, false, 97],
		["d_dl3", "DL3", false, 1.5, los + 1.0, false, 94],
		["d_dl4", "DL4", false, 4.0, los + 1.0, false, 99],
		["d_lb1", "LB1", false, -4.5, los + 4.5, false, 58],
		["d_lb2", "LB2", false, 0.0, los + 4.8, false, 54],
		["d_lb3", "LB3", false, 4.5, los + 4.5, false, 90],
		["d_cb1", "CB1", false, -15.0 * flip, los + 4.0, false, 24],
		["d_cb2", "CB2", false, 15.0 * flip, los + 4.0, false, 25],
		["d_s1", "S1", false, -7.0, los + 12.0, false, 20],
		["d_s2", "S2", false, 7.0, los + 12.0, false, 31],
	]

	players_state.clear()
	for sp in specs:
		var rpts: Array = routes.get(sp[1], [])
		var off_side: bool = sp[2]
		var p_dict := {
			"id": sp[0], "role": sp[1], "isOffense": off_side,
			"x": sp[3], "startX": sp[3], "y": sp[4], "vx": 0.0, "vy": 0.0,
			"spd": offense_ovr if (off_side != is_defense_turn) else defense_ovr,
			"hasBall": sp[5], "isOpen": false, "routes": rpts, "wpIdx": 0, "num": sp[6],
			"displayName": sp[1]
		}
		var slot_map := {
			"QB": "QB", "HB": "HB", "WR1": "WR1", "WR2": "WR2", "TE": "TE", "FB": "FB_FLEX",
			"DL1": "DE1", "DL2": "DT1", "DL3": "DT2", "DL4": "DE2",
			"LB1": "OLB1", "LB2": "MLB1", "LB3": "OLB2", "CB1": "CB1", "CB2": "CB2", "S1": "FS", "S2": "SS"
		}
		if play.get("id") == "kick_return": slot_map["HB"] = "KR"
		if play.get("id") == "play_fg": slot_map["QB"] = "K"
		if (off_side != is_defense_turn) and slot_map.has(sp[1]):
			var inst = GameStore.get_instance(GameStore.lineup_slots.get(slot_map[sp[1]], ""))
			if not inst.is_empty():
				var tpl: Dictionary = GameStore.player_by_id.get(inst["templateId"], {})
				p_dict["displayName"] = tpl.get("lastName", sp[1])
				p_dict["num"] = int(tpl.get("jerseyNumber", sp[6]))
				p_dict["agility"] = int(tpl.get("stats",{}).get("AGI",offense_ovr))
				p_dict["spd"] = int(tpl.get("stats", {}).get("SPD", offense_ovr))
		players_state.append(p_dict)

		if _player_scene:
			var pnode: Node3D = _player_scene.instantiate()
			pnode.position = _world_pos(sp[3], sp[4], 0.0)
			pnode.rotation.y = 0.0 if off_side else PI
			if sp[1] in ["HB","FB"]: pnode.scale = Vector3(1.025,.955,1.03)
			if sp[1] in ["WR1","WR2","CB1","CB2"]: pnode.scale = Vector3(.94,1.025,.95)
			if str(sp[1]).begins_with("OL") or str(sp[1]).begins_with("DL"):
				pnode.scale = Vector3(1.16, 1.04, 1.13)
			var tm := user_team if (off_side != is_defense_turn) else cpu_team
			var is_away_white := (off_side == is_defense_turn)
			_tint_player_node(pnode, tm, p_dict["num"], is_away_white, p_dict["displayName"])

			var shad := MeshInstance3D.new()
			var scm := CylinderMesh.new()
			scm.top_radius = 0.56; scm.bottom_radius = 0.56; scm.height = 0.02
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.0, 0.0, 0.0, 0.44)
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			scm.material = smat; shad.mesh = scm; shad.position = Vector3(0.0, 0.015, 0.0)
			pnode.add_child(shad)
			add_child(pnode)
			_player_nodes[sp[0]] = pnode

	ball_state = {"x": 0.0, "y": los - 2.0, "z": 1.2, "sx": 0.0, "sy": los - 2.0, "tx": 0.0, "ty": los, "p": 0.0, "dur": 0.6, "lob": false, "target": ""}
	_rebuild_route_ribbons(play)

func _tint_player_node(root: Node, team: Dictionary, jersey_num: int, away_white: bool, surname: String) -> void:
	var pri := Color(team.get("primaryHex", "#C60C30"))
	var sec := Color(team.get("secondaryHex", "#FFFFFF"))
	var j_col := Color("#e5e6ea") if away_white else pri.darkened(.09)
	var num_col := pri if away_white else Color.WHITE

	var m0 := StandardMaterial3D.new() # Jersey & Socks
	m0.albedo_color = j_col
	m0.roughness = 0.58
	var m1 := StandardMaterial3D.new() # Glossy Helmet & Pants
	m1.albedo_color = sec if team.get("abbr") in ["DAL","NE","LV","DET"] else pri
	var pants := StandardMaterial3D.new()
	pants.albedo_color = pri if away_white else Color("#f7f7f4")
	pants.roughness = 0.82
	m1.metallic = 0.38
	m1.roughness = 0.28
	var m3 := StandardMaterial3D.new() # Facemask/Gloves
	m3.albedo_color = Color("#CBD5E1")
	m3.metallic = 0.62
	m3.roughness = 0.30

	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh and mi.mesh.get_surface_count() >= 4:
			mi.set_surface_override_material(0, m0)
			mi.set_surface_override_material(1, m1)
			mi.set_surface_override_material(3, m3)
			if mi.mesh.get_surface_count() >= 5:
				mi.set_surface_override_material(4, pants)

	# Attach Crisp Chest & Back 3D Jersey Number Labels directly to Spine bone!
	var skel := root.find_children("*", "Skeleton3D", true, false)
	if not skel.is_empty():
		var grip := BoneAttachment3D.new()
		grip.bone_name = "ForearmR"
		skel[0].add_child(grip)
		var socket := Marker3D.new()
		socket.position = Vector3(-0.07, -0.18, -0.04)
		grip.add_child(socket)
		root.set_meta("grip", socket)
		var helmet := BoneAttachment3D.new()
		helmet.bone_name = "Head"
		skel[0].add_child(helmet)
		for side in [-1, 1]:
			var decal := Sprite3D.new()
			decal.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % team["abbr"])
			decal.pixel_size = 0.165 / decal.texture.get_width()
			decal.position = Vector3(0.176 * side, 0.175, 0)
			decal.rotation.y = side * PI / 2
			decal.double_sided = false
			helmet.add_child(decal)
		var ba := BoneAttachment3D.new()
		ba.bone_name = "Spine"
		skel[0].add_child(ba)
		if surname.length() > 3 and not surname.right(1).is_valid_int():
			var nameplate := Label3D.new()
			nameplate.font = ThemeFactory.font_display
			nameplate.text = surname.to_upper()
			nameplate.font_size = 32
			nameplate.pixel_size = minf(.0022, .023 / surname.length())
			nameplate.position = Vector3(0, .271, .192)
			nameplate.modulate = num_col
			nameplate.outline_size = 3
			nameplate.double_sided = false
			ba.add_child(nameplate)
		for side in [Vector3(0, 0.115, -0.19), Vector3(0, 0.115, 0.19)]:
			var l3d := Label3D.new()
			l3d.text = str(jersey_num)
			l3d.font = ThemeFactory.font_display
			l3d.font_size = 53
			l3d.pixel_size = 0.0063
			l3d.double_sided = false
			l3d.modulate = num_col
			l3d.outline_modulate = Color(0, 0, 0, 0.9)
			l3d.outline_size = 4
			l3d.position = side
			if side.z < 0: l3d.rotation_degrees = Vector3(0, 180, 0)
			ba.add_child(l3d)

func _rebuild_route_ribbons(play: Dictionary) -> void:
	for c in _route_group.get_children():
		c.queue_free()
	var flip := -1.0 if play_flipped else 1.0
	var routes: Dictionary = play.get("routes", {})
	_route_group.visible = false
	for role in routes.keys():
		var ps := _find_player(role)
		if ps.is_empty(): continue
		var is_pri: bool = (role == play.get("primaryTarget", ""))
		var col := Color("#38BDF8") if is_defense_turn else (Color("#FB923C") if is_pri else Color("#FACC15"))
		var prev := _world_pos(ps["x"], ps["y"], 0.09)
		for wp in routes[role]:
			var nxt := _world_pos(ps["x"] + float(wp[0]) * flip, float(ball_yardline) + float(wp[1]), 0.09)
			var d := nxt - prev
			var length := maxf(0.2, Vector2(d.x, d.z).length())
			var seg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32, 0.03, length)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = col
			mat.emission_enabled = true
			mat.emission = col
			mat.emission_energy_multiplier = 0.8
			bm.material = mat
			seg.mesh = bm
			seg.position = (prev + nxt) * 0.5
			seg.rotation.y = atan2(d.x, d.z)
			_route_group.add_child(seg)
			if wp == routes[role].back() and d.length_squared() > .01:
				for side in [-1,1]:
					var arrow := MeshInstance3D.new()
					var tip := BoxMesh.new()
					tip.size = Vector3(.34,.035,1.45)
					tip.material = mat
					arrow.mesh = tip
					arrow.position = nxt-d.normalized().rotated(Vector3.UP,side*.58)*.66
					arrow.rotation.y = seg.rotation.y+side*.58
					_route_group.add_child(arrow)
			prev = nxt

func _find_player(role: String) -> Dictionary:
	for p in players_state:
		if p["role"] == role: return p
	return {}

func _find_ball_carrier() -> Dictionary:
	for p in players_state:
		if p["hasBall"]: return p
	return {}

func _spawn_goalpost(base_pos: Vector3) -> void:
	var gp := Node3D.new()
	gp.position = base_pos
	var ym := StandardMaterial3D.new()
	ym.albedo_color = Color("#FACC15")
	ym.metallic = 0.3; ym.roughness = 0.35
	var segs := [
		[Vector3(0, 1.5, 0), Vector3(0.14, 3.0, 0.14)],
		[Vector3(0, 3.0, 0), Vector3(5.6, 0.12, 0.12)],
		[Vector3(-2.8, 6.2, 0), Vector3(0.11, 6.4, 0.11)],
		[Vector3(2.8, 6.2, 0), Vector3(0.11, 6.4, 0.11)],
	]
	for s in segs:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = s[1]; bm.material = ym
		mi.mesh = bm; mi.position = s[0]; gp.add_child(mi)
	add_child(gp)

func _build_scoreboard() -> void:
	var face := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(30.6, 10.6)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#0e1621")
	panel.material = mat
	face.mesh = panel
	face.position = Vector3(0,21,-76.45)
	add_child(face)
	for side in [-1,1]:
		var logo := Sprite3D.new()
		var team := user_team if side < 0 else cpu_team
		logo.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % team["abbr"])
		logo.position = Vector3(side*11.8,0,.1)
		logo.pixel_size = 6.1 / logo.texture.get_width()
		face.add_child(logo)
	_scoreboard = Label3D.new()
	_scoreboard.font = ThemeFactory.font_display
	_scoreboard.font_size = 112
	_scoreboard.pixel_size = .038
	_scoreboard.modulate = Color("#ffdf86")
	_scoreboard.position.z = .1
	face.add_child(_scoreboard)

# A local random stream keeps crowd variation independent of match results.
func _build_sidelines() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2016
	var home := Color(user_team.get("primaryHex", "#a81525"))
	var away := Color(cpu_team.get("primaryHex", "#123566"))
	var colors := [home.darkened(.44), away.darkened(.3), Color("#c9c4bb"), Color("#364455"), Color("#75787c"), Color("#19212b")]
	var blocks := []
	var people := []
	blocks.append([Vector3(0,-.09,0), Vector3(68,.12,132), Color("#465924")])
	for side in [-1,1]:
		var club := home if side == -1 else away
		blocks.append([Vector3(side*27.05,.01,0),Vector3(1.12,.035,120),Color.WHITE])
		blocks.append([Vector3(side*33.45,.66,0),Vector3(.24,1.32,132),club.darkened(.34)])
		blocks.append([Vector3(0,.65,side*65.8),Vector3(67,1.3,.2),club])
		for z in [-50,50]:
			blocks.append([Vector3(side*26.6,.28,z),Vector3(.14,.56,.14),Color.ORANGE_RED])
		for z in range(-21,22,14):
			blocks.append([Vector3(side*31.6,.4,z),Vector3(.78,.19,5.7),Color.LIGHT_GRAY])
			blocks.append([Vector3(side*31.9,.74,z),Vector3(.15,.65,5.7),Color.SLATE_GRAY])
			blocks.append([Vector3(side*31,.44,z+3.4),Vector3(.7,.88,.7),Color.ORANGE_RED])
			blocks.append([Vector3(side*31,.92,z+3.4),Vector3(.72,.12,.72),Color.WHITE])
		for n in range(44):
			var x: float = side * rng.randf_range(28.45,30.4)
			var z := rng.randf_range(-27,27)
			var shirt := Color("#bbc1cb") if n%4 == 0 else club.darkened(.25)
			people.append([Vector3(x,1.19,z), Vector3(.48,.85,.66),shirt])
			people.append([Vector3(x,1.73,z), Vector3(.35,.39,.35),club if n%4 else Color("#a66b48")])
			for foot in [-.16,.16]:
				blocks.append([Vector3(x,.46,z+foot),Vector3(.18,.92,.18),Color("#616573")])
		for row in range(22):
			var height := 1.6 + row*.5
			for seat in range(-94,95, 1 if row < 9 else 2):
				if abs(seat)%18 < 2: continue
				var pos := Vector3(side*(34+row*.84),height,seat*.69)
				_add_fan(people, pos, colors, rng)
				if abs(seat)*.69 < 33+row*.84:
					_add_fan(people, Vector3(seat*.69,height,side*(66.4+row*.84)), colors,rng)
	_batch_stadium(blocks, BoxMesh.new())
	var body := SphereMesh.new()
	body.radial_segments = 4
	body.rings = 1
	_batch_stadium(people, body)

func _add_fan(batch: Array, pos: Vector3, colors: Array, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(.55,.97)
	batch.append([pos+Vector3.UP*(h*.48),Vector3(.76,h,.76),colors[rng.randi_range(0,colors.size()-1)]])
	batch.append([pos+Vector3.UP*h,Vector3(.37,.38,.37),Color("#ae805e").darkened(rng.randf_range(0,.65))])

func _batch_stadium(batch: Array, shape: PrimitiveMesh) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	shape.material = mat
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = shape
	mesh.instance_count = batch.size()
	for i in batch.size():
		mesh.set_instance_transform(i,Transform3D(Basis.from_scale(batch[i][1]),batch[i][0]))
		mesh.set_instance_color(i,batch[i][2])
	var group := MultiMeshInstance3D.new()
	group.multimesh = mesh
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)
