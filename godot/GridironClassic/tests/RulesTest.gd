extends Node

# Possession, clock and scoring rules, checkdowns, play action, pre-snap movement and
# block shedding. Add rules, passing, defense, fronts, looks, cards or screens to run one part at a time.
# godot --headless --path . res://tests/RulesTest.tscn -- --verify-shots
const Playbook := preload("res://scripts/gameplay/Playbook.gd")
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
	var parts := {"rules":[_turnovers,_punts,_clock,_periods,_scoring],"passing":[_checkdowns,_play_action],"defense":[_walking,_shedding],"fronts":[_fronts,_trenches],"looks":[_handoffs,_defensive_calls,_edge_rush],"cards":[_cards,_economy],"screens":[_season_weeks,_items_and_sets,_pause_menu]}
	var wanted: Array = parts.get(OS.get_cmdline_user_args()[-1],parts.rules+parts.passing+parts.defense+parts.fronts+parts.looks+parts.cards+parts.screens)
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

# The back takes the ball on the side the run is going, whichever way the play is flipped.
func _handoffs() -> void:
	var wrong := []
	var tried := 0
	for call in GameStore.plays.filter(func(p): return p.category=="Run" and p.get("scheme","") not in ["keep","toss","draw"] and absf(p.aim)>=.9):
		for flip in [false,true]:
			await fresh()
			g.ball_yardline = 30
			g.play_flipped = flip
			g.select_play(call,true,true)
			steps(52)
			g.snap_ball()
			var gave := 0.0
			for i in 90:
				if g.phase!="liveHandoff": break
				gave = g._find_player(g._carrier_role).x-g._find_player("QB").x
				steps(1)
			var way := signf(call.aim)*(-1.0 if flip else 1.0)
			tried += 1
			if gave*way<=0 or g._find_ball_carrier().x*way<=0: wrong.append("%s%s" % [call.name," flipped" if flip else ""])
	check(wrong.is_empty() and tried>=20,"all %d handoffs are on the side of the run %s" % [tried,wrong])

# The opponent shows different fronts and coverages, and his safeties line up accordingly.
func _defensive_calls() -> void:
	await fresh()
	var fronts := {}
	var shells := {}
	var looks := {}
	var kinds := {}
	for i in 60:
		g.ball_yardline = 30
		g.down = 1
		g.ytg = 10
		g.phase = "playbook"
		g.select_play(play(["play_four_verts","play_power_o","play_hb_iso","play_pa_post"][i%4]),true,true)
		fronts[g._cpu_front] = fronts.get(g._cpu_front,0)+1
		shells[g._cpu_call.shell] = true
		kinds[g._cpu_call.callType] = true
		var deep: int = [g._find_player("S1"),g._find_player("S2")].filter(func(p): return p.y>40).size()
		looks[deep] = looks.get(deep,0)+1
	check(fronts.size()>=6 and fronts.values().max()<=24,"60 first downs show %d fronts, none more than 24 times %s" % [fronts.size(),fronts])
	check(shells.size()>=6 and kinds.size()==4,"with %d coverages, and blitzes and run stops among them" % shells.size())
	check(looks.get(1,0)>=12 and looks.get(2,0)>=12,"both one and two deep safeties %s" % looks)

