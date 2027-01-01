extends Node

const C_BG := Color("#0B0D10")
const C_SURFACE := Color("#14171C")
const C_SURFACE_RAISED := Color("#20252D")
const C_BORDER := Color("#3A414D")
const C_BORDER_INPUT := Color("#7A8394")
const C_MODAL_CHROME := Color("#E2E8F0")
const C_ON_MODAL := Color("#0B0D10")
const C_TEXT := Color("#F8FAFC")
const C_MUTED := Color("#A8B1C0")

const C_ACCENT := Color("#0369A1")
const C_ACCENT_TEXT := Color("#38BDF8")
const C_DANGER := Color("#DC2626")
const C_DANGER_TEXT := Color("#F87171")
const C_SUCCESS := Color("#15803D")
const C_SUCCESS_TEXT := Color("#4ADE80")
const C_WARNING := Color("#EAB308")
const C_WARNING_TEXT := Color("#FACC15")
const C_TURF := Color("#144827")

const C_MODE_EVENTS := Color("#EAB308")
const C_MODE_H2H := Color("#DC2626")
const C_MODE_SEASON := Color("#22C55E")
const C_MODE_LEAGUES := Color("#38BDF8")

const C_PASS_Y := Color("#FACC15")
const C_PASS_X := Color("#38BDF8")
const C_PASS_B := Color("#F87171")
const C_PASS_A := Color("#4ADE80")
const C_PASS_LB := Color("#FB923C")

const TIER_COLORS := {
	"bronze": Color("#B87333"),
	"silver": Color("#CBD5E1"),
	"gold": Color("#EAB308"),
	"elite": Color("#DC2626"),
	"master": Color("#A855F7"),
}

const TIER_PIPS := {
	"bronze": 1,
	"silver": 2,
	"gold": 3,
	"elite": 4,
	"master": 4,
}

# Special programs: the art behind and in front of the player, its badge and its trim colour.
const PROGRAMS := {
	"Ultimate Freeze": [0,"freeze","#59dafa"], "Domination": [1,"domination","#e23a22"], "Ultimate Legend": [2,"legend","#d7af60"],
	"TOTW": [3,"totw","#419afc"], "Most Feared": [4,"feared","#a45be0"], "Flashback": [5,"flashback","#c08b51"],
	"TOTY": [6,"toty","#f0c93c"], "Mobile Master": [7,"master","#e7b544"], "League Master": [7,"master","#a855f7"],
	"RTTP": [8,"road","#ffc21a"], "Gauntlet": [9,"gauntlet","#e0672b"], "SB 50 MVP": [10,"sb50","#e9bd3f"],
	"Campus Hero": [11,"campus","#4fae78"], "Combine Warrior": [12,"combine","#92ed37"], "NFL Honors": [13,"honors","#dcc27a"],
	"Team MVP": [14,"mvp",""],
}
const CARD_FX := preload("res://assets/shaders/card_fx.gdshader")

var font_display: Font
var font_body: Font
var tex_cache: Dictionary = {}

func _ready() -> void:
	font_display = _load_font("res://assets/fonts/BebasNeue.ttf")
	font_body = _load_font("res://assets/fonts/Oswald.ttf")
	get_tree().node_added.connect(_make_swipeable)

# Cards and buttons stop input by default, so a list could only be dragged by the gaps
# between them. Passing it on lets a swipe scroll; a tap still reaches the button.
func _make_swipeable(node: Node) -> void:
	if node is ScrollContainer: node.scroll_deadzone = 12
	if not node is Control or node.mouse_filter != Control.MOUSE_FILTER_STOP: return
	if node is Slider or node is ScrollBar or node is SpinBox or node is LineEdit or node is TextEdit or node is ScrollContainer: return
	var parent := node.get_parent()
	while parent is Control:
		if parent is ScrollContainer:
			node.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		parent = parent.get_parent()

# Bench trays scroll sideways, so only an up or down pull picks a card up.
func lifts_card(source: Control, pressed_at: Vector2) -> bool:
	var pull := source.get_local_mouse_position()-pressed_at
	return absf(pull.y) > absf(pull.x)

