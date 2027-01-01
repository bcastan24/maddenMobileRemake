extends Control

signal event_requested(id: String)
signal route_requested(route_name: String)

var _store_cat: String = "Featured"
var _set_cat: String = "Recommended"
var _ah_tab: String = "Browse"
var _filters := {}
var _search_panel: PanelContainer
var _draft := {}
var _sell_form := {}
var _detail_modal: PanelContainer
var _sell_modal: PanelContainer

var _clocks := []
var _last_time := 0

func busy() -> bool:
	return (is_instance_valid(_search_panel) and _search_panel.visible) or (is_instance_valid(_sell_modal) and _sell_modal.visible)

func _process(_delta: float) -> void:
	var now := int(Time.get_unix_time_from_system())
	if now==_last_time or not is_visible_in_tree(): return
	_last_time = now
	for pair in _clocks:
		if not is_instance_valid(pair[0]): continue
		var rem := maxi(0,int(pair[1])-now)
		pair[0].text = pair[2]+("%02d:%02d:%02d"%[int(rem/3600),int(rem/60)%60,rem%60] if rem>=3600 else "%02d:%02d"%[int(rem/60),rem%60])
		if pair[2]=="READY IN " and rem==0 and not _detail_modal.visible: call_deferred("show_sets")

func show_store() -> void:
	_clear(); _build_store()

func show_sets() -> void:
	_clear(); _build_sets()

func show_auctions() -> void:
	_clear(); _build_auctions()

func _clear() -> void:
	_clocks.clear()
	_last_time = 0
	for c in get_children(): c.queue_free()