# A thumb taking a defensive end wide. Even ratings have to beat the tackle, not walk around him.
func _edge_rush() -> void:
	for entry in [[75,75],[95,65]]:
		var early := 0
		var blocked := 0
		for n in 8:
			seed(400+n)
			await fresh(true)
			g.ball_yardline = 35
			g.select_play(play("def_43_cover2"))
			g._cpu_play = play("play_four_verts")
			g._cpu_is_run = false
			g._setup_formation(g.selected_play)
			steps(52)
			g._controlled_def_id = "d_dl1"
			for p in g.players_state:
				for key in p.ratings: p.ratings[key] = entry[0] if g._mine(p) else (entry[1] if p.isOffense and p.role.begins_with("OL") else 78)
			g.snap_ball()
			var held := false
			for i in (150 if entry[0]==entry[1] else 220):
				if g.phase!="liveQB": break
				g._read_at = 99.0
				var me: Dictionary = g._my_defender()
				var qb: Dictionary = g._find_player("QB")
				var to := Vector2(qb.x-me.x,qb.y-me.y).normalized()
				if me.y>g.ball_yardline-2.2: to = Vector2(-1,-.9).normalized() if me.x>-6.6 else Vector2(0,-1)
				g.stick_vec = Vector2(to.x,-to.y)
				steps(1)
				held = held or g.locked_up()
			if g.phase=="tackling": early += 1
			if held: blocked += 1
		if entry[0]==entry[1]: check(blocked>=7 and early<=1,"an even end going wide is picked up %d of 8 times, %d sacks inside 2.5 s" % [blocked,early])
		else: check(early>=2 and early<=7,"a 95 end against a 65 tackle gets home inside 3.7 s %d of 8 times" % early)

func _cards() -> void:
	var cards := GameStore.players
	var bands := {}
	var photos := {}
	var bad := []
	for card in cards:
		var band := int(card.baseOvr)/5*5
		bands[band] = bands.get(band,0)+1
		photos[card.photo] = true
		if not ResourceLoader.exists("res://assets/players/%s.png" % card.photo): bad.append(card.id)
	check(cards.size()>=500 and GameStore.player_by_id.size()==cards.size(),"%d cards of %d players" % [cards.size(),photos.size()])
	check(bad.is_empty(),"every one has a photo %s" % [bad])
	var even := range(60,95,5).map(func(b): return bands.get(b,0))
	check(even.min()>even.max()*.85 and bands[95]<even.min(),"spread evenly over the overalls %s" % bands)
	var thin := []
	for pos in ["QB","HB","WR","TE","OT","OG","C","DE","DT","OLB","MLB","CB","S"]:
		for band in range(60,90,10):
			if cards.filter(func(c): return c.position==pos and int(c.baseOvr)/10*10==band).size()<4: thin.append("%s %d" % [pos,band])
	check(thin.is_empty(),"every position has cards at every step up %s" % [thin])
	var prizes := GameStore.sets.filter(func(s): return s.get("rewardPlayerId","")!="").map(func(s): return int(GameStore.player_by_id[s.rewardPlayerId].baseOvr))
	check(prizes.count(99)==1 and prizes.size()>=6,"one set pays a 99, the rest are steps on the way %s" % [prizes])

func _economy() -> void:
	seed(5)
	var got := {}
	for i in 400:
		for item in GameStore.open_pack("pack_pro",false,true):
			if item.kind=="player":
				got[item.tpl.tier] = got.get(item.tpl.tier,0)+1
				if item.tpl.get("setOnly",false): got.prize = 1
	check(got.get("elite",0)+got.get("master",0)<=10 and got.gold>35 and got.gold<90 and not got.has("prize"),"400 Pro Packs: %s" % got)
	GameStore.player_instances = GameStore.player_instances.filter(func(i): return i.status=="roster")
	var ev: Dictionary = GameStore.live_events.filter(func(e): return e.id=="ev_freeze")[0]
	var before := int(GameStore.collectibles_inv.get("col_freeze",0))
	for i in 3: GameStore.complete_live_event(ev,true,0,0)
	check(int(GameStore.collectibles_inv.col_freeze)==before+1,"three wins in a day pay one Frozen Collectible")
	check(GameStore.rival_ovr(0)<GameStore.rival_ovr(4),"rivals get harder later in the season")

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
	for at in [.2,.56,.63,.68,.82,.97]:
		g._my_defender().meter = at*g.SHED_CYCLE
		if not g.locked_up(): await _lock()
		if seen.size()>0 and not g.shed_graded.get_connections().size()>1: g.shed_graded.connect(func(t,_w): seen.append(t))
		g._my_defender().meter = at*g.SHED_CYCLE
		g.shed_block()
	check(seen==["WAY TOO EARLY","EARLY","GOOD","PERFECT","LATE","WAY TOO LATE"],"the six grades come out in order %s" % [seen])
	# Presses it takes at each timing, for the matchups that matter.
	for row in [[60,60,.63,1],[60,99,.63,4],[60,99,.68,2],[99,99,.63,1],[99,60,.56,1],[70,83,.63,2],[60,60,.56,3]]:
		var took := await _presses(row[0],row[1],row[2])
		check(took==row[3],"a %d against a %d gets loose in %d presses at %.2f" % [row[0],row[1],took,row[2]])
	check(await _presses(60,60,.2)==0,"bad timing never does it")
	var free := 0
	for n in 16:
		seed(n+90)
		if not await _lock(): continue
		# Hammering the button from the moment of contact.
		for i in 72:
			if i%6==0: g.shed_block()
			g._physics_process(STEP)
		if g._my_defender().get("lock","")=="": free += 1
	check(free<=6,"mashing the button rarely gets him loose (%d of 16)" % free)

