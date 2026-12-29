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

## Authentic MM15/MM16 Clean Metallic Card (matches S07b & S12 proportions):
## Thin crisp 2px metallic outer frame, subtle diagonal sheen + translucent team logo watermark,
## full-bleed athlete photo cutout, clean top-right OVR + POS, dark nameplate with tier pips + bottom bar.
func make_player_card(tpl: Dictionary, override_ovr: int = -1, show_high: bool = false, card_size: Vector2 = Vector2(106, 148), top_tag: String = "") -> Control:
	var tier: String = tpl.get("tier", "bronze")
	var t_col: Color = TIER_COLORS.get(tier, C_MUTED)

	var root := Control.new()
	root.custom_minimum_size = card_size
	root.size = card_size
	root.clip_contents = true

	# Outer thin metallic border + interior studio spotlight gradient
	var card_bg := Panel.new()
	card_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.11, 0.13, 0.16, 1.0)
	bg_sb.border_color = t_col.lightened(0.18) if tier != "bronze" else Color("#78716C")
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(2)
	card_bg.add_theme_stylebox_override("panel", bg_sb)
	card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card_bg)

	# Subtle Tier/Program Arena Glow Canvas (draws bright diagonal spotlight sheen inside card)
	var sheen := _MMCardBackdropDraw.new()
	sheen.tier_col = t_col
	sheen.is_master = (tier in ["elite", "master"])
	sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheen.offset_left = 2; sheen.offset_right = -2; sheen.offset_top = 2; sheen.offset_bottom = -2
	sheen.clip_contents = true
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sheen)

	# Translucent NFL Team Logo Watermark behind Athlete
	var abbr: String = tpl.get("teamAbbr", "KC")
	var t_tex := get_tex("res://assets/teams/%s.png" % abbr)
	if t_tex:
		var t_wm := TextureRect.new()
		t_wm.texture = t_tex
		t_wm.modulate = Color(1, 1, 1, 0.24)
		t_wm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t_wm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t_wm.position = Vector2(card_size.x * 0.08, card_size.y * 0.14)
		t_wm.size = Vector2(card_size.x * 0.56, card_size.x * 0.56)
		t_wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(t_wm)

	# Full-Card Athlete Cutout Portrait (fills 88% width cleanly up to nameplate!)
	var ptex := get_tex("res://assets/players/%s.png" % tpl.get("id", ""))
	if ptex:
		var p_img := TextureRect.new()
		p_img.texture = ptex
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p_img.offset_left = 4; p_img.offset_right = -4
		p_img.offset_top = card_size.y * 0.10
		p_img.offset_bottom = -card_size.y * 0.22
		p_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(p_img)

	# Small Sharp Team Badge Top-Left (shown on ALL cards including FLEX)
	if t_tex:
		var t_mini := TextureRect.new()
		t_mini.texture = t_tex
		t_mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t_mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t_mini.position = Vector2(5, 5)
		t_mini.size = Vector2(card_size.x * 0.21, card_size.x * 0.21)
		t_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(t_mini)

	# Optional "FLEX" Black Header Tab (top-center between Team Crest & OVR)
	if not top_tag.is_empty():
		var ftab := ColorRect.new()
		ftab.color = Color(0.05, 0.06, 0.08, 0.94)
		ftab.position = Vector2(card_size.x * 0.30, 3)
		ftab.size = Vector2(card_size.x * 0.38, 15)
		ftab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var flbl := make_label(top_tag, 9, Color.WHITE, false, false)
		flbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		flbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ftab.add_child(flbl)
		root.add_child(ftab)

	# Clean Top-Right OVR + Position with crisp black outline
	var ovr_val: int = override_ovr if override_ovr > 0 else int(tpl.get("baseOvr", 60))
	var top_right := VBoxContainer.new()
	top_right.add_theme_constant_override("separation", -5)
	top_right.position = Vector2(card_size.x * 0.56, 2)
	top_right.size = Vector2(card_size.x * 0.39, 44)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ovr_lbl := make_label(str(ovr_val), maxi(18, int(card_size.x * 0.24)), Color.WHITE, true, true)
	ovr_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	ovr_lbl.add_theme_constant_override("outline_size", 4)
	ovr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var pos_lbl := make_label(str(tpl.get("position", "QB")).to_upper(), maxi(10, int(card_size.x * 0.115)), Color.WHITE, false, true)
	pos_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	pos_lbl.add_theme_constant_override("outline_size", 3)
	pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_right.add_child(ovr_lbl)
	top_right.add_child(pos_lbl)
	root.add_child(top_right)

	# Bottom Two-Tone MM16 Nameplate + 4 Corner Pips + 4px Tier Color Bar
	var np_h := card_size.y * 0.26
	var plate := ColorRect.new()
	plate.color = Color(0.05, 0.06, 0.08, 0.90)
	plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	plate.offset_left = 2; plate.offset_right = -2
	plate.offset_top = -np_h; plate.offset_bottom = -5
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate)

	var np_row := HBoxContainer.new()
	np_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	np_row.offset_left = 6; np_row.offset_right = -5; np_row.offset_top = 1; np_row.offset_bottom = -1
	np_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(np_row)

	var name_v := VBoxContainer.new()
	name_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_v.add_theme_constant_override("separation", -4)
	name_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fn_lbl := make_label(str(tpl.get("firstName", "")).to_upper(), maxi(8, int(card_size.x * 0.09)), t_col.lightened(0.15), false, true)
	fn_lbl.clip_text = true
	var ln_lbl := make_label(str(tpl.get("lastName", "")).to_upper(), maxi(10, int(card_size.x * 0.125)), Color.WHITE, false, true)
	ln_lbl.clip_text = true
	name_v.add_child(fn_lbl)
	name_v.add_child(ln_lbl)
	np_row.add_child(name_v)

	# 4 Vertical Tier Pips on bottom right edge (S07b exact detail!)
	var pip_v := VBoxContainer.new()
	pip_v.alignment = BoxContainer.ALIGNMENT_CENTER
	pip_v.add_theme_constant_override("separation", 2)
	pip_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lit_pips: int = TIER_PIPS.get(tier, 1)
	for pi in range(4):
		var sq := ColorRect.new()
		sq.custom_minimum_size = Vector2(3.5, 3.5)
		sq.color = t_col if pi >= (4 - lit_pips) else Color(0.28, 0.30, 0.35, 0.8)
		sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_v.add_child(sq)
	np_row.add_child(pip_v)

	# Glowing Bottom Tier Accent Bar (4px)
	var foot_bar := ColorRect.new()
	foot_bar.color = t_col
	foot_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot_bar.offset_left = 2; foot_bar.offset_right = -2
	foot_bar.offset_top = -5; foot_bar.offset_bottom = -2
	foot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(foot_bar)

	# S12 Green HIGH Upgrade Triangle Callout Badge
	if show_high:
		var hi := PanelContainer.new()
		hi.add_theme_stylebox_override("panel", make_flat(C_TURF, C_SUCCESS_TEXT, 1, 2))
		hi.position = Vector2(card_size.x - 42, card_size.y - np_h - 24)
		hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hi.add_child(make_label("^ HIGH", 9, C_SUCCESS_TEXT))
		root.add_child(hi)

	return root

class _MMCardBackdropDraw extends Control:
	var tier_col: Color = Color.GOLD
	var is_master: bool = false
	func _draw() -> void:
		var w := size.x; var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.13, 0.16, 1.0))
		# Diagonal metallic stadium sheen
		var poly := PackedVector2Array([Vector2(0, h * 0.55), Vector2(w, h * 0.12), Vector2(w, h * 0.36), Vector2(0, h * 0.78)])
		draw_colored_polygon(poly, Color(tier_col.r, tier_col.g, tier_col.b, 0.22 if is_master else 0.14))
		var top_glow := Color(tier_col.r, tier_col.g, tier_col.b, 0.28)
		draw_circle(Vector2(w * 0.5, h * 0.18), w * 0.48, top_glow)