func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var f = load(path)
		if f is Font:
			return f
	return ThemeDB.fallback_font

func get_tex(path: String) -> Texture2D:
	if tex_cache.has(path):
		return tex_cache[path]
	if ResourceLoader.exists(path):
		var t = load(path)
		if t is Texture2D:
			tex_cache[path] = t
			return t
	return null

func make_9patch(tex_path: String, margin: int = 8) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = get_tex(tex_path)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func get_safe_margins(viewport_size: Vector2) -> Dictionary:
	var safe := DisplayServer.get_display_safe_area()
	var scr := Vector2(DisplayServer.window_get_size())
	var left := 0.0
	var right := 0.0
	var top := 0.0
	var bottom := 0.0
	if (OS.has_feature("ios") or OS.has_feature("android")) and scr.x > 0.0 and scr.y > 0.0 and safe.size.x > 0:
		var sx := viewport_size.x / scr.x
		var sy := viewport_size.y / scr.y
		left = float(safe.position.x) * sx
		top = float(safe.position.y) * sy
		right = maxf(0.0, (scr.x - float(safe.end.x)) * sx)
		bottom = maxf(0.0, (scr.y - float(safe.end.y)) * sy)
	if OS.has_feature("ios") or OS.has_feature("android"):
		left = maxf(left, 44.0)
		right = maxf(right, 44.0)
		top = maxf(top, 4.0)
		bottom = maxf(bottom, 16.0)
	else:
		left = maxf(left, 8.0)
		right = maxf(right, 8.0)
	return {"left": left, "right": right, "top": top, "bottom": bottom}

func make_flat(bg: Color, border: Color = C_BORDER, border_w: int = 1, radius: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func make_button(text_str: String, variant: String = "metallic", font_size: int = 15, underline: Color = Color(0,0,0,0)) -> Button:
	var btn := Button.new()
	btn.text = text_str.to_upper()
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(0, 36)
	btn.add_theme_font_override("font", font_body)
	btn.add_theme_font_size_override("font_size", font_size)

	var tex_path := "res://assets/ui/btn_metallic.png"
	var txt_col := C_TEXT
	match variant:
		"success":
			tex_path = "res://assets/ui/btn_green.png"
			txt_col = Color.WHITE
		"primary":
			tex_path = "res://assets/ui/btn_blue.png"
			txt_col = Color.WHITE
		"danger":
			tex_path = "res://assets/ui/btn_red.png"
			txt_col = Color.WHITE
		"light":
			tex_path = "res://assets/ui/chrome_modal_light.png"
			txt_col = C_ON_MODAL

	var normal_sb := make_9patch(tex_path, 6)
	var hover_sb := make_9patch(tex_path, 6)
	hover_sb.modulate_color = Color(1.14, 1.14, 1.14, 1.0)
	var press_sb := make_9patch(tex_path, 6)
	press_sb.modulate_color = Color(0.85, 0.85, 0.85, 1.0)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)
	btn.add_theme_stylebox_override("disabled", make_flat(Color(0.12, 0.14, 0.17, 0.6), C_BORDER, 1, 2))
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", C_MUTED)

	if underline.a > 0.01:
		var line := ColorRect.new()
		line.color = underline
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_top = -3
		btn.add_child(line)

	btn.pressed.connect(func(): AudioFX.play_sfx("click"))
	return btn

func make_label(text_str: String, size: int = 14, col: Color = C_TEXT, use_display: bool = false, shadow: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.add_theme_font_override("font", font_display if use_display else font_body)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	if shadow:
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.90))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl

# Shared portrait frame and tier foil for lineup, pack and auction cards.
func make_player_card(tpl: Dictionary, override_ovr: int = -1, show_high: bool = false, card_size: Vector2 = Vector2(106, 148), top_tag: String = "") -> Control:
	var tier: String = tpl.get("tier", "bronze")
	var t_col: Color = TIER_COLORS.get(tier, C_MUTED)
	var special: Array = PROGRAMS.get(tpl.get("programName",""),[])
	var fx_tint := t_col
	if not special.is_empty():
		fx_tint = Color(GameStore.team_by_abbr.get(tpl.get("teamAbbr",""),{}).get("primaryHex","#a3152a"))
		if special[2]!="": t_col = Color(special[2])

	var root := Control.new()
	root.custom_minimum_size = card_size
	root.size = card_size
	root.clip_contents = true

	var backdrop := ColorRect.new()
	backdrop.color = Color("#38383b").lerp(t_col, 0.24)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	# Crop the stadium behind transparent portraits. Leave the face and jersey untinted.
	var crowd := TextureRect.new()
	crowd.texture = get_tex("res://assets/ui/stadium_backdrop_bg.png")
	crowd.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crowd.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	crowd.position = Vector2(-card_size.x * (0.15 + float(abs(str(tpl.get("id", "")).hash()) % 6) * .19), -card_size.y * .32)
	crowd.size = Vector2(card_size.x * 2.35, card_size.y * 1.34)
	var club: Dictionary = GameStore.team_by_abbr.get(tpl.get("teamAbbr", ""), {})
	crowd.modulate = Color(club.get("primaryHex", "#555555")).lerp(Color.WHITE, .58) * 1.28
	crowd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if special.is_empty(): root.add_child(crowd)
	else:
		crowd.free()
		add_card_fx(root,special[0],fx_tint,card_size,false,str(tpl.get("id","")))
	var ptex := get_tex("res://assets/players/%s.png" % tpl.get("photo", tpl.get("id", "")))
	if ptex:
		var p_img := TextureRect.new()
		p_img.texture = ptex
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p_img.offset_left = 2; p_img.offset_right = -2
		p_img.offset_top = 2
		p_img.offset_bottom = -card_size.y * 0.24
		p_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(p_img)

	if not special.is_empty(): add_card_fx(root,special[0],fx_tint,card_size,true,str(tpl.get("id","")))
	var foil := GradientTexture2D.new()
	foil.width = 128
	foil.height = 32
	foil.fill_from = Vector2(0.04, 0.0)
	foil.fill_to = Vector2(0.96, 0.46)
	foil.gradient = Gradient.new()
	foil.gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.52, 0.79, 1.0])
	var ink := Color("#070606")
	foil.gradient.colors = PackedColorArray([ink, t_col.darkened(0.38), ink, t_col.darkened(0.39), ink])
	var plate := TextureRect.new()
	plate.texture = foil
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	plate.offset_top = -card_size.y * 0.26
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate)

	var card_border := Panel.new()
	card_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.draw_center = false
	bg_sb.border_color = t_col.darkened(.28)
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(2)
	card_border.add_theme_stylebox_override("panel", bg_sb)
	card_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card_border)

	if not top_tag.is_empty():
		var tag := make_label(top_tag, 10, Color.WHITE, true, true)
		tag.position = Vector2(4, 2)
		root.add_child(tag)

	var ovr_val: int = override_ovr if override_ovr > 0 else int(tpl.get("baseOvr", 60))
	var top_right := VBoxContainer.new()
	top_right.add_theme_constant_override("separation", -6)
	top_right.position = Vector2(6, 1 if top_tag=="" else 16)
	top_right.size = Vector2(card_size.x * 0.42, 48)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ovr_lbl := make_label(str(ovr_val), maxi(20, int(card_size.x * 0.19)), Color.WHITE, true, true)
	ovr_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	ovr_lbl.add_theme_constant_override("outline_size", 3)
	ovr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if ovr_val > int(tpl.baseOvr):
		ovr_lbl.text += "+"
		ovr_lbl.add_theme_color_override("font_color",Color("#4ade80"))
	var pos_lbl := make_label(str(tpl.get("position", "QB")).to_upper(), maxi(10, int(card_size.x * 0.134)), Color.WHITE, true, true)
	pos_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	pos_lbl.add_theme_constant_override("outline_size", 3)
	pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top_right.add_child(ovr_lbl)
	top_right.add_child(pos_lbl)
	root.add_child(top_right)
	if not club.is_empty():
		var crest := TextureRect.new()
		crest.texture = get_tex("res://assets/teams/%s.png" % club.abbr)
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest.size = Vector2.ONE*card_size.x*.24
		crest.position = Vector2(card_size.x*.76-4,4)
		crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(crest)
	if not special.is_empty():
		var emblem := make_icon("badge_"+special[1],card_size.x*.25)
		emblem.name = "ProgramBadge"
		emblem.position = Vector2(card_size.x*.75-4,card_size.x*.24+7)
		root.add_child(emblem)
	if not tpl.get("isAuctionable",true):
		var lock := make_label("NAT",maxi(10,int(card_size.x*.09)),Color.WHITE,true,true)
		lock.add_theme_constant_override("outline_size",3)
		lock.position = Vector2(card_size.x*.74,card_size.y*.64)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(lock)

	var np_h := card_size.y * 0.24
	var np_row := HBoxContainer.new()
	np_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	np_row.offset_left = 6; np_row.offset_right = -5
	np_row.offset_top = -np_h - 2; np_row.offset_bottom = -6
	np_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(np_row)

	var name_v := VBoxContainer.new()
	name_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_v.alignment = BoxContainer.ALIGNMENT_END
	name_v.add_theme_constant_override("separation", -4)
	name_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fn_lbl := make_label(str(tpl.get("firstName", "")).to_upper(), maxi(8, int(card_size.x * 0.114)), t_col.lightened(0.15), true, true)
	fn_lbl.clip_text = true
	var ln_lbl := make_label(str(tpl.get("lastName", "")).to_upper(), maxi(10, int(card_size.x * 0.142)), Color.WHITE, true, true)
	ln_lbl.clip_text = true
	name_v.add_child(fn_lbl)
	name_v.add_child(ln_lbl)
	np_row.add_child(name_v)

	var pip_v := VBoxContainer.new()
	pip_v.alignment = BoxContainer.ALIGNMENT_END
	pip_v.add_theme_constant_override("separation", 2)
	pip_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lit_pips: int = TIER_PIPS.get(tier, 1)
	for pi in range(lit_pips):
		var sq := ColorRect.new()
		sq.custom_minimum_size = Vector2.ONE * maxf(4, card_size.x * .042)
		sq.color = t_col.lightened(0.15)
		sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_v.add_child(sq)
	np_row.add_child(pip_v)

	if tpl.get("boostStat") and int(tpl.get("boostAmount",0)) > 0:
		var boost := make_label("+%d %s" % [tpl["boostAmount"],tpl["boostStat"]], maxi(10,int(card_size.x*.108)),C_SUCCESS_TEXT,true,true)
		boost.position = Vector2(5,card_size.y*.615)
		boost.add_theme_constant_override("outline_size",3)
		boost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(boost)

	var foot_bar := ColorRect.new()
	foot_bar.color = t_col
	foot_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot_bar.offset_left = 2; foot_bar.offset_right = -2
	foot_bar.offset_top = -5; foot_bar.offset_bottom = -2
	foot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(foot_bar)

	if show_high:
		var hi := PanelContainer.new()
		var badge_size := card_size.x * .27
		hi.add_theme_stylebox_override("panel", make_flat(Color("#121713"), Color("#58645c"), 2, 0))
		var high := make_label("HIGH", maxi(10, int(card_size.x*.107)), C_SUCCESS_TEXT, true)
		high.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		high.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hi.add_child(high)
		hi.size = Vector2.ONE * badge_size
		hi.position = Vector2(card_size.x - hi.size.x - 2, card_size.y * .714 - hi.size.y * .5)
		for j in 2:
			var chevron := Line2D.new()
			var mid := hi.size.x * .5
			var y := hi.size.y * (.12 + j*.14)
			chevron.points = PackedVector2Array([Vector2(mid*.59,y+mid*.29),Vector2(mid,y),Vector2(mid*1.41,y+mid*.29)])
			chevron.default_color = C_SUCCESS_TEXT
			chevron.width = 2.0
			hi.add_child(chevron)
		root.add_child(hi)

	return root

