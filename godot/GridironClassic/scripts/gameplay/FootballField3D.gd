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

var phase: String = "playbook" # playbook | preSnap | liveQB | ballInAir | liveRunner | kickingWedge | playOver | gameEnded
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
var _player_scene: PackedScene
var _stadium_scene: PackedScene

var _elapsed_play: float = 0.0
var _clock_accum: float = 0.0
var _skill_cd: float = 0.0
var _cam_shake: float = 0.0

func configure_match(ctx: Dictionary) -> void:
	mode_kind = ctx.get("kind", "liveEvent")
	user_team = GameStore.team_by_abbr.get(GameStore.profile.get("favoriteTeam", "KC"), GameStore.teams[0])
	offense_ovr = int(GameStore.computed_ovr.get("off", 75))
	defense_ovr = int(GameStore.computed_ovr.get("def", 75))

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
	select_play(GameStore.plays[3] if GameStore.plays.size() > 3 else GameStore.plays[0], false)
	AudioFX.set_crowd_active(true)

func _exit_tree() -> void:
	AudioFX.set_crowd_active(false)

func _build_environment_and_lights() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("#0C1930")
	mat.sky_horizon_color = Color("#2C528C")
	mat.ground_bottom_color = Color("#0A130D")
	mat.ground_horizon_color = Color("#1B3B24")
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.45
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 165, 0)
	sun.light_energy = 1.85
	sun.shadow_enabled = true
	add_child(sun)

	for sx in [-42.0, 42.0]:
		for sz in [-44.0, 44.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(sx, 31.0, sz)
			l.omni_range = 90.0
			l.light_energy = 1.8
			l.light_color = Color("#FFF4E0")
			add_child(l)

	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.position = Vector3(0, 9.4, -ball_yardline + 60.0 + 12.5)
	_cam.rotation_degrees = Vector3(-23.5, 0, 0)
	_cam.current = true
	add_child(_cam)

func _build_stadium_and_turf() -> void:
	_stadium_scene = load("res://assets/models/stadium_bowl.glb")
	if _stadium_scene:
		var stad = _stadium_scene.instantiate()
		var crowd_tex := ThemeFactory.get_tex("res://assets/textures/stadium_crowd.png")
		if crowd_tex:
			var cmat := StandardMaterial3D.new()
			cmat.albedo_texture = crowd_tex
			cmat.albedo_color = Color(0.68, 0.72, 0.78)
			cmat.uv1_scale = Vector3(5, 2, 5)
			cmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			cmat.roughness = 0.88
			for ch in stad.find_children("*", "MeshInstance3D", true, false):
				var mi := ch as MeshInstance3D
				if mi.mesh and mi.mesh.get_surface_count() > 0:
					mi.set_surface_override_material(0, cmat)
		add_child(stad)

	# 2K Turf Plane: 54m wide x 120m long centered at z=0 (yard 0 -> z=+50, yard 100 -> z=-50)
	var turf_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(54.0, 120.0)
	var tm := StandardMaterial3D.new()
	tm.albedo_texture = ThemeFactory.get_tex("res://assets/textures/field_turf_2k.png")
	tm.roughness = 0.88
	pm.material = tm
	turf_mi.mesh = pm
	add_child(turf_mi)

	# Painted Team Endzones & Yellow Field Goalposts
	for side_cfg in [
		{"z": 55.0, "gp_z": 60.0, "hex": user_team.get("primaryHex", "#E31837")},
		{"z": -55.0, "gp_z": -60.0, "hex": cpu_team.get("primaryHex", "#00338D")},
	]:
		var ez := MeshInstance3D.new()
		var ep := PlaneMesh.new()
		ep.size = Vector2(50.5, 9.6)
		var em := StandardMaterial3D.new()
		var col := Color(side_cfg["hex"])
		col.a = 0.82
		em.albedo_color = col
		em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ep.material = em
		ez.mesh = ep
		ez.position = Vector3(0, 0.02, side_cfg["z"])
		add_child(ez)

		_spawn_goalpost(Vector3(0, 0, side_cfg["gp_z"]))

	_los_bar = _make_field_bar(Color("#38BDF8"), 0.25)
	_fd_bar = _make_field_bar(Color("#FACC15"), 0.25)

	_route_group = Node3D.new()
	add_child(_route_group)

	# Carrier Ring & Ball Landing Ring
	_carrier_ring = _make_ring(Color("#FACC15"), 0.95)
	_target_ring = _make_ring(Color("#38BDF8"), 1.3)
	_target_ring.visible = false

	# Prolate Leather Football
	_ball_node = Node3D.new()
	var fb_mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.44
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#7A3E1D")
	fm.roughness = 0.55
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
	m.emission_energy_multiplier = 0.9
	bm.material = m
	mi.mesh = bm
	mi.position = Vector3(0, 0.03, 0)
	add_child(mi)
	return mi

func _make_ring(col: Color, rad: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = rad * 0.8
	tm.outer_radius = rad
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.2
	tm.material = m
	mi.mesh = tm
	mi.position = Vector3(0, 0.05, 0)
	add_child(mi)
	return mi

# Coordinate helper: yard y (0..100) maps to 3D world z = 50.0 - y (offense drives toward -Z endzone!)
func _world_pos(x: float, y: float, height: float = 0.0) -> Vector3:
	return Vector3(x, height, 50.0 - y)

func select_play(play: Dictionary, enter_presnap: bool = true, keep_flip: bool = false) -> void:
	selected_play = play
	if not keep_flip:
		play_flipped = false
	was_countered = false
	_setup_formation(play)
	if not enter_presnap:
		phase = "playbook"
		phase_changed.emit(phase)
		return
	if play.get("id", "") == "play_fg":
		kick_aim_deg = 0.0
		kick_power_fill = 0.0
		phase = "kickingWedge"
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
	if phase != "preSnap": return
	play_flipped = not play_flipped
	_setup_formation(selected_play)

func snap_ball() -> void:
	if phase != "preSnap": return
	for c in _route_group.get_children():
		c.queue_free()
	_elapsed_play = 0.0
	_clock_accum = 0.0
	was_countered = selected_play.get("id", "") in countered_ids
	AudioFX.play_sfx("snap")
	if was_countered:
		banner_triggered.emit("COUNTERED!", true)
	if selected_play.get("category", "") == "Run":
		for i in range(players_state.size()):
			players_state[i]["hasBall"] = (players_state[i]["role"] == "HB")
		phase = "liveRunner"
	else:
		phase = "liveQB"
	phase_changed.emit(phase)

func throw_pass(role: String, is_lob: bool, lead: Vector2 = Vector2.ZERO) -> void:
	if phase != "liveQB": return
	var qb := _find_player("QB")
	var tgt := _find_player(role)
	if qb.is_empty() or tgt.is_empty(): return
	if _player_nodes.has("o_qb"):
		var ap: AnimationPlayer = _player_nodes["o_qb"].get_node_or_null("AnimationPlayer")
		if ap and ap.has_animation("QB_Throw"): ap.play("QB_Throw")

	var lead_x := clampf(lead.x * 0.08, -6.0, 6.0)
	var lead_y := clampf(-lead.y * 0.08, -2.0, 8.0)
	var t_lead := 0.78 if is_lob else 0.42
	ball_state = {
		"x": qb["x"], "y": qb["y"], "z": 2.0,
		"sx": qb["x"], "sy": qb["y"],
		"tx": clampf(tgt["x"] + tgt["vx"] * t_lead + lead_x, -24.0, 24.0),
		"ty": mini(108.0, tgt["y"] + tgt["vy"] * t_lead + lead_y),
		"p": 0.0, "dur": 0.85 if is_lob else 0.45, "lob": is_lob, "target": tgt["id"]
	}
	for i in range(players_state.size()):
		players_state[i]["hasBall"] = false
	phase = "ballInAir"
	phase_changed.emit(phase)

func throw_ball_away() -> void:
	if phase == "liveQB":
		_end_play(0, false, false, "Thrown away")

func trigger_skill_move(move_name: String) -> void:
	if (phase != "liveRunner" and phase != "liveQB") or _skill_cd > 0.0:
		return
	_skill_cd = 0.75
	banner_triggered.emit(move_name, false)
	for i in range(players_state.size()):
		if players_state[i]["hasBall"]:
			if move_name == "JUKE":
				players_state[i]["x"] = clampf(players_state[i]["x"] + (-2.5 if randf() < 0.5 else 2.5), -25.0, 25.0)
			else:
				players_state[i]["y"] = minf(102.0, players_state[i]["y"] + 2.4)
			return

func perform_swipe_kick(pwr: float) -> void:
	if phase != "kickingWedge": return
	kick_power_fill = clampf(pwr, 0.2, 1.0)
	var dist_yds := (100 - ball_yardline) + 17
	var good := absf(kick_aim_deg) <= 11.5 and kick_power_fill >= minf(0.88, float(dist_yds) / 68.0)
	AudioFX.play_sfx("kick")
	if _player_nodes.has("o_qb"):
		var ap: AnimationPlayer = _player_nodes["o_qb"].get_node_or_null("AnimationPlayer")
		if ap and ap.has_animation("Kick"): ap.play("Kick")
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
			phase = "gameEnded"
			game_ended.emit(true)
		elif drill_attempt >= drill_max:
			phase = "gameEnded"
			game_ended.emit(false)
		else:
			drill_attempt += 1
			phase = "playbook"
			phase_changed.emit(phase)
	else:
		_simulate_cpu_or_end_drive()

func next_play() -> void:
	phase = "playbook"
	phase_changed.emit(phase)

func _physics_process(delta: float) -> void:
	if _skill_cd > 0.0: _skill_cd = maxf(0.0, _skill_cd - delta)
	if _cam_shake > 0.0: _cam_shake = maxf(0.0, _cam_shake - delta * 2.5)

	_sync_3d_visuals(delta)

	if phase not in ["liveQB", "ballInAir", "liveRunner"]:
		return

	_elapsed_play += delta
	_clock_accum += delta
	if _clock_accum >= 1.0:
		_clock_accum -= 1.0
		if clock_sec > 0: clock_sec -= 1

	var flip_s := -1.0 if play_flipped else 1.0
	var pocket_lock := 0.35 if was_countered else 2.8

	for i in range(players_state.size()):
		var p = players_state[i]
		if p["hasBall"]:
			var spd := 6.2 + (float(p["spd"]) - 70.0) * 0.075 + (1.2 if auto_sprint else 0.0)
			var dx := stick_vec.x * spd
			var dy := -stick_vec.y * spd
			p["vx"] = dx
			p["vy"] = dy
			p["x"] = clampf(p["x"] + dx * delta, -26.5, 26.5)
			p["y"] = clampf(p["y"] + dy * delta, 1.0, 104.0)
			ball_state["x"] = p["x"]
			ball_state["y"] = p["y"]
			ball_state["z"] = 1.25
		elif p["isOffense"] and str(p["role"]).begins_with("OL"):
			var tgt_y := float(ball_yardline) - (1.4 if phase == "liveQB" else 0.2)
			p["vy"] = (tgt_y - p["y"]) * 2.5
			p["y"] += p["vy"] * delta
		elif p["isOffense"] and not p["routes"].is_empty():
			var idx := int(p["wpIdx"])
			if idx < p["routes"].size():
				var wp = p["routes"][idx]
				var spd_r := 5.8 + (float(p["spd"]) - 70.0) * 0.075
				var tx: float = p["startX"] + float(wp[0]) * flip_s
				var ty: float = float(ball_yardline) + float(wp[1])
				var dir := Vector2(tx - p["x"], ty - p["y"])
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
			var tgt_x := float(carrier.get("x", 0.0))
			var tgt_y := float(carrier.get("y", float(ball_yardline)))
			var is_dl := str(p["role"]).begins_with("DL")
			var blocked := is_dl and _elapsed_play < pocket_lock
			if not blocked:
				var spd_d := 5.1 + (float(p["spd"]) - 70.0) * 0.06 + (1.8 if was_countered else 0.0)
				var dvec := Vector2(tgt_x - p["x"], tgt_y - p["y"])
				if dvec.length() > 0.2:
					dvec = dvec.normalized()
					p["vx"] = dvec.x * spd_d
					p["vy"] = dvec.y * spd_d
					p["x"] += p["vx"] * delta
					p["y"] += p["vy"] * delta
		players_state[i] = p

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
		ball_state["p"] = minf(1.0, float(ball_state["p"]) + delta / float(ball_state["dur"]))
		var pr := float(ball_state["p"])
		ball_state["x"] = lerpf(ball_state["sx"], ball_state["tx"], pr)
		ball_state["y"] = lerpf(ball_state["sy"], ball_state["ty"], pr)
		ball_state["z"] = 2.0 + sin(pr * PI) * (7.2 if ball_state["lob"] else 2.2)
		if pr >= 1.0:
			_resolve_pass_arrival()
		return

	# Touchdown & Tackle detection
	var bc := _find_ball_carrier()
	if not bc.is_empty():
		if float(bc["y"]) >= 100.0:
			AudioFX.play_sfx("cheer")
			banner_triggered.emit("TOUCHDOWN!", false)
			_end_play(100 - ball_yardline, true, false, "TOUCHDOWN!")
			return
		for d in players_state:
			if not d["isOffense"]:
				var dist := Vector2(d["x"] - bc["x"], d["y"] - bc["y"]).length()
				if dist < 1.05:
					_cam_shake = 0.65
					AudioFX.play_sfx("hit")
					AudioFX.play_sfx("whistle")
					if _player_nodes.has(d["id"]):
						var ap: AnimationPlayer = _player_nodes[d["id"]].get_node_or_null("AnimationPlayer")
						if ap and ap.has_animation("Tackle"): ap.play("Tackle")
					var gained := int(round(bc["y"])) - ball_yardline
					banner_triggered.emit("SACKED!" if gained < 0 else "TACKLED!", gained < 0)
					_end_play(gained, false, false, "Tackled after %d yd" % gained)
					return

func _resolve_pass_arrival() -> void:
	var tid: String = ball_state.get("target", "")
	for i in range(players_state.size()):
		if players_state[i]["id"] == tid:
			var wr = players_state[i]
			var near := 99.0
			for d in players_state:
				if not d["isOffense"]:
					near = minf(near, Vector2(d["x"] - wr["x"], d["y"] - wr["y"]).length())
			var prob := 0.92 if near > 2.3 else (0.72 if near > 1.2 else 0.45)
			var roll := randf()
			if roll <= prob:
				players_state[i]["hasBall"] = true
				drill_completions += 1
				AudioFX.play_sfx("cheer")
				banner_triggered.emit("CATCH!", false)
				if _player_nodes.has(tid):
					var ap: AnimationPlayer = _player_nodes[tid].get_node_or_null("AnimationPlayer")
					if ap and ap.has_animation("Catch"): ap.play("Catch")
				if players_state[i]["y"] >= 100.0:
					_end_play(100 - ball_yardline, true, false, "TOUCHDOWN PASS!")
				else:
					phase = "liveRunner"
					phase_changed.emit(phase)
			elif near < 1.3 and roll > 0.88:
				AudioFX.play_sfx("whistle")
				banner_triggered.emit("INTERCEPTED!", true)
				_end_play(0, false, true, "INTERCEPTED!")
			else:
				AudioFX.play_sfx("whistle")
				banner_triggered.emit("INCOMPLETE!", true)
				_end_play(0, false, false, "Incomplete pass")
			return

func _end_play(yards: int, td: bool, turnover: bool, reason: String) -> void:
	var pname: String = selected_play.get("name", "Play")
	if selected_play.get("category", "") == "Run":
		drill_rush_yds += maxi(0, yards)
	else:
		drill_pass_yds += maxi(0, yards)
	play_film.append({"name": pname, "yards": yards, "countered": was_countered, "summary": reason})

	if td:
		user_score += 7
		ball_yardline = 25
		down = 1
		ytg = 10
		_finish_or_advance(reason, true, false)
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
		if randf() < (0.25 if defense_ovr > 85 else 0.40):
			cpu_score += [3, 7].pick_random()
		clock_sec = maxi(0, clock_sec - 22)
		ball_yardline = 25; down = 1; ytg = 10
		if clock_sec == 0 and quarter >= 4:
			phase = "gameEnded"; game_ended.emit(user_score >= cpu_score)
		else:
			if clock_sec == 0: quarter += 1; clock_sec = 90
			play_over_msg = "Possession Change"
			phase = "playOver"
			phase_changed.emit(phase)
	else:
		phase = "gameEnded"; game_ended.emit(user_score > cpu_score)

func _sync_3d_visuals(delta: float) -> void:
	var rec_map := {}
	var name_entries: Array = []
	_carrier_ring.visible = false
	for p in players_state:
		var node: Node3D = _player_nodes.get(p["id"])
		if not node: continue
		node.position = _world_pos(p["x"], p["y"], 0.0)
		var spd := Vector2(p["vx"], p["vy"]).length()
		if spd > 0.35:
			var tgt_yaw := atan2(p["vx"], -p["vy"])
			node.rotation.y = lerp_angle(node.rotation.y, tgt_yaw + PI, 0.25)

		var ap: AnimationPlayer = node.get_node_or_null("AnimationPlayer")
		if ap:
			if phase == "preSnap":
				if ap.current_animation != "PreSnap" and ap.has_animation("PreSnap"): ap.play("PreSnap")
			elif spd > 0.45:
				if ap.current_animation != "Run" and ap.has_animation("Run"): ap.play("Run")
				ap.speed_scale = clampf(spd / 5.2, 0.75, 1.55)
			elif ap.current_animation == "Run":
				if ap.has_animation("Idle"): ap.play("Idle")
				ap.speed_scale = 1.0

		if p["hasBall"]:
			_carrier_ring.visible = true
			_carrier_ring.position = _world_pos(p["x"], p["y"], 0.06)

		if p["isOffense"] and p["role"] in ["WR1", "WR2", "TE", "HB", "FB"] and _cam:
			var wpos := _world_pos(p["x"], p["y"], 2.35)
			if not _cam.is_position_behind(wpos):
				rec_map[p["role"]] = {
					"pos": _cam.unproject_position(wpos),
					"open": bool(p.get("isOpen", false)),
					"name": str(p.get("displayName", p["role"])),
				}
		if p["isOffense"] and p["role"] in ["QB", "WR1", "WR2", "TE", "HB", "FB"] and _cam:
			var feet_pos := _world_pos(p["x"], p["y"], -0.15)
			if not _cam.is_position_behind(feet_pos):
				name_entries.append({
					"pos": _cam.unproject_position(feet_pos),
					"name": str(p.get("displayName", p["role"])),
					"hasBall": bool(p.get("hasBall", false)),
				})

	if phase in ["liveQB", "preSnap"]:
		projected_receivers_updated.emit(rec_map)
	player_names_projected.emit(name_entries)

	_ball_node.position = _world_pos(ball_state["x"], ball_state["y"], ball_state["z"])
	if phase == "ballInAir":
		_ball_node.rotation.z += delta * 18.0
		_target_ring.visible = true
		_target_ring.position = _world_pos(ball_state["tx"], ball_state["ty"], 0.07)
	else:
		_target_ring.visible = false

	_los_bar.position = _world_pos(0.0, float(ball_yardline), 0.03)
	_fd_bar.position = _world_pos(0.0, float(mini(100, ball_yardline + ytg)), 0.03)

	if _cam:
		var sx := (randf() - 0.5) * _cam_shake * 0.9
		var sy := (randf() - 0.5) * _cam_shake * 0.9
		var cam_tgt := Vector3(float(ball_state["x"]) * 0.42 + sx, (9.4 if wide_camera else 7.4) + sy, (50.0 - float(ball_state["y"])) + (12.5 if wide_camera else 9.8))
		_cam.position = _cam.position.lerp(cam_tgt, 0.14)
		_cam.rotation_degrees = Vector3(-23.5, 0.0, 0.0)

func _setup_formation(play: Dictionary) -> void:
	for k in _player_nodes.keys():
		_player_nodes[k].queue_free()
	_player_nodes.clear()

	var los := float(ball_yardline)
	var flip := -1.0 if play_flipped else 1.0
	var routes: Dictionary = play.get("routes", {})

	var specs := [
		["o_qb", "QB", true, 0.0, los - 4.0, true, 15],
		["o_hb", "HB", true, -1.8 * flip, los - 6.5, false, 10],
		["o_wr1", "WR1", true, -15.0 * flip, los - 0.5, false, 13],
		["o_wr2", "WR2", true, 15.0 * flip, los - 0.5, false, 84],
		["o_te", "TE", true, 6.5 * flip, los - 0.8, false, 87],
		["o_ol1", "OL1", true, -4.0, los - 0.4, false, 71],
		["o_ol2", "OL2", true, -2.0, los - 0.4, false, 65],
		["o_ol3", "OL3", true, 0.0, los - 0.3, false, 52],
		["o_ol4", "OL4", true, 2.0, los - 0.4, false, 70],
		["o_ol5", "OL5", true, 4.0, los - 0.4, false, 76],
		["o_fb", "FB", true, 1.8 * flip, los - 4.5, false, 44],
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
		var p_dict := {
			"id": sp[0], "role": sp[1], "isOffense": sp[2],
			"x": sp[3], "startX": sp[3], "y": sp[4], "vx": 0.0, "vy": 0.0,
			"spd": offense_ovr if sp[2] else defense_ovr,
			"hasBall": sp[5], "isOpen": false, "routes": rpts, "wpIdx": 0, "num": sp[6],
			"displayName": sp[1]
		}
		if sp[2]:
			var slot_map := {"QB": "QB", "HB": "HB", "WR1": "WR1", "WR2": "WR2", "TE": "TE", "FB": "FB_FLEX"}
			if slot_map.has(sp[1]):
				var inst = GameStore.get_instance(GameStore.lineup_slots.get(slot_map[sp[1]], ""))
				if not inst.is_empty():
					var tpl: Dictionary = GameStore.player_by_id.get(inst["templateId"], {})
					p_dict["displayName"] = tpl.get("lastName", sp[1])
					p_dict["num"] = int(tpl.get("jerseyNumber", sp[6]))
					p_dict["spd"] = int(tpl.get("stats", {}).get("SPD", offense_ovr))
		players_state.append(p_dict)

		if _player_scene:
			var pnode: Node3D = _player_scene.instantiate()
			pnode.position = _world_pos(sp[3], sp[4], 0.0)
			pnode.rotation.y = PI if sp[2] else 0.0
			_tint_player_node(pnode, user_team if sp[2] else cpu_team)
			var shad := MeshInstance3D.new()
			var scm := CylinderMesh.new()
			scm.top_radius = 0.54
			scm.bottom_radius = 0.54
			scm.height = 0.02
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.0, 0.0, 0.0, 0.44)
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			scm.material = smat
			shad.mesh = scm
			shad.position = Vector3(0.0, 0.015, 0.0)
			pnode.add_child(shad)
			add_child(pnode)
			_player_nodes[sp[0]] = pnode

	ball_state = {"x": 0.0, "y": los - 4.0, "z": 1.2, "sx": 0.0, "sy": los - 4.0, "tx": 0.0, "ty": los, "p": 0.0, "dur": 0.6, "lob": false, "target": ""}
	_rebuild_route_ribbons(play)

func _tint_player_node(root: Node, team: Dictionary) -> void:
	var pri := Color(team.get("primaryHex", "#C60C30"))
	var sec := Color(team.get("secondaryHex", "#FFFFFF"))
	var m0 := StandardMaterial3D.new()
	m0.albedo_color = pri
	m0.roughness = 0.55
	var m1 := StandardMaterial3D.new()
	m1.albedo_color = sec
	m1.metallic = 0.35
	m1.roughness = 0.35
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh and mi.mesh.get_surface_count() >= 2:
			mi.set_surface_override_material(0, m0)
			mi.set_surface_override_material(1, m1)

func _rebuild_route_ribbons(play: Dictionary) -> void:
	for c in _route_group.get_children():
		c.queue_free()
	var flip := -1.0 if play_flipped else 1.0
	var routes: Dictionary = play.get("routes", {})
	for role in routes.keys():
		var ps := _find_player(role)
		if ps.is_empty(): continue
		var is_pri: bool = (role == play.get("primaryTarget", ""))
		var col := Color("#FB923C") if is_pri else Color("#FACC15")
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
	ym.metallic = 0.3
	ym.roughness = 0.35
	var segs := [
		[Vector3(0, 1.5, 0), Vector3(0.14, 3.0, 0.14)],
		[Vector3(0, 3.0, 0), Vector3(5.6, 0.12, 0.12)],
		[Vector3(-2.8, 6.2, 0), Vector3(0.11, 6.4, 0.11)],
		[Vector3(2.8, 6.2, 0), Vector3(0.11, 6.4, 0.11)],
	]
	for s in segs:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = s[1]
		bm.material = ym
		mi.mesh = bm
		mi.position = s[0]
		gp.add_child(mi)
	add_child(gp)