# --- S11 STORE ---
func _build_store() -> void:
	ThemeFactory.add_stadium(self)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.add_theme_constant_override("separation", 8)
	add_child(v)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	for cat in ["Featured", "Player Packs", "Bundles", "Refills","Unopened"]:
		var b := ThemeFactory.section_tab(cat, _store_cat == cat)
		b.pressed.connect(func(): _store_cat = cat; show_store())
		hb.add_child(b)

	var gb := ThemeFactory.make_button("SEND A GIFT", "light", 13, ThemeFactory.C_ACCENT)
	gb.pressed.connect(func(): GameStore.toast_emitted.emit("Gift Sent", "Dispatched a Pro Pack greeting to your League!", false))
	hb.add_child(gb); bar.add_child(hb); v.add_child(bar)

	if _store_cat == "Refills":
		var card := PanelContainer.new(); card.custom_minimum_size = Vector2(380, 170)
		card.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE_RAISED, ThemeFactory.C_BORDER, 1, 4))
		var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 10)
		cv.add_child(ThemeFactory.make_label("STAMINA REFILL", 20, Color.WHITE, true))
		cv.add_child(ThemeFactory.make_label("Replenish Stamina to full (%d/%d) for Live Events & H2H." % [GameStore.profile["staminaMax"], GameStore.profile["staminaMax"]], 13, ThemeFactory.C_MUTED))
		var rb := ThemeFactory.make_button("REFILL FULL — 100 CASH", "success", 15)
		rb.pressed.connect(func(): GameStore.refill_stamina_cash())
		cv.add_child(rb); card.add_child(cv); v.add_child(card)
		return

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 16)
	var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 18); pad.add_theme_constant_override("margin_top", 16)
	pad.add_child(row); sc.add_child(pad); v.add_child(sc)

	if _store_cat=="Unopened":
		for sealed in GameStore.profile.get("unopened",[]):
			for pack in GameStore.packs:
				if sealed.pack!=pack.id: continue
				var open := ThemeFactory.make_button(pack.title.to_upper(),"metallic",20)
				open.custom_minimum_size = Vector2(248,330)
				open.icon = ThemeFactory.get_tex("res://assets/packs/"+pack.foil)
				open.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
				open.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				open.expand_icon = true
				open.pressed.connect(func(): _pack_preview(pack,false,sealed))
				row.add_child(open)
		if row.get_child_count()==0: row.add_child(ThemeFactory.make_label("NO UNOPENED PACKS",22,Color.WHITE,true))
		return
	GameStore._refresh_promo()
	for card in GameStore.players:
		if card.has("availableUntil") and GameStore.available(card):
			var offer := ThemeFactory.make_label("TOTW   /   "+card.lastName.to_upper(),18,ThemeFactory.C_ACCENT_TEXT,true)
			offer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_clocks.append([offer,card.availableUntil,"LIMITED    /    TOTW   "+card.lastName.to_upper()+"    /    "])
			v.add_child(offer)
			v.move_child(offer,1)
			break
	for p in GameStore.packs:
		if p["id"] == "pack_starter" or not GameStore.available(p): continue
		if _store_cat != "Featured" and p["category"] != _store_cat: continue

		var tile := PanelContainer.new(); tile.custom_minimum_size = Vector2(374, 490)
		tile.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0c090c"), ThemeFactory.C_BORDER, 2, 1))
		var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", 6)

		var top_r := HBoxContainer.new()
		var rib: String = p.get("ribbonTag", "")
		if not rib.is_empty():
			var rp := PanelContainer.new()
			rp.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_WARNING if rib == "#1 ITEM" else ThemeFactory.C_DANGER, Color.WHITE, 0, 2))
			rp.add_child(ThemeFactory.make_label(rib, 10, Color.BLACK if rib == "#1 ITEM" else Color.WHITE))
			top_r.add_child(rp)
		top_r.custom_minimum_size.y = 32
		tv.add_child(top_r)

		var foil := TextureRect.new()
		foil.texture = ThemeFactory.get_tex("res://assets/packs/" + p.get("foil", "pack_pro_foil.png"))
		foil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foil.custom_minimum_size = Vector2(0, 260)
		var promo := PanelContainer.new()
		var promo_bg := StyleBoxTexture.new()
		promo_bg.texture = ThemeFactory.get_tex("res://assets/ui/stadium_backdrop_bg.png")
		promo.add_theme_stylebox_override("panel", promo_bg)
		promo.add_child(foil)
		tv.add_child(promo)

		tv.add_child(ThemeFactory.make_label(p["title"].to_upper(), 25, Color.WHITE, true, true))
		var sub := ThemeFactory.make_label(p["subtitle"], 16, ThemeFactory.C_MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size = Vector2(0, 62)
		tv.add_child(sub)

		var brow := HBoxContainer.new(); brow.add_theme_constant_override("separation", 6)
		brow.alignment = BoxContainer.ALIGNMENT_CENTER
		var cc := int(p.get("costCoins", 0))
		if cc > 0:
			var ok_c := int(GameStore.profile["coins"]) >= cc
			var cb := ThemeFactory.make_price_button(cc,"coin", ThemeFactory.C_WARNING if ok_c else ThemeFactory.C_DANGER)
			cb.disabled = not ok_c
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.pressed.connect(func(): _pack_preview(p,false))
			brow.add_child(cb)
		var cm := int(p.get("costCash", 0))
		if cm > 0:
			var ok_m := int(GameStore.profile["cash"]) >= cm
			var mb := ThemeFactory.make_price_button(cm,"cash", ThemeFactory.C_SUCCESS if ok_m else ThemeFactory.C_DANGER)
			mb.disabled = not ok_m
			mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mb.pressed.connect(func(): _pack_preview(p,true))
			brow.add_child(mb)
		brow.custom_minimum_size.y = 52
		tv.add_child(brow)
		tile.add_child(tv); row.add_child(tile)

func _pack_preview(pack: Dictionary, cash: bool, sealed := {}) -> void:
	var overlay := PanelContainer.new()
	overlay.name = "PackPreview"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#060911f7")))
	add_child(overlay)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation",14)
	overlay.add_child(col)
	var header := ThemeFactory.make_label(pack.title.to_upper(),32,Color.WHITE,true)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(header)
	var foil := TextureRect.new()
	foil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foil.texture = ThemeFactory.get_tex("res://assets/packs/"+pack.foil)
	foil.custom_minimum_size.y = 305
	col.add_child(foil)
	var caption := ThemeFactory.make_label(pack.subtitle,18,ThemeFactory.C_MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(caption)
	var cost := ThemeFactory.make_label(("%d CASH" % pack.costCash if cash else "%d COINS" % pack.costCoins) if sealed.is_empty() else "PURCHASED",23,ThemeFactory.C_WARNING_TEXT,true)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cost)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(actions)
	var cancel := ThemeFactory.make_button("BACK","metallic",18)
	cancel.pressed.connect(overlay.queue_free)
	var later := ThemeFactory.make_button("BUY & OPEN LATER","metallic",18)
	later.visible = sealed.is_empty()
	later.pressed.connect(func():
		if GameStore.purchase_pack(pack.id,cash)!="": GameStore.toast_emitted.emit("Saved","Find this pack under Unopened.",false))
	var buy := ThemeFactory.make_button("BUY & OPEN" if sealed.is_empty() else "OPEN PACK","primary",18)
	buy.name = "OpenPack"
	if not sealed.is_empty() and sealed.unlocksAt>Time.get_unix_time_from_system():
		buy.disabled = true
		buy.text = "OPENS "+Time.get_date_string_from_unix_time(sealed.unlocksAt)
	buy.pressed.connect(func():
		for child in actions.get_children(): child.disabled = true
		foil.pivot_offset = foil.size*.5
		var rip := foil.create_tween()
		rip.tween_property(foil,"scale",Vector2(1.12,1.12),.12)
		rip.tween_property(foil,"modulate",Color(3,3,3,0),.12)
		rip.tween_callback(func():
			var pulled := GameStore.open_pack(pack.id,cash) if sealed.is_empty() else GameStore.open_sealed(sealed.id)
			if not pulled.is_empty(): GameStore.pack_reveal_ready.emit(pack.title,pulled)
			elif is_instance_valid(overlay): overlay.queue_free()))
	for action in [cancel,later,buy]:
		action.custom_minimum_size = Vector2(222,54)
		actions.add_child(action)

# --- S10 / S10b SETS HUB & 2x5 DETAIL MODAL ---
func _build_sets() -> void:
	ThemeFactory.add_stadium(self)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.add_theme_constant_override("separation", 8)
	add_child(v)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	for cat in ["Recommended","Players","Upgrades","Team Sets","Live Events","Wheel","Leagues","Seasonal"]:
		var b := ThemeFactory.section_tab(cat, _set_cat == cat)
		b.pressed.connect(func(): _set_cat = cat; show_sets())
		hb.add_child(b)
	bar.add_child(hb); v.add_child(bar)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := HBoxContainer.new(); grid.add_theme_constant_override("separation", 12)
	var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 16); pad.add_theme_constant_override("margin_top", 12)
	pad.add_child(grid); sc.add_child(pad); v.add_child(sc)

	for s in GameStore.sets:
		if _set_cat=="Recommended" and s.category=="Team Sets" and s.reqTeam!=GameStore.profile.favoriteTeam: continue
		if _set_cat != "Recommended" and s["category"] != _set_cat: continue
		var prog: Dictionary = GameStore.set_progress.get(s["id"], {"slots": {}, "done": 0})
		var filled: int = prog["slots"].size()
		var tot := int(s["reqCount"])
		var tile := PanelContainer.new(); tile.custom_minimum_size = Vector2(340, 470)
		tile.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0c090c"), ThemeFactory.C_SUCCESS_TEXT if filled == tot else ThemeFactory.C_BORDER, 2, 3))
		var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", 6)
		var reward: Dictionary = GameStore.player_by_id.get(s.get("rewardPlayerId", ""), {})
		if reward.is_empty():
			var art := TextureRect.new()
			art.texture = ThemeFactory.get_tex("res://assets/packs/pack_pro_foil.png")
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.custom_minimum_size.y = 242
			tv.add_child(art)
		else:
			var preview := ThemeFactory.make_player_card(reward, -1, false, Vector2(182, 242))
			preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tv.add_child(preview)
		tv.add_child(ThemeFactory.make_label(s["title"].to_upper(), 23, Color.WHITE, true))
		var dl := ThemeFactory.make_label(s["description"], 16, ThemeFactory.C_MUTED); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tv.add_child(dl)
		tv.add_child(ThemeFactory.make_label("PROGRESS      %d / %d" % [filled, tot], 17, ThemeFactory.C_WARNING_TEXT, true))
		var open_b := ThemeFactory.make_button("OPEN SET TRAY", "success" if filled == tot else "primary", 20)
		open_b.custom_minimum_size.y = 60
		var progress := ProgressBar.new()
		progress.show_percentage = false
		progress.custom_minimum_size.y = 8
		progress.max_value = tot
		progress.value = filled
		tv.add_child(progress)
		if GameStore.set_locked(s):
			open_b.text = "COMPLETED" if not s.isRepeatable and prog.done>0 else "UNAVAILABLE"
			tile.modulate = Color(.7,.76,.8)
			open_b.disabled = filled==0
			if prog.get("readyAt",0)>Time.get_unix_time_from_system(): _clocks.append([open_b,prog.readyAt,"READY IN "])
		elif filled==tot: open_b.text = "READY TO CLAIM"
		elif s.has("expiresAt"): _clocks.append([open_b,s.expiresAt,"ENDS IN "])
		open_b.pressed.connect(func(): _open_set_detail(s))
		tv.add_child(open_b)
		tile.add_child(tv); grid.add_child(tile)

	_detail_modal = PanelContainer.new(); _detail_modal.visible = false
	_detail_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#08090b")))
	add_child(_detail_modal)