# How many identical presses free him, zero if ten do not.
func _presses(rating: int, blocker: int, at: float) -> int:
	if not await _lock(rating,blocker): return -1
	for n in 10:
		g._my_defender().meter = at*g.SHED_CYCLE
		g.shed_block()
		if g._my_defender().lock=="": return n+1
		# The natural pace: the meter sweeps up again before the next one.
		for i in 48:
			g._my_defender().duel = 0.0
			g._physics_process(STEP)
			if g._my_defender().lock=="" : return -2
	return 0

func _view(script: String) -> Control:
	var v: Control = load("res://scripts/ui/%s.gd" % script).new()
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	return v

func _words(root: Node) -> String:
	return " | ".join(root.find_children("*","Label",true,false).map(func(l): return l.text)+root.find_children("*","Button",true,false).map(func(b): return b.text))

func _season_weeks() -> void:
	var kept := [GameStore.season_campaign,GameStore.profile.duplicate(true)]
	GameStore.season_campaign = {}
	GameStore.start_new_season()
	for score in [[24,17],[10,21]]:
		var game: Dictionary = GameStore.season_campaign.games[int(GameStore.season_campaign.currentWeek)-1].duplicate()
		game.merge({"userScore":score[0],"cpuScore":score[1]},true)
		GameStore.complete_season_game(game,0,0)
	var v := await _view("ModesHubViews")
	v.show_screen("SEASON")
	await get_tree().process_frame
	check("WEEK 3   /" in _words(v) and "PLAY OFFENSE" in _words(v),"the season opens on the week being played")
	check(_words(v).count("THIS WEEK")==1 and "THIS WEEK" in _words(v.find_child("Week3",true,false)),"one button is marked as this week")
	v.find_child("Week2",true,false).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	check("10  -  21" in _words(v) and "FINAL   /   LOSS" in _words(v),"tapping a past week shows its score")
	check("PLAY OFFENSE" not in _words(v) and "BACK TO CURRENT WEEK" in _words(v),"a finished game cannot be replayed")
	check("THIS WEEK" in _words(v.find_child("Week3",true,false)),"this week stays marked while another is open")
	v.find_child("Week9",true,false).pressed.emit()
	await get_tree().process_frame
	check("NOT PLAYED YET" in _words(v) and "PLAY OFFENSE" not in _words(v),"a later week cannot be played early")
	v.queue_free()
	GameStore.season_campaign = kept[0]
	GameStore.profile = kept[1]
	check(GameStore.teams.all(func(t): return ResourceLoader.exists("res://assets/teams/helmet_%s.png" % t.abbr) and ResourceLoader.exists("res://assets/teams/helmet_%s_left.png" % t.abbr)),"every team has a helmet facing each way")

func _items_and_sets() -> void:
	var v := await _view("LineupBinderView")
	v.show_binder()
	await get_tree().process_frame
	await get_tree().process_frame
	var pages := func() -> int: return v.find_children("*","GridContainer",true,false).filter(func(n): return not n.is_queued_for_deletion()).size()
	var before: int = pages.call()
	for button in v.find_children("*","Button",true,false):
		if button.text.to_upper()=="COLLECTIBLES":
			button.pressed.emit()
			break
	await get_tree().process_frame
	await get_tree().process_frame
	check(v._binder_tab=="Collectibles" and pages.call()==before and before==1,"collectibles replace the player cards (%d page)" % pages.call())
	v.queue_free()
	var store := await _view("StoreSetsAuctionView")
	store.show_sets()
	store._open_set_detail(GameStore.sets[0])
	await get_tree().process_frame
	await get_tree().process_frame
	var x: Button = store.find_child("CloseSet",true,false)
	check(x.size.x>=64 and x.size.y>=64,"the X on a set is big enough to hit %s" % x.size)
	store.queue_free()

