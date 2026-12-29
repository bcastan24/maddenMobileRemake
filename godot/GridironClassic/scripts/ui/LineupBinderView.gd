extends Control

signal route_requested(route_name: String)

var _unit: String = "offense"
var _subnav_row: HBoxContainer
var _pitch_root: VBoxContainer
var _boost_lbl: Label
var _swap_modal: PanelContainer
var _inspect_modal: PanelContainer

var _binder_tab: String = "Players"
var _binder_tier: String = ""
var _binder_query: String = ""
var _selected_qs: Array = []

func show_lineup() -> void:
	_clear()
	_build_lineup_ui()

func show_binder() -> void:
	_clear()
	_build_binder_ui()

func _clear() -> void:
	for c in get_children():
		c.queue_free()

func _build_lineup_ui() -> void:
	var bg := TextureRect.new()
	bg.texture = ThemeFactory.get_tex("res://assets/ui/stadium_backdrop_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var tint := ColorRect.new()
	tint.color = Color(0.025, 0.018, 0.03, 0.66)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tint)

	var safe := ThemeFactory.get_safe_margins(Vector2(1280, 720))
	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = safe["left"]; root_v.offset_right = -safe["right"]; root_v.offset_bottom = -safe["bottom"]
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	# Sub-nav bar (S07b dark steel strip with blue indicator + VIEW ITEMS / BEST LINEUP)
	var nav_p := PanelContainer.new()
	nav_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.06, 0.07, 0.09, 0.94), ThemeFactory.C_BORDER, 1, 0))
	_subnav_row = HBoxContainer.new()
	_subnav_row.add_theme_constant_override("separation", 10)
	for u in ["offense", "defense", "special"]:
		var uname: String = str(u)
		var act: bool = (_unit == uname)
		var b := ThemeFactory.make_button(uname.capitalize(), "metallic", 19)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 54
		b.add_theme_stylebox_override("normal", ThemeFactory.make_flat(Color("#211e23"), Color("#343034"), 1, 0))
		b.add_theme_color_override("font_color", Color.WHITE if act else Color("#938f92"))
		var indicator := ColorRect.new()
		indicator.color = ThemeFactory.C_ACCENT_TEXT if act else Color("#858186")
		indicator.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		indicator.offset_left = 24
		indicator.offset_top = -4
		indicator.size = Vector2(9, 9)
		indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(indicator)
		b.pressed.connect(func(): _unit = uname; show_lineup())
		_subnav_row.add_child(b)

	var items_b := ThemeFactory.make_button("VIEW ITEMS", "metallic", 13, ThemeFactory.C_ACCENT_TEXT)
	items_b.pressed.connect(func(): route_requested.emit("MY ITEMS"))
	var best_b := ThemeFactory.make_button("BEST LINEUP", "metallic", 13, ThemeFactory.C_SUCCESS_TEXT)
	best_b.pressed.connect(func(): GameStore.update_best_lineup(); _refresh_lineup())
	for action in [items_b, best_b]:
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.add_theme_font_size_override("font_size", 18)
		_subnav_row.add_child(action)
	nav_p.add_child(_subnav_row)
	root_v.add_child(nav_p)

	_pitch_root = VBoxContainer.new()
	_pitch_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pitch_root.alignment = BoxContainer.ALIGNMENT_CENTER
	_pitch_root.add_theme_constant_override("separation", 8)
	root_v.add_child(_pitch_root)

	var boost_p := PanelContainer.new()
	boost_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.06, 0.08, 0.1, 0.9), ThemeFactory.C_BORDER, 1, 2))
	_boost_lbl = ThemeFactory.make_label("", 12, ThemeFactory.C_SUCCESS_TEXT)
	boost_p.add_child(_boost_lbl)
	root_v.add_child(boost_p)

	_swap_modal = PanelContainer.new()
	_swap_modal.visible = false
	_swap_modal.set_anchors_preset(Control.PRESET_CENTER)
	_swap_modal.offset_left = -360; _swap_modal.offset_right = 360; _swap_modal.offset_top = -155; _swap_modal.offset_bottom = 155
	_swap_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	add_child(_swap_modal)

	_inspect_modal = PanelContainer.new()
	_inspect_modal.visible = false
	_inspect_modal.set_anchors_preset(Control.PRESET_CENTER)
	_inspect_modal.offset_left = -310; _inspect_modal.offset_right = 310; _inspect_modal.offset_top = -155; _inspect_modal.offset_bottom = 155
	_inspect_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	add_child(_inspect_modal)

	_refresh_lineup()