func _open_set_detail(s_def: Dictionary) -> void:
	for c in _detail_modal.get_children():
		_detail_modal.remove_child(c)
		c.queue_free()
	var stage := Control.new()
	_detail_modal.add_child(stage)
	ThemeFactory.add_stadium(stage)
	var prog: Dictionary = GameStore.set_progress.get(s_def["id"], {"slots": {}, "done": 0})
	var filled: int = prog["slots"].size()
	var tot := int(s_def["reqCount"])

	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 20
	v.offset_right = -20
	stage.add_child(v)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	hdr.custom_minimum_size.y = 72
	var page := GameStore.sets.find(s_def)
	var prev := ThemeFactory.make_button("PREVIOUS","metallic",21)
	prev.pressed.connect(func(): _open_set_detail(GameStore.sets[wrapi(page-1,0,GameStore.sets.size())]))
	hdr.add_child(prev)
	var nxt := ThemeFactory.make_button("NEXT","metallic",21)
	nxt.pressed.connect(func(): _open_set_detail(GameStore.sets[(page+1)%GameStore.sets.size()]))
	hdr.add_child(ThemeFactory.make_label("%s (%d/%d)" % [s_def["title"].to_upper(), filled, tot], 24, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var ab := ThemeFactory.make_button("AUTO ADD", "primary", 21)
	ab.pressed.connect(func(): GameStore.auto_add_set(s_def); _open_set_detail(s_def))
	var cb := ThemeFactory.make_button("CLAIM", "success", 21)
	ab.disabled = GameStore.set_locked(s_def) or filled==tot
	cb.disabled = filled<tot or GameStore.set_locked(s_def)
	cb.pressed.connect(func(): GameStore.claim_set(s_def); _detail_modal.visible = false; show_sets())
	var xb := ThemeFactory.make_button("X", "danger", 28)
	xb.pressed.connect(func(): _detail_modal.visible = false; show_sets())
	hdr.add_child(ab); hdr.add_child(cb); hdr.add_child(nxt); hdr.add_child(xb)
	for b in [prev,ab,cb,nxt]: b.custom_minimum_size = Vector2(138,66)
	xb.custom_minimum_size = Vector2(84,66)
	xb.name = "CloseSet"
	v.add_child(hdr)

	var mid := HBoxContainer.new(); mid.add_theme_constant_override("separation", 16)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var slot_grid := GridContainer.new()
	slot_grid.columns = 5
	slot_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var collectible: bool = s_def["reqKind"] == "collectible"
	var cid: String = s_def.get("reqId","")
	# As big as the rows allow: one row of five fills the page, two still clear the bench.
	var rows := ceili(tot/5.0)
	var tall := minf(216,(405.0-4*(rows-1))/rows)
	var dims := Vector2(roundf(tall*.742),roundf(tall))
	var empty := -1
	for idx in range(1,tot+1):
		var item: Dictionary = prog["slots"].get(str(idx),{})
		var slot := Control.new()
		slot.custom_minimum_size = dims
		slot_grid.add_child(slot)
		if item.is_empty():
			if empty == -1: empty = idx
			if collectible:
				var ghost := ThemeFactory.make_collectible_card(GameStore.collectible_by_id[cid],dims)
				ghost.modulate = Color(1,1,1,.35)
				slot.add_child(ghost)
		else:
			slot.add_child(_set_card(collectible,item["id"],dims))
		var hit := Button.new()
		hit.flat = true
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if item.is_empty() and not collectible:
			hit.text = str(s_def["reqTier"]).to_upper()
			hit.add_theme_font_override("font",ThemeFactory.font_display)
			hit.add_theme_font_size_override("font_size",22)
			slot.add_child(_empty_frame())
		if item.is_empty(): slot.add_child(_earn_caption(s_def,idx,dims))
		hit.pressed.connect(func():
			if item.is_empty():
				_open_earn_popup(s_def,idx)
				return
			GameStore.unslot_set(s_def,idx)
			_open_set_detail(s_def)
		)
		hit.set_drag_forwarding(Callable(),
			func(_pos,data): return item.is_empty() and data is Dictionary and data.get("set") == s_def["id"],
			func(_pos,data):
				GameStore.slot_set_item(s_def,idx,data["player"])
				_open_set_detail(s_def)
		)
		slot.add_child(hit)
	mid.add_child(slot_grid)
	mid.add_child(ThemeFactory.make_label(">>",32,Color.WHITE,true))
	var reward: Control
	if not s_def.get("rewardPlayerId","").is_empty():
		reward = ThemeFactory.make_player_card(GameStore.player_by_id[s_def["rewardPlayerId"]],-1,false,Vector2(220,294))
	elif not s_def.get("rewardCollectibleId","").is_empty():
		reward = _set_card(true,s_def["rewardCollectibleId"],Vector2(220,294))
	if reward:
		reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mid.add_child(reward)
	v.add_child(mid)
	var ids := []
	if collectible:
		for i in range(mini(tot,int(GameStore.collectibles_inv.get(cid,0)))): ids.append(cid)
	else:
		for inst in GameStore.eligible_players(s_def): ids.append(inst.id)
	v.add_child(ThemeFactory.make_label("TAP AN EMPTY SLOT TO SEE HOW TO EARN ITS ITEM" if ids.is_empty() else "BENCH     TAP OR DRAG AN ITEM INTO AN AVAILABLE SLOT",18,Color.WHITE,true))
	var tray := ScrollContainer.new()
	tray.custom_minimum_size.y = 155
	var cards := HBoxContainer.new()
	tray.add_child(cards)
	v.add_child(tray)
	for id in ids:
		var player: String = "" if collectible else id
		var tile := Control.new()
		tile.custom_minimum_size = Vector2(96,128)
		tile.add_child(_set_card(collectible,id,tile.custom_minimum_size))
		var hit := Button.new()
		hit.flat = true
		hit.disabled = empty == -1
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.pressed.connect(func():
			GameStore.slot_set_item(s_def,empty,player)
			_open_set_detail(s_def)
		)
		hit.set_drag_forwarding(func(pos: Vector2):
			if not ThemeFactory.lifts_card(hit,pos): return null
			hit.set_drag_preview(_set_card(collectible,id,Vector2(96,128)))
			return {"set":s_def["id"],"player":player}
		,Callable(),Callable())
		tile.add_child(hit)
		cards.add_child(tile)
	_detail_modal.visible = true

# --- S13-S15 AUCTION HOUSE ---
func _build_auctions() -> void:
	ThemeFactory.add_stadium(self)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.add_theme_constant_override("separation", 8)
	add_child(v)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	for tb in ["Browse", "My Auctions", "My Bids"]:
		var b := ThemeFactory.section_tab(tb, _ah_tab == tb)
		b.pressed.connect(func(): _ah_tab = tb; show_auctions())
		hb.add_child(b)
	var search := ThemeFactory.make_button("SEARCH" if _filters.is_empty() else "EDIT SEARCH", "metallic", 17, ThemeFactory.C_ACCENT_TEXT)
	search.pressed.connect(_open_search)
	hb.add_child(search)
	var sell_b := ThemeFactory.make_button("SELL PLAYER", "success", 13)
	sell_b.pressed.connect(func(): _open_sell_modal())
	var ref_b := ThemeFactory.make_button("REFRESH", "metallic", 13)
	_clocks.append([ref_b,GameStore.profile.get("nextMarket",0),"REFRESH "])
	ref_b.pressed.connect(func(): GameStore.refresh_auction_market())
	hb.add_child(sell_b); hb.add_child(ref_b); bar.add_child(hb); v.add_child(bar)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14)
	var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 16); pad.add_theme_constant_override("margin_top", 14)
	pad.add_child(row); sc.add_child(pad); v.add_child(sc)

	var now_s := int(Time.get_unix_time_from_system())
	for lot in GameStore.auction_listings:
		if lot.claimed: continue
		if _ah_tab == "My Auctions" and lot["seller"] != "local": continue
		if _ah_tab == "My Bids" and lot["highestBidder"] != "local" and not lot.get("outbid",false): continue
		if _ah_tab == "Browse" and lot["status"] != "active": continue
		var tpl: Dictionary = GameStore.player_by_id.get(lot["templateId"], {})
		if tpl.is_empty(): continue
		if _ah_tab=="Browse" and not _matches_lot(tpl,lot): continue
		var p := PanelContainer.new(); p.custom_minimum_size = Vector2(260, 526)
		p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0e0b0f"), ThemeFactory.C_SUCCESS_TEXT if lot["status"] == "sold" else ThemeFactory.C_BORDER, 2, 3))
		var cv := VBoxContainer.new(); cv.alignment = BoxContainer.ALIGNMENT_CENTER; cv.add_theme_constant_override("separation", 6)
		var rem := maxi(0, int(lot["expiresAt"]) - now_s)
		var item := ThemeFactory.make_player_card(tpl, -1, GameStore.is_upgrade_over_lineup(tpl), Vector2(232, 306))
		item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(item)
		var clock := ThemeFactory.make_label("ITEM SOLD" if lot["status"] == "sold" else "%02d : %02d : %02d" % [int(rem/3600), int(rem/60)%60, rem%60], 23, ThemeFactory.C_SUCCESS_TEXT, true)
		clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if lot.get("outbid",false):
			clock.text = "OUTBID  /  REFUNDED"
			clock.add_theme_color_override("font_color",Color("#ff6058"))
		elif lot.status=="active": _clocks.append([clock,lot.expiresAt,"LEADING   " if lot.highestBidder=="local" else ""])
		elif lot.status=="expired": clock.text = "EXPIRED"
		cv.add_child(clock)
		var nxt_bid := maxi(int(lot["startPrice"]), int(lot["currentBid"]) + 250)
		for pair in [["Start Price", lot["startPrice"]], ["Current Bid", lot["currentBid"]], ["Buy Now", lot["buyNowPrice"]]]:
			var price := HBoxContainer.new()
			var label := ThemeFactory.make_label(pair[0], 15, Color.WHITE)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			price.add_child(label)
			price.add_child(ThemeFactory.make_label("%d" % pair[1], 19, ThemeFactory.C_WARNING_TEXT, true))
			cv.add_child(price)
		if lot["status"] == "active" and lot["seller"] != "local":
			var br := HBoxContainer.new(); br.add_theme_constant_override("separation", 6)
			var bb := ThemeFactory.make_button("BID %d" % nxt_bid, "metallic", 14, ThemeFactory.C_ACCENT_TEXT); bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bb.disabled = nxt_bid>=lot.buyNowPrice or lot.highestBidder=="local"
			bb.pressed.connect(func(): GameStore.bid_auction(lot["id"], nxt_bid); show_auctions())
			var bn := ThemeFactory.make_button("BUY", "metallic", 14, ThemeFactory.C_SUCCESS_TEXT); bn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bn.pressed.connect(func(): GameStore.buy_now_auction(lot["id"]); show_auctions())
			br.add_child(bb); br.add_child(bn); cv.add_child(br)
		elif lot.status!="active" and (lot.seller=="local" or lot.highestBidder=="local"):
			var action := "CLAIM PLAYER"
			if lot.seller=="local" and lot.status=="sold":
				action = "CLAIM %d  /  10%% TAX" % floori(lot.currentBid*.9)
			var claim := ThemeFactory.make_button(action,"success",16)
			claim.pressed.connect(func(): GameStore.claim_auction(lot.id))
			cv.add_child(claim)
		p.add_child(cv); row.add_child(p)

	if row.get_child_count() == 0:
		row.add_child(ThemeFactory.make_label("No auctions match this selection.",24,Color.WHITE,true))
	_sell_modal = PanelContainer.new()
	_sell_modal.hide()
	_sell_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sell_modal.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color.BLACK,ThemeFactory.C_BORDER,1,0))
	add_child(_sell_modal)

