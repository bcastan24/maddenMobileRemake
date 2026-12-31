extends Control

signal route_requested(route_name: String)

var _unit: String = "offense"
var _subnav_row: HBoxContainer
var _pitch_root: VBoxContainer
var _boost_lbl: Label
var _swap_modal: PanelContainer
const Ratings = preload("res://scripts/gameplay/Ratings.gd")
var _inspect_modal: PanelContainer

# What matters most at the positions that fight in the trenches.
const KEY_STATS := {
	"OT":["PBK","RBK","IBL","STR","AWR","AGI","ACC","SPD"],"OG":["PBK","RBK","IBL","STR","AWR","AGI","ACC","SPD"],"C":["PBK","RBK","IBL","STR","AWR","AGI","ACC","SPD"],
	"DE":["BKS","PMV","FMV","STR","TAK","POW","ACC","SPD"],"DT":["BKS","PMV","FMV","STR","TAK","POW","ACC","SPD"],
	"OLB":["BKS","PMV","FMV","TAK","POW","ZCV","ACC","SPD"],"MLB":["BKS","PMV","TAK","POW","PLR","ZCV","ACC","SPD"],
	"TE":["CTH","RTE","PBK","RBK","IBL","STR","ACC","SPD"],"FB":["TRK","CTH","PBK","RBK","IBL","STR","ACC","SPD"],
}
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

	var safe := ThemeFactory.get_safe_margins(get_viewport_rect().size)
	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = safe["left"]; root_v.offset_right = -safe["right"]; root_v.offset_bottom = 0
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
		_add_slot_row([["CB1",0],["FS",0],["OLB1",34],["MLB1",34],["MLB_FLEX",34],["OLB2",34],["SS",0],["CB2",0]],Vector2(118,156))
		_add_slot_row([["NICKEL",22],["DE1",22],["DT1",22],["DT2",22],["DE2",22],["DIME",22]],Vector2(118,156))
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
		if specs.size() == 6 and slot_k in ["DE1","DIME"]:
			var space := Control.new()
			space.custom_minimum_size.x = 102
			row.add_child(space)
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
			var is_flex := slot_k in ["WR_TE_FLEX", "FB_FLEX", "NICKEL", "DIME", "DT2"]
			var card := ThemeFactory.make_player_card(tpl, eff, false, c_size)
			var wrap := Control.new()
			wrap.custom_minimum_size = Vector2(c_size.x, c_size.y + (88 if spread else 46))
			if is_flex:
				var ftab := PanelContainer.new()
				ftab.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color(0.08, 0.09, 0.11, 0.96), ThemeFactory.C_BORDER_INPUT, 1, 2))
				ftab.position = Vector2(0, y_off - 24)
				ftab.size = Vector2(c_size.x, 24)
				var fl := ThemeFactory.make_label({"DT2":"4 - 3","DIME":"DIME","NICKEL":"NICKEL"}.get(slot_k,"FLEX"), 14, Color.WHITE, false, true)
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

