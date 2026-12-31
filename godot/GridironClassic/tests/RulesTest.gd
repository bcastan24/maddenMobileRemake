extends Node

# Possession, clock and scoring rules, checkdowns, play action, pre-snap movement and
# block shedding. Add rules, passing or defense to run one part at a time.
# godot --headless --path . res://tests/RulesTest.tscn -- --verify-shots
const Rules := preload("res://scripts/gameplay/Rules.gd")
const STEP := 1.0/60
var failures := 0
var g: Node3D
var hud: Control

func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok: failures += 1

func _ready() -> void:
	if "--verify-shots" not in OS.get_cmdline_user_args():
		get_tree().quit(1)
		return
	seed(11)
	var parts := {"rules":[_turnovers,_punts,_clock,_periods,_scoring],"passing":[_checkdowns,_play_action],"defense":[_walking,_shedding]}
	var wanted: Array = parts.get(OS.get_cmdline_user_args()[-1],parts.rules+parts.passing+parts.defense)
	# A part that stops on a script error is never counted, so it cannot pass quietly.
	var done := 0
	for part in wanted:
		await part.call()
		done += 1
	print("RULES %s" % ("OK" if failures==0 and done==wanted.size() else "FAILED: %d" % failures))
	get_tree().quit(0 if failures==0 else 1)

func play(id: String) -> Dictionary:
	return GameStore.plays.filter(func(p): return p.id==id)[0]

func fresh(defense := false) -> void:
	if g:
		g.queue_free()
		await get_tree().process_frame
	g = load("res://scenes/Gameplay3D.tscn").instantiate()
	g.configure_match({"kind":"season","startDefense":defense})
	add_child(g)
	g.set_physics_process(false)
	hud = g.find_children("*","Control",true,false).filter(func(n): return n.has_method("bind_match"))[0]

func steps(n: int) -> void:
	for i in n: g._physics_process(STEP)

func line_up(id: String, yard := 30) -> void:
	g.ball_yardline = yard
	g.ytg = mini(10,100-yard)
	g.down = 1
	g.select_play(play(id))
	steps(52)

func _turnovers() -> void:
	await fresh()
	g.ball_yardline = 40
	g._spot = 62.0
	g._end_play(0,false,true,"Intercepted!")
	check(g.is_defense_turn and g.ball_yardline==38 and g.down==1 and g.ytg==10,"interception at the opponent 38 is taken over right there (%d)" % g.ball_yardline)
	g._spot = 104.0
	g._end_play(0,false,true,"Intercepted!")
	check(not g.is_defense_turn and g.ball_yardline==20,"interception in the end zone is a touchback to the 20")
	g.ball_yardline = 47
	g.down = 4
	g.ytg = 6
	g._end_play(3,false,false,"Tackled after 3 yd")
	check(g.is_defense_turn and g.ball_yardline==50,"turnover on downs gives the ball up where the play ended")
	# A real interception, thrown and caught by the simulation.
	await fresh()
	line_up("play_four_verts",30)
	g.snap_ball()
	steps(70)
	g.throw_pass("WR1",false)
	var wr: Dictionary = g._find_player("WR1")
	var spot := 0
	for i in 200:
		g._physics_process(STEP)
		if g.phase!="ballInAir": break
		spot = roundi(g.ball_state.ty)
		if g.ball_state.p>.8:
			for p in g.players_state:
				if p.role=="CB1":
					p.x = g.ball_state.tx-.2
					p.y = g.ball_state.ty-.3
					for k in p.ratings: p.ratings[k] = 99
				if p.role=="WR1":
					for k in p.ratings: p.ratings[k] = 40
	g._tackle_result = {"yards":0,"td":false,"turnover":true,"reason":"Intercepted!"}
	steps(90)
	check(g.is_defense_turn and absi(g.ball_yardline-(100-spot))<=1,"a pick thrown to the %d comes back out at the %d" % [spot,g.ball_yardline])

func _punts() -> void:
	var average := func(power: float, from: int) -> float:
		var total := 0.0
		for i in 400: total += Rules.punt(power,.5,from).distance
		return total/400
	var weak: float = average.call(0.0,25)
	var strong: float = average.call(1.0,25)
	check(weak>34 and weak<42 and strong>weak+9,"a strong leg punts further (%.1f yd against %.1f)" % [strong,weak])
	var pinned := 0
	var bad := 0
	for i in 400:
		var r := Rules.punt(.5,.9,60)
		if r.yard<20: pinned += 1
		if r.yard<1 or r.yard>50: bad += 1
	check(pinned>200 and bad==0,"a good punter pins them inside the 20 from midfield (%d of 400)" % pinned)
	await fresh()
	var spots := {}
	for i in 8:
		g.is_defense_turn = false
		g.ball_yardline = 30
		g.clock_sec = 100
		g.select_play(play("play_punt"))
		spots[g.ball_yardline] = true
		if not g.is_defense_turn: failures += 1
	check(spots.size()>=4 and g.phase=="playOver","punts land in different places %s" % [spots.keys()])
	check(Rules.missed_field_goal(70)==37 and Rules.missed_field_goal(95)==20,"a missed field goal comes back to the spot of the kick")