# A layer of moving program art. Everything outside a special program keeps the plain stadium.
func add_card_fx(root: Control, theme: int, tint: Color, dims: Vector2, front: bool, seed_text: String) -> void:
	var layer := ColorRect.new()
	layer.name = "FxFront" if front else "FxBack"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = CARD_FX
	m.set_shader_parameter("theme",theme)
	m.set_shader_parameter("front",front)
	m.set_shader_parameter("tint",tint)
	m.set_shader_parameter("aspect",dims.y/dims.x)
	m.set_shader_parameter("seed",float(absi(seed_text.hash())%97))
	layer.material = m
	root.add_child(layer)

# Darkens artwork toward the bottom so captions stay readable on it.
func make_gradient_shade(from: Vector2, to: Vector2) -> TextureRect:
	var ramp := GradientTexture2D.new()
	ramp.fill_from = from
	ramp.fill_to = to
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color(0,0,0,0),Color(0,0,0,.88)])
	var shade := TextureRect.new()
	shade.texture = ramp
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade

func icon_tex(icon: String) -> Texture2D:
	return get_tex("res://assets/ui/icons/%s.svg" % icon)

func make_icon(icon: String, size: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = icon_tex(icon)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2.ONE*size
	art.size = Vector2.ONE*size
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art

# Framed resource tile from the top bar: picture, caption and amount.
func make_resource(icon: String, caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",7)
	var tile := PanelContainer.new()
	var frame := make_flat(Color("#17181c"),Color("#4b4d55"),1,0)
	frame.set_content_margin_all(4)
	tile.add_theme_stylebox_override("panel",frame)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_child(make_icon(icon,32))
	row.add_child(tile)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation",-3)
	text.add_child(make_label(caption,15,Color("#e2e0e3"),true))
	var amount := make_label("0",19,Color.WHITE,true)
	amount.name = "Amount"
	text.add_child(amount)
	row.add_child(text)
	return row

func make_price_button(amount: int, icon: String, tone: Color) -> Button:
	var b := make_button(with_commas(amount),"metallic",20,tone)
	b.icon = icon_tex(icon)
	b.add_theme_constant_override("icon_max_width",28)
	b.add_theme_constant_override("h_separation",8)
	return b

func with_commas(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	for i in digits.length():
		if i and (digits.length()-i)%3==0: out += ","
		out += digits[i]
	return ("-" if value<0 else "")+out

func add_stadium(parent: Control) -> void:
	var bg := TextureRect.new()
	bg.texture = get_tex("res://assets/ui/stadium_backdrop_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(.28,.26,.27)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)

# Rendered by tests/HelmetRender.tscn, once facing each way so logos and letters read correctly.
func helmet(team: String, facing_left: bool, dims: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = get_tex("res://assets/teams/helmet_%s%s.png" % [team,"_left" if facing_left else ""])
	art.custom_minimum_size = dims
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return art

func section_tab(title: String, selected: bool) -> Button:
	var tab := make_button(title, "metallic", 18)
	tab.custom_minimum_size.y = 55
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.add_theme_stylebox_override("normal",make_flat(Color("#201c22"), Color("#373238"), 1, 0))
	tab.add_theme_color_override("font_color",Color.WHITE if selected else Color("#a09b9e"))
	var pip := ColorRect.new()
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.color = C_ACCENT_TEXT if selected else Color("#878487")
	pip.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	pip.offset_left = 14
	pip.offset_top = -4
	pip.size = Vector2(8,8)
	tab.add_child(pip)
	return tab

# Shared by the swap and auction screens. The preview never moves the
# original card out of the scrolling bench.
func bench_row(items: Array, select: Callable) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 190
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	scroll.add_child(row)
	if items.is_empty():
		row.add_child(make_label("No eligible players on the bench.", 20, C_MUTED))
	for inst in items:
		var tpl: Dictionary = GameStore.player_by_id[inst["templateId"]]
		var item := make_player_card(tpl, -1, false, Vector2(124,164))
		item.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pick := Button.new()
		pick.flat = true
		pick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pick.pressed.connect(select.bind(inst))
		pick.set_drag_forwarding(func(at: Vector2):
			if not lifts_card(pick,at): return null
			pick.set_drag_preview(make_player_card(tpl, -1, false, Vector2(124,164)))
			return inst["id"]
		, Callable(), Callable())
		item.add_child(pick)
		row.add_child(item)
	return scroll

func bench_slot(items: Array, select: Callable, chosen: Dictionary) -> Control:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(200,264)
	slot.add_theme_stylebox_override("panel",make_flat(Color("#08070a"),C_BORDER_INPUT,2,0))
	var title := make_label("DRAG & DROP\nOR TAP A CARD",23,Color.WHITE,true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(title)
	var eligible := {}
	for inst in items: eligible[inst["id"]] = inst
	slot.set_drag_forwarding(Callable(),func(_at: Vector2,id): return eligible.has(id),
		func(_at: Vector2,id): select.call(eligible[id]))
	if not chosen.is_empty():
		title.hide()
		var preview := make_player_card(GameStore.player_by_id[chosen["templateId"]],-1,false,Vector2(184,244))
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(preview)
	return slot

func make_collectible_card(tpl: Dictionary, dims: Vector2) -> Control:
	var tint: Color = TIER_COLORS.get(tpl.get("tier","silver"), C_MUTED)
	var root := PanelContainer.new()
	root.custom_minimum_size = dims
	root.add_theme_stylebox_override("panel",make_flat(Color("#100f14"),tint.darkened(.3),2,0))
	var special: Array = PROGRAMS.get({"col_freeze":"Ultimate Freeze","col_domination":"Domination","col_h2h_master":"Mobile Master","col_season_master":"League Master"}.get(tpl.get("id",""),""),[])
	if not special.is_empty():
		tint = Color(special[2]).lightened(.25)
		for front in [false,true]:
			var holder := Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(holder)
			add_card_fx(holder,special[0],tint,dims,front,str(tpl.id))
		var shade := make_gradient_shade(Vector2(0,.45),Vector2(0,.75))
		root.add_child(shade)
	var col := VBoxContainer.new()
	var badge := _CollectibleArt.new()
	badge.tint = tint
	badge.cup = tpl.get("category") == "trophy"
	badge.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if special.is_empty() and tpl.get("category")!="quicksell": col.add_child(badge)
	else:
		badge.free()
		var emblem := make_icon("coin" if special.is_empty() else "badge_"+special[1],dims.x*.6)
		emblem.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(emblem)
	var tag := make_label("COLLECTIBLE",int(dims.x*.105),Color.WHITE,true,true)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_theme_constant_override("separation",0)
	col.add_child(tag)
	var name_label := make_label(str(tpl.get("title","Item")).to_upper(),int(dims.x*.123),tint,true,true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_label)
	root.add_child(col)
	return root

class _CollectibleArt extends Control:
	var tint: Color
	var cup: bool
	func _draw() -> void:
		var c := size*.5
		var scale_factor := minf(size.x,size.y)/120.0
		draw_set_transform(c,0,Vector2.ONE*scale_factor)
		for i in range(8,0,-1):
			draw_circle(Vector2.ZERO, i*7,tint.darkened(.9-.04*(8-i)))
		if cup:
			for side in [-1,1]:
				draw_arc(Vector2(side*24,-20),17,0,TAU,36,tint,6,true)
			draw_line(Vector2.ZERO,Vector2(0,35),tint,8)
			draw_line(Vector2(-24,37),Vector2(24,37),tint,7)
			draw_circle(Vector2(0,-12),27,tint)
			draw_rect(Rect2(-27,-42,54,29),tint)
			draw_line(Vector2(-17,-36),Vector2(-17,-12),tint.lightened(.48),5)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(0,-50),Vector2(45,0),Vector2(0,50),Vector2(-45,0)]),tint)
			draw_line(Vector2(-12,0),Vector2(12,0),Color.WHITE,12)
			draw_line(Vector2(0,-12),Vector2(0,12),Color.WHITE,12)
