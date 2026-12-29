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
	hover_sb.modulate_color = Color(1.15, 1.15, 1.15, 1.0)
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
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl

func make_player_card(tpl: Dictionary, override_ovr: int = -1, show_high: bool = false, card_size: Vector2 = Vector2(106, 146)) -> Control:
	var root := Control.new()
	root.custom_minimum_size = card_size
	root.size = card_size

	var tier: String = tpl.get("tier", "bronze")
	var frame_path := "res://assets/cards/frame_%s.png" % tier
	var frame := TextureRect.new()
	frame.texture = get_tex(frame_path)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)

	# Player Cutout Photo / Bust Portrait inside spotlight window
	var portrait_box := Control.new()
	portrait_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_box.offset_left = card_size.x * 0.11
	portrait_box.offset_right = -card_size.x * 0.11
	portrait_box.offset_top = card_size.y * 0.12
	portrait_box.offset_bottom = -card_size.y * 0.23
	portrait_box.clip_contents = true
	portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(portrait_box)

	var pid: String = tpl.get("id", "")
	var ptex := get_tex("res://assets/players/%s.png" % pid)
	if ptex:
		var p_img := TextureRect.new()
		p_img.texture = ptex
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_box.add_child(p_img)

	# Team Logo Badge Top-Left
	var abbr: String = tpl.get("teamAbbr", "KC")
	var t_tex := get_tex("res://assets/teams/%s.png" % abbr)
	if t_tex:
		var t_img := TextureRect.new()
		t_img.texture = t_tex
		t_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t_img.position = Vector2(card_size.x * 0.09, card_size.y * 0.08)
		t_img.size = Vector2(card_size.x * 0.24, card_size.x * 0.24)
		t_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(t_img)

	# OVR & Position Top-Right
	var ovr_val: int = override_ovr if override_ovr > 0 else int(tpl.get("baseOvr", 60))
	var top_right := VBoxContainer.new()
	top_right.alignment = BoxContainer.ALIGNMENT_BEGIN
	top_right.add_theme_constant_override("separation", -4)
	top_right.position = Vector2(card_size.x * 0.56, card_size.y * 0.06)
	top_right.size = Vector2(card_size.x * 0.36, 44)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ovr_lbl := make_label(str(ovr_val), int(card_size.x * 0.24), Color.WHITE, true, true)
	ovr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var pos_lbl := make_label(str(tpl.get("position", "QB")).to_upper(), int(card_size.x * 0.115), TIER_COLORS.get(tier, Color.WHITE), false, true)
	pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_right.add_child(ovr_lbl)
	top_right.add_child(pos_lbl)
	root.add_child(top_right)

	# Nameplate inside lower card bar
	var name_vbox := VBoxContainer.new()
	name_vbox.add_theme_constant_override("separation", -3)
	name_vbox.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name_vbox.offset_left = card_size.x * 0.16
	name_vbox.offset_right = -card_size.x * 0.16
	name_vbox.offset_top = -card_size.y * 0.255
	name_vbox.offset_bottom = -card_size.y * 0.095
	name_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fn_lbl := make_label(str(tpl.get("firstName", "")).to_upper(), max(8, int(card_size.x * 0.085)), TIER_COLORS.get(tier, C_MUTED), false, true)
	var ln_lbl := make_label(str(tpl.get("lastName", "")).to_upper(), max(10, int(card_size.x * 0.115)), Color.WHITE, false, true)
	ln_lbl.clip_text = true
	name_vbox.add_child(fn_lbl)
	name_vbox.add_child(ln_lbl)
	root.add_child(name_vbox)

	# High Upgrade Badge
	if show_high:
		var hi_panel := PanelContainer.new()
		hi_panel.add_theme_stylebox_override("panel", make_flat(C_TURF, C_SUCCESS_TEXT, 1, 2))
		hi_panel.position = Vector2(card_size.x * 0.62, card_size.y * 0.56)
		hi_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hi_panel.add_child(make_label("^ HIGH", 9, C_SUCCESS_TEXT, false, false))
		root.add_child(hi_panel)

	return root