func _refresh_lineup() -> void:
	for c in _pitch_root.get_children():
		c.queue_free()

	if _unit == "offense":
		# Exact S07b Staggered Offense Layout: Top Row = WR1 | OT-OG-C-OG-OT | WR2 ; Bottom Row = FLEX(WR/TE) | HB | raised QB | FLEX(HB/FB) | TE
		_add_slot_row([["WR1", 46], ["OT1", 0], ["OG1", 0], ["C", 0], ["OG2", 0], ["OT2", 0], ["WR2", 46]], Vector2(122, 160))
		_add_slot_row([["WR_TE_FLEX", 38], ["HB", 82], ["QB", -10], ["FB_FLEX", 82], ["TE", 38]], Vector2(122, 160))
	elif _unit == "defense":
		_add_slot_row([["CB1", 6], ["FS", 0], ["MLB1", -4], ["MLB_FLEX", -4], ["SS", 0], ["CB2", 6], ["NICKEL", 10], ["DIME", 10]], Vector2(112, 148))
		_add_slot_row([["DE1", 0], ["DT1", 0], ["OLB1", 4], ["OLB2", 4], ["DT2", 0], ["DE2", 0]], Vector2(112, 148))
	else:
		_add_slot_row([["K", 0], ["P", 0], ["KR", 0], ["PR", 0]], Vector2(132, 174))

	var boosts: Array = GameStore.computed_ovr.get("boosts", [])
	if boosts.is_empty():
		_boost_lbl.text = "ACTIVE BOOSTS: Equip Flashback, Legend, or Mobile Master stars to boost your whole team."
	else:
		var parts := []
		for b in boosts: parts.append("+%d %s (%s)" % [b["amt"], b["stat"], b["src"]])
		_boost_lbl.text = "ACTIVE BOOSTS: " + " · ".join(parts)

func _add_slot_row(specs: Array, c_size: Vector2) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	var spread := specs.size() == 5
	for sp_item in specs:
		var slot_k: String = sp_item[0]
		var y_off: int = int(sp_item[1])
		var v := VBoxContainer.new()
		if spread and not row.get_children().is_empty():
			var gap := Control.new()
			gap.custom_minimum_size.x = 65 if slot_k in ["HB","TE"] else 0
			row.add_child(gap)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 2)
		var inst := GameStore.get_instance(GameStore.lineup_slots.get(slot_k, ""))
		if not inst.is_empty():
			var tpl: Dictionary = GameStore.player_by_id.get(inst["templateId"], {})
			var eff: int = int(GameStore.computed_ovr.get("eff", {}).get(slot_k, tpl.get("baseOvr", 60)))
			var is_flex := slot_k in ["WR_TE_FLEX", "FB_FLEX", "MLB_FLEX"]
			var card := ThemeFactory.make_player_card(tpl, eff, false, c_size)
			var wrap := Control.new()
			wrap.custom_minimum_size = Vector2(c_size.x, c_size.y + (88 if spread else 46))
			if is_flex:
				var ftab := PanelContainer.new()
				ftab.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.09, 0.11, 0.96), ThemeFactory.C_BORDER_INPUT, 1, 2))
				ftab.position = Vector2(0, y_off - 24)
				ftab.size = Vector2(c_size.x, 24)
				var fl := ThemeFactory.make_label("FLEX", 14, Color.WHITE, false, true)
				fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ftab.add_child(fl)
				wrap.add_child(ftab)
			card.position.y = y_off
			wrap.add_child(card)
			var hit := Button.new(); hit.flat = true; hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hit.pressed.connect(func(): _open_swap_modal(slot_k))
			card.add_child(hit)
			v.add_child(wrap)
		row.add_child(v)
	_pitch_root.add_child(row)