func _clock() -> void:
	await fresh()
	line_up("play_hb_dive_wk")
	g.clock_sec = 150
	g._end_play(12,false,false,"Tackled after 12 yd")
	check(g.down==1 and g.clock_running,"clock keeps running after a first down in bounds")
	steps(300)
	check(g.clock_sec<=146 and g.clock_sec>=144,"five seconds in the huddle take five off the clock (%d)" % g.clock_sec)
	g.next_play()
	steps(120)
	check(g.clock_sec<=144,"and it still runs while a play is being picked")
	g.paused = true
	var held: int = g.clock_sec
	steps(120)
	check(g.clock_sec==held,"pausing stops it")
	g.paused = false
	check(hud._timeout_button!=null and g.can_call_timeout(),"a timeout can be called")
	g.call_timeout()
	held = g.clock_sec
	steps(120)
	check(g.clock_sec==held and g.timeouts[0]==2,"a timeout stops the clock and is used up")
	g._dead = "incomplete"
	g._end_play(0,false,false,"Incomplete pass")
	held = g.clock_sec
	steps(200)
	check(g.clock_sec==held and not g.clock_running,"an incompletion stops it until the snap")
	g._dead = "out"
	g._end_play(4,false,false,"Out of bounds")
	steps(120)
	check(g.clock_sec==held,"going out of bounds stops it")
	steps(180)
	check(g.clock_sec<held,"and early in a half it restarts once the ball is spotted")
	g.quarter = 4
	g.clock_sec = 110
	g._warned = true
	g._dead = "out"
	g._end_play(1,false,false,"Out of bounds")
	steps(400)
	check(g.clock_sec==110,"late in the fourth quarter it stays stopped")
	g._warned = false
	g.down = 1
	g.clock_sec = 122
	g._dead = ""
	g._end_play(1,false,false,"Tackled")
	steps(200)
	check(g.clock_sec==120 and g._warned and not g.clock_running,"two-minute warning")
	g.down = 1
	g.ytg = 10
	g.ball_yardline = 40
	g._dead = ""
	g._end_play(1,false,false,"Tackled")
	g.next_play()
	for i in 41*60:
		g._physics_process(STEP)
		if g.phase=="playOver": break
	check(g.ball_yardline==36 and g.ytg==14 and g.down==2,"letting the play clock run out costs five yards (%d, %d to go)" % [g.ball_yardline,g.ytg])
	line_up("play_spike",40)
	g.clock_sec = 60
	g.snap_ball()
	steps(100)
	check(g.down==2 and not g.clock_running and g.clock_sec==60,"a spike stops the clock for a down")
	line_up("play_kneel",40)
	g.timeouts[1] = 0
	g.snap_ball()
	steps(100)
	check(g.ball_yardline==39 and g.clock_running,"a kneel gives up a yard and keeps it running")

func _periods() -> void:
	await fresh()
	g.ball_yardline = 44
	g.down = 2
	g.ytg = 7
	g.clock_sec = 1
	g._end_play(3,false,false,"Tackled")
	steps(90)
	check(g.quarter==2 and g.down==3 and g.ytg==4 and g.ball_yardline==47 and g.clock_sec==g.QUARTER,"the drive carries over into the second quarter")
	g.clock_sec = 0
	g.timeouts = [0,1]
	g._end_play(2,false,false,"Tackled")
	check(g.quarter==3 and g.is_defense_turn and g.down==1 and g.timeouts==[3,3],"the other team receives after halftime and timeouts reset")
	g.quarter = 4
	g.clock_sec = 0
	g.user_score = 10
	g.cpu_score = 10
	g._end_play(2,false,false,"Tackled")
	check(g.quarter==5 and g.phase=="playOver" and g.clock_sec==g.QUARTER,"a tie goes to overtime")
	g.is_defense_turn = false
	g._series = 0
	g.user_score = 13
	g._kickoff("Field goal")
	check(g.phase=="playOver" and g.is_defense_turn,"an opening field goal can be answered")
	g._spot = 50.0
	g._end_play(0,false,true,"Intercepted!")
	check(g.phase=="gameEnded","and a stop ends it")
	var ended := [false,false]
	await fresh()
	g.game_ended.connect(func(won): ended[0] = true; ended[1] = won)
	g.quarter = 4
	g.clock_sec = 0
	g.user_score = 3
	g._end_play(1,false,false,"Tackled")
	check(ended==[true,true],"regulation ends when somebody leads")
	# Saving and resuming keeps the possession.
	await fresh(true)
	g.ball_yardline = 61
	g.quarter = 3
	var saved: Dictionary = {"status":"in_progress","oppAbbr":"SF"}
	saved.merge(g.snapshot(),true)
	saved = JSON.parse_string(JSON.stringify(saved))
	g.configure_match({"kind":"season","startDefense":false,"game":saved})
	check(g.is_defense_turn and g.ball_yardline==61 and g.quarter==3 and g.opened_on_defense,"a saved game resumes with the right team on the ball")