func _matches_lot(tpl: Dictionary, lot: Dictionary) -> bool:
	var full := "%s %s" % [tpl["firstName"], tpl["lastName"]]
	var query := str(_filters.get("name","")).strip_edges().to_lower()
	if not query.is_empty() and not full.to_lower().contains(query): return false
	if not _filters.get("positions",[]).is_empty() and tpl["position"] not in _filters["positions"]: return false
	for key in ["teamAbbr","tier","programName"]:
		if _filters.get(key,"") != "" and tpl[key] != _filters[key]: return false
	for bounds in [["ovr",tpl["baseOvr"]],["price",lot["buyNowPrice"]],["bid",maxi(int(lot.get("startPrice",0)),int(lot.get("currentBid",0)))]]:
		for side in ["low","high"]:
			var x := str(_filters.get(bounds[0]+side,""))
			if x.is_empty(): continue
			if side == "low" and int(bounds[1]) < int(x): return false
			if side == "high" and int(bounds[1]) > int(x): return false
	return true

func _open_search() -> void:
	_draft = _filters.duplicate(true)
	_search_panel = PanelContainer.new()
	_search_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_search_panel.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color(0,0,0,.68),Color.TRANSPARENT,0,0))
	add_child(_search_panel)
	_search_page(false)

func _search_page(positions: bool) -> void:
	for child in _search_panel.get_children(): child.queue_free()
	var modal := PanelContainer.new()
	modal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	modal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	modal.custom_minimum_size = Vector2(782,564)
	modal.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#eeeaf0"),Color.BLACK,4,0))
	_search_panel.add_child(modal)
	var v := VBoxContainer.new()
	modal.add_child(v)
	var header := HBoxContainer.new()
	var title := ThemeFactory.make_label("SELECT POSITIONS" if positions else "SEARCH",34,ThemeFactory.C_ON_MODAL,true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := ThemeFactory.make_button("X","light",20)
	close.pressed.connect(func(): _search_panel.queue_free())
	header.add_child(close)
	v.add_child(header)
	var body := PanelContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#0c0a0d"),Color.BLACK,2,0))
	v.add_child(body)
	var picked: Array = _draft.get("positions",[]).duplicate()
	var issue := ThemeFactory.make_label("",14,ThemeFactory.C_DANGER)
	if positions:
		var sections := GridContainer.new()
		sections.columns = 2
		sections.add_theme_constant_override("h_separation",34)
		body.add_child(sections)
		for section in [["OFFENSE",["WR","OT","OG","C","TE","QB","HB","FB"]],["DEFENSE",["CB","S","OLB","MLB","DE","DT"]],["SPECIAL TEAMS",["K","KR","P","PR"]]]:
			var block := VBoxContainer.new()
			var all := ThemeFactory.make_button(section[0],"metallic",17)
			var buttons := GridContainer.new()
			buttons.columns = 4
			block.add_child(all)
			block.add_child(buttons)
			sections.add_child(block)
			for pos in section[1]:
				var b := ThemeFactory.make_button(pos,"metallic",17)
				b.toggle_mode = true
				b.custom_minimum_size = Vector2(82,62)
				b.add_theme_stylebox_override("pressed",ThemeFactory.make_flat(Color("#21537b"),Color.WHITE,2,0))
				b.button_pressed = picked.has(pos)
				b.toggled.connect(func(active):
					if active: picked.append(pos)
					else: picked.erase(pos))
				buttons.add_child(b)
			all.pressed.connect(func():
				var enabled: bool = not section[1].all(func(pos): return picked.has(pos))
				for child in buttons.get_children(): child.button_pressed = enabled)
	else:
		var rows := VBoxContainer.new()
		body.add_child(rows)
		for spec in [["Player Name","name"],["OVR Rating","ovrlow","ovrhigh"],["Buy Now Price","pricelow","pricehigh"],["Bid Price","bidlow","bidhigh"],["Program","programName"],["Team","teamAbbr"],["Type","tier"],["Position","positions"]]:
			var row := HBoxContainer.new()
			row.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var label := ThemeFactory.make_label(spec[0],20,Color.WHITE)
			label.custom_minimum_size.x = 214
			row.add_child(label)
			rows.add_child(row)
			for key in spec.slice(1):
				var control: Control
				if key == "positions":
					var edit := ThemeFactory.make_button("EDIT    ·    "+("ANY" if picked.is_empty() else "%d SELECTED" % picked.size()),"metallic",16,ThemeFactory.C_ACCENT_TEXT)
					edit.pressed.connect(func(): _search_page(true))
					control = edit
				elif key in ["tier","teamAbbr","programName"]:
					var options := OptionButton.new()
					var values: Array = ThemeFactory.TIER_COLORS.keys() if key == "tier" else GameStore.team_by_abbr.keys()
					if key=="programName":
						values = []
						for card in GameStore.players:
							if card.programName not in values: values.append(card.programName)
						values.sort()
					values.push_front("")
					for value in values: options.add_item("Any" if value == "" else value.to_upper())
					options.selected = values.find(_draft.get(key,""))
					options.item_selected.connect(func(index): _draft[key] = values[index])
					control = options
				else:
					var field := LineEdit.new()
					field.text = _draft.get(key,"")
					field.placeholder_text = "Enter a name" if key == "name" else ("Min" if key.ends_with("low") else "Max")
					field.text_changed.connect(func(txt): _draft[key] = txt.strip_edges())
					control = field
				control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				control.custom_minimum_size.y = 46
				row.add_child(control)
			var clear := ThemeFactory.make_button("RESET","metallic",14,ThemeFactory.C_DANGER_TEXT)
			clear.pressed.connect(func():
				for key in spec.slice(1): _draft.erase(key)
				_search_page(false))
			row.add_child(clear)
	v.add_child(issue)
	var footer := HBoxContainer.new()
	v.add_child(footer)
	var reset := ThemeFactory.make_button("RESET" if positions else "RESET ALL","light",18)
	reset.pressed.connect(func():
		if positions: _draft.erase("positions")
		else: _draft.clear()
		_search_page(positions))
	var apply := ThemeFactory.make_button("SAVE" if positions else "SEARCH","light",18,ThemeFactory.C_ACCENT_TEXT)
	apply.pressed.connect(func():
		if positions:
			_draft["positions"] = picked
			_search_page(false)
			return
		for key in ["ovr","price","bid"]:
			var lo := str(_draft.get(key+"low",""))
			var hi := str(_draft.get(key+"high",""))
			for val in [lo,hi]:
				if not val.is_empty() and (not val.is_valid_int() or int(val)<0 or (key=="ovr" and int(val)>99)):
					issue.text = "Enter a valid rating or price."
					return
			if not hi.is_empty() and int(hi)<int(lo):
				issue.text = "Maximum must be at least the minimum."
				return
		_filters = _draft.duplicate(true)
		show_auctions())
	for btn in [reset,apply]:
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 54
		footer.add_child(btn)

func _open_sell_modal(chosen: Dictionary = {}) -> void:
	if not _sell_modal.visible: _sell_form = {"bid":"", "buy":"", "hours":4}
	for c in _sell_modal.get_children(): c.queue_free()
	ThemeFactory.add_stadium(_sell_modal)
	var items := GameStore.player_instances.filter(func(inst): return inst["status"]=="bench" and GameStore.player_by_id[inst["templateId"]].get("isAuctionable",true))
	var choose := func(inst): _open_sell_modal(inst)
	var v := VBoxContainer.new()
	var h := HBoxContainer.new()
	h.add_child(ThemeFactory.make_label("SELL ITEMS",28,Color.WHITE,true))
	var fee := ThemeFactory.make_label("AUCTION FEE     10% of the winning bid",17,Color.WHITE)
	fee.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fee.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(fee)
	var close := ThemeFactory.make_button("BACK","metallic",17)
	close.pressed.connect(func(): _sell_modal.hide())
	h.add_child(close)
	v.add_child(h)
	var stage := HBoxContainer.new()
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_constant_override("separation",40)
	var slot := ThemeFactory.bench_slot(items,choose,chosen)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stage.add_child(slot)
	var form := GridContainer.new()
	form.columns = 2
	form.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	form.add_theme_constant_override("v_separation",14)
	form.add_theme_constant_override("h_separation",16)
	for label in ["STARTING BID","BUY NOW PRICE"]: form.add_child(ThemeFactory.make_label(label,24,Color.WHITE,true))
	for key in ["bid","buy"]:
		var field := LineEdit.new()
		field.custom_minimum_size = Vector2(270,56)
		field.placeholder_text = "0"
		field.text = _sell_form[key]
		field.text_changed.connect(func(txt): _sell_form[key]=txt.strip_edges())
		form.add_child(field)
	var hours := OptionButton.new()
	for n in [4,8,12,24]: hours.add_item("%d HOURS" % n,n)
	hours.selected = hours.get_item_index(_sell_form["hours"])
	hours.item_selected.connect(func(idx): _sell_form["hours"]=hours.get_item_id(idx))
	form.add_child(hours)
	var reset := ThemeFactory.make_button("RESET ALL","metallic",17)
	reset.pressed.connect(func(): _sell_modal.hide(); _open_sell_modal())
	form.add_child(reset)
	var note := ThemeFactory.make_label("Select a player." if chosen.is_empty() else "Minimum bid   100",16,ThemeFactory.C_WARNING_TEXT)
	form.add_child(note)
	var post := ThemeFactory.make_button("POST AUCTION","metallic",18,ThemeFactory.C_ACCENT_TEXT)
	post.disabled = chosen.is_empty()
	post.custom_minimum_size.y = 64
	post.pressed.connect(func():
		if not _sell_form["bid"].is_valid_int() or not _sell_form["buy"].is_valid_int() or not GameStore.post_auction(chosen["id"],int(_sell_form["bid"]),int(_sell_form["buy"]),_sell_form["hours"]):
			note.text = "Minimum bid 100. Buy Now > bid.")
	form.add_child(post)
	stage.add_child(form)
	v.add_child(stage)
	v.add_child(ThemeFactory.make_label("%d ITEMS" % items.size(),18,Color.WHITE,true))
	v.add_child(ThemeFactory.bench_row(items,choose))
	_sell_modal.add_child(v)
	_sell_modal.show()

func _empty_frame() -> Panel:
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel",ThemeFactory.make_flat(Color("#0c0b0fcc"),Color("#5a5560"),1,0))
	return frame

# [headline, detail, where to go] for one slot of a set.
func _earn_text(s_def: Dictionary, idx: int) -> Array:
	var route := GameStore.earn_route(s_def,idx)
	if route.is_empty():
		var names := GameStore.players.filter(func(p): return p.tier==s_def.reqTier and (s_def.get("reqTeam","")=="" or p.teamAbbr==s_def.reqTeam)).map(func(p): return "%s %s (%s)" % [p.firstName,p.lastName,p.position])
		return ["Find a %s %s player" % [s_def.get("reqTeam",""),str(s_def.reqTier).capitalize()],"Pull one from packs or win one at auction. These count: %s." % ", ".join(names),"AUCTIONS"]
	if route[0]=="event":
		var ev: Dictionary = GameStore.live_events.filter(func(e): return e.id==route[1])[0]
		var need := " Unlocks at level %d." % ev.minLevel if GameStore.profile.level<ev.minLevel else ""
		return ["Win the live event %s" % ev.title,"%s%s%s" % [ev.description,need,"" if ev.rewardCollectibleId.begins_with("col_") else " Every win earns another one."],"LIVE EVENTS"]
	if route[0]=="set": return ["Complete the League Trophy Exchange","Trade four Gold Trophies in that set and it pays out one Elite Trophy. You can repeat it.","SET"]
	if route[0]=="tourney": return ["Finish an LvL Tournament","Join a league, spin a League vs League tournament and play all of its drives.","LEAGUES"]
	var goal := int(route[1])
	if route[0]=="packs": return ["Open %d packs" % goal,"Any pack counts, including free ones from events.","STORE"]
	var bits: PackedStringArray = route[0].split("_")
	var where: Array = {"season":["Season mode","SEASON"],"h2h":["Head to Head drives","HEAD TO HEAD"],"event":["live events","LIVE EVENTS"],"any":["any mode","LIVE EVENTS"]}[bits[0]]
	if bits[1]=="win":
		var what: String = {"season":"Season game","h2h":"Head to Head match","event":"live event"}[bits[0]]
		return ["Win %d %s%s" % [goal,what,"" if goal==1 else ("es" if bits[0]=="h2h" else "s")],"Your total carries over from game to game.",where[1]]
	var act: String = {"td":"Score %d touchdowns","rush":"Rush for %d yards","pass":"Throw for %d yards","fg":"Make %d field goals"}[bits[1]] % goal
	return ["%s in %s" % [act,where[0]],"Your total carries over from game to game.",where[1]]

func _earn_caption(s_def: Dictionary, idx: int, dims: Vector2) -> Control:
	var state := GameStore.milestone(s_def,idx)
	var words := "HOW TO EARN"
	if not state.is_empty(): words = "EARNED" if state.paid else "%d / %d %s" % [state.done,state.goal,{"td":"TDS","rush":"YDS","pass":"YDS","win":"WINS","fg":"FGS","packs":"PACKS"}[GameStore.earn_route(s_def,idx)[0].get_slice("_",GameStore.earn_route(s_def,idx)[0].count("_"))]]
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := ThemeFactory.make_flat(Color("#0b0d12e6"),ThemeFactory.C_ACCENT_TEXT,1,2)
	sb.set_content_margin_all(2)
	box.add_theme_stylebox_override("panel",sb)
	box.position = Vector2(8,6)
	box.custom_minimum_size.x = dims.x-16
	var lbl := ThemeFactory.make_label(words,16,Color.WHITE,true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lbl)
	return box

func _open_earn_popup(s_def: Dictionary, idx: int) -> void:
	var text := _earn_text(s_def,idx)
	var route := GameStore.earn_route(s_def,idx)
	var state := GameStore.milestone(s_def,idx)
	var collectible: bool = s_def.reqKind=="collectible"
	var shade := ColorRect.new()
	shade.name = "EarnPopup"
	shade.color = Color(0,0,0,.72)
	_detail_modal.get_child(0).add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: shade.queue_free())
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760,0)
	var sb := ThemeFactory.make_flat(Color("#121318"),ThemeFactory.C_ACCENT_TEXT,2,3)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel",sb)
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",24)
	panel.add_child(row)
	if collectible:
		var art := ThemeFactory.make_collectible_card(GameStore.collectible_by_id[s_def.reqId],Vector2(172,230))
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(art)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",10)
	row.add_child(v)
	v.add_child(ThemeFactory.make_label("HOW TO EARN THIS ITEM",17,ThemeFactory.C_ACCENT_TEXT,true))
	for entry in [[text[0].to_upper(),31,Color.WHITE,true],[text[1],17,ThemeFactory.C_MUTED,false]]:
		var lbl := ThemeFactory.make_label(entry[0],entry[1],entry[2],entry[3])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(lbl)
	if not state.is_empty():
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 14
		bar.max_value = state.goal
		bar.value = state.goal if state.paid else state.done
		bar.add_theme_stylebox_override("background",ThemeFactory.make_flat(Color("#2a2d35"),Color("#4b4d55"),1,2))
		bar.add_theme_stylebox_override("fill",ThemeFactory.make_flat(Color("#7fce41"),Color("#7fce41"),0,2))
		v.add_child(bar)
		v.add_child(ThemeFactory.make_label("EARNED ALREADY" if state.paid else "%d OF %d" % [state.done,state.goal],20,ThemeFactory.C_SUCCESS_TEXT if state.paid else ThemeFactory.C_WARNING_TEXT,true))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	v.add_child(actions)
	var owned: bool = GameStore.collectibles_inv.get(s_def.get("reqId",""),0)>0 if collectible else not GameStore.eligible_players(s_def).is_empty()
	if owned and not GameStore.set_locked(s_def):
		var add := ThemeFactory.make_button("ADD ONE I OWN","success",18)
		add.pressed.connect(func():
			GameStore.slot_set_item(s_def,idx)
			_open_set_detail(s_def))
		actions.add_child(add)
	var go := ThemeFactory.make_button("OPEN THAT SET" if text[2]=="SET" else "GO TO "+text[2],"primary",18)
	go.name = "GoButton"
	go.pressed.connect(func():
		if text[2]=="SET":
			_open_set_detail(GameStore.sets.filter(func(s): return s.id==route[1])[0])
			return
		_detail_modal.hide()
		if route.size()==2 and route[0]=="event": event_requested.emit(route[1])
		else: route_requested.emit(text[2]))
	actions.add_child(go)
	var close := ThemeFactory.make_button("CLOSE","metallic",18)
	close.pressed.connect(shade.queue_free)
	actions.add_child(close)
	for b in actions.get_children():
		b.custom_minimum_size = Vector2(0,66)
		b.add_theme_font_size_override("font_size",21)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _set_card(collectible: bool, id: String, dims: Vector2) -> Control:
	if collectible:
		return ThemeFactory.make_collectible_card(GameStore.collectible_by_id[id],dims)
	var inst := GameStore.get_instance(id)
	return ThemeFactory.make_player_card(GameStore.player_by_id[inst["templateId"]],-1,false,dims)
