extends Node

# Regression checks for iPhone playtest notes. Everything goes through real touch
# events, because the original bugs lived in input routing rather than the sim.
# godot --headless --path . res://tests/Playtest.tscn -- --verify-shots
const STEP := 1.0/60
var failures := 0
var game: Node3D
var hud: Control

func _ready() -> void:
	if "--verify-shots" not in OS.get_cmdline_user_args():
		get_tree().quit(1)
		return
	seed(2016)
	await _scrolling()
	await _bench_cards()
	await _running()
	await _catching()
	await _goal_line()
	await _throw_away()
	await _scrambling()
	await _switching()
	await _solid_line()
	await _pitching()
	await _live_events()
	await _earning()
	await _glyphs()
	print("PLAYTEST %s" % ("OK" if failures == 0 else "FAILED: %d" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok: failures += 1

func touch(at: Vector2, down: bool, finger := 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = get_viewport().get_screen_transform()*at
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func drag(from: Vector2, to: Vector2, finger := 0) -> void:
	for i in range(1,9):
		var ev := InputEventScreenDrag.new()
		ev.index = finger
		var xf := get_viewport().get_screen_transform()
		ev.position = xf*from.lerp(to,i/8.0)
		ev.relative = xf.basis_xform((to-from)/8.0)
		Input.parse_input_event(ev)
		Input.flush_buffered_events()

func steps(count: int) -> void:
	for i in count: game._physics_process(STEP)

func start(play_id: String, yard := 35, defense := false) -> void:
	if game:
		game.queue_free()
		await get_tree().process_frame
	game = load("res://scenes/Gameplay3D.tscn").instantiate()
	game.configure_match({"kind":"season","startDefense":defense})
	add_child(game)
	game.set_physics_process(false)
	hud = game.find_children("*","Control",true,false).filter(func(n): return n.has_method("bind_match"))[0]
	game.ball_yardline = yard
	game.ytg = mini(10,100-yard)
	game.select_play(GameStore.plays.filter(func(p): return p.id==play_id)[0])
	steps(52)
	await get_tree().process_frame
	await get_tree().process_frame

func start_event(id: String) -> void:
	if game:
		game.queue_free()
		await get_tree().process_frame
	game = load("res://scenes/Gameplay3D.tscn").instantiate()
	game.configure_match({"kind":"liveEvent","event":GameStore.live_events.filter(func(e): return e.id==id)[0]})
	add_child(game)
	game.set_physics_process(false)
	hud = game.find_children("*","Control",true,false).filter(func(n): return n.has_method("bind_match"))[0]
	steps(60)
	await get_tree().process_frame

func button(caption: String) -> Button:
	for b in hud.find_children("*","Button",true,false):
		if not b.is_visible_in_tree(): continue
		if b.text.replace("\n"," ")==caption: return b
		for c in b.get_children():
			if "caption" in c and c.caption==caption: return b
	return null

func tap(caption: String, finger := 1) -> bool:
	var b := button(caption)
	if not b: return false
	var at := b.get_global_rect().get_center()
	touch(at,true,finger)
	touch(at,false,finger)
	return true

func run_play() -> String:
	return GameStore.plays.filter(func(p): return p.category=="Run")[0].id

func pass_play() -> String:
	return GameStore.plays.filter(func(p): return p.category=="Short Pass" and p.routes.has("WR1"))[0].id

func _running() -> void:
	await start(run_play())
	var thumb := Vector2(300,420) # Away from the painted stick on purpose.
	touch(thumb,true)
	drag(thumb,thumb+Vector2(70,0))
	check(game.stick_vec.x>.9,"stick follows a thumb placed anywhere on the left side")
	check(tap("SNAP") and game.phase=="liveHandoff","second finger can snap while the stick is held")
	var waited := 0
	while game.phase=="liveHandoff" and waited<60:
		steps(1)
		waited += 1
	check(game.phase=="liveRunner" and waited*STEP<.45,"runner is released %.2fs after the snap" % (waited*STEP))
	check(game.stick_vec.x>.9,"held stick survives the handoff")
	var hb: Dictionary = game._find_player("HB")
	var from := float(hb.x)
	steps(12)
	check(hb.x-from>.6,"runner answers the held stick within 0.2s (%.2f yd)" % (hb.x-from))
	touch(thumb+Vector2(70,0),false)
	check(game.stick_vec==Vector2.ZERO,"lifting the thumb centres the stick")

	await start(run_play())
	game.snap_ball()
	steps(8)
	touch(thumb,true)
	drag(thumb,thumb+Vector2(-70,0))
	check(game.stick_vec.x<-.9,"thumb placed during the handoff registers")
	touch(thumb,false)

	await start(run_play())
	game.snap_ball()
	while game.phase=="liveHandoff": steps(1)
	hb = game._find_player("HB")
	from = float(hb.y)
	for p in game.players_state:
		if not p.isOffense: p.stunned = 5.0
	steps(30)
	check(hb.y-from>1.5,"untouched runner keeps going upfield (%.2f yd in 0.5s)" % (hb.y-from))
	touch(thumb,true)
	drag(thumb,thumb+Vector2(0,70))
	steps(4)
	touch(thumb,false)
	steps(60)
	check(Vector2(hb.vx,hb.vy).length()<.2,"after steering once, releasing the stick stops the runner")

func _catching() -> void:
	await start(pass_play())
	game.snap_ball()
	steps(40)
	game.throw_pass("WR1",false)
	var thumb := Vector2(200,500)
	touch(thumb,true)
	drag(thumb,thumb+Vector2(0,-70))
	var wr: Dictionary = game._find_player("WR1")
	wr.ratings.CTH = 99
	for p in game.players_state:
		if not p.isOffense:
			p.x = 24.0
			p.y = 5.0
			p.stunned = 9.0
	# Put the pass on the numbers so the outcome is always a catch.
	while game.phase=="ballInAir":
		wr.x = game.ball_state.tx
		wr.y = game.ball_state.ty
		seed(3)
		steps(1)
	check(game.phase=="liveRunner" and game.stick_vec.y<-.9,"stick held during the pass drives the receiver after the catch")
	touch(thumb,false)

func _goal_line() -> void:
	for yard in [85,92,97,99]:
		await start(pass_play(),yard)
		var deepest := 0.0
		for p in game.players_state: deepest = maxf(deepest,p.y)
		var after := 0.0
		for shell in ["man","two","three","four","six","prevent"]:
			await start(pass_play(),yard)
			game.snap_ball()
			game._shell = shell
			for p in game.players_state:
				if p.isOffense: continue
				var marks: Dictionary = game.Playbook.ZONES.get(shell,{})
				p.zone = marks.has(p.role)
				if p.zone: p.spot = Vector2(marks[p.role][0],marks[p.role][1])
			for i in 90:
				steps(1)
				for p in game.players_state:
					if not p.isOffense: after = maxf(after,p.y)
		check(deepest<=108.0 and after<=109.0,"defense stays in the end zone from the %d (lined up %.1f, live %.1f, end line 110)" % [yard,deepest,after])

func _scrambling() -> void:
	await start("play_four_verts",40)
	game.snap_ball()
	steps(30)
	await get_tree().process_frame
	var shown := func(): return hud._rec_buttons.values().filter(func(e): return e.btn.visible).size()
	check(shown.call()>=4 and hud._scramble_button.visible and not hud._slide_button.visible,"passer sees receivers and SCRAMBLE, no SLIDE")
	var qb: Dictionary = game._find_player("QB")
	# Nobody else interferes while the controls are checked.
	for p in game.players_state:
		if not p.isOffense: p.stunned = 99.0
	var stick: Vector2 = hud._stick_base.get_global_rect().get_center()
	touch(stick,true)
	drag(stick,stick+Vector2(-90,0))
	steps(40)
	var pocket := Vector2(qb.vx,qb.vy).length()
	check(pocket>2.5 and game.phase=="liveQB" and shown.call()>=4,"slides around the pocket with every receiver still live (%.1f yd/s)" % pocket)
	drag(stick,stick+Vector2(0,-90))
	steps(150)
	check(game.phase=="liveQB" and qb.y<game.ball_yardline and shown.call()>=1,"stays a passer behind the line without the switch")
	qb.x = 0.0
	qb.y = game.ball_yardline-7.0
	var on: Vector2 = hud._scramble_button.get_global_rect().get_center()
	touch(on,true,1); touch(on,false,1)
	drag(stick,stick+Vector2(90,0))
	var wr: Dictionary = game._find_player("WR1")
	var deep: float = wr.y
	steps(40)
	var sprint := Vector2(qb.vx,qb.vy).length()
	check(game.scrambling and shown.call()==0 and not hud._qb_bar.visible and hud._slide_button.visible,"SCRAMBLE hides every pass button and shows SLIDE")
	check(sprint>pocket*1.25,"scrambling is a sprint (%.1f against %.1f)" % [sprint,pocket])
	check(wr.y>deep+2 or wr.wpIdx>=wr.routes.size(),"receivers keep running their routes")
	game.throw_pass("WR1",false)
	game.throw_ball_away()
	check(game.phase=="liveQB","no throwing while scrambling")
	touch(on,true,1); touch(on,false,1)
	steps(2)
	check(not game.scrambling and shown.call()>=1 and hud._qb_bar.visible and not hud._slide_button.visible,"pressing it again brings the pass buttons back")
	for i in 7:
		touch(on,true,1); touch(on,false,1)
		steps(1)
	check(game.scrambling and shown.call()==0,"rapid presses always match the switch")
	drag(stick,stick+Vector2(0,-90))
	for i in 240:
		steps(1)
		if qb.y>game.ball_yardline+4: break
	check(game.phase=="liveRunner" and not game.scrambling and shown.call()==0 and hud._slide_button.visible and not hud._scramble_button.visible,"crosses the line as a runner with SLIDE ready")
	var spot: int = roundi(qb.y)-game.ball_yardline
	var from_line: int = game.ball_yardline
	touch(hud._slide_button.get_global_rect().get_center(),true,1)
	touch(hud._slide_button.get_global_rect().get_center(),false,1)
	check(game._player_nodes[qb.id].find_children("*","AnimationPlayer",true,false)[0].current_animation=="Slide","he slides feet first")
	steps(90)
	touch(stick,false)
	check(game.phase=="playOver" and game.ball_yardline==from_line+spot,"the slide keeps the %d yards" % spot)
	await start("play_mesh",40)
	check(not game.scrambling and not hud._scramble_button.visible,"the next play starts with the switch off")
	await start("def_43_cover2",40,true)
	game.snap_ball()
	steps(30)
	game.toggle_scramble()
	check(not game.scrambling and not hud._scramble_button.visible and not hud._slide_button.visible,"no scramble controls on defense")

func _throw_away() -> void:
	await start(pass_play())
	game.snap_ball()
	steps(40)
	var thumb := Vector2(200,500)
	touch(thumb,true)
	check(tap("THROW AWAY"),"throw away button is on screen")
	touch(thumb,false)
	check(game.phase=="ballInAir","throwing away starts a real pass")
	steps(3)
	var ap: AnimationPlayer = game._player_nodes["o_qb"].get_node("AnimationPlayer")
	check(ap.current_animation=="QB_Throw","quarterback plays the throwing motion")
	var top := 0.0
	var frames := 0
	while game.phase!="playOver" and frames<400:
		steps(1)
		frames += 1
		top = maxf(top,game.ball_state.z)
	check(top>3 and absf(game.ball_state.x)>27,"ball arcs out of bounds (peak %.1f yd, x %.1f)" % [top,game.ball_state.x])
	check(game.phase=="playOver" and game.play_over_msg=="Thrown away" and game.down==2 and game.ball_yardline==35,"play ends as an incompletion after %.1fs" % (frames*STEP))

func _switching() -> void:
	await start("def_43_cover2",35,true)
	check(game.phase=="preSnap","defense is waiting for the snap")
	var seen := {game._controlled_def_id:true}
	for i in 10:
		if not tap("SWITCH",0): break
		seen[game._controlled_def_id] = true
	check(seen.size()==11,"pre-snap switch reaches all 11 defenders (%d)" % seen.size())
	tap("SWITCH",0)
	tap("SWITCH",0)
	var chosen: String = game._controlled_def_id
	steps(1)
	var ring: Vector3 = game._carrier_ring.position
	var mine: Dictionary = game.players_state.filter(func(p): return p.id==chosen)[0]
	check(is_equal_approx(ring.x,mine.x),"ring marks the selected defender")
	game.snap_ball()
	check(game._controlled_def_id==chosen,"selection carries through the snap")
	var before: String = game._controlled_def_id
	touch(Vector2(200,500),true,0)
	check(tap("SWITCH",1) and game._controlled_def_id!=before,"second finger can switch while steering")
	touch(Vector2(200,500),false,0)
	game.queue_free()
	game = null
	await get_tree().process_frame

# A user linebacker may only get past the line through a gap that fits him.
func _solid_line() -> void:
	var closest := INF
	var worst := ""
	var stopped := 0
	for spot in [-3.0,-1.5,0.0,1.5,3.0]:
		for dive in [false,true]:
			await _rush(spot)
			var lb: Dictionary = game._find_player("LB2")
			var man: Dictionary = game._find_player("OL3")
			lb.x = man.x+spot*.05
			for i in 75:
				var aim := Vector2(man.x-lb.x,man.y-lb.y).normalized()
				game.stick_vec = Vector2(aim.x,-aim.y)
				if dive and i==8: game.defense_action("DIVE")
				steps(1)
				if game.phase=="tackling": break
				for p in game.players_state:
					if not p.isOffense or p.hasBall: continue
					var slack: float = Vector2(p.x-lb.x,p.y-lb.y).length()-game._body_radius(p)-game._body_radius(lb)
					if slack<closest:
						closest = slack
						worst = p.role
			if lb.y>man.y-.2: stopped += 1
	check(closest>-.12,"linebacker never overlaps a blocker (%.2f yd at %s)" % [closest,worst])
	check(stopped==10,"center stops a linebacker running or diving at him (%d of 10)" % stopped)
	for entry in [[1.25,false],[2.1,true]]:
		await _rush(0.0)
		var lb: Dictionary = game._find_player("LB2")
		var line := float(game.ball_yardline)
		var wall: Array = []
		for p in game.players_state:
			if p.id==lb.id or p.hasBall: continue
			p.x = 24.0
			p.y = line+30.0
		for side in [-1,1]:
			var ol: Dictionary = game._find_player("OL1" if side<0 else "OL2")
			ol.x = entry[0]*.5*side
			ol.y = line-.5
			ol.beaten = 99.0 # Too busy to slide over; only the gap itself is being tested.
			wall.append(ol)
		lb.x = 0.0
		lb.y = line+2.0
		lb.vx = 0.0
		lb.vy = 0.0
		var through := false
		for i in 50:
			game.stick_vec = Vector2(0,1)
			for p in game.players_state:
				if not p.isOffense and p.id!=lb.id: p.stunned = 1.0
			lb.stunned = 0.0
			steps(1)
			if absf(lb.x)<entry[0]*.5 and lb.y<line-1.2: through = true
		check(through==entry[1],"%.2f yd gap %s a linebacker through" % [entry[0],"lets" if entry[1] else "does not let"])

func _rush(_spot: float) -> void:
	var play: String = GameStore.plays.filter(func(p): return p.category=="Defense")[0].id
	await start(play,35,true)
	var tries := 0
	while game._cpu_is_run and tries<20:
		await start(play,35,true)
		tries += 1
	game._controlled_def_id = game._find_player("LB2").id
	game.snap_ball()

func _scrolling() -> void:
	GameStore.profile.level = 50
	for card in GameStore.players.slice(0,60): GameStore.player_instances.append({"id":"pt_"+card.id,"templateId":card.id,"status":"bench"})
	var modes: Control = load("res://scripts/ui/ModesHubViews.gd").new()
	var store: Control = load("res://scripts/ui/StoreSetsAuctionView.gd").new()
	var binder: Control = load("res://scripts/ui/LineupBinderView.gd").new()
	var launched := [0]
	modes.launch_gameplay.connect(func(_ctx): launched[0] += 1)
	for entry in [[modes,"live events",func(): modes.show_screen("LIVE EVENTS")],[store,"auctions",func(): store.show_auctions()],[store,"store",func(): store.show_store()],[store,"sets",func(): store.show_sets()],[binder,"my items",func(): binder.show_binder()]]:
		var view: Control = entry[0]
		if not view.is_inside_tree():
			view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			add_child(view)
		view.show()
		entry[2].call()
		for i in 4: await get_tree().process_frame
		var tried := 0
		for sc in view.find_children("*","ScrollContainer",true,false):
			if not sc.is_visible_in_tree(): continue
			var h: ScrollBar = sc.get_h_scroll_bar()
			var v: ScrollBar = sc.get_v_scroll_bar()
			var sideways := h.max_value-h.page>60
			if not sideways and v.max_value-v.page<=60: continue
			tried += 1
			await _swipe_items(sc,sideways,entry[1])
		check(tried>0,"%s has a scrollable list" % entry[1])
		view.hide()
	check(launched[0]==0,"swiping across PLAY never launches an event")
	modes.show()
	modes.show_screen("LIVE EVENTS")
	for i in 4: await get_tree().process_frame
	GameStore.profile.stamina = 100
	for b in modes.find_children("*","Button",true,false):
		var area := get_viewport().get_visible_rect()
		if b.text.begins_with("PLAY") and not b.disabled and area.encloses(b.get_global_rect()):
			touch(b.get_global_rect().get_center(),true)
			touch(b.get_global_rect().get_center(),false)
			break
	check(launched[0]==1,"a plain tap on PLAY still launches it")
	for view in [modes,store,binder]: view.queue_free()
	await get_tree().process_frame

# Bench trays both scroll and hand out cards for drag and drop.
func _bench_cards() -> void:
	var bench := ThemeFactory.bench_row(GameStore.player_instances.slice(0,30),func(_inst): pass)
	bench.size = Vector2(900,190)
	bench.position = Vector2(100,300)
	add_child(bench)
	for i in 3: await get_tree().process_frame
	var from := Vector2(500,390)
	touch(from,true)
	drag(from,from-Vector2(200,0))
	check(bench.scroll_horizontal>100 and not get_viewport().gui_is_dragging(),"sideways swipe scrolls a bench tray")
	touch(from-Vector2(200,0),false)
	await get_tree().process_frame
	touch(from,true)
	drag(from,from-Vector2(0,120))
	check(get_viewport().gui_is_dragging(),"upward pull lifts a card out of the tray")
	touch(from-Vector2(0,120),false)
	bench.queue_free()
	await get_tree().process_frame

# Swipe starting on every kind of thing inside the list, including its buttons.
func _swipe_items(sc: ScrollContainer, sideways: bool, title: String) -> void:
	var pressed := [0]
	var kinds := {}
	var view := sc.get_global_rect().intersection(get_viewport().get_visible_rect())
	for n in sc.find_children("*","Control",true,false):
		if n.mouse_filter==Control.MOUSE_FILTER_IGNORE or n is ScrollBar: continue
		var kind: String = n.get_class()
		if kinds.has(kind) or not n.is_visible_in_tree(): continue
		if not view.grow(-4).has_point(n.get_global_rect().get_center()): continue
		kinds[kind] = n
	var stuck := []
	for kind in kinds:
		var n: Control = kinds[kind]
		if n is Button: n.pressed.connect(func(): pressed[0] += 1)
		sc.scroll_horizontal = 0
		sc.scroll_vertical = 0
		await get_tree().process_frame
		var from: Vector2 = n.get_global_rect().get_center()
		var to := from-(Vector2(160,0) if sideways else Vector2(0,160))
		touch(from,true)
		drag(from,to)
		touch(to,false)
		await get_tree().process_frame
		if (sc.scroll_horizontal if sideways else sc.scroll_vertical)<40: stuck.append(kind)
		# Stop fling momentum before the next swipe, lifting elsewhere so it is not a tap.
		touch(from,true)
		drag(from,Vector2(-50,-50))
		touch(Vector2(-50,-50),false)
	check(stuck.is_empty() and not kinds.is_empty(),"%s scrolls from its items %s%s" % [title,kinds.keys(),"" if stuck.is_empty() else " STUCK ON "+str(stuck)])
	check(pressed[0]==0,"%s swipes do not press buttons" % title)

# The toss is a throw: the back runs wide and meets the ball in the air.
func _pitching() -> void:
	for setup in [["play_hb_toss",false],["play_hb_toss",true],["play_hb_pitch",false]]:
		await start(setup[0])
		if setup[1]:
			game.flip_play()
			steps(52)
		game.snap_ball()
		var side: float = game._toss
		var hb: Dictionary = game._find_player("HB")
		var qb: Dictionary = game._find_player("QB")
		var jump := 0.0
		var gap := 99.0
		var airborne := 0
		while game.phase=="liveHandoff":
			var was := Vector2(hb.x,hb.y)
			steps(1)
			jump = maxf(jump,was.distance_to(Vector2(hb.x,hb.y)))
			gap = minf(gap,Vector2(hb.x-qb.x,hb.y-qb.y).length())
			if not hb.hasBall and not qb.hasBall: airborne += 1
		var name := "%s%s" % [setup[0]," flipped" if setup[1] else ""]
		check(jump<.2,"%s: back runs to his spot, longest step %.2f yd" % [name,jump])
		check(gap>2.5 and airborne>15,"%s: ball flies %.2fs, back never within %.1f yd of the passer" % [name,airborne*STEP,gap])
		check(hb.x*side>2.5 and hb.vx*side>3,"%s: caught %.1f yd wide while running %.1f yd/s outside" % [name,hb.x*side,hb.vx*side])
		steps(45)
		check(hb.x*side>6,"%s: untouched back gets around the end (%.1f yd wide)" % [name,hb.x*side])

func _live_events() -> void:
	await start_event("ev_scrimmage")
	check(game.players_state.size()==2 and game.phase=="preSnap","Oklahoma is one runner against one linebacker, no playbook")
	check(is_equal_approx(game.ball_yardline,85),"Oklahoma starts 15 yards out")
	var wins := 0
	for n in 12:
		await start_event("ev_scrimmage")
		seed(n)
		game.snap_ball()
		var me: Dictionary = game.players_state[0]
		for i in 400:
			if game.phase!="liveRunner": break
			var lb: Dictionary = game.players_state[1]
			var away := -1.0 if lb.x>me.x else 1.0
			game.stick_vec = Vector2(away*.55 if absf(me.x)<4 else 0.0,-1)
			if Vector2(lb.x-me.x,lb.y-me.y).length()<3: game.trigger_skill_move("JUKE")
			steps(1)
		if game.phase=="touchdown": wins += 1
	check(wins>=2 and wins<=11,"the linebacker can be beaten but not every time (%d of 12)" % wins)
	await start_event("ev_scrimmage")
	game.snap_ball()
	for i in 300:
		if game.phase!="liveRunner": break
		game.stick_vec = Vector2(1,0)
		steps(1)
	for i in 400:
		if game.phase=="preSnap": break
		if game.phase=="playOver": game.next_play()
		steps(1)
	check(game.drill_attempt==2 and game.ball_yardline==game.DRILL_SPOT and game.players_state.size()==2,"a failed try lines up the same one-on-one again")

	await start_event("ev_daily_warmup")
	check(game.callable_plays().all(func(p): return p.category=="Run"),"rushing event only offers runs")
	await start_event("ev_freeze")
	check(game.callable_plays().all(func(p): return p.category not in ["Run","Special Teams"]),"freeze event only offers passes")
	check(game._frost>0,"freeze event is played in the snow")
	await start_event("ev_clutch_fg")
	check(game.selected_play.id=="play_fg" and 100-game.ball_yardline+17==45,"clutch kick is a 45-yard field goal straight away")
	await start_event("ev_domination")
	check(game.ball_yardline==65 and game.quarter==4 and game.cpu_score-game.user_score==6,"comeback starts at the 35, down 6 in the 4th")
	game.drill_attempt = 9
	game._finish_or_advance("GAIN",false,false)
	check(game.phase!="gameEnded","comeback runs on downs and clock, not a number of tries")
	for ev in GameStore.live_events:
		await start_event(ev.id)
		check(game.objective_text()!="" and hud._drill_lbl.text==game.objective_text(),"%s shows its goal: %s" % [ev.id,game.objective_text()])

func _earning() -> void:
	game.queue_free()
	game = null
	var view: Control = load("res://scripts/ui/StoreSetsAuctionView.gd").new()
	add_child(view)
	view.show_sets()
	await get_tree().process_frame
	for s in GameStore.sets:
		var fine := true
		for i in range(1,int(s.reqCount)+1):
			view._open_set_detail(s)
			view._open_earn_popup(s,i)
			await get_tree().process_frame
			var popup: Control = view._detail_modal.find_child("EarnPopup",true,false)
			if popup==null or popup.find_child("GoButton",true,false)==null or view._earn_text(s,i)[0]=="": fine = false
			# Whatever the popup promises has to pay out what the slot needs.
			var route := GameStore.earn_route(s,i)
			if route.is_empty(): fine = fine and s.id.begins_with("club_")
			elif route[0]=="event": fine = fine and GameStore.live_events.any(func(e): return e.id==route[1] and e.get("rewardCollectibleId","")==s.reqId)
			elif route[0]=="set": fine = fine and GameStore.sets.any(func(o): return o.id==route[1] and o.get("rewardCollectibleId","")==s.reqId)
			elif route[0]=="tourney": fine = fine and s.reqId=="trophy_gold"
			view._detail_modal.hide()
		if not fine or not s.id.begins_with("club_"): check(fine,"%s: every slot explains a route that really pays out" % s.id)
	var obj: Dictionary = GameStore.sets.filter(func(s): return s.id=="set_mm_obj")[0]
	var before := int(GameStore.collectibles_inv.get("trophy_elite",0))
	GameStore.track("h2h","rush",4999)
	check(GameStore.collectibles_inv.get("trophy_elite",0)==before and GameStore.milestone(obj,3).done==4999,"4999 of 5000 rushing yards pays nothing yet")
	GameStore.track("h2h","rush",1)
	GameStore.track("h2h","rush",5100)
	check(GameStore.collectibles_inv.trophy_elite==before+1 and not GameStore.take_awards().is_empty(),"5000 rushing yards pays one Elite Trophy, once")
	var gold: Dictionary = GameStore.sets.filter(func(s): return s.id=="set_legends_moss")[0]
	var cards := GameStore.player_instances.size()
	GameStore.track("season","win",40)
	check(GameStore.player_instances.size()>cards and GameStore.milestone(gold,1).paid,"player sets pay a player")
	view.queue_free()

# iPhone has no fallback fonts here, so every symbol in the interface must exist in ours.
func _glyphs() -> void:
	var missing := []
	for folder in ["ui","gameplay","autoload"]:
		for file in DirAccess.get_files_at("res://scripts/"+folder):
			if not file.ends_with(".gd"): continue
			for line in FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder,file]).split("\n"):
				for c in line.get_slice("#",0) if not line.strip_edges().begins_with("#") else "":
					if c.unicode_at(0)>127 and not (ThemeFactory.font_display.has_char(c.unicode_at(0)) and ThemeFactory.font_body.has_char(c.unicode_at(0))): missing.append(c+" "+file)
	check(missing.is_empty(),"no symbols the phone cannot draw %s" % [missing])