func _open_swap_modal(slot_k: String) -> void:
	for c in _swap_modal.get_children(): c.queue_free()
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var h := HBoxContainer.new()
	h.add_child(ThemeFactory.make_label("SWAP %s" % slot_k, 20, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sp)
	var cur := GameStore.get_instance(GameStore.lineup_slots.get(slot_k, ""))
	var cur_ovr := 0
	if not cur.is_empty():
		var ct: Dictionary = GameStore.player_by_id.get(cur["templateId"], {})
		cur_ovr = int(ct.get("baseOvr", 0))
		var info_b := ThemeFactory.make_button("INSPECT STARTER", "primary", 12)
		info_b.pressed.connect(func(): _swap_modal.visible = false; _open_inspector(cur))
		h.add_child(info_b)
	var xb := ThemeFactory.make_button("CLOSE", "danger", 12)
	xb.pressed.connect(func(): _swap_modal.visible = false)
	h.add_child(xb)
	v.add_child(h)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12)
	sc.add_child(row)
	v.add_child(sc)

	var bench := GameStore.player_instances.filter(func(i):
		if i["status"] != "bench": return false
		var tpl = GameStore.player_by_id.get(i["templateId"], {})
		return GameStore.slot_accepts(slot_k, tpl.get("position", ""))
	)
	bench.sort_custom(func(a, b): return int(GameStore.player_by_id[a["templateId"]]["baseOvr"]) > int(GameStore.player_by_id[b["templateId"]]["baseOvr"]))

	if bench.is_empty():
		row.add_child(ThemeFactory.make_label("No eligible bench players. Open Packs in Store or buy in Auctions!", 14, ThemeFactory.C_MUTED))
	else:
		for cand in bench:
			var tpl: Dictionary = GameStore.player_by_id[cand["templateId"]]
			var delta := int(tpl["baseOvr"]) - cur_ovr
			var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 4)
			cv.add_child(ThemeFactory.make_player_card(tpl, -1, delta > 0, Vector2(102, 140)))
			var dl := ThemeFactory.make_label(("+" if delta >= 0 else "") + "%d OVR" % delta, 12, ThemeFactory.C_SUCCESS_TEXT if delta > 0 else ThemeFactory.C_DANGER_TEXT)
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cv.add_child(dl)
			var eq := ThemeFactory.make_button("EQUIP", "success" if delta > 0 else "primary", 12)
			eq.pressed.connect(func():
				GameStore.swap_lineup_slot(slot_k, cand["id"])
				_swap_modal.visible = false
				_refresh_lineup()
			)
			cv.add_child(eq)
			row.add_child(cv)

	_swap_modal.add_child(v)
	_swap_modal.visible = true

func _open_inspector(inst: Dictionary) -> void:
	for c in _inspect_modal.get_children(): c.queue_free()
	var tpl: Dictionary = GameStore.player_by_id.get(inst["templateId"], {})
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 18)
	h.add_child(ThemeFactory.make_player_card(tpl, -1, false, Vector2(146, 200)))

	var rv := VBoxContainer.new(); rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rv.add_theme_constant_override("separation", 8)
	rv.add_child(ThemeFactory.make_label("%s %s #%d" % [tpl["firstName"].to_upper(), tpl["lastName"].to_upper(), int(tpl["jerseyNumber"])], 22, Color.WHITE, true))
	rv.add_child(ThemeFactory.make_label("%s · %s · %s" % [tpl["programName"], tpl["era"], tpl["teamAbbr"]], 12, ThemeFactory.TIER_COLORS.get(tpl["tier"], Color.WHITE)))

	var sg := GridContainer.new(); sg.columns = 4; sg.add_theme_constant_override("h_separation", 8); sg.add_theme_constant_override("v_separation", 6)
	var st: Dictionary = tpl.get("stats", {})
	for k in ["SPD", "STR", "AGI", "ACC", "AWR", "CAT", "THP", "TAK"]:
		var sp := PanelContainer.new(); sp.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
		var sv := int(st.get(k, 60))
		sp.add_child(ThemeFactory.make_label("%s %d" % [k, sv], 12, ThemeFactory.C_SUCCESS_TEXT if sv >= 90 else Color.WHITE))
		sg.add_child(sp)
	rv.add_child(sg)

	var brow := HBoxContainer.new(); brow.add_theme_constant_override("separation", 8)
	if inst["status"] == "bench":
		var qb := ThemeFactory.make_button("QUICKSELL %d" % int(tpl["quicksellCoins"]), "danger", 13)
		qb.pressed.connect(func(): GameStore.quicksell_items([inst["id"]], []); _inspect_modal.visible = false; show_binder())
		brow.add_child(qb)
		if tpl.get("isAuctionable", true):
			var ab := ThemeFactory.make_button("SELL IN AUCTIONS", "primary", 13)
			ab.pressed.connect(func(): _inspect_modal.visible = false; route_requested.emit("AUCTIONS"))
			brow.add_child(ab)
	var cb := ThemeFactory.make_button("CLOSE", "metallic", 13)
	cb.pressed.connect(func(): _inspect_modal.visible = false)
	brow.add_child(cb)
	rv.add_child(brow)
	h.add_child(rv)
	_inspect_modal.add_child(h)
	_inspect_modal.visible = true

