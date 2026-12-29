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

var font_display: Font
var font_body: Font
var tex_cache: Dictionary = {}

func _ready() -> void:
	font_display = _load_font("res://assets/fonts/BebasNeue.ttf")
	font_body = _load_font("res://assets/fonts/Oswald.ttf")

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
	var scr := Vector2(DisplayServer.screen_get_size())
	var left := 0.0
	var right := 0.0
	var top := 0.0
	var bottom := 0.0
	if scr.x > 0.0 and scr.y > 0.0 and safe.size.x > 0:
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
	root.add_child(crowd)
	var ptex := get_tex("res://assets/players/%s.png" % tpl.get("id", ""))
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
	bg_sb.border_color = Color("#252429")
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
	top_right.position = Vector2(card_size.x * 0.54, 1)
	top_right.size = Vector2(card_size.x * 0.42, 48)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ovr_lbl := make_label(str(ovr_val), maxi(20, int(card_size.x * 0.19)), Color.WHITE, true, true)
	ovr_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	ovr_lbl.add_theme_constant_override("outline_size", 3)
	ovr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var pos_lbl := make_label(str(tpl.get("position", "QB")).to_upper(), maxi(10, int(card_size.x * 0.134)), Color.WHITE, true, true)
	pos_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	pos_lbl.add_theme_constant_override("outline_size", 3)
	pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_right.add_child(ovr_lbl)
	top_right.add_child(pos_lbl)
	root.add_child(top_right)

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

func add_stadium(parent: Control) -> void:
	var bg := TextureRect.new()
	bg.texture = get_tex("res://assets/ui/stadium_backdrop_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(.28,.26,.27)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)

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
