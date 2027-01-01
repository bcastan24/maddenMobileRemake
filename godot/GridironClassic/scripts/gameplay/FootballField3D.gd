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
signal scramble_changed(on: bool)
signal shed_graded(timing: String, won: bool)
const FAKE_TIME := .6 # Play action: how long the handoff is sold before he sets up.
const SHED_CYCLE := 1.15 # One sweep of the block-shedding meter.
const SHED_PEAK := .68
const SHED_OK := .17
var _fake := false
var _fake_x := 0.0
var _queued_throw: Array = []
var _air_t := 0.0 # Since the ball left the passer's hand.
var _vis_t := 0.0
var scrambling := false # Tucked and running. Stays on until the button is pressed again.
var _scramble_t := 0.0
var _edge_climb := "" # The linebacker the tight end goes up to when a tackle has the end man.
var _edge := 0.0 # Side an outside run is headed for, whether pitched or handed off.
var _run_fit := false
var _carrier_role := "HB"
var _toss := 0.0 # Side of the field a pitch is headed for; zero on a handoff.
var paused := false
var timeouts := [3,3] # User, opponent.
var clock_running := false # Between plays. During one it always runs.
var conversion := "" # After a touchdown: choice, then kick or two.
var play_over_sub := ""
var opened_on_defense := false
var _clock_hold := 0.0 # A brief stop, such as for a runner who went out of bounds.
var _dead := "" # Why the last play ended: incomplete, out, or a tackle in bounds.
var _spot := 0.0 # Where the ball changed hands.
var _safety := false
var _warned := false # Two-minute warning given this half.
var _warning_due := false
var _series := 0 # Possessions finished in overtime.
var _cpu_front := "4-3 Over"
var _cpu_ovr := 76
var _cpu_call := {} # The defense the opponent has called, from the same playbook the user has.
var _shown: Array = [] # Fronts he has come out in lately.
var _line_match := {"DL1":"OL1","DL2":"OL2","DL3":"OL4","DL4":"OL5"}
var _free_ol := "OL3"
var _run_hole := 0.0
var _run_fits := {} # On an inside run: which lead blocker or spare lineman has which man.
var _toss_from := Vector3.ZERO
var _frost := 0.0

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
const HANDOFF_TIME := .42 # The ball settles in the runner's hands here.
const DEEPEST_ALIGN := 106.0 # The end line is at 110.
const DEEPEST_DROP := 107.0
const GRIP := Vector3(-.075,-.075,-.01) # Ball center from the right wrist.
const TOSS_RELEASE := .34 # The ball leaves the quarterback's hands.
const TOSS_FLIGHT := .44
const Rules := preload("res://scripts/gameplay/Rules.gd")
const QUARTER := 180 # Seconds. The clock now runs between plays, as it does on Sundays.
const Playbook := preload("res://scripts/gameplay/Playbook.gd")
const DROP_DEPTH := 6.4
const SLIDE_TIME := 1.05
const DRILL_LANE := 8.0 # Half the width of the one-on-one lane.
const DRILL_SPOT := 85
const TACKLE_TIME := 1.15 # Long enough for both men to hit the turf and settle.
const DIVE_TIME := .28
const GAITS := ["Jog","Run","Jog_Carrier","Run_Carrier"]
const ACTIONS := ["QB_Throw","Catch","Swat","Tackle","Tackle_Fall","Fall_Forward","Fall_Left","Fall_Right","Knockdown","Stumble","Dive","Kick","Slide","Cut","Truck","Spin","Salute","StiffArm","Shed","Spike","Kneel"]
const SWITCH_ORDER := ["LB1","LB2","LB3","S1","S2","CB1","CB2","DL1","DL2","DL3","DL4"]
var _steered := false # Has the user taken over the current runner yet?
var _move_dir := Vector2.ZERO
var _move_kind := ""
var _player_scene: PackedScene
var _stadium_scene: PackedScene

var _elapsed_play: float = 0.0
var _handoff_t: float = 0.0
var _tackle_t: float = 0.0
var _tackle_result: Dictionary = {}
const Ratings = preload("res://scripts/gameplay/Ratings.gd")
var _read_at := 0.0
var _read_index := 0
var _shell := "man"
var _recent: Array = []
var _cpu_play := {}
var _move_result := ""
var _huddle := 0.0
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
			ball_yardline = {"comeback":65,"fgDrill":72,"oklahoma":DRILL_SPOT}.get(ct,30)
			user_score = 14 if ct == "comeback" else 0
			cpu_score = 20 if ct == "comeback" else 0
			drill_max = {"fgDrill":2,"oklahoma":3}.get(ct,4)
			_frost = 1.0 if event_def.get("weather","")=="snow" else 0.0
		"h2h":
			h2h_match = ctx.get("match", {})
			cpu_abbr = h2h_match.get("teamAbbr", "NE")
			countered_ids = h2h_match.get("counters", [])
			clock_sec = QUARTER
			ball_yardline = 25
		"season":
			season_game = ctx.get("game", {})
			cpu_abbr = season_game.get("oppAbbr", "SF")
			user_score = int(season_game.get("userScore", 0))
			cpu_score = int(season_game.get("cpuScore", 0))
			quarter = int(season_game.get("quarter", 1))
			var resumed: bool = season_game.get("status","")=="in_progress"
			clock_sec = int(season_game.get("clock", QUARTER)) if resumed else QUARTER
			if resumed: is_defense_turn = bool(season_game.get("defense",is_defense_turn))
			opened_on_defense = bool(season_game.get("openedOnDefense",is_defense_turn))
			var left: Array = season_game.get("timeouts",[3,3])
			timeouts = [int(left[0]),int(left[1])]
			_series = int(season_game.get("series",0))
			_warned = quarter in [2,4] and clock_sec<=120
			ball_yardline = int(season_game.get("yardline", 25))
			down = int(season_game.get("down", 1))
			ytg = int(season_game.get("ytg", 10))
		"lvl":
			lvl_tourney = ctx.get("tourney", {})
			cpu_abbr = "BAL"
			countered_ids = ["play_fb_dive", "play_seam_678"]
			clock_sec = QUARTER
			ball_yardline = 25

	cpu_team = GameStore.team_by_abbr.get(cpu_abbr, GameStore.teams[1])
	_cpu_ovr = GameStore.rival_ovr(int(GameStore.season_campaign.get("currentWeek",1))/4 if mode_kind=="season" else 0)
	wide_camera = bool(GameStore.profile.get("prefs", {}).get("cameraWide", true))
	auto_sprint = bool(GameStore.profile.get("prefs", {}).get("autoSprint", true))

func _ready() -> void:
	_build_environment_and_lights()
	_build_stadium_and_turf()
	_player_scene = load("res://assets/models/player_rigged.glb")
	if _opening_return and mode_kind == "season" and not is_defense_turn:
		_begin_return()
	elif not _fixed_play().is_empty():
		_open_playbook()
	else:
		select_play(_default_play(), false)
	if one_on_one(): _build_drill_lane()
	if _frost>0: _build_snow()
	AudioFX.set_crowd_active(true)

func _exit_tree() -> void:
	AudioFX.set_crowd_active(false)

func _default_play() -> Dictionary:
	if is_defense_turn:
		var dp := GameStore.plays.filter(func(p): return p.get("category", "") == "Defense")
		if not dp.is_empty(): return dp[0]
	return callable_plays()[mini(3,callable_plays().size()-1)]

# ---------- Live event rules ----------
func challenge() -> String:
	return event_def.get("challengeType","") if mode_kind=="liveEvent" else ""

func one_on_one() -> bool:
	return challenge()=="oklahoma"

# What can be called right now. A passing event only offers passes, and so on.
func callable_plays() -> Array:
	return GameStore.plays.filter(func(p):
		if (p.category=="Defense")!=is_defense_turn: return false
		if conversion=="two" and p.category=="Special Teams": return false
		match challenge():
			"rushingDrill": return p.category=="Run"
			"passingDrill": return p.category not in ["Run","Special Teams"]
			"comeback": return p.category!="Special Teams" or p.id=="play_spike"
		return true)

# Events built around one situation skip the playbook altogether.
func _fixed_play() -> Dictionary:
	if conversion=="kick": return GameStore.plays.filter(func(p): return p.id=="play_fg")[0]
	match challenge():
		"oklahoma": return {"id":"drill_oklahoma","name":"Oklahoma Drill","category":"Run","shortTag":"RUN","formation":"","routes":{}}
		"fgDrill":
			for p in GameStore.plays:
				if p.id=="play_fg": return p
	return {}

func _open_playbook() -> void:
	var fixed := _fixed_play()
	if fixed.is_empty():
		phase = "playbook"
		phase_changed.emit(phase)
	else:
		select_play(fixed)

func objective_text() -> String:
	match challenge():
		"oklahoma": return "BEAT THE LINEBACKER INTO THE END ZONE   ·   TRY %d OF %d" % [drill_attempt,drill_max]
		"rushingDrill": return "RUN FOR 30 YARDS   ·   %d / 30   ·   TRY %d OF %d" % [drill_rush_yds,drill_attempt,drill_max]
		"passingDrill":
			var goal := "COMPLETE 2 PASSES" + (" OF %d+ YARDS" % event_def.minAir if event_def.has("minAir") else "")
			return "%s   ·   %d / 2   ·   TRY %d OF %d" % [goal,drill_completions,drill_attempt,drill_max]
		"fgDrill": return "MAKE THE 45-YARD FIELD GOAL   ·   TRY %d OF %d" % [drill_attempt,drill_max]
		"comeback": return "DOWN %d, SCORE A TOUCHDOWN BEFORE TIME RUNS OUT" % (cpu_score-user_score)
	return ""

func _build_drill_lane() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = .035
	cone.bottom_radius = .2
	cone.height = .55
	var orange := StandardMaterial3D.new()
	orange.albedo_color = Color("#ff6a13")
	cone.material = orange
	var spots := MultiMesh.new()
	spots.transform_format = MultiMesh.TRANSFORM_3D
	spots.mesh = cone
	spots.instance_count = 22
	for i in 22:
		spots.set_instance_transform(i,Transform3D(Basis.IDENTITY,_world_pos(DRILL_LANE*(-1 if i%2 else 1),80+(i/2)*2,.27)))
	var lane := MultiMeshInstance3D.new()
	lane.multimesh = spots
	add_child(lane)