# --- S09 Binder / My Items ---
func _build_binder_ui() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	for tb in ["Players", "Collectibles"]:
		var b := ThemeFactory.make_button(tb, "primary" if _binder_tab == tb else "metallic", 13)
		b.pressed.connect(func(): _binder_tab = tb; _build_binder_ui())
		hb.add_child(b)
	var search := LineEdit.new()
	search.custom_minimum_size = Vector2(180, 32)
	search.placeholder_text = "Search player or team..."
	search.text = _binder_query
	search.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
	search.add_theme_color_override("font_color", Color.WHITE)
	search.text_submitted.connect(func(txt): _binder_query = txt; _build_binder_ui())
	hb.add_child(search)
	if not _selected_qs.is_empty():
		var qsb := ThemeFactory.make_button("QUICKSELL (%d)" % _selected_qs.size(), "danger", 13)
		qsb.pressed.connect(func(): GameStore.quicksell_items(_selected_qs, []); _selected_qs.clear(); _build_binder_ui())
		hb.add_child(qsb)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(sp)
	var sb := ThemeFactory.make_button("GO TO SETS", "metallic", 13)
	sb.pressed.connect(func(): route_requested.emit("SETS"))
	hb.add_child(sb)
	bar.add_child(hb)
	v.add_child(bar)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new(); grid.columns = 9 if _binder_tab == "Players" else 4
	grid.add_theme_constant_override("h_separation", 10); grid.add_theme_constant_override("v_separation", 10)
	var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 14); pad.add_theme_constant_override("margin_top", 12)
	pad.add_child(grid); sc.add_child(pad); v.add_child(sc)

	if _binder_tab == "Players":
		var list := GameStore.player_instances.filter(func(i):
			if i["status"] != "bench": return false
			var tpl: Dictionary = GameStore.player_by_id.get(i["templateId"], {})
			if not _binder_query.is_empty() and not (tpl["firstName"] + " " + tpl["lastName"] + " " + tpl["teamAbbr"]).to_lower().contains(_binder_query.to_lower()):
				return false
			return true
		)
		for inst in list:
			var tpl: Dictionary = GameStore.player_by_id[inst["templateId"]]
			var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 3)
			var card := ThemeFactory.make_player_card(tpl, -1, GameStore.is_upgrade_over_lineup(tpl), Vector2(106, 146))
			var hit := Button.new(); hit.flat = true; hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hit.pressed.connect(func(): _open_inspector(inst))
			card.add_child(hit)
			cv.add_child(card)
			var is_s: bool = (inst["id"] in _selected_qs)
			var qbtn := ThemeFactory.make_button("SELECTED" if is_s else "QS %d" % int(tpl["quicksellCoins"]), "danger" if is_s else "metallic", 10)
			qbtn.custom_minimum_size = Vector2(106, 26)
			qbtn.pressed.connect(func():
				if is_s: _selected_qs.erase(inst["id"])
				else: _selected_qs.append(inst["id"])
				_build_binder_ui()
			)
			cv.add_child(qbtn)
			grid.add_child(cv)
	else:
		for col in GameStore.collectibles:
			var qty := int(GameStore.collectibles_inv.get(col["id"], 0))
			var p := PanelContainer.new(); p.custom_minimum_size = Vector2(260, 108)
			p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.TIER_COLORS.get(col["tier"], ThemeFactory.C_BORDER), 1, 3))
			var cv := VBoxContainer.new()
			cv.add_child(ThemeFactory.make_label("%s  x%d" % [col["title"].to_upper(), qty], 14, ThemeFactory.TIER_COLORS.get(col["tier"], Color.WHITE), false, true))
			var dl := ThemeFactory.make_label(col["description"], 11, ThemeFactory.C_MUTED); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(dl)
			if qty > 0 and int(col["quicksellCoins"]) > 0:
				var qb := ThemeFactory.make_button("QS %d COINS" % int(col["quicksellCoins"]), "danger", 11)
				qb.pressed.connect(func(): GameStore.quicksell_items([], [col["id"]]); _build_binder_ui())
				cv.add_child(qb)
			p.add_child(cv); grid.add_child(p)

	_inspect_modal = PanelContainer.new(); _inspect_modal.visible = false
	_inspect_modal.set_anchors_preset(Control.PRESET_CENTER)
	_inspect_modal.offset_left = -310; _inspect_modal.offset_right = 310; _inspect_modal.offset_top = -155; _inspect_modal.offset_bottom = 155
	_inspect_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	add_child(_inspect_modal)
