extends Node

# Every play in the book: counts, sane routes, and one full simulated snap of each.
# Pass a slice as the last argument (offense, defense or line) to run the parts side by side.
# godot --headless --path . res://tests/PlaybookTest.tscn -- --verify-shots offense
const Playbook := preload("res://scripts/gameplay/Playbook.gd")
const STEP := 1.0/60
var failures := 0
var parts_done := 0

func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok: failures += 1

func _ready() -> void:
	if "--verify-shots" not in OS.get_cmdline_user_args():
		get_tree().quit(1)
		return
	seed(7)
	var part := OS.get_cmdline_user_args()[-1]
	# A part that stops on a script error never counts itself, so it cannot pass quietly.
	var wanted := 0
	for section in {"offense":_offense,"defense":_defense,"line":_line}:
		if part.get_slice(":",0) in ["offense","defense","line"] and part.get_slice(":",0)!=section: continue
		wanted += 1
		await {"offense":_offense,"defense":_defense,"line":_line}[section].call()
	print("PLAYBOOK %s" % ("OK" if failures==0 and parts_done==wanted else "FAILED: %d" % failures))
	get_tree().quit(0 if failures==0 and parts_done==wanted else 1)

# "offense:Run" or "defense:Zone" narrows a part to one category.
func _only() -> String:
	return OS.get_cmdline_user_args()[-1].get_slice(":",1) if ":" in OS.get_cmdline_user_args()[-1] else ""

func _game(play: Dictionary, flipped := false) -> Node3D:
	var g: Node3D = load("res://scenes/Gameplay3D.tscn").instantiate()
	g.configure_match({"kind":"season"})
	add_child(g)
	g.set_physics_process(false)
	g.is_defense_turn = play.category=="Defense"
	g.ball_yardline = 35
	g.play_flipped = flipped
	g.select_play(play,true,true)
	for i in 52: g._physics_process(STEP)
	return g

func _aligned(g: Node3D) -> bool:
	for a in g.players_state:
		if absf(a.x)>26: return false
		if a.isOffense and a.y>g.ball_yardline or not a.isOffense and a.y<g.ball_yardline: return false
		for b in g.players_state:
			if a.id!=b.id and Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))<.8: return false
	return true

func _finish(g: Node3D) -> bool:
	for i in 1500:
		g._physics_process(STEP)
		if g.phase not in ["liveHandoff","liveQB","ballInAir","liveRunner","tackling","touchdown"]: return true
	return false

func _offense() -> void:
	var ids := {}
	for play in GameStore.plays: ids[play.id] = true
	check(ids.size()==GameStore.plays.size(),"every play has its own id")
	for category in ["Run","Short Pass","Long Pass","Play Action"]:
		if _only()!="" and _only()!=category: continue
		var book := GameStore.plays.filter(func(p): return p.category==category)
		check(book.size()>=20,"%d %s plays" % [book.size(),category])
		var bad := []
		var crowded := []
		var stuck := []
		for play in book:
			for role in play.routes:
				var at := Playbook.offense_spot(play.formation,role)
				for point in play.routes[role]:
					if absf(at.x+point[0])>25.5: bad.append(play.name+" "+role)
			if not play.routes.has(play.primaryTarget): bad.append(play.name)
			for flipped in [false,true]:
				var g := _game(play,flipped)
				if not _aligned(g): crowded.append(play.name)
				g.snap_ball()
				if category!="Run":
					for i in 96:
						g._physics_process(STEP)
					g.throw_pass(play.primaryTarget,false)
				if not _finish(g): stuck.append(play.name+" "+g.phase)
				g.queue_free()
			await get_tree().process_frame
		check(bad.is_empty(),"%s routes stay in bounds %s" % [category,bad])
		check(crowded.is_empty(),"%s formations line up cleanly %s" % [category,crowded])
		check(stuck.is_empty(),"%s plays all finish %s" % [category,stuck])
	parts_done += 1

func _defense() -> void:
	for kind in ["Man","Zone","Blitz","Run Stop"]:
		if _only()!="" and _only()!=kind: continue
		var book := GameStore.plays.filter(func(p): return p.get("callType","")==kind)
		check(book.size()>=20,"%d %s calls" % [book.size(),kind])
		var crowded := []
		var wrong := []
		var stuck := []
		for play in book:
			var g := _game(play)
			if not _aligned(g): crowded.append(play.name)
			var me: Dictionary = g._find_player(play.defRole)
			if me.get("id","")!=g._controlled_def_id: wrong.append(play.name)
			g.snap_ball()
			for i in 12: g._physics_process(STEP)
			for p in g.players_state:
				if p.isOffense or p.role.begins_with("DL"): continue
				if p.rush!=(p.role in play.rush): wrong.append(play.name)
				if not p.rush and not p.spy and p.zone!=Playbook.ZONES.get(play.shell,{}).has(p.role): wrong.append(play.name+" "+p.role)
			if not _finish(g): stuck.append(play.name+" "+g.phase)
			g.queue_free()
			await get_tree().process_frame
		check(crowded.is_empty(),"%s fronts line up cleanly %s" % [kind,crowded])
		check(wrong.is_empty(),"%s assignments match the call %s" % [kind,wrong])
		check(stuck.is_empty(),"%s calls all finish %s" % [kind,stuck])
	parts_done += 1

# The pocket has to last a moment behind anyone, and longer behind good linemen.
func _line() -> void:
	var book := GameStore.plays.filter(func(p): return p.category in ["Short Pass","Long Pass"])
	var typical := {}
	for rating in [60,95]:
		var sacks := []
		var early := 0
		for n in 40:
			seed(n+100)
			var g := _game(book[n%book.size()])
			for p in g.players_state:
				if not p.isOffense or p.role.begins_with("OL"):
					for key in p.ratings: p.ratings[key] = rating if p.isOffense else 75
			g.snap_ball()
			var loose := 0
			var ticks := 0
			while g.phase=="liveQB" and ticks<480:
				g._physics_process(STEP)
				ticks += 1
				if ticks==84: loose = g.players_state.filter(func(p): return p.get("shed",false)).size()
			if loose>=2: early += 1
			sacks.append(ticks*STEP)
			g.queue_free()
			if n%8==0: await get_tree().process_frame
		sacks.sort()
		typical[rating] = sacks[20]
		check(early==0,"line of %ds: never two men through in 1.4 s" % rating)
		check(sacks[2]>=2.0,"line of %ds: a man who stands still gets %.1f s at worst, %.1f s usually" % [rating,sacks[2],sacks[20]])
	check(typical[95]>typical[60]+1.0,"good linemen buy clearly more time")
	check(typical[60]<4.5,"a poor line still gets its quarterback hit")
	parts_done += 1