func _scoring() -> void:
	await fresh()
	line_up("play_hb_dive_wk",96)
	g._end_play(4,true,false,"TOUCHDOWN!")
	check(g.user_score==6 and g.conversion=="choice" and hud._playover_two.visible,"a touchdown is six points and a choice")
	g.choose_conversion("kick")
	steps(60)
	g.snap_ball()
	g.kick_aim_deg = 0.0
	g.perform_swipe_kick(.9)
	steps(140)
	check(g.user_score==7 and g.is_defense_turn and g.conversion=="","the extra point is kicked for one, then they get the ball")
	await fresh()
	g._end_play(4,true,false,"TOUCHDOWN!")
	hud._playover_two.pressed.emit()
	check(g.ball_yardline==98 and g.phase=="playbook" and g.callable_plays().all(func(p): return p.category!="Special Teams"),"going for two starts from the 2")
	g.select_play(play("play_hb_dive_wk"))
	var clock: int = g.clock_sec
	steps(52)
	g.snap_ball()
	steps(80)
	if g.phase!="playOver": g._end_play(2,true,false,"TOUCHDOWN!")
	check(g.user_score in [6,8] and g.is_defense_turn and g.clock_sec==clock,"the try is worth two and takes no time")
	await fresh()
	line_up("play_four_verts",3)
	g.snap_ball()
	for i in 900:
		g._physics_process(STEP)
		if g.phase!="liveQB" and g.phase!="tackling": break
	check(g.cpu_score==2 and g.is_defense_turn and g.ball_yardline>=30,"sacked in his own end zone: safety, two points and the ball")
	await fresh(true)
	g._end_play(20,true,false,"TOUCHDOWN!")
	check(g.cpu_score in [6,7,8] and not g.is_defense_turn and g.ball_yardline>=16,"the opponent's score brings a try and a kickoff")

# An open back two or three yards past the line, with the whole defensive line behind him.
func _checkdowns() -> void:
	var rushed := 0
	var by_line := 0
	var caught := 0
	var ran := 0.0
	for n in 40:
		await fresh()
		seed(n)
		line_up("play_curl_flats" if n%2 else "play_slant_flat")
		g.snap_ball()
		steps(75)
		var hb: Dictionary = g._find_player("HB")
		var from := {}
		for p in g.players_state:
			if p.role.begins_with("DL"): from[p.role] = Vector2(p.x,p.y)
			elif not p.isOffense and Vector2(p.x-hb.x,p.y-hb.y).length()<6: p.y += 8.0
		g.throw_pass("HB",false)
		if g.phase!="ballInAir": continue
		steps(15)
		while g.phase=="ballInAir": g._physics_process(STEP)
		for p in g.players_state:
			if not from.has(p.role): continue
			ran = maxf(ran,Vector2(p.x,p.y).distance_to(from[p.role]))
			if Vector2(p.x-hb.x,p.y-hb.y).length()<1.3 and Vector2(p.x,p.y).distance_to(from[p.role])>1.5: rushed += 1
		if g.phase=="liveRunner": caught += 1
		elif g._tackle_result.get("reason","")=="Pass broken up": by_line += 1
	check(rushed==0 and by_line<=2 and caught>=28,"open checkdowns are caught (%d of 40, %d broken up, %d linemen flying in)" % [caught,by_line,rushed])
	check(ran<4.0,"no lineman covers more than %.1f yd while a checkdown is in the air" % ran)

