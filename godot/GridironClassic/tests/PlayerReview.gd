extends Node3D

# Renders the player model and every clip as contact sheets, for checking by eye.
# godot --path . res://tests/PlayerReview.tscn -- --verify-shots <output folder> [clip ...]
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()<2:
		get_tree().quit(1)
		return
	var field = load("res://scripts/gameplay/FootballField3D.gd").new()
	field._build_environment_and_lights.call()
	for c in field.get_children(): c.reparent(self,false) if c.is_inside_tree() else _adopt(field,c)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(60,60)
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("#3f6424")
	floor_mesh.material_override = grass
	add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	cam.current = true
	var scene: PackedScene = load("res://assets/models/player_rigged.glb")
	var teams := [GameStore.team_by_abbr["KC"],GameStore.team_by_abbr["DAL"]]
	var wanted := args.slice(2)
	var probe := scene.instantiate()
	var clips: Array = Array(probe.get_node("AnimationPlayer").get_animation_list())
	probe.free()
	if wanted.is_empty(): wanted = ["model"]+clips
	for title in wanted:
		var cast: Array = []
		if title=="model":
			for i in 5:
				var p: Node3D = scene.instantiate()
				add_child(p)
				field._tint_player_node(p,teams[i%2],[15,54,87,24,71][i],i%2==1,"MAHOMES")
				p.position.x = (i-2)*1.15
				p.rotation.y = [PI,PI*.75,PI*.5,0.0,PI*1.2][i]
				_pose(p,"PreSnap" if i==1 else ("Run" if i==2 else "Idle"),.2)
				cast.append(p)
			cam.look_at_from_position(Vector3(0,1.25,9.6),Vector3(0,.95,0))
			cam.fov = 26
		else:
			var length: float = _length(scene,title)
			for i in 12:
				var p: Node3D = scene.instantiate()
				add_child(p)
				field._tint_player_node(p,teams[0],15,false,"MAHOMES")
				var row: int = i/6
				p.position = Vector3((i%6-2.5)*1.9,0,row*3.4)
				p.rotation.y = PI*.5 if row==0 else PI*.86
				_pose(p,title,length*(i%6)/5.0)
				cast.append(p)
			cam.fov = 24
			cam.look_at_from_position(Vector3(0,5.6,19),Vector3(0,.35,1.7))
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[1]+"/"+title+".png")
		for p in cast: p.queue_free()
		await get_tree().process_frame
	field.free()
	get_tree().quit()

func _adopt(from: Node, child: Node) -> void:
	from.remove_child(child)
	if not child is Camera3D: add_child(child)
	else: child.free()

func _length(scene: PackedScene, clip: String) -> float:
	var p := scene.instantiate()
	var t: float = p.get_node("AnimationPlayer").get_animation(clip).length
	p.free()
	return t

func _pose(p: Node3D, clip: String, at: float) -> void:
	var ap: AnimationPlayer = p.get_node("AnimationPlayer")
	ap.play(clip)
	ap.seek(at,true)
	ap.pause()
