extends Node

# Renders assets/teams/helmet_<TEAM>.png and helmet_<TEAM>_left.png from helmet.gdshader.
# godot --path . res://tests/HelmetRender.tscn -- --verify-shots [output folder] [TEAM ...]
const SIZE := 400
const OVER := 4 # Rendered this many times larger, then shrunk to smooth the edges.
# Shell, facemask, stripe style, center stripe, border stripe, metallic flake.
const LOOK := {
	"ARI":["#f1f1f2","#8f9296",0,"","",0],"ATL":["#141416","#0c0c0d",0,"","",0],"BAL":["#17161c","#0f0f12",2,"#3b2a86","#c9a24a",0],
	"BUF":["#f3f3f4","#f0f0f0",2,"#c8102e","#0b3a8f",0],"CAR":["#a9adb1","#101012",2,"#101012","#0085ca",.6],"CHI":["#0c1a33","#0c1a33",0,"","",0],
	"CIN":["#fb4f14","#101012",0,"","",0],"CLE":["#ff4a0e","#efefef",2,"#f4f4f4","#3a1d0b",0],"DAL":["#aeb7be","#a5abb0",2,"#f4f4f4","#0b2a5b",.7],
	"DEN":["#0b2149","#0b2149",1,"#fb4f14","",0],"DET":["#a9b1b7","#0076b6",2,"#0076b6","#f2f2f2",.7],"GB":["#ffb20f","#1d3a30",2,"#1d3a30","#f4f4f4",0],
	"HOU":["#071a2e","#071a2e",0,"","",0],"IND":["#f3f3f5","#8f9296",1,"#0a3a7e","",0],"JAX":["#131315","#0c0c0d",0,"","",0],
	"KC":["#d3122c","#f0f0f0",0,"","",0],"LAC":["#f4f4f5","#ffc20e",0,"","",0],"LAR":["#0a3694","#0a3694",0,"","",0],
	"LV":["#b1b6ba","#9ea3a7",1,"#101012","",.7],"MIA":["#f4f4f5","#f2f2f2",2,"#008e97","#fc4c02",0],"MIN":["#4a2284","#3a1a6c",0,"","",0],
	"NE":["#b3b8bd","#c60c30",0,"","",.6],"NO":["#c9ae7c","#101012",2,"#101012","#f2f2f2",.6],"NYG":["#0d2a7a","#9a9da1",1,"#b80f2b","",0],
	"NYJ":["#0f5a43","#101012",0,"","",0],"PHI":["#06454d","#101012",0,"","",0],"PIT":["#121214","#8f9296",1,"#ffb612","",0],
	"SEA":["#0a1f3d","#0a1f3d",0,"","",0],"SF":["#b8975a","#9a9da1",2,"#b3080f","#f4f4f4",.6],"TB":["#5e5650","#101012",0,"","",.7],
	"TEN":["#0d2340","#f0f0f0",2,"#4b92db","#c8102e",0],"WAS":["#5a1414","#ffb612",2,"#ffb612","#f2f2f2",0],
}
# Logos whose art looks left; on a helmet every one looks toward the facemask.
const LOOKS_LEFT := ["PHI"]
const SWAP := {"LAR":"#ffd100","NYG":"#f4f4f4","NYJ":"#f4f4f4"}
const LOGO_SIZE := {"IND":.60,"DAL":.58,"NO":.62,"SEA":.92,"LAC":.80,"ATL":.72,"TEN":.60,"PIT":.56,"NYG":.56,"JAX":.72,"DEN":.82,"BUF":.80,"PHI":.88,"WAS":.66,"LAR":.72,"NE":.86,"DET":.72,"MIA":.66,"CAR":.82}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	args.remove_at(args.find("--verify-shots"))
	var out: String = args[0] if args.size()>0 else ProjectSettings.globalize_path("res://assets/teams")
	var wanted := Array(args.slice(1))
	var view := SubViewport.new()
	view.size = Vector2i(SIZE*OVER,SIZE*OVER)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	var rect := ColorRect.new()
	rect.size = Vector2(view.size)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://tests/helmet.gdshader")
	rect.material = paint
	view.add_child(rect)
	for team in LOOK:
		if not wanted.is_empty() and team not in wanted: continue
		var look: Array = LOOK[team]
		var logo := Image.load_from_file(ProjectSettings.globalize_path("res://assets/teams/%s.png" % team))
		logo.convert(Image.FORMAT_RGBA8)
		logo.fix_alpha_edges()
		logo.generate_mipmaps()
		var bare: bool = team=="CLE" or team=="CIN"
		paint.set_shader_parameter("shell",Color(look[0]))
		paint.set_shader_parameter("mask_col",Color(look[1]))
		paint.set_shader_parameter("stripes",float(look[2]))
		paint.set_shader_parameter("stripe_a",Color(look[3]) if look[3]!="" else Color.WHITE)
		paint.set_shader_parameter("stripe_b",Color(look[4]) if look[4]!="" else Color.WHITE)
		paint.set_shader_parameter("metal",look[5])
		paint.set_shader_parameter("tiger",1.0 if team=="CIN" else 0.0)
		paint.set_shader_parameter("logo",ImageTexture.create_from_image(logo))
		paint.set_shader_parameter("logo_size",0.001 if bare else LOGO_SIZE.get(team,.68)*1.12)
		paint.set_shader_parameter("swap",Color(SWAP[team]) if SWAP.has(team) else Color.TRANSPARENT)
		for left in [false,true]:
			paint.set_shader_parameter("facing",-1.0 if left else 1.0)
			# A mirrored helmet mirrors its art, so letters are turned back and faces are not.
			var letters: bool = team in ["KC","SF","GB","NYG","CHI","WAS","NYJ","PIT","TEN","NO","IND","DAL","HOU","LV","TB"]
			paint.set_shader_parameter("logo_flip",(-1.0 if left and letters else 1.0)*(-1.0 if team in LOOKS_LEFT else 1.0))
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var art := view.get_texture().get_image()
			art.convert(Image.FORMAT_RGBA8)
			art.resize(SIZE,SIZE,Image.INTERPOLATE_TRILINEAR if OVER<2 else Image.INTERPOLATE_LANCZOS)
			art.save_png("%s/helmet_%s%s.png" % [out,team,"_left" if left else ""])
	print("HELMETS DONE")
	get_tree().quit()