func _play_action() -> void:
	await fresh()
	line_up("play_pa_post")
	g.snap_ball()
	var close := 9.0
	var clips := {}
	for i in 30:
		g._physics_process(STEP)
		var qb: Dictionary = g._find_player("QB")
		var hb: Dictionary = g._find_player("HB")
		close = minf(close,Vector2(qb.x-hb.x,qb.y-hb.y).length())
		clips[g._player_nodes.o_qb.get_node("AnimationPlayer").current_animation] = true
	check(close<1.0 and clips.has("Handoff_Fake") and g._find_player("QB").hasBall,"the back runs through the mesh and the quarterback keeps the ball")
	g.throw_pass("WR1",false)
	check(g.phase=="liveQB" and not g._queued_throw.is_empty(),"a throw during the fake waits for it")
	steps(12)
	check(g.phase=="ballInAir","and comes out as soon as it is over")
	var depth := {true:0.0,false:0.0}
	for fake in [true,false]:
		for n in 24:
			await fresh()
			seed(n)
			line_up("play_pa_deep_cross")
			g.snap_ball()
			if not fake:
				g._fake = false
				for p in g.players_state: p.bite = 0.0
			steps(54)
			for p in g.players_state:
				if p.role.begins_with("LB") and not p.get("rush",false): depth[fake] += (p.y-g.ball_yardline)/72.0
	check(depth[true]<depth[false]-.8,"linebackers step up for the fake (%.1f yd deep against %.1f)" % [depth[true],depth[false]])
	var bites := [0.0,0.0]
	for i in 2:
		await fresh()
		line_up("play_pa_post")
		g._recent = ["play_pa_post","play_pa_boot","play_pa_seam"] if i else ["play_power_o","play_duo","play_hb_iso"]
		for p in g.players_state: p.ratings.PLR = 70
		seed(3)
		g.snap_ball()
		for p in g.players_state: bites[i] += p.get("bite",0.0)
	check(bites[0]>bites[1]*1.5,"running the ball sets it up, and calling it over and over does not (%.1f against %.1f)" % bites)

func _walking() -> void:
	await fresh(true)
	line_up("def_43_cover2")
	var me: Dictionary = g._my_defender()
	var from := Vector2(me.x,me.y)
	g.stick_vec = Vector2(1,-.6)
	steps(90)
	check(g.phase=="preSnap" and me.x>from.x+4 and me.y>from.y+2,"the stick walks him around before the snap (%.1f, %.1f)" % [me.x-from.x,me.y-from.y])
	g.stick_vec = Vector2(-.2,1)
	steps(240)
	check(me.y>=g.ball_yardline+.99,"he cannot cross the line of scrimmage")
	g.stick_vec = Vector2.ZERO
	steps(30)
	var stood := Vector2(me.x,me.y)
	g.snap_ball()
	steps(1)
	check(Vector2(me.x,me.y).distance_to(stood)<.3,"and the play starts from where he stands")
	from = Vector2(me.x,me.y)
	g.switch_defender()

# Puts the user's end on his tackle and returns once they are locked up.
func _lock(rating := 75, blocker := 75) -> bool:
	await fresh(true)
	line_up("def_43_cover2")
	for i in 20:
		if not g._cpu_is_run: break
		line_up("def_43_cover2")
	g._controlled_def_id = "d_dl2"
	for p in g.players_state:
		for k in p.ratings: p.ratings[k] = blocker if p.isOffense else rating
	g._read_at = 99.0
	g.snap_ball()
	g._read_at = 99.0
	g.stick_vec = Vector2(-.15,1)
	for i in 60:
		g._physics_process(STEP)
		if g.locked_up(): return true
	return false

func _shedding() -> void:
	check(await _lock(),"running into a blocker locks him up")
	hud._process(STEP)
	check(hud._shed_button.visible and not hud._dive_button.visible and hud._shed_meter.visible,"SKILL MOVE and the timing meter take over from DIVE HIT")
	var seen := []
	var won := [0,0]
	g.shed_graded.connect(func(t,_w): seen.append(t))
	for at in [.2,.56,.68,.82,.97]:
		g._my_defender().meter = at*g.SHED_CYCLE
		if not g.locked_up(): await _lock()
		if seen.size()>0 and not g.shed_graded.get_connections().size()>1: g.shed_graded.connect(func(t,_w): seen.append(t))
		g._my_defender().meter = at*g.SHED_CYCLE
		g.shed_block()
	check(seen==["WAY TOO EARLY","EARLY","GREAT","LATE","WAY TOO LATE"],"the five grades come out in order %s" % [seen])
	for kind in 2:
		for n in 24:
			seed(n+50)
			if not await _lock(): continue
			g._my_defender().meter = (.68 if kind==0 else .54)*g.SHED_CYCLE
			g.shed_block()
			if not g.locked_up(): won[kind] += 1
	check(won[0]>=17 and won[1]<=14 and won[1]>=2,"great timing usually works, being early sometimes does (%d and %d of 24)" % won)
	var free := 0
	for n in 16:
		seed(n+90)
		if not await _lock(): continue
		# Hammering the button from the moment of contact.
		for i in 72:
			if i%6==0: g.shed_block()
			g._physics_process(STEP)
		if not g.locked_up(): free += 1
	check(free<=6,"mashing the button rarely gets him loose (%d of 16)" % free)