func _build_snow() -> void:
	var snow := CPUParticles3D.new()
	snow.amount = 420
	snow.lifetime = 4.0
	snow.preprocess = 4.0
	snow.local_coords = false
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(17,1,15)
	snow.direction = Vector3(.25,-1,0)
	snow.spread = 14
	snow.gravity = Vector3.ZERO
	snow.initial_velocity_min = 2.6
	snow.initial_velocity_max = 4.2
	snow.scale_amount_min = .5
	snow.scale_amount_max = 1.3
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE*.17
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var dot := GradientTexture2D.new()
	dot.width = 16
	dot.height = 16
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(.5,.5)
	dot.fill_to = Vector2(1,.5)
	dot.gradient = Gradient.new()
	dot.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	white.albedo_texture = dot
	flake.material = white
	snow.mesh = flake
	_cam.add_child(snow)
	snow.position = Vector3(0,3,-13)
	snow.top_level = false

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
		uniform float frost = 0.0;
		void fragment() {
			vec3 texel = texture(field, UV).rgb;
			float grass = smoothstep(0.01, 0.06, texel.g - max(texel.r, texel.b));
			float noise = fract(sin(dot(floor(UV * vec2(1944.,4320.)),vec2(12.9898,78.233))) * 43758.5453);
			vec3 turf = vec3(0.76, 0.91, 0.31) * texel.g * (0.93 + 0.14 * noise);
			ALBEDO = mix(texel * 0.81, turf * 0.88, grass);
			ALBEDO = mix(ALBEDO, vec3(0.74, 0.81, 0.88), frost * grass * (0.24 + 0.2 * noise + 0.12 * sin(UV.x * 31.0) * sin(UV.y * 57.0)));
			ROUGHNESS = 1.0;
			SPECULAR = 0.08;
		}
	"""
	tm.set_shader_parameter("frost", _frost)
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

func _start_runner() -> void:
	# A quarterback already on the move keeps going where the thumb points him.
	_steered = _find_ball_carrier().get("role","")=="QB" and not is_defense_turn and phase=="liveQB"
	_set_scramble(false)
	phase = "liveRunner"
	phase_changed.emit(phase)

func _world_pos(x: float, y: float, height: float = 0.0) -> Vector3:
	return Vector3(x, height, 50.0 - y)

func select_play(play: Dictionary, enter_presnap: bool = true, keep_flip: bool = false) -> void:
	selected_play = play
	_dead = ""
	_safety = false
	_elapsed_play = 0.0
	_move_time = 0.0
	_ball_node.rotation = Vector3.ZERO
	_skill_cd = 0.0
	_set_scramble(false)
	_edge = 0.0
	_edge_climb = ""
	if is_defense_turn:
		_cpu_play = _call_offense()
		_cpu_is_run = _cpu_play.category=="Run"
	elif not one_on_one(): _cpu_front = _call_front(play)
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
		_punt()
		return
	else:
		phase = "huddleBreak"
		_huddle = .8
	phase_changed.emit(phase)

func flip_play() -> void:
	if phase != "preSnap" or selected_play.get("id") == "play_fg" or one_on_one(): return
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
	_clock_hold = 0.0
	if not clock_running: _clock_accum = 0.0
	if selected_play.id in ["play_spike","play_kneel"]:
		_quick_snap()
		return
	was_countered = (not is_defense_turn) and (selected_play.get("id", "") in countered_ids)
	AudioFX.play_sfx("snap")
	_toss = 0.0
	_carrier_role = "HB"
	if one_on_one():
		_start_runner()
		return
	if was_countered:
		banner_triggered.emit("COUNTERED!", true)

	if is_defense_turn:
		GameStore.record_call(_cpu_play)
		was_countered = _cpu_play.id in GameStore.gameplan_play_ids
		if was_countered: banner_triggered.emit("COUNTERED!",false)
		for athlete in players_state:
			if athlete.isOffense: athlete.routes = _cpu_play.routes.get(athlete.role,[])
		_read_index = 0
		_read_at = .75-.25*Ratings.skill(_find_player("QB"),"AWR")
		if _cpu_is_run: _start_run(_cpu_play)
		else:
			phase = "liveQB"
	elif selected_play.get("category", "") == "Run":
		_start_run(selected_play)
	else:
		phase = "liveQB"
	_fake = phase=="liveQB" and _offense_play().get("category","")=="Play Action"
	_fake_x = -.4*(-1.0 if play_flipped else 1.0)
	_queued_throw = []
	if _fake: _read_at += FAKE_TIME
	_set_coverage()
	phase_changed.emit(phase)

# The offense's call when the user is on defense. Made before the huddle breaks, so the
# formation the defense sees is the one the play is run from.
func _call_offense() -> Dictionary:
	var hurry := quarter == 4 and clock_sec < 45 and cpu_score < user_score
	var run := not hurry and randf() < (.65 if ytg<=3 else .35)
	var category := "Run" if run else ("Long Pass" if ytg>10 else ("Play Action" if randf()<.2 else "Short Pass"))
	return GameStore.plays.filter(func(play):
		if hurry: return play.id=="play_quick_out"
		return play.category==category and (play.id!="play_qb_sneak" or ytg<=2)).pick_random()

# The front on the field, whoever is calling it.
func _front() -> String:
	return selected_play.get("formation","") if is_defense_turn else _cpu_front

# The opponent calls a real defense: a front to match the formation, then a coverage or a
# blitz out of it. Each club leans on its own family of fronts but shows the others too.
func _call_front(play: Dictionary) -> String:
	var form: String = play.get("formation","")
	var wide := 0
	for role in ["TE","FB","HB"]:
		if absf(Playbook.offense_spot(form,role).x)>7: wide += 1
	var odd: bool = absi(str(cpu_team.get("abbr","")).hash())%2==0
	if randf()<.4: odd = not odd
	var fronts := []
	if form=="Goal Line Heavy" or ball_yardline>=97: fronts = ["Goal Line"]
	elif ytg>=15: fronts = ["Dime 4-1-6","Dime 3-2-6","Nickel 3-3-5"]
	elif ytg<=2 and wide<2: fronts = ["3-4 Bear","4-6 Bear","Goal Line" if ytg<=1 else "4-3 Under","3-4 Odd"]
	elif wide>=2: fronts = ["Nickel 2-4-5","Nickel 3-3-5","Dime 3-2-6","Nickel 4-2-5"] if odd else ["Nickel 4-2-5","Dime 4-1-6","4-3 Under","Nickel 3-3-5"]
	else:
		fronts = ["3-4 Odd","3-4 Bear"] if odd else ["4-3 Over","4-3 Under","4-3 Stack","4-6 Bear"]
		if wide==1: fronts.append_array(["Nickel 2-4-5","Nickel 3-3-5"] if odd else ["Nickel 4-2-5","Nickel 4-2-5"])
	# Something he has not just shown, when there is a choice.
	var fresh := fronts.filter(func(f): return f not in _shown.slice(-2))
	var front: String = (fronts if fresh.is_empty() else fresh).pick_random()
	_shown.append(front)
	if _shown.size()>6: _shown.pop_front()
	_cpu_call = _call_coverage(play,front)
	return front

func _call_coverage(play: Dictionary, front: String) -> Dictionary:
	var run_stop := .4 if ytg<=2 else (.05 if ytg>=8 and down>=3 else .12)
	var blitz := .18
	# Calling the same play over and over gets noticed.
	if _recent.slice(-4).count(play.get("id",""))>=2:
		if play.category=="Run": run_stop = .6
		else:
			run_stop = 0.0
			blitz = .12
	var roll := randf()
	var kind := "Run Stop" if roll<run_stop else ("Blitz" if roll<run_stop+blitz else ("Man" if roll<run_stop+blitz+(1-run_stop-blitz)*.42 else "Zone"))
	var calls: Array = GameStore.plays.filter(func(p): return p.category=="Defense" and p.formation==front)
	var fits := calls.filter(func(p): return p.callType==kind)
	var call: Dictionary = (calls if fits.is_empty() else fits).pick_random().duplicate()
	# Two extra men at most, and one when there is no back to pick the second one up.
	var empty := true
	for role in ["HB","FB"]:
		if absf(Playbook.offense_spot(play.get("formation",""),role).x)<5: empty = false
	call.rush = call.get("rush",[]).slice(0,(1 if empty else 2)+call.get("drop",[]).size())
	call.disguised = randf()<.2
	return call

# Where the secondary stands tells the offense something: one safety deep, two, or none.
# Every so often he shows two deep and moves at the snap.
func _show_shell(at: Dictionary, los: float) -> void:
	var shell: String = _cpu_call.get("shell","man")
	if _cpu_front!="Goal Line":
		var tight := 1.0 if at.TE[3]>=0 else -1.0
		if shell in ["one","three","robber"] and not _cpu_call.get("disguised",false):
			at.S1[3] = -1.5*tight
			at.S1[4] = los+14.0
			if "Bear" not in _cpu_front:
				at.S2[3] = 8.2*tight
				at.S2[4] = los+9.0
		elif shell=="zero" and not _cpu_call.get("disguised",false):
			at.S1[3] = -5.5
			at.S1[4] = los+7.5
			at.S2[3] = 5.5
			at.S2[4] = los+7.5
		elif "Bear" not in _cpu_front:
			var wide := 9.0 if shell in ["two","tampa"] else 6.5
			var deep := 19.0 if shell=="prevent" else (14.0 if shell in ["two","tampa"] else 11.5)
			at.S1[3] = -wide
			at.S1[4] = los+deep
			at.S2[3] = wide
			at.S2[4] = los+deep
		# Corners back off when they have a deep zone and crowd the receiver in man.
		for role in ["CB1","CB2"]:
			at[role][4] = los+(7.0 if shell in ["three","four","prevent"] else (2.4 if shell=="zero" else 4.0))

# Each rusher's own blocker, matched up left to right. Whoever is left over is free to climb
# to a linebacker: the center against four down linemen, a guard when there is a nose tackle.
func _match_line(at: Dictionary) -> void:
	var rush := ["DL1","DL2","DL3","DL4"]
	var best := INF
	for spare in [3,2,4,1,5]:
		var line := [1,2,3,4,5]
		line.erase(spare)
		var cost := 0.0
		for i in 4: cost += absf(at[rush[i]][3]-at["OL%d" % line[i]][3])
		if cost>=best-.01: continue
		best = cost
		_free_ol = "OL%d" % spare
		for i in 4: _line_match[rush[i]] = "OL%d" % line[i]

func _offense_play() -> Dictionary:
	return _cpu_play if is_defense_turn else selected_play

func _start_run(play: Dictionary) -> void:
	var scheme: String = play.get("scheme","inside")
	_carrier_role = {"fb":"FB","keep":"QB"}.get(scheme,"HB")
	_edge = _edge_side(play)
	_toss = _edge if scheme=="toss" else 0.0
	# On a draw the quarterback shows pass for a beat first.
	_handoff_t = -.24 if scheme=="draw" else 0.0
	phase = "liveRunner" if scheme=="keep" else "liveHandoff"
	_steered = false

# Which side of the quarterback the back takes the ball on: 1 is the right.
func _handoff_side() -> float:
	if _edge!=0: return _edge
	var aim := float(_offense_play().get("aim",0.0))*(-1.0 if play_flipped else 1.0)
	if absf(aim)<.9 and not _run_fits.is_empty(): aim = _run_hole
	return -1.0 if aim<0 else 1.0

func _edge_side(play: Dictionary) -> float:
	if play.get("scheme","") not in ["toss","stretch"]: return 0.0
	return signf(play.aim)*(-1.0 if play_flipped else 1.0)

# ---------- Quarterback scramble ----------
# A switch: on until it is pressed again, the play ends or he crosses the line and is simply a runner.
func toggle_scramble() -> void:
	if phase=="liveQB" and not is_defense_turn: _set_scramble(not scrambling)

func _set_scramble(on: bool) -> void:
	if scrambling==on: return
	scrambling = on
	_scramble_t = 0.0
	scramble_changed.emit(on)

func can_slide() -> bool:
	if is_defense_turn: return false
	return (phase=="liveQB" and scrambling) or (phase=="liveRunner" and _find_ball_carrier().get("role","")=="QB")

# Feet first: he gives himself up where the slide starts, and nobody may hit him.
func slide() -> void:
	if not can_slide(): return
	var qb := _find_player("QB")
	var gained := roundi(qb.y)-ball_yardline
	qb.down = true
	var going := Vector2(qb.vx,qb.vy)
	if going.length()<2.5: going = Vector2(0,3.5) if going.length()<.3 else going.normalized()*3.5
	_player_nodes[qb.id].rotation.y = atan2(-going.x,going.y)
	_play_anim(qb.id,"Slide")
	AudioFX.play_sfx("whistle")
	banner_triggered.emit("QB SLIDE",false)
	_move_time = 0.0
	_tackle_t = 0.0
	_safety = qb.y<=0
	_tackle_result = {"yards":gained,"td":false,"turnover":false,"reason":"Quarterback slid for %d yd" % gained,"slide":going.limit_length(6.5)}
	phase = "tackling"
	_set_scramble(false)
	phase_changed.emit(phase)

# The quarterback pivots and pitches it underhand while the back is already running wide,
# so he catches it at full speed outside the tackles with his blockers ahead of him.
func _step_toss(delta: float) -> void:
	var before := _handoff_t
	_handoff_t += delta
	var hb := _find_player("HB")
	var qb := _find_player("QB")
	qb.hasBall = _handoff_t<TOSS_RELEASE
	qb.y = lerpf(qb.startY,qb.startY-.5,smoothstep(0,.3,_handoff_t))
	if before<TOSS_RELEASE and _handoff_t>=TOSS_RELEASE:
		_toss_from = _grip(_player_nodes["o_qb"]).origin
	if _handoff_t>.06:
		var run := Vector2(_toss,.16).normalized()*Ratings.speed(hb)
		var v := Ratings.steer(hb,run,delta)
		hb.vx = v.x
		hb.vy = v.y
		hb.x = clampf(hb.x+v.x*delta,-24,24)
		hb.y += v.y*delta
	for i in players_state.size():
		var p: Dictionary = players_state[i]
		if _lead_blocker(p.role): _lead_block(p,delta)
		elif _mine(p): _step_user_defender(p,delta)
		elif not p.isOffense: _step_defender(i,delta,Vector2(hb.x+_toss*2,hb.y))
	var flight := clampf((_handoff_t-TOSS_RELEASE)/TOSS_FLIGHT,0,1)
	ball_state.x = lerpf(qb.x,hb.x,flight)
	ball_state.y = lerpf(qb.y,hb.y,flight)
	ball_state.z = 1.1
	_separate_bodies(delta)
	if flight>=1:
		hb.hasBall = true
		_start_runner()

func switch_defender() -> void:
	if not is_defense_turn or phase not in ["preSnap", "liveHandoff", "liveQB", "ballInAir", "liveRunner"]:
		return
	if phase == "preSnap":
		# Nothing is moving yet, so step through the whole defense instead of the two nearest.
		var at := SWITCH_ORDER.find(_controlled_def_id.trim_prefix("d_").to_upper())
		_controlled_def_id = "d_"+SWITCH_ORDER[(at+1)%SWITCH_ORDER.size()].to_lower()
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
	if locked_up():
		shed_block()
		return
	if not is_defense_turn or _skill_cd > 0.0:
		return
	_skill_cd = 0.65
	for i in range(players_state.size()):
		if players_state[i]["id"] == _controlled_def_id:
			if kind == "DIVE":
				var bc := _find_ball_carrier()
				var tgt := Vector2(float(bc.get("x", ball_state["x"])) - players_state[i]["x"], float(bc.get("y", ball_state["y"])) - players_state[i]["y"])
				var d := tgt.normalized() if tgt.length() > 0.1 else Vector2(0, -1)
				players_state[i].dive = DIVE_TIME
				players_state[i].dive_dir = d
				_play_anim(_controlled_def_id, "Dive")
				banner_triggered.emit("HIT STICK!", false)
			elif kind == "SWAT" and phase == "ballInAir":
				_play_anim(_controlled_def_id, "Swat")
				banner_triggered.emit("SWAT!", false)
			return

func throw_pass(role: String, is_lob: bool, lead: Vector2 = Vector2.ZERO) -> void:
	if phase != "liveQB" or is_defense_turn or scrambling: return
	if _faking():
		# His hands are full. The throw comes out as soon as the fake is finished.
		_queued_throw = [role,is_lob,lead]
		return
	_launch_pass(role,is_lob,lead)

func _launch_pass(role: String,is_lob: bool,lead := Vector2.ZERO) -> void:
	_air_t = 0.0
	var qb := _find_player("QB")
	var tgt := _find_player(role)
	if qb.is_empty() or tgt.is_empty(): return
	_play_anim("o_qb", "QB_Throw")

	var aim := (Vector2(lead.x,-lead.y)*.045).limit_length(2.5)
	var distance := Vector2(tgt.x-qb.x,tgt.y-qb.y).length()
	var power := Ratings.skill(qb,"THP")
	var velocity := 13.5+power*6.5 if is_lob else 19.0+power*11.0
	var duration := clampf(distance/velocity,.35,1.60)
	var t_lead := minf(1.6,duration+RELEASE_TIME-.08)
	var accuracy := float(qb.ratings["TAS" if distance<15 else ("TAM" if distance<=32 else "TAD")])
	if Vector2(qb.vx,qb.vy).length() > .6: accuracy = lerpf(accuracy,qb.ratings.TOR,.35)
	if _space(Vector2(qb.x,qb.y)) < 2.2: accuracy -= 12
	var radius := (1-Ratings.norm(accuracy))*(.4+distance*.06)
	aim += Vector2.from_angle(randf()*TAU)*sqrt(randf())*radius
	var lead_x := aim.x
	var lead_y := aim.y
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
	if phase == "liveQB" and not is_defense_turn and not scrambling:
		_launch_throwaway()

# A real throw over the nearer sideline. The play ends when the ball lands.
func _launch_throwaway() -> void:
	_air_t = 0.0
	var qb := _find_player("QB")
	if qb.is_empty(): return
	_play_anim("o_qb","QB_Throw")
	qb.vx = 0.0
	qb.vy = 0.0
	var side := signf(qb.x) if absf(qb.x)>1.0 else (-1.0 if stick_vec.x<0 else 1.0)
	var spot := Vector2(side*29.0,minf(106.0,maxf(qb.y+13.0,ball_yardline+7.0)))
	var distance := spot.distance_to(Vector2(qb.x,qb.y))
	ball_state = {
		"x": qb.x, "y": qb.y, "z": 2.0, "sx": qb.x, "sy": qb.y, "tx": spot.x, "ty": spot.y,
		"p": 0.0, "release": RELEASE_TIME, "dur": clampf(distance/24.0,.7,1.4),
		"lob": true, "target": "", "away": true
	}
	for p in players_state: p.hasBall = false
	phase = "ballInAir"
	phase_changed.emit(phase)

func trigger_skill_move(move_name: String) -> void:
	if is_defense_turn or (phase != "liveRunner" and phase != "liveQB") or _skill_cd > 0.0:
		return
	_skill_cd = 0.75
	_move_result = "EARLY"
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
		"STIFF ARM": _move_dir = Vector2(0,1.2)
		_: _move_dir = Vector2(0,3.4)
	var opponent := _nearest(Vector2(carrier.x,carrier.y))
	_resolve_move(carrier,opponent)
	banner_triggered.emit(move_name,false)

func _resolve_move(runner: Dictionary, defender: Dictionary) -> void:
	var gap := Vector2(defender.x-runner.x,defender.y-runner.y)
	var direction := Vector2(runner.vx,runner.vy)
	var side := absf(gap.normalized().cross(direction.normalized() if direction.length()>.5 else Vector2.UP))
	# Range, offense, defense, recovery time.
	var rules := {
		"JUKE":[2.2,4.0,"JKM","AGI","PUR","AWR",.8],
		"SPIN":[1.5,3.0,"SPM","ELU","TAK","PLR",.65],
		"TRUCK":[0,1.6,"TRK","STR","TAK","POW",1.3],
		"STIFF ARM":[0,1.8,"SFA","STR","TAK","BKS",1.0]}
	var rule: Array = rules[_move_kind]
	if gap.length()<rule[0] or gap.length()>rule[1] or (_move_kind=="TRUCK" and side>.72) or (_move_kind=="STIFF ARM" and side<.48):
		_move_result = "EARLY" if gap.length()>rule[1] else "MISSED"
		_move_dir *= .63
		return
	var attack := .6*Ratings.skill(runner,rule[2])+.4*Ratings.skill(runner,rule[3])
	var resist := .6*Ratings.skill(defender,rule[4])+.4*Ratings.skill(defender,rule[5])
	if _move_kind=="TRUCK": attack += (direction.length()-4.0)*.025
	if randf()<clampf((.75 if one_on_one() else .53)+(attack-resist)*.8,.1,.94):
		_move_result = "SUCCESS"
		defender.stunned = rule[6]
		if _move_kind in ["TRUCK","STIFF ARM"]:
			_play_anim(defender.id,"Knockdown" if _move_kind=="TRUCK" else "Stumble")
			AudioFX.play_sfx("hit")
		else:
			_play_anim(defender.id,"Stumble")
		if _move_kind=="SPIN":
			runner.vx *= .8
			runner.vy *= .8
	else:
		_move_result = "FAILED"
		_move_dir = Vector2.ZERO
		runner.vx *= .72
		runner.vy *= .72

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
	if conversion=="kick":
		AudioFX.play_sfx("cheer" if good else "whistle")
		banner_triggered.emit("EXTRA POINT!" if good else "NO GOOD!",not good)
		_finish_conversion(good)
		return
	if good:
		user_score += 3
		GameStore.track(mode_kind,"fg",1)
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
			drill_attempt += 1
			_open_playbook()
	else:
		if _timed(): clock_sec = maxi(0,clock_sec-5)
		var result := "%d yd field goal is %s" % [dist_yds,"good" if good else "no good"]
		if mode_kind=="season" and good: _kickoff(result)
		else: _change_possession(Rules.missed_field_goal(ball_yardline),result)

func _fourth_down() -> String:
	# With seconds left in a half he takes the points on any down.
	var last_play := quarter in [2,4,5] and clock_sec<=8 and (quarter==2 or cpu_score<=user_score)
	if down!=4 and not last_play: return "play"
	var power := Ratings.norm(float(_cpu_ovr))
	var trailing := quarter==4 and clock_sec<60 and cpu_score<user_score
	if ball_yardline>=100-(32+power*22) and not (trailing and user_score-cpu_score>3): return "kick"
	if down!=4: return "play"
	if trailing or (ytg<=2 and ball_yardline>50): return "play"
	return "punt"

func next_play() -> void:
	if conversion=="choice":
		choose_conversion("kick")
		return
	if mode_kind=="season" and is_defense_turn and phase=="playOver":
		var call := _fourth_down()
		if call!="play":
			clock_sec = maxi(0,clock_sec-5)
			if call=="punt":
				var power := Ratings.norm(float(_cpu_ovr))
				var punted := Rules.punt(power,power,ball_yardline)
				play_film.append({"name":"Punt","yards":punted.distance,"countered":false,"summary":"Opponent: "+punted.text})
				_change_possession(punted.yard,"Opponent: "+punted.text)
				return
			var good := randf()<clampf(.96-(100-ball_yardline)*.005,.6,.96)
			var length := 117-ball_yardline
			var message := "Opponent %s from %d yd" % ["field goal is good" if good else "missed field goal",length]
			play_film.append({"name":"Field Goal","yards":0,"countered":false,"summary":message})
			if good:
				cpu_score += 3
				_kickoff(message)
			else: _change_possession(Rules.missed_field_goal(ball_yardline),message)
			return
	_open_playbook()

# ---------- Clock ----------
func _timed() -> bool:
	return mode_kind!="liveEvent" or challenge()=="comeback"

func _run_clock(delta: float) -> void:
	_clock_accum += delta
	if _clock_accum<1.0: return
	_clock_accum -= 1.0
	if clock_sec==0: return
	clock_sec -= 1
	if mode_kind=="season" and quarter in [2,4] and clock_sec==120 and not _warned:
		_warned = true
		_warning_due = true

# Runs both clocks between snaps. False when something they did ended the moment.
func _between_plays(delta: float) -> bool:
	if _clock_hold>0:
		_clock_hold = maxf(0,_clock_hold-delta)
		if _clock_hold==0: clock_running = true
	if clock_running and conversion=="":
		_run_clock(delta)
		if _warning_due: _two_minute_warning()
		if clock_sec==0:
			if mode_kind=="season": _next_period("")
			else: _end_game(false)
			return false
	# Nobody is charged for reading the result of a play while the clock is stopped.
	if phase=="playOver" and not clock_running: return true
	play_clock = maxf(0,play_clock-delta)
	# A trailing offense does not wait around for the defense to get set.
	if is_defense_turn and phase=="preSnap" and _cpu_hurrying() and play_clock<=25-HURRY_SNAP: snap_ball()
	if play_clock>0: return true
	match phase:
		"playOver": next_play()
		"playbook":
			if _charged(): return false
			play_clock = 25.0
			select_play(_default_play())
		"preSnap":
			if _charged(): return false
			snap_ball()
	return true

const HURRY_SNAP := 4.0

func _cpu_hurrying() -> bool:
	return mode_kind=="season" and clock_running and quarter in [2,4] and clock_sec<=60 and (quarter==2 or cpu_score<user_score)

# Delay of game: five yards, or half the distance to his own goal, and the down is replayed.
func _charged() -> bool:
	if is_defense_turn or conversion!="" or not _timed(): return false
	var loss := mini(5,ball_yardline/2)
	ball_yardline -= loss
	ytg += loss
	clock_running = false
	_clock_hold = 0.0
	play_clock = 25.0
	_show_dead_ball("Delay of game, %d yd" % loss)
	banner_triggered.emit("DELAY OF GAME",true)
	return true

func _two_minute_warning() -> void:
	_warning_due = false
	clock_running = false
	_clock_hold = 0.0
	play_clock = maxf(play_clock,25.0)
	banner_triggered.emit("TWO-MINUTE WARNING",false)

func can_call_timeout() -> bool:
	return _timed() and timeouts[0]>0 and conversion=="" and phase in ["playOver","playbook","huddleBreak","preSnap"]

func call_timeout() -> void:
	if can_call_timeout(): _use_timeout(0)

func _use_timeout(side: int) -> void:
	timeouts[side] -= 1
	clock_running = false
	_clock_hold = 0.0
	play_clock = maxf(play_clock,25.0)
	banner_triggered.emit(("TIMEOUT, %d LEFT" if side==0 else "OPPONENT TIMEOUT, %d LEFT") % timeouts[side],false)

# What the clock does once a play is over: it keeps running after a tackle in bounds, first
# down or not. It stops for an incompletion, a score or a change of possession, and for a man
# out of bounds only briefly until the end of each half.
func _clock_after(change: bool) -> void:
	clock_running = false
	_clock_hold = 0.0
	play_clock = 25.0 if change else 40.0
	if not _timed() or change or conversion!="" or _dead=="incomplete": pass
	elif _dead=="out":
		if not (quarter==2 and clock_sec<=120 or quarter>=4 and clock_sec<=300): _clock_hold = 3.0
	else: clock_running = true
	if _warning_due: _two_minute_warning()
	if clock_running and clock_sec>0 and timeouts[1]>0 and mode_kind=="season":
		# The opponent saves his timeouts for when he is behind late, or driving before the half.
		if quarter==4 and clock_sec<=100 and cpu_score<user_score or quarter==2 and clock_sec<=45 and is_defense_turn: _use_timeout(1)

# Everything a saved game needs to pick up where it left off.
func snapshot() -> Dictionary:
	if conversion!="":
		# Leaving during the try takes the kick, which is nearly automatic.
		user_score += 1
		is_defense_turn = true
		_new_series(Rules.KICKOFF_TOUCHBACK)
	return {"userScore":user_score,"cpuScore":cpu_score,"quarter":quarter,"clock":clock_sec,"yardline":ball_yardline,
		"down":down,"ytg":ytg,"defense":is_defense_turn,"openedOnDefense":opened_on_defense,"timeouts":timeouts,"series":_series}

# ---------- Possession ----------
func _new_series(yard: int) -> void:
	ball_yardline = clampi(yard,1,99)
	down = 1
	ytg = mini(10,100-ball_yardline)
	conversion = ""
	clock_running = false
	_clock_hold = 0.0
	play_clock = 25.0

func _show_dead_ball(msg: String, sub := "") -> void:
	select_play(_default_play(),false)
	play_over_msg = msg
	play_over_sub = sub
	phase = "playOver"
	phase_changed.emit(phase)

func _change_possession(yard: int, msg: String) -> void:
	if mode_kind!="season":
		_end_game(user_score>0 if mode_kind in ["h2h","lvl"] else user_score>cpu_score)
		return
	is_defense_turn = not is_defense_turn
	_new_series(yard)
	if quarter>4:
		# Overtime: a field goal can be answered once. After that the next score wins.
		_series += 1
		if _series>=2 and user_score!=cpu_score:
			_end_game(user_score>cpu_score)
			return
	if clock_sec<=0:
		_next_period(msg)
		return
	_show_dead_ball(msg,_who_has_it())

func _who_has_it() -> String:
	var side := "midfield" if ball_yardline==50 else "%s %d" % ["their" if is_defense_turn==(ball_yardline<50) else "your",mini(ball_yardline,100-ball_yardline)]
	return "%s ball at %s" % ["Opponent" if is_defense_turn else "Your",side]

func _kickoff(msg: String) -> void:
	var kick := Rules.kickoff()
	_change_possession(kick.yard,msg+", "+kick.text if kick.text!="touchback" else msg)

func _next_period(msg: String) -> void:
	_warned = false
	_warning_due = false
	clock_running = false
	_clock_hold = 0.0
	play_clock = 25.0
	var lead := msg+"   /   " if msg!="" else ""
	match quarter:
		1,3:
			# Teams change ends; the ball, down and distance carry over.
			quarter += 1
			clock_sec = QUARTER
			_show_dead_ball(lead+"End of Q%d" % (quarter-1),_who_has_it())
		2:
			# Whoever kicked off to start the game receives now.
			quarter = 3
			clock_sec = QUARTER
			timeouts = [3,3]
			is_defense_turn = not opened_on_defense
			_new_series(Rules.kickoff().yard)
			_show_dead_ball(lead+"Halftime",_who_has_it())
		4:
			if user_score!=cpu_score:
				_end_game(user_score>cpu_score)
				return
			quarter = 5
			clock_sec = QUARTER
			timeouts = [2,2]
			_series = 0
			is_defense_turn = randf()<.5
			_new_series(Rules.kickoff().yard)
			_show_dead_ball("Overtime. %s won the toss" % ("Opponent" if is_defense_turn else "You"),_who_has_it())
		_: _end_game(user_score>cpu_score)

func _end_game(won: bool) -> void:
	clock_running = false
	phase = "gameEnded"
	game_ended.emit(won)

func _punt() -> void:
	var kicker := {"ratings":Ratings.resolve({"baseOvr":60})}
	var card := GameStore.get_instance(GameStore.lineup_slots.get("P",""))
	if not card.is_empty(): kicker.ratings = Ratings.resolve(GameStore.player_by_id.get(card.templateId,{"baseOvr":60}))
	var punted := Rules.punt(Ratings.skill(kicker,"KPW"),Ratings.skill(kicker,"KAC"),ball_yardline)
	AudioFX.play_sfx("kick")
	play_film.append({"name":"Punt","yards":punted.distance,"countered":false,"summary":punted.text})
	if _timed(): clock_sec = maxi(0,clock_sec-5)
	_change_possession(punted.yard,punted.text)

# ---------- After a touchdown ----------
func choose_conversion(kind: String) -> void:
	if conversion!="choice": return
	conversion = kind
	ball_yardline = 85 if kind=="kick" else 98
	down = 1
	ytg = 100-ball_yardline
	play_clock = 40.0
	_open_playbook()

func _finish_conversion(good: bool) -> void:
	var worth := 1 if conversion=="kick" else 2
	var what := "Extra point" if worth==1 else "Two-point try"
	if good: user_score += worth
	conversion = ""
	_kickoff(what+(" is good" if good else (" is no good" if worth==1 else " fails")))

func _opponent_conversion() -> String:
	var lead := cpu_score-user_score
	if quarter>=4 and lead in [-10,-5,-2,1,5]:
		if randf()<.48:
			cpu_score += 2
			return "two-point try is good"
		return "two-point try fails"
	if randf()<.94:
		cpu_score += 1
		return "extra point is good"
	return "extra point is no good"

# A spike kills the clock for a down. A kneel gives up a yard and lets it run.
func _quick_snap() -> void:
	var spike: bool = selected_play.id=="play_spike"
	AudioFX.play_sfx("snap")
	_play_anim("o_qb","Spike" if spike else "Kneel")
	_dead = "incomplete" if spike else ""
	_tackle_t = -.35
	_tackle_result = {"yards":0 if spike else -1,"td":false,"turnover":false,"reason":"Ball spiked" if spike else "Quarterback kneels"}
	ball_state.x = 0.0
	ball_state.y = _find_player("QB").y
	phase = "tackling"
	phase_changed.emit(phase)

func _physics_process(delta: float) -> void:
	if paused: return
	if phase in ["playOver","playbook","huddleBreak","preSnap"] and not _between_plays(delta): return
	if phase == "huddleBreak":
		_huddle = maxf(0,_huddle-delta)
		if _huddle == 0:
			phase = "preSnap"
			phase_changed.emit(phase)
	if phase=="preSnap" and is_defense_turn: _walk_before_snap(delta)
	if phase == "returnFlight":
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
		if _tackle_result.has("slide"):
			var qb := _find_player("QB")
			var glide: Vector2 = _tackle_result.slide*delta*maxf(0,1.0-_tackle_t/.62)
			qb.x = clampf(qb.x+glide.x,-26.5,26.5)
			qb.y = minf(99.4,qb.y+glide.y)
			ball_state.x = qb.x
			ball_state.y = qb.y
		# Keep the spot at first contact while the pair slides to a stop.
		if _tackle_result.has("momentum"):
			var shift: Vector2 = _tackle_result["momentum"] * delta * maxf(0,1.0-_tackle_t/.44)
			for participant in [_tackle_result["runner"],_tackle_result["defender"]]:
				participant["x"] = clampf(participant["x"]+shift.x,-26.5,26.5)
				participant["y"] += shift.y
			# The tackler closes the last stride and stays wrapped to the man he hit.
			var ridden: Dictionary = _tackle_result["runner"]
			var hitter: Dictionary = _tackle_result["defender"]
			var hold: Vector2 = Vector2(ridden.x,ridden.y)+_tackle_result["side"]*lerpf(.62,.5,minf(1,_tackle_t/.4))
			var close := Vector2(hitter.x,hitter.y).lerp(hold,1.0-exp(-16.0*delta))
			hitter.x = close.x
			hitter.y = close.y
			ball_state["x"] = _tackle_result["runner"]["x"]
			ball_state["y"] = _tackle_result["runner"]["y"]
		_coast(delta)
		if _tackle_t >= (TACKLE_TIME if _tackle_result.has("momentum") else (SLIDE_TIME if _tackle_result.has("slide") else .82)):
			_end_play(_tackle_result["yards"], _tackle_result["td"], _tackle_result["turnover"], _tackle_result["reason"])
		return

	if phase not in ["liveHandoff", "liveQB", "ballInAir", "liveRunner"]:
		return

	_elapsed_play += delta
	if scrambling: _scramble_t += delta
	if conversion=="": _run_clock(delta)

	# Choreographed Handoff Phase (0.56s QB turn + HB burst + ball mesh)
	if phase == "liveHandoff" and _toss!=0:
		_step_toss(delta)
		return
	if phase == "liveHandoff":
		_handoff_t += delta
		# The back goes by the quarterback on the side the run is going, so he is already headed
		# for the hole when he gets the ball.
		var side := _handoff_side()
		var mesh_x := 1.86*_edge if _edge!=0 else (.45 if _carrier_role=="FB" else .75)*side
		var qb_x := mesh_x-.72*side
		# A counter starts the wrong way before the back plants and comes back.
		var sway := -1.3*sin(PI*smoothstep(0,.36,_handoff_t)) if _offense_play().get("scheme","")=="counter" else 0.0
		sway *= side
		# Cover the ground at a run rather than snapping to the exchange.
		var ride := smoothstep(0.0,.38,_handoff_t)
		var mesh_y := float(ball_yardline) - 3.6
		for i in range(players_state.size()):
			var p = players_state[i]
			if p["role"] == "QB":
				p["x"] = lerpf(p.startX, qb_x, ride)
				p["y"] = lerpf(p.startY, mesh_y - 0.3, ride)
				p["hasBall"] = (_handoff_t < 0.34)
			elif p["role"] == _carrier_role:
				p["x"] = lerpf(p.startX, mesh_x, ride)+sway
				p["y"] = lerpf(p.startY, mesh_y, ride)
				p["hasBall"] = (_handoff_t >= 0.34)
			elif _lead_blocker(p["role"]):
				_lead_block(p,delta)
			elif _mine(p): _step_user_defender(p,delta)
			elif not p["isOffense"]:
				_step_defender(i,delta,Vector2(mesh_x,mesh_y))
			players_state[i] = p
		var qb_p := _find_player("QB")
		var hb_p := _find_player(_carrier_role)
		var t_blend := clampf((_handoff_t - 0.12) / 0.30, 0.0, 1.0)
		ball_state["x"] = lerpf(float(qb_p.get("x", 0.0)), float(hb_p.get("x", 0.0)), t_blend)
		ball_state["y"] = lerpf(float(qb_p.get("y", float(ball_yardline) - 3.5)), float(hb_p.get("y", float(ball_yardline) - 3.5)), t_blend)
		ball_state["z"] = 1.15
		_separate_bodies(delta)
		if _handoff_t >= HANDOFF_TIME:
			# Leave the mesh at the speed he arrived with instead of from a standstill.
			var burst := Vector2(stick_vec.x,-stick_vec.y) if stick_vec.length()>.15 else _hole_heading(hb_p)
			hb_p.vx = burst.normalized().x*4.0
			hb_p.vy = burst.normalized().y*4.0
			_start_runner()
		return

	var flip_s := -1.0 if play_flipped else 1.0


	for i in range(players_state.size()):
		var p = players_state[i]
		if _mine(p): _step_user_defender(p,delta)
		elif _faking() and p.role in ["QB","HB"]: _step_fake(p,delta)
		elif p["hasBall"]:
			if is_defense_turn:
				# CPU Ball Carrier AI
				var spd_c := Ratings.speed(p)
				if phase == "liveQB":
					# CPU QB 3-yard dropback & pocket drift
					var tgt_qb_y := float(ball_yardline) - DROP_DEPTH
					if p["y"] > tgt_qb_y:
						p["vy"] = -4.2; p["y"] += p["vy"] * delta
					else:
						p["vy"] = 0.0; p["vx"] = sin(_elapsed_play * 2.0) * 1.1; p["x"] += p["vx"] * delta
				else:
					var lane := Ratings.steer(p,_lane(p)*spd_c,delta)
					p.vx = lane.x
					p.vy = lane.y
					p["x"] = clampf(p["x"] + p["vx"] * delta, -24.0, 24.0)
					p["y"] = clampf(p["y"] + p["vy"] * delta, -9.6, 104.0)
			else:
				var dropping: bool = phase=="liveQB" and _elapsed_play<(1.9 if _fake else 1.15) and not scrambling and not p.get("dropped",false)
				if dropping and (stick_vec.length()>.15 or p.y<=ball_yardline-DROP_DEPTH):
					p.dropped = true
					dropping = false
				if dropping:
					# He takes his drop on his own until he sets up or the thumb takes over.
					p["vx"] = 0.0; p["vy"] = -4.4
					p["y"] = clampf(p["y"] + p["vy"] * delta, -9.6, 104.0)
				else:
					var in_pocket := phase=="liveQB" and not scrambling
					var spd := Ratings.pocket_speed(p) if in_pocket else Ratings.speed(p)*(1.0 if auto_sprint else .9)
					if p.get("secure",0)>0:
						p.secure -= delta
						spd *= .45
					var desired := Vector2(stick_vec.x, -stick_vec.y).limit_length() * spd
					if phase == "liveRunner" and not _steered:
						# Keep a new runner moving upfield until a thumb reaches the stick.
						_steered = stick_vec.length()>.15
						if not _steered: desired = _hole_heading(p)*spd
					if _move_time > 0:
						desired += _move_dir * sin(PI * _move_time / _move_duration)
					var velocity := Ratings.steer(p,desired,delta)
					if _move_time>0: velocity = Vector2(p.vx,p.vy).move_toward(desired,delta*54)
					p["vx"] = velocity.x
					p["vy"] = velocity.y
					p["x"] = clampf(p["x"] + p["vx"] * delta, -26.5, 26.5)
					p["y"] = clampf(p["y"] + p["vy"] * delta, -9.6, 104.0)
			if phase == "liveQB":
				# Only a scramble takes him across the line. Until then he stays a passer behind it.
				if scrambling and p.y>ball_yardline: _start_runner()
				elif not scrambling and p.y>ball_yardline-.4:
					p.y = ball_yardline-.4
					p.vy = minf(0,p.vy)
			ball_state["x"] = p["x"] + 0.25
			ball_state["y"] = p["y"]
			ball_state["z"] = 1.18
		elif p["isOffense"] and selected_play.get("id") == "kick_return":
			# Return blockers advance from their lanes instead of retreating to the old line.
			var lead := _find_player("HB")
			p["vy"] = clampf((float(lead["y"])+8.0-p["y"])*1.6,0,7.3)
			p["y"] = minf(105,p["y"]+delta*p["vy"])
		elif _lead_blocker(p["role"]):
			_lead_block(p,delta)
		elif phase=="liveQB" and p.has("job") and p.isOffense: _pass_protect(p,delta)
		elif p.isOffense and str(p.role).begins_with("OL") and _track_rusher(p,delta): pass
		elif p["isOffense"] and str(p["role"]).begins_with("OL"):
			var tgt_y := float(ball_yardline) - (.9 if phase == "liveQB" else -.4) + float(p.get("push",0))
			p["vy"] = (tgt_y - p["y"]) * 2.5
			p["vx"] = 0.0
			p["y"] += p["vy"] * delta
		elif phase == "ballInAir" and p["role"] == "QB":
			var settle := Vector2(p.vx,p.vy).move_toward(Vector2.ZERO,delta*14.0)
			p.vx = settle.x
			p.vy = settle.y
			p.x += settle.x*delta
			p.y += settle.y*delta
		elif phase == "ballInAir" and p["id"] == ball_state["target"]:
			# Break off the route to meet the lead pass, within running speed.
			var gap := Vector2(ball_state["tx"] - p["x"], ball_state["ty"] - p["y"])
			var remaining := maxf(delta, float(ball_state["release"]) + (1.0 - float(ball_state["p"])) * float(ball_state["dur"]))
			var pursuit := (gap / remaining).limit_length(Ratings.speed(p))
			p["vx"] = pursuit.x
			p["vy"] = pursuit.y
			p["x"] += pursuit.x * delta
			p["y"] += pursuit.y * delta
			if remaining < 0.19 and gap.length() < 2.1:
				_play_anim(p["id"], "Catch")
		elif phase=="liveQB" and _stays_in(p):
			_pass_protect(p,delta)
		elif p["isOffense"] and not p["routes"].is_empty():
			var idx := int(p["wpIdx"])
			if idx >= p.routes.size():
				p.vx = 0.0
				p.vy = 0.0
			if idx < p["routes"].size():
				var wp = p["routes"][idx]
				var spd_r := Ratings.speed(p)
				var tx: float = p["startX"] + float(wp[0]) * flip_s
				var ty: float = float(ball_yardline) + float(wp[1])
				var dir := Vector2(clampf(tx, -25, 25) - p["x"], minf(ty, 104) - p["y"])
				if dir.length() < 0.7:
					p["wpIdx"] = idx + 1
					p.break_at = _elapsed_play
				else:
					var stride := Ratings.steer(p,dir.normalized()*spd_r,delta,true)
					p.vx = stride.x
					p.vy = stride.y
					p["x"] = clampf(p["x"] + p["vx"] * delta, -25.0, 25.0)
					p["y"] = minf(104.0, p["y"] + p["vy"] * delta)
		elif not p["isOffense"]:
			var carrier := _find_ball_carrier()
			var tx := float(carrier.get("x", ball_state["tx"] if phase == "ballInAir" else 0.0))
			var ty := float(carrier.get("y", ball_state["ty"] if phase == "ballInAir" else float(ball_yardline)))
			if ball_state.get("away",false):
				# Nobody chases a throwaway; the rush finishes on the passer.
				var passer := _find_player("QB")
				tx = passer.x
				ty = passer.y+1.2
			_step_defender(i,delta,Vector2(tx,ty))
		players_state[i] = p
	_separate_bodies(delta)

	if not _queued_throw.is_empty() and phase=="liveQB" and not _faking():
		var call := _queued_throw
		_queued_throw = []
		throw_pass(call[0],call[1],call[2])

	if is_defense_turn and phase == "liveQB" and _elapsed_play >= _read_at:
		_cpu_read()
		if phase != "liveQB": return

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
		_air_t += delta
		ball_state["p"] = minf(1.0, float(ball_state["p"]) + delta / float(ball_state["dur"]))
		var pr := float(ball_state["p"])
		ball_state["x"] = lerpf(ball_state["sx"], ball_state["tx"], pr)
		ball_state["y"] = lerpf(ball_state["sy"], ball_state["ty"], pr)
		var apex := clampf(float(ball_state["dur"])*4.1,2.9,7.2) if ball_state["lob"] else 1.5
		ball_state["z"] = lerpf(ball_state["sz"],.15 if ball_state.get("away",false) else 1.85,pr) + 4.0*apex*pr*(1.0-pr)
		if pr >= 1.0:
			_resolve_pass_arrival()
		return

	# Spot the play before any post-contact motion.
	var bc := _find_ball_carrier()
	if not bc.is_empty():
		if float(bc["y"]) >= 100.0:
			_start_touchdown("TOUCHDOWN!")
			return
		_safety = bc.y<=0 and selected_play.id!="kick_return" and not one_on_one()
		if bc.y<=-9.5:
			# Out through the back of his own end zone.
			AudioFX.play_sfx("whistle")
			_dead = "out"
			_end_play(-ball_yardline,false,false,"Safety")
			return
		if absf(bc["x"]) >= (DRILL_LANE if one_on_one() else 26.45):
			AudioFX.play_sfx("whistle")
			_dead = "out"
			_end_play(roundi(bc["y"])-ball_yardline,false,false,"Out of bounds")
			return
		for d in players_state:
			if not d["isOffense"] and d.get("stunned",0) <= 0:
				var dist := Vector2(d["x"] - bc["x"], d["y"] - bc["y"]).length()
				# A blocked defender can only reach a runner who brushes past him.
				if dist < (.62 if d.get("blocking",false) else 1.05):
					var incoming := Vector2(d.x-bc.x,d.y-bc.y).normalized()
					var glance := incoming.dot(Vector2(bc.vx,bc.vy).normalized())<.57
					if glance and Ratings.skill(bc,"ELU")>Ratings.skill(d,"TAK") and randf()<(Ratings.skill(bc,"ELU")-Ratings.skill(d,"TAK"))*.4:
						d.stunned = .6
						_play_anim(d["id"],"Stumble")
						continue
					var big_hit: bool = d.ratings.POW>=80 or (_move_time>0 and _move_kind=="TRUCK" and _move_result=="FAILED")
					var fumble := big_hit and not _safety and randf()<clampf(.02+.14*(Ratings.skill(d,"POW")-Ratings.skill(bc,"CAR")),.005,.18)
					_cam_shake = 0.38
					AudioFX.play_sfx("hit")
					AudioFX.play_sfx("whistle")
					_play_anim(d["id"], "Tackle")
					_play_anim(bc["id"], _fall_for(bc,d,incoming))
					bc.down = true
					d.down = true
					var gained := int(round(bc["y"])) - ball_yardline
					var is_sack := (phase == "liveQB" and gained < 0)
					var lbl := "SAFETY!" if _safety else "SACKED!" if is_sack else ("GOOD STOP!" if is_defense_turn and gained < 4 else "TACKLED!")
					banner_triggered.emit("FUMBLE!" if fumble else lbl, (not is_defense_turn and (fumble or gained < 0)))
					_tackle_t = 0.0
					_tackle_result = {"yards": gained, "td": false, "turnover": false, "reason": ("Sacked (%d yd)" % gained) if is_sack else ("Tackled after %d yd" % gained)}
					if fumble:
						_tackle_result.turnover = true
						_tackle_result.reason = "Fumble recovered by defense"
						_spot = bc.y
						bc.hasBall = false
						ball_state.z = .15
					_tackle_result["runner"] = bc
					_tackle_result["defender"] = d
					_tackle_result["side"] = incoming
					_tackle_result["momentum"] = (Vector2(bc["vx"],bc["vy"])*.58 + Vector2(d["vx"],d["vy"])*.42).limit_length(4.1)
					var facing := Vector2(bc["x"]-d["x"],bc["y"]-d["y"])
					if facing.length_squared() > .001:
						_player_nodes[d["id"]].rotation.y = atan2(-facing.x,facing.y)
					phase = "tackling"
					phase_changed.emit(phase)
					return

# Which way a runner goes down depends on where he was hit and who was moving faster.
func _fall_for(runner: Dictionary, hitter: Dictionary, incoming: Vector2) -> String:
	var turn: float = _player_nodes[runner.id].rotation.y
	var ahead := incoming.dot(Vector2(-sin(turn),cos(turn)))
	var right := incoming.dot(Vector2(cos(turn),sin(turn)))
	if ahead<-.4: return "Fall_Forward"
	if ahead>.6:
		var drive := Vector2(runner.vx,runner.vy).length()-Vector2(hitter.vx,hitter.vy).length()
		return "Fall_Forward" if drive>2.5 else "Tackle_Fall"
	return "Fall_Left" if right>0 else "Fall_Right"

# Everyone not in the tackle pulls up instead of freezing in mid-stride.
func _coast(delta: float) -> void:
	for p in players_state:
		if p.get("down",false): continue
		var v := Vector2(p.vx,p.vy).move_toward(Vector2.ZERO,delta*9.0)
		p.vx = v.x
		p.vy = v.y
		p.x = clampf(p.x+v.x*delta,-26.5,26.5)
		p.y = clampf(p.y+v.y*delta,-8.0,109.0)
	_separate_bodies(delta)

func _body_radius(p: Dictionary) -> float:
	var role: String = p.role
	if role.begins_with("OL") or role.begins_with("DL"): return .42
	return .35 if role.begins_with("LB") or role in ["TE","FB"] else .31

# Players are solid. Anyone running into a body is stopped and slides around it, so the only
# way through the line is a gap wider than his shoulders.
func _separate_bodies(delta: float) -> void:
	var meshing := phase=="liveHandoff" or (_run_play() and _elapsed_play<1.4)
	# Most pairs are nowhere near each other; only revisit the ones that could touch.
	var spots := PackedVector2Array()
	for p in players_state: spots.append(Vector2(p.x,p.y))
	var close: Array[Vector2i] = []
	for i in spots.size():
		var from := spots[i]
		for j in range(i+1,spots.size()):
			if from.distance_squared_to(spots[j])<2.6: close.append(Vector2i(i,j))
	for step in 3:
		for pair in close:
			var a: Dictionary = players_state[pair.x]
			var b: Dictionary = players_state[pair.y]
			var apart := Vector2(b.x-a.x,b.y-a.y)
			var a_down: bool = a.get("down",false)
			var b_down: bool = b.get("down",false)
			# A man on the ground takes up a lot more room.
			var reach := 1.15 if a_down!=b_down else _body_radius(a)+_body_radius(b)
			if absf(apart.x)>=reach or absf(apart.y)>=reach or apart.length()>=reach: continue
			# Tackles decide what happens between the ball carrier and a defender.
			if a_down and b_down: continue
			if a.isOffense!=b.isOffense and (a.hasBall or b.hasBall) and not (a_down or b_down): continue
			# The runner brushes past his quarterback coming out of the mesh.
			if meshing and a.role in ["QB","HB"] and b.role in ["QB","HB"]: continue
			# Linemen step aside for a lead blocker coming through, as they would by design.
			if a.isOffense and b.isOffense and (_lead_blocker(a.role) or _lead_blocker(b.role)): continue
			var n := apart.normalized() if apart.length()>.01 else Vector2(1,0)
			var push := reach-apart.length()
			if a_down or b_down:
				# Step around the pile rather than through it.
				_shove(b if a_down else a,n if a_down else -n,minf(push,delta*3.0) if step==0 else 0.0,true,0.0)
				continue
			var mass_a := _body_mass(a)
			var mass_b := _body_mass(b)
			_shove(a,-n,push*mass_b/(mass_a+mass_b),mass_a<=mass_b,delta if step==0 else 0.0)
			_shove(b,n,push*mass_a/(mass_a+mass_b),mass_b<=mass_a,delta if step==0 else 0.0)
	var carrier := _find_ball_carrier()
	if not carrier.is_empty() and phase in ["liveQB","liveRunner"]:
		ball_state["x"] = carrier.x+.25
		ball_state["y"] = carrier.y

func _body_mass(p: Dictionary) -> float:
	# Linemen are far too heavy for anyone else to pry apart.
	var role: String = p.role
	if role.begins_with("OL") or role.begins_with("DL"): return 60.0
	return 12.0 if p.get("blocking",false) else 1.0

func _shove(p: Dictionary, away: Vector2, amount: float, yields: bool, delta: float) -> void:
	p.x = clampf(p.x+away.x*amount,-26.5,26.5)
	p.y += away.y*amount
	if not yields: return
	var v := Vector2(p.vx,p.vy)
	var into := -v.dot(away)
	if into<=0: return
	v += away*into
	var along := away.orthogonal()
	var way := signf(v.dot(along)) if absf(v.dot(along))>.2 else (1.0 if int(p.num)%2==0 else -1.0)
	p.vx = v.x
	p.vy = v.y
	p.x += along.x*way*into*.3*delta
	p.y += along.y*way*into*.3*delta

# Read from the pose itself: an attachment node trails the hand by a frame.
func _grip(model: Node3D) -> Transform3D:
	var skel: Skeleton3D = model.get_meta("skeleton")
	return skel.global_transform*skel.get_bone_global_pose(model.get_meta("hand"))*Transform3D(Basis.IDENTITY,GRIP)

func _nearest(point: Vector2) -> Dictionary:
	var best := {}
	var distance := INF
	for d in players_state:
		if d.isOffense: continue
		var gap := point.distance_squared_to(Vector2(d.x,d.y))
		if gap < distance:
			distance = gap
			best = d
	return best

# Who has a play on the ball. A lineman has to be on top of the receiver to get a hand in.
func _contesting(point: Vector2) -> Dictionary:
	var best := {}
	var distance := INF
	for d in players_state:
		if d.isOffense: continue
		# Nobody plays the ball with a blocker's hands on him, or before he has turned around.
		if d.get("blocking",false): continue
		if str(d.role).begins_with("DL") and not d.get("drop",false) and _air_t<_rusher_reaction(d)+.2: continue
		var gap := point.distance_to(Vector2(d.x,d.y))*Ratings.reach(d)
		if gap<distance:
			distance = gap
			best = d
	return best

# A rusher has his back to the throw. He has to see it leave, turn and get his weight going.
func _rusher_reaction(p: Dictionary) -> float:
	return .75-.3*Ratings.skill(p,"PLR")

func _space(point: Vector2) -> float:
	var d := _nearest(point)
	return point.distance_to(Vector2(d.x,d.y))

# Until the runner is through the line he heads for the hole the play was drawn up to hit;
# on an outside run that means getting around the end before turning upfield.
func _hole_heading(p: Dictionary) -> Vector2:
	if not _run_play() or p.y>ball_yardline+(1.5 if _edge!=0 else .3): return Vector2(0,1)
	if _edge!=0:
		if p.x*_edge>8.0: return Vector2(0,1)
		return Vector2(_edge*(9.2-p.x*_edge),ball_yardline+1.5-p.y).normalized()
	var aim := _run_hole if not _run_fits.is_empty() else float(_offense_play().get("aim",0.0))*(-1.0 if play_flipped else 1.0)
	return Vector2(aim-p.x,ball_yardline+1.0-p.y).normalized()

func _lane(p: Dictionary) -> Vector2:
	if _edge!=0 and _hole_heading(p).x!=0: return _hole_heading(p)
	if p.get("next_lane",0) <= _elapsed_play:
		var best := -INF
		p.next_lane = _elapsed_play+.36-.21*Ratings.skill(p,"BCV")
		for dx in [-2.3,0.0,2.3]:
			var point := Vector2(p.x+dx,p.y+2.5)
			if absf(point.x)>25: continue
			var score := minf(6,_space(point))-absf(dx)*.17
			for mate in players_state:
				if mate.isOffense and point.distance_to(Vector2(mate.x,mate.y))<1: score -= 1.5
			if score>best:
				best = score
				p.lane = Vector2(dx,2.5).normalized()
	return p.lane

func _cpu_read() -> void:
	var qb := _find_player("QB")
	var order := [_cpu_play.get("primaryTarget","WR1")]
	for role in ["WR1","WR2","TE","HB"]:
		if role not in order and _cpu_play.routes.has(role): order.append(role)
	if _read_index < mini(3,order.size()):
		var target := _find_player(order[_read_index])
		_read_index += 1
		_read_at += .75-.25*Ratings.skill(qb,"AWR")
		if not target.is_empty() and _space(Vector2(target.x,target.y))>=2.8:
			_launch_pass(target.role,target.y-qb.y>16)
	elif _elapsed_play>=(3.2 if _fake else 2.6):
		if qb.spd>=78 and _space(Vector2(qb.x,qb.y+2))>2:
			_start_runner()
		else:
			_launch_throwaway()

# ---------- Play action ----------
func _faking() -> bool:
	return _fake and phase=="liveQB" and _elapsed_play<FAKE_TIME and not scrambling

# The same mesh as a real handoff. The quarterback puts the ball in the back's belly and
# pulls it out, while the back folds over nothing and carries on into the line.
func _step_fake(p: Dictionary, delta: float) -> void:
	var side := 1.0 if _fake_x<0 else -1.0
	var qb_deep: float = _find_player("QB").startY
	var mesh := Vector2(_fake_x,minf(qb_deep+.3,ball_yardline-3.6))
	var ride := smoothstep(0,.36,_elapsed_play)
	var from := Vector2(p.x,p.y)
	var to := Vector2(lerpf(p.startX,mesh.x+.72*side,ride),lerpf(p.startY,mesh.y-.3,ride))
	if p.role=="HB":
		to = Vector2(lerpf(p.startX,mesh.x,ride),lerpf(p.startY,mesh.y,ride))
		if _elapsed_play>.36: to = from+Vector2(0,Ratings.speed(p)*.75*delta)
	var v := (to-from)/delta
	p.x = to.x
	p.y = to.y
	p.vx = clampf(v.x,-6,6) if p.role=="HB" else 0.0
	p.vy = clampf(v.y,-6,6) if p.role=="HB" else 0.0
	if p.hasBall:
		ball_state.x = p.x
		ball_state.y = p.y
		ball_state.z = 1.1

# How long each man believes the run. Awareness sees through it, a defense that has been
# hit by the run steps up harder, and nobody falls for it four times in a row.
func _sell_fake() -> void:
	var seen := _recent.slice(-5,-1)
	var runs := seen.filter(func(id): return GameStore.plays.any(func(play): return play.id==id and play.category=="Run")).size()
	var fakes := seen.filter(func(id): return id.begins_with("play_pa_")).size()
	var trust := 1.0+(runs*.09 if not is_defense_turn else 0.0)-fakes*.22
	if ytg>=12 or _cpu_hurrying(): trust *= .5
	if is_defense_turn: trust *= .6 # The user reads the play himself; his teammates should not sink him.
	for p in players_state:
		if p.isOffense: continue
		var bite := clampf((.95-.75*Ratings.skill(p,"PLR")+randf_range(-.18,.18))*trust,0,1.1)
		if p.role.begins_with("LB"): p.bite = bite
		elif p.role.begins_with("S"): p.bite = bite*(.2 if is_defense_turn else .5) # The last man is taught to stay deep.
		elif p.role.begins_with("DL"): p.rep = -bite*.6 # Playing the run costs him his rush.
	if was_countered:
		for p in players_state: p.bite = 0.0

# An outside run at a linebacker standing on the end of the line: the tackle takes him and
# everybody inside blocks the next man over, which frees the tight end to climb.
func _fit_edge() -> void:
	_run_fits = {}
	_edge_climb = ""
	var outside: Dictionary = _find_player("LB3" if _edge>0 else "LB1")
	if outside.is_empty() or outside.y>ball_yardline+2.6 or outside.x*_edge<2 or outside.x*_edge>7: return
	var up_front := players_state.filter(func(p): return not p.isOffense and (str(p.role).begins_with("DL") or p.id==outside.id))
	up_front.sort_custom(func(a,b): return a.x*_edge>b.x*_edge)
	if up_front.size()!=5: return
	_line_match = {}
	_free_ol = ""
	for i in 5: _line_match[up_front[i].role] = "OL%d" % ([5,4,3,2,1][i] if _edge>0 else i+1)
	_edge_climb = "LB2"

# Inside runs. The line and the tight end take the men across from them left to right without
# crossing: a covered lineman has the man on him, an uncovered one climbs to a linebacker. The
# fullback leads on whichever linebacker leaves everybody else the shortest trips.
func _fit_run() -> void:
	_run_fits = {}
	_run_hole = float(_offense_play().get("aim",0.0))*(-1.0 if play_flipped else 1.0)
	var box := players_state.filter(func(p): return not p.isOffense and p.role.substr(0,2) in ["DL","LB"])
	var line := players_state.filter(func(p): return p.isOffense and (str(p.role).begins_with("OL") or p.role=="TE"))
	var lead := _find_player("FB")
	if box.size()!=7 or line.size()!=6 or lead.is_empty(): return
	box.sort_custom(func(a,b): return a.x<b.x)
	line.sort_custom(func(a,b): return a.x<b.x)
	var least := INF
	var his := 0
	for skip in 7:
		if str(box[skip].role).begins_with("DL") or box[skip].y<ball_yardline+2.6: continue
		var trip := absf(box[skip].x-lead.x)*.6
		for i in 6:
			var d: Dictionary = box[i if i<skip else i+1]
			# Reaching for a man already on the line is the hard block, so shifting over costs more.
			trip += absf(d.x-line[i].x)*(2.5 if d.y<ball_yardline+2.6 else 1.0)
		if trip<least:
			least = trip
			his = skip
	_line_match = {}
	_free_ol = ""
	_run_fits[box[his].role] = "FB"
	box.remove_at(his)
	# With a lineman head up inside him, the tight end goes to the linebacker and the tackle takes the lineman.
	for pair in [[0,1],[5,4]]:
		if line[pair[0]].role!="TE": continue
		var outer: Dictionary = box[pair[0]]
		if outer.y<ball_yardline+2.6 and box[pair[1]].y>=ball_yardline+2.6 and absf(outer.x-line[pair[1]].x)<1.6:
			box[pair[0]] = box[pair[1]]
			box[pair[1]] = outer
	for i in 6:
		var man: Dictionary = box[i]
		var up: bool = str(man.role).begins_with("DL") or man.y<ball_yardline+2.6
		if up and line[i].role!="TE": _line_match[man.role] = line[i].role
		else: _run_fits[man.role] = line[i].role
	# The back reads the front: he hits the widest gap near where the play was drawn up to go.
	box.sort_custom(func(a,b): return a.x<b.x)
	var up_front := box.filter(func(p): return str(p.role).begins_with("DL") or p.y<ball_yardline+2.6)
	var best := INF
	var aim := _run_hole
	for i in up_front.size()-1:
		var gap: float = up_front[i+1].x-up_front[i].x
		var spot: float = (up_front[i+1].x+up_front[i].x)*.5
		var cost := absf(spot-aim)-minf(gap,3.5)
		if absf(aim)>=.9 and spot*aim<0: cost += 5.0 # Never to the other side of the ball.
		if cost<best:
			best = cost
			_run_hole = spot

# Anyone else who is coming gets his own blocker: the spare lineman or a back who stays in.
func _assign_blitzers() -> void:
	var extra := players_state.filter(func(p): return p.get("rush",false) and not _line_match.has(p.role))
	var spare := players_state.filter(func(p): return p.isOffense and (p.role==_free_ol or _stays_in(p)))
	while not extra.is_empty() and not spare.is_empty():
		var pick := []
		var least := INF
		for d in extra:
			for b in spare:
				# A lineman cannot get out to a man coming off the slot; that one is the back's.
				var far := absf(d.x-b.x)*(1.6 if b.role==_free_ol else 1.0)+absf(d.y-b.y)*.3
				if far<least:
					least = far
					pick = [d,b]
		pick[1].job = pick[0].role
		extra.erase(pick[0])
		spare.erase(pick[1])

# A linebacker blitzing off the edge from the line of scrimmage makes it five on five, so the
# line slides: everybody takes the man in front of him and no one is left over inside.
func _slide_protection() -> void:
	var front := players_state.filter(func(p):
		return not p.isOffense and not p.drop and (str(p.role).begins_with("DL") or p.rush and p.y<ball_yardline+2.6 and absf(p.x)>4.0))
	if front.size()!=5: return
	front.sort_custom(func(a,b): return a.x<b.x)
	_line_match = {}
	_free_ol = ""
	for i in 5: _line_match[front[i].role] = "OL%d" % (i+1)

func _set_coverage() -> void:
	var key: String = selected_play.id
	var call := {}
	if is_defense_turn:
		call = selected_play
		_shell = call.get("shell","man")
	else:
		call = _cpu_call
		_shell = call.get("shell","man")
		_recent.append(key)
		if _recent.size()>6: _recent.pop_front()
		if event_def.get("blitz",false):
			# This event promises a blitz every down.
			_shell = "blitz"
			call = {"rush":["LB1","LB2"]}
	_run_fit = call.get("callType","")=="Run Stop"
	if _fake: _sell_fake()
	var zones: Dictionary = Playbook.ZONES.get(_shell,{})
	for p in players_state:
		if p.isOffense: continue
		p.rush = p.role in call.get("rush",[])
		p.drop = p.role in call.get("drop",[])
		p.spy = p.role==call.get("spy","")
		p.zone = not p.rush and not p.spy and (zones.has(p.role) or p.drop)
		if p.drop: p.spot = Vector2(signf(p.x)*7,6)
		elif p.zone: p.spot = Vector2(zones[p.role][0],zones[p.role][1])
	if phase=="liveQB":
		_slide_protection()
		_assign_blitzers()
	elif _run_play() and _edge==0: _fit_run()
	elif _run_play(): _fit_edge()
	# Linebackers who shifted across the formation take the nearest landmark, not their usual one.
	var backers := players_state.filter(func(p): return str(p.role).begins_with("LB") and p.zone)
	var spots := backers.map(func(p): return p.spot)
	backers.sort_custom(func(a,b): return a.x<b.x)
	spots.sort_custom(func(a,b): return a.x<b.x)
	for i in backers.size(): backers[i].spot = spots[i]
	for p in players_state:
		if p.isOffense: continue
		if was_countered:
			for stat in ["PLR","BKS","SPD"]: p.ratings[stat] = mini(99,p.ratings[stat]+9)

func _coverage(p: Dictionary, target: Vector2) -> Vector2:
	var role: String = p.role
	var pos := Vector2(p.x,p.y)
	if phase=="ballInAir" and (role.begins_with("DL") and not p.get("drop",false) or p.get("rush",false)):
		var passer := _find_player("QB")
		return target if _air_t>=_rusher_reaction(p) else Vector2(passer.x,passer.y+1.2)
	if (role.begins_with("DL") and not p.get("drop",false)) or p.get("rush",false) and phase!="ballInAir": return target
	if phase=="ballInAir" and not ball_state.get("away",false) and ball_state.release<=0 and ball_state.p*ball_state.dur >= .30-.22*Ratings.skill(p,"ZCV"):
		return target
	var diagnosis := .65-.45*Ratings.skill(p,"PLR")
	if _run_fit: diagnosis -= .12
	if _run_play():
		if not is_defense_turn: diagnosis += .1
		# Read the handoff before firing downhill, or linebackers beat every run to the hole.
		diagnosis += {"stretch":.12,"draw":1.0,"counter":.32,"toss":(.35 if is_defense_turn else .5)}.get(_offense_play().get("scheme",""),.25) # The whole line steps one way and hides the pitch.
		# Right behind the line he has to find the ball through the bodies in front of him.
		if role.begins_with("LB") and _edge==0 and not _run_fits.is_empty() and absf(p.startX-_run_hole)<3.5: diagnosis += .2
		if _elapsed_play<diagnosis: return pos
	if phase in ["liveHandoff","liveRunner","touchdown"] and (_elapsed_play>=diagnosis or selected_play.id=="kick_return"):
		var runner := _find_ball_carrier()
		var lead := clampf(pos.distance_to(target)/(Ratings.speed(p)+2),0,1.4)*(.45+.55*Ratings.skill(p,"PUR"))
		return target+Vector2(runner.get("vx",0),runner.get("vy",0))*lead
	if phase=="liveQB" and _fake and p.get("bite",0)>0 and _elapsed_play<.2+p.bite:
		# He sees a handoff: linebackers fill downhill and safeties creep up for the run.
		if _elapsed_play<.2: return pos
		if role.begins_with("LB"): return Vector2(lerpf(p.x,_fake_x,.35),ball_yardline+1.2)
		return Vector2(lerpf(p.x,_fake_x,.12),maxf(ball_yardline+8.0,p.y-3.0))
	# Selling out to stop the run pulls linebackers up as well.
	if role.begins_with("LB") and phase=="liveQB" and _run_fit and _elapsed_play<.55:
		return Vector2(p.x,ball_yardline+1)
	if phase=="liveQB" and (p.get("spy",false) or scrambling and _scramble_t>.35 and role=="LB2"):
		# Mirror a running quarterback instead of turning his back on him.
		var runner := _find_player("QB")
		return Vector2(runner.x+runner.vx*.3,maxf(ball_yardline+2.5,runner.y+3))
	if p.get("zone",false):
		var spot: Vector2 = p.spot+Vector2(0,ball_yardline)
		spot.y = minf(spot.y,DEEPEST_ALIGN)
		var best := 7.0
		var threat := spot
		for receiver in players_state:
			if not receiver.isOffense or receiver.routes.is_empty(): continue
			var point := Vector2(receiver.x,receiver.y)
			if point.distance_to(spot)<best:
				best = point.distance_to(spot)
				threat = point
		return spot.lerp(threat,.82)
	var sides := _inside_men()
	if role.begins_with("DL"): return target
	var mark := _find_player({"CB1":"WR1","CB2":"WR2","LB1":sides[0],"LB2":"HB","LB3":sides[1],"S1":"WR1","S2":"WR2"}[role])
	var cov := Ratings.skill(p,"MCV")
	if _elapsed_play-float(mark.get("break_at",-1)) < .32-cov*.22: return pos+Vector2(p.vx,p.vy)*.2
	return Vector2(mark.x-signf(mark.x)*.8,mark.y+((3 if _shell=="zero" else 7) if role.begins_with("S") else .8))+Vector2(mark.vx,mark.vy)*(.28-cov*.18)

func _run_play() -> bool:
	return _cpu_is_run if is_defense_turn else selected_play.get("category","")=="Run"

# On runs the fullback and tight end each take an outside linebacker, the center climbs
# to the middle one and the receivers stalk the corners. The safeties are left for the
# runner to beat, along with anyone who sheds his block. Against the user's defense the
# center stays home, which keeps a linebacker free to fill.
func _lead_assignments() -> Dictionary:
	var sides := _inside_men()
	var jobs := {"LB1":sides[0],"LB3":sides[1],"CB1":"WR1","CB2":"WR2","LB2":_free_ol}
	if _edge==0 and not _run_fits.is_empty():
		jobs = _run_fits.duplicate()
		jobs.merge({"CB1":"WR1","CB2":"WR2"})
	if _edge!=0:
		# The tight end seals the edge and the fullback leads around it for the near safety.
		jobs.erase("LB1")
		jobs.erase("LB3")
		if _edge_climb!="": jobs.erase("LB2")
		jobs[_edge_climb if _edge_climb!="" else ("LB3" if _edge>0 else "LB1")] = "TE"
		if is_defense_turn: jobs["LB1" if _edge>0 else "LB3"] = "FB"
		else:
			# Lead on whichever safety is there to force the run back inside.
			var force := [_find_player("S1"),_find_player("S2")]
			force.sort_custom(func(a,b): return absf(a.startX-9*_edge)+a.startY*.5<absf(b.startX-9*_edge)+b.startY*.5)
			jobs[force[0].role] = "FB"
	if _carrier_role=="FB": jobs[jobs.find_key("FB")] = "HB"
	if is_defense_turn: jobs.erase("LB2")
	return jobs

# The tight end and the fullback or slot man, left one first. The outside linebackers pair off with them.
func _inside_men() -> Array:
	var fb := _find_player("FB")
	var te := _find_player("TE")
	if fb.is_empty() or te.is_empty(): return ["FB","TE"]
	return ["FB","TE"] if fb.startX<te.startX else ["TE","FB"]

# Backs without a route protect. If nobody does and more men are coming than the line can
# pick up, the halfback gives up his route, unless the play is meant for him.
func _stays_in(p: Dictionary) -> bool:
	if p.role not in ["HB","FB"]: return false
	if p.routes.is_empty(): return true
	if p.role!="HB" or p.wpIdx>0 or _offense_play().get("primaryTarget","")=="HB" or p.startX!=clampf(p.startX,-5,5): return false
	if _find_player("FB").get("routes",[]).is_empty(): return false
	return players_state.any(func(d): return d.get("rush",false) and d.role!="LB2")

# A lineman without his hands on anybody slides to stay between his man and the ball. How
# quickly he can depends on his pass blocking, so a good rusher still beats a poor one around
# the edge, but nobody strolls past a blocker who is standing still.
func _track_rusher(p: Dictionary, delta: float) -> bool:
	# A man who has just been beaten is out of the play for a moment.
	if p.get("blocking",false) or p.get("grip",false) or p.get("beaten",0)>_elapsed_play or one_on_one(): return false
	var passing := phase=="liveQB"
	if not passing and not (is_defense_turn and phase in ["liveHandoff","liveRunner"]): return false
	var ball := _find_player("QB") if passing else _find_player(_carrier_role)
	if ball.is_empty() or not passing and ball.y>ball_yardline+1: return false
	var home := Vector2(ball.x,ball.y)
	var me := Vector2(p.x,p.y)
	var man := {}
	var near := 4.0
	for d in players_state:
		if d.isOffense or d.get("blocking",false) or d.y>ball_yardline+3.5 or d.y<home.y-.5: continue
		var mine := _mine(d)
		if not passing and not mine: continue
		if not mine and (d.get("drop",false) or not (d.role.begins_with("DL") or d.get("rush",false) or d.get("shed",false))): continue
		var far := me.distance_to(Vector2(d.x,d.y))
		if _line_match.get(d.role,"")==p.role: far = minf(far-2.0,3.0)
		elif far>1.5 and players_state.any(func(o): return o.isOffense and o.id!=p.id and str(o.role).begins_with("OL") and not o.get("blocking",false) and Vector2(o.x-d.x,o.y-d.y).length()<far-.05):
			continue # A teammate is closer to him.
		elif _line_match.has(d.role) and not d.get("shed",false):
			# Somebody else's man, unless he comes right at me.
			if far>1.7: continue
		if far<near:
			near = far
			man = d
	if man.is_empty(): return false
	var at := Vector2(man.x+man.vx*.1,man.y+man.vy*.1)
	var front := ball_yardline-(.8 if passing else -.5)
	var spot := at+(home-at).limit_length(.85)
	# Hold this depth and slide across until he is alongside; only then turn and ride him back.
	var depth := minf(front,me.y)
	if at.y>depth+.6: spot = at.lerp(home,clampf((at.y-depth)/(at.y-home.y),0,1))
	spot.x = clampf(spot.x,p.startX-4.4,p.startX+4.4)
	spot.y = clampf(spot.y,home.y+.5,maxf(home.y+.5,front))
	var quick := 5.45+.85*Ratings.skill(p,"PBK" if passing else "RBK")+.5*Ratings.skill(p,"AGI")
	var v := Ratings.steer(p,((spot-me)*6).limit_length(quick),delta)
	p.vx = v.x
	p.vy = v.y
	p.x += v.x*delta
	p.y += v.y*delta
	return true

func _pass_protect(p: Dictionary, delta: float) -> void:
	if p.get("grip",false):
		p.vx = 0.0
		p.vy = 0.0
		return
	var qb := _find_player("QB")
	var home := Vector2(qb.x,qb.y)
	var threat := {}
	var near := 9.0
	for d in players_state:
		if d.isOffense or not (d.get("rush",false) or d.get("shed",false)): continue
		if d.get("blocking",false) and d.get("picked","")!=p.role: continue
		if d.get("chipped",false) or d.get("stunned",0)>0: continue
		var far := home.distance_to(Vector2(d.x,d.y))
		# His own man first. Somebody else's is that man's problem until he is beaten.
		if d.role==p.get("job",""): far = 0.0
		elif not d.get("shed",false) and players_state.any(func(o): return o.isOffense and o.role!=p.role and o.get("job","")==d.role): continue
		if far<near:
			near = far
			threat = d
	if p.get("blocking",false):
		if threat.get("picked","")==p.role:
			p.vx = 0.0
			p.vy = -.5
			p.y += p.vy*delta
			return
		p.blocking = false
	# Stand between the free man and the passer.
	var spot := home+Vector2(1.5*signf(p.startX if absf(p.startX)>.3 else 1.0),2.0)
	if not threat.is_empty():
		var at := Vector2(threat.x,threat.y)
		spot = at+(home-at).limit_length(1.0)
		# Wait for a man who is still downfield where his path crosses the pocket.
		var wall := ball_yardline-(.9 if p.role[0]=="O" else 1.7)
		if at.y>wall+1.0 and home.y<wall: spot = at.lerp(home,(at.y-wall)/(at.y-home.y))
		if Vector2(p.x,p.y).distance_to(at)<1.35 and not threat.get("blocking",false):
			threat.picked = p.role
			threat.shed = false
			threat.chipped = false
			threat.duel = 0.0
			threat.rep = .45
	var v := Ratings.steer(p,((spot-Vector2(p.x,p.y))*5).limit_length(Ratings.speed(p)),delta)
	p.vx = v.x
	p.vy = v.y
	p.x += v.x*delta
	p.y += v.y*delta

func _lead_blocker(role: String) -> bool:
	return _run_play() and role in _lead_assignments().values()

func _lead_block(p: Dictionary, delta: float) -> void:
	var v := Vector2(0,.7) # Drive a man who is already locked up.
	if not p.get("blocking",false):
		var man := _find_player(_lead_assignments().find_key(p.role))
		var runner := _find_player(_carrier_role)
		# Get between the linebacker and the ball rather than trailing him.
		var spot := Vector2(man.x+man.vx*.2,man.y+man.vy*.2)
		spot += (Vector2(runner.x,runner.y)-spot).limit_length(1.2)
		# Out around the end first; cutting straight at the safety runs into the pile.
		if _edge!=0 and p.role=="FB" and not is_defense_turn and p.x*_edge<7: spot = Vector2(8.6*_edge,ball_yardline+2.0)
		var gap := spot-Vector2(p.x,p.y)
		v = Ratings.steer(p,(gap*5).limit_length(Ratings.speed(p)),delta)
	p.vx = v.x
	p.vy = v.y
	p.x = clampf(p.x+v.x*delta,-26.0,26.0)
	p.y = minf(108.0,p.y+v.y*delta)

func _engaged(p: Dictionary, delta: float) -> bool:
	if selected_play.id=="kick_return" or one_on_one() or p.get("shed",false) or phase=="ballInAir" and not p.get("blocking",false) or _elapsed_play>4.0 and not p.get("blocking",false): return false
	var assignment := _line_match.duplicate()
	if _free_ol!="" and _run_fits.is_empty(): assignment.LB2 = _free_ol
	if _run_play(): assignment.merge(_lead_assignments())
	if p.get("drop",false): return false
	if p.has("picked"): assignment[p.role] = p.picked
	if not assignment.has(p.role): return false
	var ol := _find_player(assignment[p.role])
	if phase=="ballInAir" and _air_t>=_rusher_reaction(p):
		p.blocking = false
		ol.blocking = false
		return false
	var offset := Vector2(ol.x-p.x,ol.y-p.y)
	if p.get("blocking",false) and (offset.length()>1.8 or phase=="liveRunner" and ball_state.y>ol.y+4):
		p.blocking = false
		ol.blocking = false
		p.shed = true
		return false
	# A lead blocker gets there on the run, so he can latch on from a stride further out.
	if not p.get("blocking",false) and offset.length()>(1.6 if _lead_blocker(ol.role) else 1.1): return false
	p.blocking = true
	ol.blocking = true
	p.mate = ol.role
	ol.mate = p.role
	var run := phase in ["liveHandoff","liveRunner"]
	var edge := Ratings.duel(p,ol,run)
	if run and not p.get("struck",false):
		# The first hit belongs to whoever packs the bigger punch.
		p.struck = true
		ol.push = float(ol.get("push",0))+clampf((ol.ratings.IBL-p.ratings.STR)/49.0*.6,-.35,.5)
	var shed_chance := clampf(.02+edge*.15,.003,.15) if run else _pass_rush_win(p,edge,delta)
	# On an outside run the blockers only have to wall their men off from the outside.
	if _edge!=0 and run and ball_state.y<ball_yardline+3: shed_chance *= .45 if _toss!=0 else .9
	# Rushers who think it is a pass run themselves out of a draw.
	if run and _offense_play().get("scheme","")=="draw" and ball_state.y<ball_yardline+1: shed_chance *= .3
	p.duel = float(p.get("duel",0))+delta
	if p.duel>=.25 and phase!="ballInAir":
		p.duel -= .25
		if randf()<shed_chance:
			p.blocking = false
			ol.blocking = false
			p.shed = true
			ol.beaten = _elapsed_play+1.3
			p.burst = _elapsed_play+.2
			_play_anim(p.id,"Shed")
			return false
	if run:
		# Turn him away from the hole on an inside run, and outward otherwise.
		var side := signf(ol.x-_run_hole) if _edge==0 and not _run_fits.is_empty() else signf(ol.x)
		ol.x += side*delta*clampf(.5-edge,.1,1.2)
	ol.push = clampf(float(ol.get("push",0))+delta*(clampf(.2-edge*.6,0,.7) if run else clampf(-edge*.7,-.6,.15)),-2,1.8)
	p.vx = offset.x*6
	p.vy = (offset.y+.83)*6
	p.x += p.vx*delta
	p.y += p.vy*delta
	return true

# ---------- The defender under the user's thumb ----------
func _mine(p: Dictionary) -> bool:
	return is_defense_turn and p.id==_controlled_def_id

func _step_user_defender(p: Dictionary, delta: float) -> void:
	if p.get("stunned",0)>0:
		p.stunned -= delta
		p.vx = 0.0
		p.vy = 0.0
		return
	if _locked_up(p,delta): return
	var v := Ratings.steer(p,Vector2(stick_vec.x,-stick_vec.y)*Ratings.speed(p),delta)
	if p.get("dive",0)>0:
		# A committed lunge: fast and straight, then a moment to get back up.
		v = p.dive_dir*10.0
		p.dive -= delta
		if p.dive<=0: p.stunned = .4
	p.vx = v.x
	p.vy = v.y
	p.x = clampf(p.x+v.x*delta,-26.5,26.5)
	p.y = clampf(p.y+v.y*delta,-8.0,109.0)

# Before the snap he can line up anywhere on his own side of the ball.
func _walk_before_snap(delta: float) -> void:
	for p in players_state:
		if not _mine(p): continue
		var v := Ratings.steer(p,Vector2(stick_vec.x,-stick_vec.y)*Ratings.speed(p)*.8,delta)
		p.vx = v.x
		p.vy = v.y
		var to := Vector2(p.x,p.y)+v*delta
		# Teammates hold their spots, so step around them.
		for other in players_state:
			if other.id==p.id: continue
			var apart := to-Vector2(other.x,other.y)
			if apart.length()<.85: to = Vector2(other.x,other.y)+(apart.normalized() if apart.length()>.01 else Vector2(0,1))*.85
		p.x = clampf(to.x,-26.0,26.0)
		p.y = clampf(to.y,ball_yardline+1.0,109.0)

# Any free blocker he runs into gets his hands on him. From then on he fights in place until
# he times a move, backs out of it, or the play goes by.
func _locked_up(p: Dictionary, delta: float) -> bool:
	if p.get("free",0)>0: p.free -= delta
	var input := Vector2(stick_vec.x,-stick_vec.y)
	if p.get("lock","")=="":
		if phase=="ballInAir" or one_on_one() or p.get("free",0)>0 or p.get("dive",0)>0: return false
		var found := {}
		if p.get("blocking",false): found = _find_player(p.get("mate",""))
		else:
			var near := 1.2
			var ball := _find_ball_carrier()
			var goal := Vector2(ball.get("x",p.x)-p.x,ball.get("y",p.y-1)-p.y).normalized()
			for o in players_state:
				if not o.isOffense or o.hasBall or o.get("blocking",false) or o.get("beaten",0)>_elapsed_play: continue
				if not (o.role.begins_with("OL") or _lead_blocker(o.role) or phase=="liveQB" and _stays_in(o)): continue
				var toward := Vector2(o.x-p.x,o.y-p.y)
				# In his way, or close enough to get hands on him as he goes by.
				var in_path := toward.normalized().dot(goal)>.6 or input.length()>.1 and toward.normalized().dot(input.normalized())>.6
				if toward.length()<near and p.y>o.y-.5 and (in_path or toward.length()<.85 and input.dot(toward)>=-.3):
					near = toward.length()
					found = o
		if found.is_empty(): return false
		p.lock = found.role
		p.picked = found.role
		p.meter = 0.0
		p.leverage = 0.0
		p.duel = 0.0
		p.retreat = 0.0
	var ol := _find_player(p.lock)
	var gap := Vector2(ol.x-p.x,ol.y-p.y)
	var away := input.length()>.5 and input.normalized().dot(gap.normalized())<-.35
	p.retreat = p.retreat+delta if away else 0.0
	if gap.length()>1.8 or p.retreat>.22 or phase=="ballInAir" or phase=="liveRunner" and ball_state.y>ol.y+4:
		_release(p,ol,.15)
		return false
	p.blocking = true
	ol.blocking = true
	ol.grip = true
	p.mate = ol.role
	ol.mate = p.role
	var run := phase in ["liveHandoff","liveRunner"]
	var edge := Ratings.duel(p,ol,run)
	p.meter += delta
	p.leverage = maxf(0,p.leverage-delta*.03) # Ground won on the block slips away slowly.
	if p.meter>SHED_CYCLE: p.meter = -.2
	# Left alone he still wrestles free now and then, but it takes a while.
	p.duel += delta
	if p.duel>=.25:
		p.duel -= .25
		if randf()<(clampf(.012+edge*.03,0,.05) if run else _pass_rush_win(p,edge,.25)*.3):
			_win_block(p,ol)
			return false
	# Leaning on the stick walks the blocker back, or strings the run out sideways.
	ol.push = clampf(float(ol.get("push",0))+delta*(-edge*.6-maxf(0,-input.y)*.45+(.25 if run else 0.0)),-2.4,1.8)
	ol.x += input.x*.55*delta
	p.vx = gap.x*6
	p.vy = (gap.y+.83)*6
	p.x += p.vx*delta
	p.y += p.vy*delta
	return true

func _release(p: Dictionary, ol: Dictionary, free: float) -> void:
	p.lock = ""
	p.blocking = false
	p.free = free
	p.erase("picked")
	ol.blocking = false
	ol.grip = false

func _win_block(p: Dictionary, ol: Dictionary) -> void:
	_release(p,ol,1.0)
	ol.beaten = _elapsed_play+1.2
	p.burst = _elapsed_play+.2
	var side := signf(stick_vec.x) if absf(stick_vec.x)>.2 else (1.0 if p.x>=ol.x else -1.0)
	p.vx = side*4.6
	p.vy = -3.0
	_play_anim(p.id,"Shed")
	_play_anim(ol.id,"Stumble")

func locked_up() -> bool:
	return is_defense_turn and phase in ["liveHandoff","liveQB","liveRunner"] and _my_defender().get("lock","")!=""

func _my_defender() -> Dictionary:
	for p in players_state:
		if p.id==_controlled_def_id: return p
	return {}

func shed_duel() -> float:
	var p := _my_defender()
	var ol := _find_player(p.get("lock",""))
	return 0.0 if ol.is_empty() else Ratings.duel(p,ol,phase!="liveQB")

# Half the width of the good window. Better hands and a weaker blocker open it up.
func shed_window() -> float:
	return clampf(.08+.035*shed_duel(),.05,.11)

# The perfect one inside it is two or three frames across for anybody.
func perfect_window() -> float:
	return clampf(.021+.008*shed_duel(),.016,.028)

func shed_meter() -> float:
	return clampf(float(_my_defender().get("meter",0))/SHED_CYCLE,0,1)

func leverage() -> float:
	return float(_my_defender().get("leverage",0))

# Both ratings as the duel sees them, for the meter to show.
func shed_matchup() -> Array:
	var p := _my_defender()
	var ol := _find_player(p.get("lock",""))
	if ol.is_empty(): return [0,0]
	var run := phase!="liveQB"
	return [roundi(Ratings.shed_power(p,run)),roundi(Ratings.block_power(ol,run))]

func shed_need() -> float:
	return Ratings.shed_need(shed_duel())

# Swim or rip. There are no dice in it: every press wins leverage by how well it is timed, and
# he is free once he has as much as this blocker demands. A good press is worth one, which
# beats anyone rated about the same. A far better blocker takes several, or half as many
# perfect ones, and a badly mistimed press gives ground back.
const SHED_WORTH := {"PERFECT":2.0,"GOOD":1.0,"EARLY":.35,"LATE":.35,"WAY TOO EARLY":-.5,"WAY TOO LATE":-.5}

func shed_block() -> void:
	if not locked_up() or _my_defender().meter<0: return
	var p := _my_defender()
	var ol := _find_player(p.lock)
	var off := shed_meter()-SHED_PEAK
	var timing := "PERFECT"
	if absf(off)>SHED_OK: timing = "WAY TOO EARLY" if off<0 else "WAY TOO LATE"
	elif absf(off)>shed_window(): timing = "EARLY" if off<0 else "LATE"
	elif absf(off)>perfect_window(): timing = "GOOD"
	var worth: float = SHED_WORTH[timing]
	p.leverage = maxf(0,p.leverage+worth)
	var won: bool = p.leverage>=shed_need()-.12 # Allows for what slipped between presses.
	if won: _win_block(p,ol)
	else:
		p.meter = -.45 if worth<0 else -.1
		if worth<0:
			# The blocker resets his hands and drives.
			ol.push = minf(1.8,float(ol.get("push",0))+.45)
			AudioFX.play_sfx("hit")
		else: ol.push = maxf(-2.4,float(ol.get("push",0))-.25*worth)
	shed_graded.emit(timing,won)

# Chance, each quarter second, that a pass rusher beats his man. Nobody is beaten at the snap:
# even a poor lineman gets his hands on and holds for a moment, and ratings decide how long.
func _pass_rush_win(p: Dictionary, edge: float, delta: float) -> float:
	p.rep = float(p.get("rep",0))+delta
	var hold := clampf(1.45-edge*1.7,.85,3.2)
	var tiring := smoothstep(hold,hold+1.9,p.rep)
	var chance := tiring*clampf(.15+edge*.34,.012,.4)
	# Blockers lose their angle once the quarterback leaves the pocket.
	if scrambling and _scramble_t>.3: chance = chance*1.7+.05
	return chance

func _step_defender(i: int,delta: float,goal: Vector2) -> void:
	var p: Dictionary = players_state[i]
	if p.get("stunned",0)>0:
		p.stunned -= delta
		p.vx = 0.0
		p.vy = 0.0
		return
	if _engaged(p,delta): return
	var target := _coverage(p,goal)
	if _line_match.has(p.role) and not p.get("drop",false) and not p.get("shed",false) and selected_play.id!="kick_return" and phase!="ballInAir" and _elapsed_play<4.0:
		var ol := _find_player(_line_match[p.role])
		target = Vector2(ol.x,ol.y)
	target.y = minf(target.y,DEEPEST_DROP)
	var gap := target-Vector2(p.x,p.y)
	var max_speed := Ratings.speed(p)*(1.2 if p.get("burst",0)>_elapsed_play else 1.0)
	if phase=="ballInAir" and str(p.role).begins_with("DL"): max_speed *= .85
	var v := Ratings.steer(p,(gap*4).limit_length(max_speed),delta)
	p.vx = v.x
	p.vy = v.y
	p.x = clampf(p.x+v.x*delta,-26.5,26.5)
	p.y = clampf(p.y+v.y*delta,-8,109)

func _resolve_pass_arrival() -> void:
	if ball_state.get("away",false):
		AudioFX.play_sfx("whistle")
		banner_triggered.emit("THROWN AWAY",not is_defense_turn)
		_tackle_t = 0
		_tackle_result = {"yards":0,"td":false,"turnover":false,"reason":"Thrown away"}
		_dead = "incomplete"
		_safety = false
		phase = "tackling"
		phase_changed.emit(phase)
		return
	var tid: String = ball_state.get("target", "")
	for i in range(players_state.size()):
		if players_state[i]["id"] != tid: continue
		var wr: Dictionary = players_state[i]
		var defender := _contesting(Vector2(wr.x,wr.y))
		var outcome := Ratings.catch_result(wr,defender,ball_state,randf())
		if outcome in ["catch","traffic"]:
			wr.hasBall = true
			var carry := .45 if outcome=="traffic" else .85
			wr.vx *= carry
			wr.vy *= carry
			wr.secure = .30 if outcome=="traffic" else 0.0
			var short: bool = wr.y-ball_yardline<event_def.get("minAir",-99)
			if not is_defense_turn and not short: drill_completions += 1
			_play_anim(tid, "Catch")
			if wr.y >= 100:
				_start_touchdown("TOUCHDOWN PASS!")
			else:
				AudioFX.play_sfx("cheer")
				banner_triggered.emit("TOO SHORT TO COUNT!" if short else "CATCH!",short)
				_start_runner()
		else:
			var intercepted := outcome=="pick"
			var reason: String = {"out":"Pass out of reach","pick":"Intercepted!","swat":"Pass broken up","drop":"Incomplete pass"}[outcome]
			if outcome in ["swat","pick"]: _play_anim(defender.id,"Swat" if outcome=="swat" else "Catch")
			AudioFX.play_sfx("whistle")
			banner_triggered.emit(reason.to_upper(),not is_defense_turn)
			_tackle_t = 0
			_tackle_result = {"yards":0,"td":false,"turnover":intercepted,"reason":reason}
			_dead = "incomplete"
			_safety = false
			_spot = ball_state.ty
			phase = "tackling"
			phase_changed.emit(phase)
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
		var scrambled: bool = _find_ball_carrier().get("role","")=="QB"
		if conversion!="": pass
		elif _run_play() or scrambled:
			drill_rush_yds += maxi(0, yards)
			GameStore.track(mode_kind,"rush",maxi(0,yards))
		else:
			drill_pass_yds += maxi(0, yards)
			GameStore.track(mode_kind,"pass",maxi(0,yards))
	if td and not is_defense_turn and conversion=="": GameStore.track(mode_kind,"td",1)
	play_film.append({"name": pname, "yards": yards, "countered": was_countered, "summary": reason})

	if conversion!="":
		_finish_conversion(td)
		return
	if not td and _safety:
		_score_safety()
		return
	_clock_after(td or turnover or selected_play.get("id")=="kick_return")
	if td:
		_score_touchdown(reason)
		return
	if selected_play.get("id") == "kick_return":
		ball_yardline = clampi(ball_yardline+yards,1,99)
		down = 1
		ytg = mini(10,100-ball_yardline)
		_finish_or_advance("Return to the %d" % ball_yardline,false,false)
		return
	if one_on_one():
		_finish_or_advance(reason,false,false)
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
		_spot = ball_yardline
		_clock_after(true)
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
			# A comeback is a real drive: it lasts as long as the downs and the clock do.
			var over := clock_sec==0 if ct=="comeback" else drill_attempt>=drill_max
			if turnover or over:
				phase = "gameEnded"; game_ended.emit(false); return
			drill_attempt += 1
		"h2h", "lvl":
			if td or turnover or clock_sec==0:
				_end_game(td)
				return
		"season":
			if turnover:
				_change_possession(Rules.takeover(_spot),msg)
				return
			if clock_sec==0:
				_next_period(msg)
				return
	play_over_sub = ""
	play_over_msg = msg
	phase = "playOver"
	phase_changed.emit(phase)

func _score_touchdown(reason: String) -> void:
	if mode_kind!="season":
		# Drives and drills end at the goal line, so the extra point is assumed.
		if is_defense_turn: cpu_score += 7
		else: user_score += 7
		_finish_or_advance(reason,true,false)
		return
	if is_defense_turn: cpu_score += 6
	else: user_score += 6
	if quarter>4:
		_end_game(user_score>cpu_score)
		return
	var lead := (cpu_score-user_score) if is_defense_turn else (user_score-cpu_score)
	if quarter==4 and clock_sec==0 and (lead>0 or lead<-2):
		# No time left and the try could not change who wins.
		_end_game(user_score>cpu_score)
		return
	if is_defense_turn:
		_kickoff("Opponent touchdown, "+_opponent_conversion())
		return
	conversion = "choice"
	play_over_msg = reason
	play_over_sub = "%d - %d   /   Kick for one from the 15, or go for two from the 2" % [user_score,cpu_score]
	phase = "playOver"
	phase_changed.emit(phase)

func _score_safety() -> void:
	_safety = false
	if is_defense_turn: user_score += 2
	else: cpu_score += 2
	AudioFX.play_sfx("cheer")
	banner_triggered.emit("SAFETY!",not is_defense_turn)
	if mode_kind!="season":
		_end_game(false)
		return
	if quarter>4:
		_end_game(user_score>cpu_score)
		return
	# Two points, and the team that gave them up kicks the ball away as well.
	_change_possession(Rules.free_kick(),"Safety, two points")

func _play_anim(pid: String, anim: String) -> void:
	if _player_nodes.has(pid):
		var ap: AnimationPlayer = _player_nodes[pid].get_node_or_null("AnimationPlayer")
		if not ap or not ap.has_animation(anim) or ap.current_animation == anim:
			return
		if ap.is_playing() and ap.current_animation in ACTIONS and anim not in ACTIONS:
			return
		ap.speed_scale = 1.0
		if anim in ACTIONS or anim.begins_with("Handoff"):
			ap.play(anim,.08)
			return
		# Keep the stride going between a jog and a sprint. Otherwise start somewhere of the
		# player's own, so a line of men never breathes or strides in unison.
		var at := absf(sin(float(pid.hash()%997)))
		if ap.is_playing() and ap.current_animation in GAITS and anim in GAITS:
			at = ap.current_animation_position/ap.current_animation_length
		var clip := ap.get_animation(anim)
		clip.loop_mode = Animation.LOOP_LINEAR
		ap.play(anim,.16)
		ap.seek(at*clip.length,true)

const FIGHTING := ["liveQB","liveRunner","liveHandoff","ballInAir"]

# Two men locked together never stand still: they turn to face each other, trade ground,
# and rock from side to side as one fights to get around the other.
func _wrestle(node: Node3D, p: Dictionary, delta: float) -> void:
	var mate := _find_player(p.mate)
	if mate.is_empty(): return
	var gap := Vector2(mate.x-p.x,mate.y-p.y)
	var beat := float(int((p if p.isOffense else mate).num)%17)
	var turn := sin(_vis_t*4.3+beat)*.24+sin(_vis_t*7.1+beat*2)*.08
	var face := atan2(-gap.x,gap.y) if gap.length()>.1 else (0.0 if p.isOffense else PI)
	node.rotation.y = lerp_angle(node.rotation.y,face+turn,1.0-exp(-14.0*delta))
	var sway := Vector3(sin(_vis_t*4.3+beat)*.10,0,sin(_vis_t*2.9+beat*3)*.11)
	node.position += sway

func _sync_3d_visuals(delta: float) -> void:
	var rec_map := {}
	var name_entries: Array = []
	_vis_t += delta
	_carrier_ring.visible = false

	for p in players_state:
		var node: Node3D = _player_nodes.get(p["id"])
		if not node: continue
		node.position = _world_pos(p["x"], p["y"], 0.0)
		var spd := Vector2(p["vx"], p["vy"]).length()
		if phase == "huddleBreak":
			var jog := Vector3(-float(p.x)*.26,0,2.3 if p.isOffense else -2.3)
			var t := _huddle/.8
			node.position += jog*smoothstep(0,1,t)
			node.rotation.y = lerp_angle(0.0 if p.isOffense else PI,atan2(jog.x,jog.z),smoothstep(0,.28,t))
			spd = jog.length()*6*t*(1-t)/.8
		# The rig faces local -Z. Keep the quarterback looking downfield on the drop.
		var was := node.rotation.y
		if not p.get("down",false):
			if p["hasBall"] and _move_kind == "SPIN" and _move_time > 0:
				node.rotation.y = _spin_start - _spin_side * TAU * smoothstep(0.0,1.0,1.0-_move_time/_move_duration)
			elif p["role"] == "QB" and phase=="liveHandoff" and _toss!=0:
				node.rotation.y = lerp_angle(node.rotation.y,atan2(-_toss,-.6),1.0-exp(-13.0*delta))
			elif p["role"] == "QB" and phase in ["liveQB", "ballInAir"] and not scrambling:
				var facing := atan2(p.x-ball_state.tx,ball_state.ty-p.y) if phase=="ballInAir" and ball_state.get("away",false) else 0.0
				node.rotation.y = lerp_angle(node.rotation.y, facing, 1.0 - exp(-18.0 * delta))
			elif p.get("blocking",false) and p.has("mate") and phase in FIGHTING:
				_wrestle(node,p,delta)
			elif phase=="preSnap" and _mine(p) and spd<=.35:
				node.rotation.y = lerp_angle(node.rotation.y,PI,1.0-exp(-10.0*delta))
			elif _faking() and p.role=="HB" and _elapsed_play<.3: pass
			elif spd > 0.35 and not str(p["role"]).begins_with("OL"):
				node.rotation.y = lerp_angle(node.rotation.y, atan2(-p["vx"], p["vy"]), 1.0 - exp(-16.0 * delta))

		# Lean into a turn in proportion to how hard it is.
		var bank := 0.0
		if delta>0 and spd>2.0 and not p.get("down",false) and not (_move_time>0 and p.hasBall):
			bank = clampf(angle_difference(was,node.rotation.y)/delta*spd*.02,-.3,.3)
		node.rotation.z = lerpf(node.rotation.z,bank,1.0-exp(-9.0*delta))

		var ap: AnimationPlayer = node.get_node_or_null("AnimationPlayer")
		if ap and not p.get("down",false):
			if phase == "huddleBreak":
				_play_anim(p.id,"Run" if _huddle>.08 else "PreSnap")
				ap.speed_scale = clampf(spd/6.25,.6,1.2)
			elif phase == "liveRunner" and p["hasBall"] and _move_time > 0.0:
				_play_anim(p["id"],{"JUKE":"Cut","TRUCK":"Truck","SPIN":"Spin","STIFF ARM":"StiffArm"}[_move_kind])
			elif phase=="preSnap" and _mine(p) and spd>.45:
				_play_anim(p.id,"Jog" if spd<4.65 else "Run")
			elif phase in ["preSnap", "playbook","kickingWedge"]:
				if str(p["role"]).begins_with("OL") or p.get("unit","")=="DL":
					_play_anim(p["id"], "PreSnap_OL")
				elif p["role"] == "QB":
					_play_anim(p["id"], "PreSnap_QB")
				else:
					_play_anim(p["id"], "PreSnap")
			elif phase == "liveHandoff" and _toss!=0 and p.role in ["QB","HB"]:
				var arriving := _handoff_t>TOSS_RELEASE+TOSS_FLIGHT-.14
				_play_anim(p.id,"Handoff_Pitch" if p.role=="QB" else (("Handoff_GatherLeft" if _toss>0 else "Handoff_GatherRight") if arriving else "Run"))
			elif phase == "liveHandoff":
				if _handoff_t<0 and p.role in ["QB",_carrier_role]: _play_anim(p.id,"QB_Dropback" if p.role=="QB" else "Idle")
				elif p["role"] == "QB": _play_anim(p["id"], "Handoff_Give")
				elif p["role"] == _carrier_role: _play_anim(p["id"], "Handoff_Take")
				elif p.get("blocking",false): _play_anim(p.id,"OL_Drive" if p.isOffense else "Rush")
				elif str(p["role"]).begins_with("OL"): _play_anim(p["id"], "OL_Drive")
				else: _play_anim(p["id"], "Run" if spd>.45 else "Idle")
			elif _faking() and p.role in ["QB","HB"]:
				_play_anim(p.id,"Handoff_Fake" if p.role=="QB" else "Handoff_Take")
			elif _fake and p.role=="HB" and phase=="liveQB" and _elapsed_play<1.0:
				_play_anim(p.id,"Run_Carrier") # Still selling it, arms wrapped around nothing.
			elif phase == "liveQB" and p["role"] == "QB" and not scrambling:
				_play_anim(p["id"], "QB_Dropback" if spd > .55 else "QB_Set")
			elif p.get("blocking",false) and phase in FIGHTING:
				_play_anim(p["id"], ("OL_Drive" if phase in ["liveHandoff","liveRunner"] else "OL_Block") if p.isOffense else "Rush")
			elif phase=="liveQB" and str(p.role).begins_with("OL"):
				_play_anim(p.id,"OL_Set")
			elif spd > 0.45:
				var gait := "Jog" if spd<4.65 else "Run"
				if p.hasBall: gait += "_Carrier"
				_play_anim(p.id,gait)
				if ap.current_animation==gait:
					ap.speed_scale = clampf(spd/(3.3 if spd<4.65 else 7.4),.4,1.4)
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
		if ((not is_defense_turn and p["isOffense"]) or (is_defense_turn and p["id"] == _controlled_def_id)) and p["role"] in ["QB", "WR1", "WR2", "TE", "HB", "FB", "LB1", "LB2", "LB3", "S1", "S2", "CB1", "CB2", "DL1", "DL2", "DL3", "DL4"] and _cam:
			if phase != "liveQB" and not (phase == "preSnap" and _route_group.visible) and not p["hasBall"] and p["id"] != _controlled_def_id: continue
			var feet_pos := _world_pos(p["x"], p["y"], -0.15)
			if not _cam.is_position_behind(feet_pos):
				name_entries.append({"pos": _cam.unproject_position(feet_pos), "name": str(p.get("displayName", p["role"])), "hasBall": bool(p.get("hasBall", false))})

	if not is_defense_turn and (phase == "liveQB" and not scrambling or (phase == "preSnap" and _route_group.visible)):
		projected_receivers_updated.emit(rec_map)
	else:
		projected_receivers_updated.emit({})
	player_names_projected.emit(name_entries)

	_ball_node.position = _world_pos(ball_state["x"], ball_state["y"], ball_state["z"])
	var winding_up: bool = phase == "ballInAir" and ball_state.get("release",0.0) > 0
	var in_hand: bool = one_on_one() and phase in ["huddleBreak","preSnap"]
	if phase in ["liveRunner", "liveQB", "tackling","touchdown"] or winding_up or in_hand:
		var holder := _find_player("QB") if winding_up else _find_ball_carrier()
		if not holder.is_empty() and _player_nodes.has(holder["id"]):
			var model: Node3D = _player_nodes[holder["id"]]
			var grip := _grip(model)
			_ball_node.global_position = grip.origin
			# The ball lies along the forearm that carries it.
			var arm := grip.basis.orthonormalized()
			_ball_node.global_basis = Basis(arm.x,-arm.z,arm.y)
	if phase in ["huddleBreak","preSnap"] and selected_play.get("id") != "play_fg" and not in_hand:
		_ball_node.position = _world_pos(0,ball_yardline-.22,.16)
	elif (phase in ["liveHandoff","liveQB"] or phase=="liveRunner" and _run_play() and _carrier_role=="QB") and _elapsed_play < .26:
		var snap := clampf(_elapsed_play/.26,0,1)
		_ball_node.position = _world_pos(0,ball_yardline-.22,.16).lerp(_ball_node.position,snap)
		_ball_node.position.y += .24*sin(PI*snap)
	if phase=="liveHandoff" and _toss!=0:
		if _handoff_t<TOSS_RELEASE:
			_ball_node.global_position = _ball_node.global_position.lerp(_grip(_player_nodes["o_qb"]).origin,smoothstep(.1,.26,_handoff_t))
		else:
			var flight := clampf((_handoff_t-TOSS_RELEASE)/TOSS_FLIGHT,0,1)
			_ball_node.global_position = _toss_from.lerp(_grip(_player_nodes["o_hb"]).origin,flight)+Vector3.UP*.55*sin(PI*flight)
			_ball_node.rotation = Vector3(_ball_node.rotation.x+delta*9.0,_toss*-PI*.5,0)
	elif phase=="liveHandoff" and _handoff_t>.12:
		var give := _grip(_player_nodes["o_qb"]).origin
		var take := _grip(_player_nodes["o_"+_carrier_role.to_lower()]).origin
		var exchange := give.lerp(take,smoothstep(.24,.42,_handoff_t))
		_ball_node.global_position = _ball_node.global_position.lerp(exchange,smoothstep(.12,.26,_handoff_t))
	if phase == "ballInAir" and not winding_up:
		# A spiral with its nose along the throw.
		_ball_node.rotation = Vector3(0,atan2(ball_state["sx"]-ball_state["tx"],ball_state["ty"]-ball_state["sy"]),_ball_node.rotation.z+delta*18.0)
		_target_ring.visible = not ball_state.get("away",false)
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
		elif phase in ["huddleBreak","preSnap"]:
			elevation = 7.7
			behind = 12.2
			angle = -21.0
			if is_defense_turn and phase=="preSnap":
				# Follow him when he walks out wide so he never leaves the screen.
				var me := _my_defender()
				focus.x += clampf(float(me.get("x",0))-clampf(float(me.get("x",0)),-11,11),-15,15)*1.4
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
			var drop := smoothstep(0.0,.6,_elapsed_play)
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
			if phase=="liveRunner" and not runner.is_empty():
				var threat := _nearest(focus)
				if threat.y>focus.y:
					focus += (Vector2(threat.x,threat.y)-focus).limit_length(5)*.24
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
		_start_runner()

# Moves everyone from the standard set to where this formation puts them.
func _line_up(specs: Array, play: Dictionary, los: float, flip: float) -> void:
	var off: Dictionary = _cpu_play if is_defense_turn else play
	var at := {}
	for sp in specs: at[sp[1]] = sp
	if Playbook.FORMATIONS.has(off.get("formation","")):
		for role in Playbook.BASE:
			var spot := Playbook.offense_spot(off.formation,role)
			at[role][3] = spot.x*flip
			at[role][4] = los+spot.y
		# An outside run needs the tight end and fullback on the side it is going so they can lead it.
		var side := _edge_side(off)
		if side!=0:
			at.TE[3] = 6.5*side
			at.FB[3] = 2.6*side
			at.HB[4] = los-6.0
	# The defense sets its strength to the tight end, so a flipped play sees the mirrored front.
	var mirrored: bool = at.TE[3]<0 and _front().begins_with("4-")
	for role in Playbook.FRONT:
		var twin: String = {"DL1":"DL4","DL2":"DL3","DL3":"DL2","DL4":"DL1","LB1":"LB3","LB3":"LB1"}.get(role,role) if mirrored else role
		var spot := Playbook.front_spot(_front(),twin)
		if twin!=role or mirrored and role=="LB2": spot.x = -spot.x
		at[role][3] = spot.x
		at[role][4] = los+spot.y
	# Corners go out with the receivers, and linebackers walk out over anybody in the slot.
	for pair in [["CB1","WR1"],["CB2","WR2"]]: at[pair[0]][3] = at[pair[1]][3]
	var inside := [at.FB,at.TE]
	inside.sort_custom(func(a,b): return a[3]<b[3])
	for pair in [["LB1",inside[0][3]],["LB3",inside[1][3]],["LB2",at.HB[3]]]:
		if absf(pair[1])>7:
			at[pair[0]][3] = pair[1]*.8
			at[pair[0]][4] = maxf(at[pair[0]][4],los+4.0)
		elif Playbook.unit(_front(),pair[0])=="DB":
			# Nobody in the slot for an extra defensive back: he tightens down over the edge.
			at[pair[0]][3] = 6.4*signf(at[pair[0]][3])
	if not is_defense_turn and not _cpu_call.is_empty() and off.get("category","") in ["Run","Short Pass","Long Pass","Play Action"]: _show_shell(at,los)
	_match_line(at)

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

	if one_on_one():
		specs = [["o_hb","HB",true,0.0,los,true,10],["d_lb2","LB2",false,0.0,los+7.5,false,54]]
	else:
		_line_up(specs,play,los,flip)
	players_state.clear()
	if is_defense_turn: routes = {}
	for sp in specs:
		# Backed up to the goal line, the secondary compresses instead of leaving the field.
		if not sp[2]: sp[4] = minf(sp[4],DEEPEST_ALIGN)
		var rpts: Array = routes.get(sp[1], [])
		var off_side: bool = sp[2]
		var p_dict := {
			"id": sp[0], "role": sp[1], "isOffense": off_side,
			"x": sp[3], "startX": sp[3], "startY": sp[4], "y": sp[4], "vx": 0.0, "vy": 0.0,
			"spd": offense_ovr if (off_side != is_defense_turn) else defense_ovr,
			"hasBall": sp[5], "isOpen": false, "routes": rpts, "wpIdx": 0, "num": sp[6],
			"displayName": sp[1]
		}
		var slot_map := {
			"QB": "QB", "HB": "HB", "WR1": "WR1", "WR2": "WR2", "TE": "TE", "FB": "FB_FLEX",
			"DL1": "DE1", "DL2": "DT1", "DL3": "DT2", "DL4": "DE2",
			"LB1": "OLB1", "LB2": "MLB1", "LB3": "OLB2", "CB1": "CB1", "CB2": "CB2", "S1": "FS", "S2": "SS"
		}
		slot_map.merge({"OL1":"OT1","OL2":"OG1","OL3":"C","OL4":"OG2","OL5":"OT2"})
		if play.get("id") == "kick_return": slot_map["HB"] = "KR"
		if play.get("id") == "play_fg": slot_map["QB"] = "K"
		var job := ""
		if not off_side:
			var called := Playbook.man(_front(),sp[1])
			job = called[0]
			slot_map[sp[1]] = called[1]
			p_dict.displayName = job
			p_dict.unit = Playbook.unit(_front(),sp[1])
			if p_dict.unit!=str(sp[1]).left(2) and p_dict.unit!="DB": p_dict.num = 50+int(sp[6])%10
			elif p_dict.unit=="DB" and str(sp[1]).begins_with("LB"): p_dict.num = 26 if sp[1]=="LB1" else 29
		var home: bool = off_side != is_defense_turn
		var overall := (offense_ovr if off_side else defense_ovr) if home else int(h2h_match.get("ovr",_cpu_ovr))
		var tpl := {"baseOvr":overall,"position":Playbook.CARD_POSITION.get(job,{"FB":"FB","HB":"HB","QB":"QB","TE":"TE","OL1":"OT","OL2":"OG","OL3":"C","OL4":"OG","OL5":"OT"}.get(sp[1],"WR"))}
		if home and slot_map.has(sp[1]):
			var inst := GameStore.get_instance(GameStore.lineup_slots.get(slot_map[sp[1]], ""))
			if not inst.is_empty():
				tpl = GameStore.player_by_id.get(inst["templateId"],tpl)
				p_dict["displayName"] = tpl.get("lastName", p_dict.displayName)
				p_dict["num"] = int(tpl.get("jerseyNumber", sp[6]))
		p_dict.ratings = Ratings.resolve(tpl,GameStore.computed_ovr.get("boosts",[]) if home else [])
		p_dict.agility = p_dict.ratings.AGI
		p_dict.spd = p_dict.ratings.SPD
		p_dict.height = float(tpl.get("heightMeters",1.80))
		players_state.append(p_dict)

		if _player_scene:
			var pnode: Node3D = _player_scene.instantiate()
			pnode.position = _world_pos(sp[3], sp[4], 0.0)
			pnode.rotation.y = 0.0 if off_side else PI
			if sp[1] in ["HB","QB"]: pnode.scale = Vector3(1.03,.97 if sp[1]=="HB" else 1.01,1.04)
			var build: String = p_dict.get("unit","")
			if sp[1] in ["TE","FB"] or build=="LB": pnode.scale = Vector3(1.11,1.04,1.10)
			if sp[1] in ["WR1","WR2"] or build=="DB": pnode.scale = Vector3(.97,1.015,.95)
			if str(sp[1]).begins_with("OL") or build=="DL":
				pnode.scale = Vector3(1.24,1.05,1.26)
			# Bigger men have bigger bodies, not bigger heads.
			var bones: Skeleton3D = pnode.find_children("*","Skeleton3D",true,false)[0]
			bones.set_bone_pose_scale(bones.find_bone("Head"),Vector3(1.03/pnode.scale.x,1.0/pnode.scale.y,1.03/pnode.scale.z))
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

const KIT := preload("res://assets/shaders/kit.gdshader")
const SKIN_TONES := ["#8a5a40","#74482f","#9c6a49","#5f3a28","#b07a55","#e0a985","#edbf9c","#7f523a"]

func _kit(base: Color, trim: Color, gloss: float, a := Vector2(-9,-9), b := Vector2(-9,-9), shine := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = KIT
	for entry in [["base",base],["trim",trim],["gloss",gloss],["stripe_a",a],["stripe_b",b],["shine",shine]]:
		m.set_shader_parameter(entry[0],entry[1])
	return m

func _tint_player_node(root: Node, team: Dictionary, jersey_num: int, away_white: bool, surname: String) -> void:
	var pri := Color(team.get("primaryHex", "#C60C30"))
	var sec := Color(team.get("secondaryHex", "#FFFFFF"))
	var white := Color("#e9eaee")
	var jersey := white if away_white else pri.darkened(.06)
	var num_col := pri if away_white else Color.WHITE
	var light_shell: bool = team.get("abbr") in ["DAL","NE","LV","DET"]
	var shell := sec if light_shell else pri
	# Stripes need to read against the cloth they sit on.
	var accent := pri if away_white else (sec if absf(sec.get_luminance()-pri.get_luminance())>.12 else white)
	var pants := pri if away_white else white
	var pants_trim := white if away_white else pri
	var materials := [
		_kit(jersey,accent,.22,Vector2(.012,.030),Vector2(.042,.060)),
		_kit(shell,pri if light_shell else white,.84,Vector2(-.017,.017),Vector2(-9,-9),.12),
		_kit(Color(SKIN_TONES[jersey_num*7%SKIN_TONES.size()]),Color.BLACK,.36),
		_kit(Color.WHITE,Color.WHITE,.45),
		_kit(pants,pants_trim,.2,Vector2(-.014,.014)),
		_kit(pri if away_white else pri.darkened(.1),white,.2,Vector2(.10,.125),Vector2(.14,.165)),
	]
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh and mi.mesh.get_surface_count() == materials.size():
			for i in materials.size(): mi.set_surface_override_material(i,materials[i])

	var skel: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var attach := func(bone: String, node: Node3D) -> void:
		var at := BoneAttachment3D.new()
		at.bone_name = bone
		skel.add_child(at)
		at.add_child(node)
	root.set_meta("skeleton",skel)
	root.set_meta("hand",skel.find_bone("HandR"))
	for side in [-1, 1]:
		var decal := Sprite3D.new()
		decal.texture = ThemeFactory.get_tex("res://assets/teams/%s.png" % team["abbr"])
		decal.pixel_size = 0.105 / decal.texture.get_width()
		decal.position = Vector3(.133*side,.168,.026)
		decal.rotation = Vector3(0,side*PI/2,0)
		decal.double_sided = false
		attach.call("Head",decal)
	var text := func(value: String, size: int, pixel: float, at: Vector3, turn: Vector3, bone: String) -> void:
		var l := Label3D.new()
		l.text = value
		l.font = ThemeFactory.font_display
		l.font_size = size
		l.pixel_size = pixel
		l.modulate = num_col
		l.outline_modulate = Color(0,0,0,.75)
		l.outline_size = 4
		l.double_sided = false
		l.position = at
		l.rotation = turn
		l.shaded = true
		attach.call(bone,l)
	text.call(str(jersey_num),56,.0047,Vector3(0,.075,-.148),Vector3(-.06,PI,0),"Chest")
	text.call(str(jersey_num),56,.0056,Vector3(0,.055,.151),Vector3.ZERO,"Chest")
	if surname.length() > 3 and not surname.right(1).is_valid_int():
		text.call(surname.to_upper(),32,minf(.0022,.023/surname.length()),Vector3(0,.212,.139),Vector3(-.22,0,0),"Chest")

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