func _pause_menu() -> void:
	await fresh()
	line_up("play_power_o")
	g.timeouts = [2,1]
	hud._refresh_pause()
	check("2 TIMEOUTS LEFT" in _words(hud._pause_modal) and "1 TIMEOUT LEFT" in _words(hud._pause_modal),"the pause menu shows both teams' timeouts")
	g.paused = true
	hud._pause_timeout.pressed.emit()
	check(g.timeouts==[1,1] and "CALL TIMEOUT (1)" in _words(hud._pause_modal),"its button uses one of yours and only yours")
	hud._pause_timeout.pressed.emit()
	check(g.timeouts==[0,1] and hud._pause_timeout.disabled and "OUT OF TIMEOUTS" in _words(hud._pause_modal),"with none left the button is off")
	g.paused = false
	g.timeouts = [2,1]
	g.snap_ball()
	hud._refresh_pause()
	check(hud._pause_timeout.disabled,"no timeouts in the middle of a play")

func _fronts() -> void:
	var shapes := {}
	for form in Playbook.FRONTS:
		var call: Array = GameStore.plays.filter(func(p): return p.formation==form and p.category=="Defense")
		check(not call.is_empty(),"%s has plays to call" % form)
		await fresh(true)
		line_up(call[0].id)
		var men: Array = g.players_state.filter(func(p): return not p.isOffense)
		var on_line: int = men.filter(func(p): return p.y<g.ball_yardline+2.2).size()
		var build := {"DL":0,"LB":0,"DB":0}
		for m in men: build[m.unit] += 1
		check("%d DL  %d LB  %d DB" % [build.DL,build.LB,build.DB]==Playbook.personnel(form),"%s puts %s on the field, %d on the line" % [form,Playbook.personnel(form),on_line])
		shapes[str(men.map(func(p): return [p.unit,snappedf(p.startX,.5),snappedf(p.startY,1)]))] = true
		if form in ["3-4 Odd","3-4 Bear","Nickel 3-3-5","Dime 3-2-6"]: check(build.DL==3,"%s has three down linemen" % form)
	check(shapes.size()==Playbook.FRONTS.size(),"every front looks different")
	var nickel := GameStore.get_instance(GameStore.lineup_slots.get("NICKEL",""))
	if not nickel.is_empty():
		await fresh(true)
		line_up("def_n_c1")
		check(g._find_player("LB3").displayName==GameStore.player_by_id[nickel.templateId].lastName,"the nickel corner in the lineup is the one who plays")
	var used := {}
	for i in 60:
		await fresh()
		line_up(["play_four_verts","play_power_o","play_quick_out"][i%3])
		used[Playbook.personnel(g._front())] = true
	check(used.size()>=3,"the opponent changes personnel too %s" % [used.keys()])

func _trenches() -> void:
	var ratings := preload("res://scripts/gameplay/Ratings.gd")
	var line: Array = GameStore.players.filter(func(p): return p.position in ["OT","OG","C"])
	check(line.all(func(p): return p.stats.has("PBK") and absi(p.stats.PBK-p.baseOvr)<=6),"every lineman has blocking ratings near his overall")
	var rush: Array = GameStore.players.filter(func(p): return p.position in ["DE","DT"])
	check(rush.all(func(p): return p.stats.has("BKS") and p.stats.BKS>p.stats.PBK+20),"defensive linemen shed far better than they block")
	check(is_equal_approx(ratings.shed_need(0),1.0) and ratings.shed_need(-39/49.0)>=3.9,"blocks get harder to beat with the gap in ratings")