func _open_swap_modal(slot_k: String, chosen: Dictionary = {}) -> void:
	for c in _swap_modal.get_children(): c.queue_free()
	_swap_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_swap_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0d0a10"),ThemeFactory.C_BORDER,1,0))
	ThemeFactory.add_stadium(_swap_modal)
	var cur := GameStore.get_instance(GameStore.lineup_slots.get(slot_k, ""))
	if cur.is_empty(): return
	var starter: Dictionary = GameStore.player_by_id[cur["templateId"]]
	var bench := GameStore.player_instances.filter(func(inst):
		return inst["status"] == "bench" and GameStore.slot_accepts(slot_k, GameStore.player_by_id[inst["templateId"]]["position"]))
	bench.sort_custom(func(a,b): return GameStore.player_by_id[a["templateId"]]["baseOvr"] > GameStore.player_by_id[b["templateId"]]["baseOvr"])
	var select := func(inst): _open_swap_modal(slot_k,inst)
	var v := VBoxContainer.new()
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 58
	h.add_child(ThemeFactory.make_label("SWAP PLAYER    ·    "+slot_k,26,Color.WHITE,true))
	var info := ThemeFactory.make_label("Select a player from the bench to compare attributes.",17,ThemeFactory.C_MUTED)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(info)
	var inspect := ThemeFactory.make_button("VIEW ITEMS","metallic",16,ThemeFactory.C_ACCENT_TEXT)
	inspect.pressed.connect(func(): route_requested.emit("MY ITEMS"))
	h.add_child(inspect)
	var close := ThemeFactory.make_button("BACK","metallic",16)
	close.pressed.connect(func(): _swap_modal.hide())
	h.add_child(close)
	v.add_child(h)
	var stage := HBoxContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 15)
	var slot := ThemeFactory.bench_slot(bench,select,chosen)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stage.add_child(slot)
	stage.add_child(ThemeFactory.make_icon("swap",44))
	var card := ThemeFactory.make_player_card(starter,-1,false,Vector2(206,272))
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var detail := Button.new()
	detail.flat = true
	detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail.pressed.connect(func(): _open_inspector(cur))
	card.add_child(detail)
	stage.add_child(card)
	var attributes := VBoxContainer.new()
	attributes.alignment = BoxContainer.ALIGNMENT_CENTER
	attributes.custom_minimum_size.x = 455
	var head := ThemeFactory.make_label("PLAYER ATTRIBUTES",23,Color.WHITE,true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attributes.add_child(head)
	var stats: Dictionary = starter["stats"]
	var next: Dictionary = GameStore.player_by_id[chosen["templateId"]]["stats"] if not chosen.is_empty() else {}
	var names := {"SPD":"Speed","STR":"Strength","AGI":"Agility","ACC":"Acceleration","AWR":"Awareness","CAT":"Catching","CIT":"Catch in traffic","RTE":"Routes","THP":"Throw power","THA":"Accuracy","TAK":"Tackle","HTP":"Hit power","ELU":"Elusiveness","TRK":"Trucking","ZCV":"Zone coverage","MCV":"Man coverage","PBK":"Pass block","RBK":"Run block","IBL":"Impact block","BKS":"Block shedding","PMV":"Power moves","FMV":"Finesse moves"}
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation",1)
	# Only show a man the trench skills his position uses.
	var blocks: bool = starter.position in ["OT","OG","C","TE","FB","HB","WR"]
	var sheds: bool = starter.position in ["DE","DT","OLB","MLB","S","CB"]
	for key in names:
		if not stats.has(key): continue
		if key in ["PBK","RBK","IBL"] and not blocks or key in ["BKS","PMV","FMV"] and not sheds: continue
		var val := int(stats[key])
		var change := int(next.get(key,val)) - val
		var stripe := PanelContainer.new()
		stripe.custom_minimum_size.x = 220
		stripe.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#272329") if grid.get_child_count()%4<2 else Color("#121015"),Color.TRANSPARENT,0,0))
		var text := "%d   %s" % [val,names[key]]
		if change: text += "   %+d" % change
		stripe.add_child(ThemeFactory.make_label(text,14,Color.WHITE if not change else (ThemeFactory.C_SUCCESS_TEXT if change>0 else ThemeFactory.C_DANGER_TEXT)))
		grid.add_child(stripe)
	attributes.add_child(grid)
	var equip := ThemeFactory.make_button("SWAP PLAYER","success",17)
	equip.disabled = chosen.is_empty()
	equip.pressed.connect(func(): GameStore.swap_lineup_slot(slot_k,chosen["id"]))
	attributes.add_child(equip)
	stage.add_child(attributes)
	v.add_child(stage)
	v.add_child(ThemeFactory.bench_row(bench,select))
	_swap_modal.add_child(v)
	_swap_modal.show()

func _open_inspector(inst: Dictionary) -> void:
	for c in _inspect_modal.get_children(): c.queue_free()
	var tpl: Dictionary = GameStore.player_by_id.get(inst["templateId"], {})
	_inspect_modal.offset_left = -454
	_inspect_modal.offset_right = 454
	_inspect_modal.offset_top = -225
	_inspect_modal.offset_bottom = 225
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",22)
	var active: bool = inst.get("status")=="roster"
	var boosts: Array = GameStore.computed_ovr.boosts if active else []
	var raw := Ratings.resolve(tpl)
	var effective := Ratings.resolve(tpl,boosts)
	var slot = GameStore.lineup_slots.find_key(inst.id)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(302,406)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.pivot_offset = frame.custom_minimum_size*.5
	h.add_child(frame)
	var face := ThemeFactory.make_player_card(tpl,GameStore.computed_ovr.eff.get(slot,-1),false,frame.custom_minimum_size)
	frame.add_child(face)
	var back := PanelContainer.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#101922"),ThemeFactory.TIER_COLORS[tpl.tier],3,3))
	var list := VBoxContainer.new()
	list.add_child(ThemeFactory.make_label(tpl.lastName.to_upper()+"   /   "+tpl.position,24,Color.WHITE,true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for key in effective:
		var estimated: bool = not tpl.stats.has(key) and key not in ["POW","CTH"]
		var diff := int(effective[key])-int(raw[key])
		var line := ThemeFactory.make_label("%s%s  %d%s" % [key,"*" if estimated else "",effective[key]," %+d"%diff if diff else ""],15,ThemeFactory.C_SUCCESS_TEXT if diff>0 else (ThemeFactory.C_DANGER if diff<0 else Color.WHITE),true)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(line)
	list.add_child(grid)
	back.add_child(list)
	frame.add_child(back)
	back.hide()
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation",14)
	rv.add_child(ThemeFactory.make_label("%s %s   #%d" % [tpl.firstName.to_upper(),tpl.lastName.to_upper(),tpl.jerseyNumber],33,Color.WHITE,true))
	rv.add_child(ThemeFactory.make_label("%s   /   %s   /   %s" % [tpl.teamAbbr,tpl.programName.to_upper(),tpl.tier.to_upper()],21,ThemeFactory.TIER_COLORS[tpl.tier],true))
	var summary := GridContainer.new()
	summary.columns = 4
	for k in KEY_STATS.get(tpl.position,["SPD","ACC","AGI","STR","AWR","CTH","THP","TAK"]):
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(124,44)
		panel.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#0b1018"),ThemeFactory.C_BORDER,1,0))
		panel.add_child(ThemeFactory.make_label("%s    %d"%[k,effective[k]],19,ThemeFactory.C_SUCCESS_TEXT if effective[k]>raw[k] else Color.WHITE,true))
		summary.add_child(panel)
	rv.add_child(summary)
	var aura := "LINEUP BOOST    %+d %s" % [tpl.boostAmount,tpl.boostStat] if tpl.get("boostStat") else "NO LINEUP BOOST"
	rv.add_child(ThemeFactory.make_label(aura,18,ThemeFactory.C_SUCCESS_TEXT,true))
	rv.add_child(ThemeFactory.make_label("* Estimated from related ratings or base OVR",16,ThemeFactory.C_MUTED))
	var flip := ThemeFactory.make_button("FLIP CARD","primary",17)
	flip.name = "FlipCard"
	flip.pressed.connect(func():
		flip.disabled = true
		var anim := frame.create_tween()
		anim.tween_property(frame,"scale:x",0.0,.09)
		anim.tween_callback(func():
			face.visible = not face.visible
			back.visible = not face.visible)
		anim.tween_property(frame,"scale:x",1.0,.09)
		anim.tween_callback(func(): flip.disabled = false))
	rv.add_child(flip)
	var brow := HBoxContainer.new(); brow.add_theme_constant_override("separation", 8)
	if inst["status"] == "bench":
		var add := ThemeFactory.make_button("SETS","metallic",15)
		add.pressed.connect(func(): _inspect_modal.hide(); route_requested.emit("SETS"))
		brow.add_child(add)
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
	# Every tab, search and sale redraws this page, so take the old one down first.
	_clear()
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	for tb in ["Players", "Collectibles"]:
		var b := ThemeFactory.make_button(tb, "primary" if _binder_tab == tb else "metallic", 18)
		b.custom_minimum_size = Vector2(160,50)
		b.pressed.connect(func(): _binder_tab = tb; _build_binder_ui())
		hb.add_child(b)
	var search := LineEdit.new()
	search.custom_minimum_size = Vector2(250, 50)
	search.visible = _binder_tab == "Players"
	search.add_theme_font_size_override("font_size",17)
	search.placeholder_text = "Search player or team..."
	search.text = _binder_query
	search.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
	search.add_theme_color_override("font_color", Color.WHITE)
	search.text_submitted.connect(func(txt): _binder_query = txt; _build_binder_ui())
	hb.add_child(search)
	if not _selected_qs.is_empty():
		var qsb := ThemeFactory.make_button("QUICKSELL (%d)" % _selected_qs.size(), "danger", 18)
		qsb.pressed.connect(func(): GameStore.quicksell_items(_selected_qs, []); _selected_qs.clear(); _build_binder_ui())
		hb.add_child(qsb)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(sp)
	var sb := ThemeFactory.make_button("GO TO SETS", "metallic", 18)
	sb.custom_minimum_size = Vector2(150,50)
	sb.pressed.connect(func(): route_requested.emit("SETS"))
	hb.add_child(sb)
	bar.add_child(hb)
	v.add_child(bar)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new(); grid.columns = 9 if _binder_tab == "Players" else 3
	grid.add_theme_constant_override("h_separation", 10); grid.add_theme_constant_override("v_separation", 10)
	var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 14); pad.add_theme_constant_override("margin_right", 14); pad.add_theme_constant_override("margin_top", 12)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
			var p := PanelContainer.new(); p.custom_minimum_size = Vector2(380, 196)
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p.modulate.a = 1.0 if qty>0 else .5
			var row := HBoxContainer.new(); row.add_theme_constant_override("separation",12)
			var art := ThemeFactory.make_collectible_card(col,Vector2(132,176))
			art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(art)
			p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.TIER_COLORS.get(col["tier"], ThemeFactory.C_BORDER), 1, 3))
			var cv := VBoxContainer.new()
			cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var title := ThemeFactory.make_label(col["title"].to_upper(), 20, ThemeFactory.TIER_COLORS.get(col["tier"], Color.WHITE), true)
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(title)
			cv.add_child(ThemeFactory.make_label("OWNED  %d" % qty, 18, Color.WHITE, true))
			var dl := ThemeFactory.make_label(col["description"], 15, ThemeFactory.C_MUTED)
			dl.size_flags_vertical = Control.SIZE_EXPAND_FILL; dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(dl)
			if qty > 0 and int(col["quicksellCoins"]) > 0:
				var qb := ThemeFactory.make_button("SELL ONE   %d COINS" % int(col["quicksellCoins"]), "danger", 16)
				qb.custom_minimum_size.y = 44
				qb.pressed.connect(func(): GameStore.quicksell_items([], [col["id"]]); _build_binder_ui())
				cv.add_child(qb)
			row.add_child(cv); p.add_child(row); grid.add_child(p)

	_inspect_modal = PanelContainer.new(); _inspect_modal.visible = false
	_inspect_modal.set_anchors_preset(Control.PRESET_CENTER)
	_inspect_modal.offset_left = -310; _inspect_modal.offset_right = 310; _inspect_modal.offset_top = -155; _inspect_modal.offset_bottom = 155
	_inspect_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	add_child(_inspect_modal)
