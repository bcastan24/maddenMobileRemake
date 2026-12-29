extends Control

signal route_requested(route_name: String)

var _store_cat: String = "Featured"
var _set_cat: String = "Recommended"
var _ah_tab: String = "Browse"
var _ah_query: String = ""
var _detail_modal: PanelContainer
var _sell_modal: PanelContainer

func show_store() -> void:
	_clear(); _build_store()

func show_sets() -> void:
	_clear(); _build_sets()

func show_auctions() -> void:
	_clear(); _build_auctions()

func _clear() -> void:
	for c in get_children(): c.queue_free()

# --- S11 STORE ---
func _build_store() -> void:
	ThemeFactory.add_stadium(self)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.add_theme_constant_override("separation", 8)
	add_child(v)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	for cat in ["Featured", "Player Packs", "Bundles", "Refills"]:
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

	for p in GameStore.packs:
		if p["id"] == "pack_starter": continue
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
			var cb := ThemeFactory.make_button("%d COINS" % cc, "metallic", 12, ThemeFactory.C_WARNING if ok_c else ThemeFactory.C_DANGER)
			cb.disabled = not ok_c
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.pressed.connect(func():
				var pulled := GameStore.open_pack(p["id"], false)
				if not pulled.is_empty(): GameStore.pack_reveal_ready.emit(p["title"], pulled)
			)
			brow.add_child(cb)
		var cm := int(p.get("costCash", 0))
		if cm > 0:
			var ok_m := int(GameStore.profile["cash"]) >= cm
			var mb := ThemeFactory.make_button("%d CASH" % cm, "metallic", 12, ThemeFactory.C_SUCCESS if ok_m else ThemeFactory.C_DANGER)
			mb.disabled = not ok_m
			mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mb.pressed.connect(func():
				var pulled := GameStore.open_pack(p["id"], true)
				if not pulled.is_empty(): GameStore.pack_reveal_ready.emit(p["title"], pulled)
			)
			brow.add_child(mb)
		brow.custom_minimum_size.y = 52
		tv.add_child(brow)
		tile.add_child(tv); row.add_child(tile)

# --- S10 / S10b SETS HUB & 2x5 DETAIL MODAL ---
func _build_sets() -> void:
	ThemeFactory.add_stadium(self)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.add_theme_constant_override("separation", 8)
	add_child(v)

	var bar := PanelContainer.new(); bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 1, 0))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	for cat in ["Recommended", "Events", "Upgrades", "Players", "Seasonal"]:
		var b := ThemeFactory.section_tab(cat, _set_cat == cat)
		b.pressed.connect(func(): _set_cat = cat; show_sets())
		hb.add_child(b)
	bar.add_child(hb); v.add_child(bar)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := HBoxContainer.new(); grid.add_theme_constant_override("separation", 12)
	var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 16); pad.add_theme_constant_override("margin_top", 12)
	pad.add_child(grid); sc.add_child(pad); v.add_child(sc)

	for s in GameStore.sets:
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
		var open_b := ThemeFactory.make_button("OPEN SET TRAY", "success" if filled == tot else "primary", 13)
		open_b.pressed.connect(func(): _open_set_detail(s))
		tv.add_child(open_b)
		tile.add_child(tv); grid.add_child(tile)

	_detail_modal = PanelContainer.new(); _detail_modal.visible = false
	_detail_modal.set_anchors_preset(Control.PRESET_CENTER)
	_detail_modal.offset_left = -512; _detail_modal.offset_right = 512; _detail_modal.offset_top = -242; _detail_modal.offset_bottom = 242
	_detail_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	add_child(_detail_modal)

func _open_set_detail(s_def: Dictionary) -> void:
	for c in _detail_modal.get_children(): c.queue_free()
	var prog: Dictionary = GameStore.set_progress.get(s_def["id"], {"slots": {}, "done": 0})
	var filled: int = prog["slots"].size()
	var tot := int(s_def["reqCount"])

	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var hdr := HBoxContainer.new(); hdr.add_theme_constant_override("separation", 8)
	hdr.add_child(ThemeFactory.make_label("%s (%d/%d)" % [s_def["title"].to_upper(), filled, tot], 20, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
	var ab := ThemeFactory.make_button("AUTO ADD", "primary", 13)
	ab.pressed.connect(func(): GameStore.auto_add_set(s_def); _open_set_detail(s_def))
	var cb := ThemeFactory.make_button("CLAIM", "success", 13)
	cb.disabled = (filled < tot)
	cb.pressed.connect(func(): GameStore.claim_set(s_def); _detail_modal.visible = false; show_sets())
	var xb := ThemeFactory.make_button("X", "danger", 13)
	xb.pressed.connect(func(): _detail_modal.visible = false; show_sets())
	hdr.add_child(ab); hdr.add_child(cb); hdr.add_child(xb)
	v.add_child(hdr)

	var mid := HBoxContainer.new(); mid.add_theme_constant_override("separation", 16)
	var slot_grid := GridContainer.new(); slot_grid.columns = 5; slot_grid.add_theme_constant_override("h_separation", 8); slot_grid.add_theme_constant_override("v_separation", 8)
	slot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for idx in range(1, tot + 1):
		var is_f: bool = prog["slots"].has(str(idx))
		var sb := ThemeFactory.make_button("FILLED #%d" % idx if is_f else "+ SLOT #%d" % idx, "success" if is_f else "metallic", 12)
		sb.custom_minimum_size = Vector2(130, 106)
		sb.pressed.connect(func():
			if is_f: GameStore.unslot_set(s_def, idx)
			else: GameStore.slot_set_item(s_def, idx)
			_open_set_detail(s_def)
		)
		slot_grid.add_child(sb)
	var tray := ScrollContainer.new()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tray.custom_minimum_size.y = 336
	tray.add_child(slot_grid)
	mid.add_child(tray)

	if not s_def.get("rewardPlayerId", "").is_empty():
		var rtpl = GameStore.player_by_id.get(s_def["rewardPlayerId"], {})
		if not rtpl.is_empty():
			mid.add_child(ThemeFactory.make_player_card(rtpl, -1, false, Vector2(230, 306)))
	v.add_child(mid)
	_detail_modal.add_child(v)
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
	var sq := LineEdit.new(); sq.custom_minimum_size = Vector2(180, 32); sq.placeholder_text = "Filter name..."
	sq.text = _ah_query
	sq.add_theme_stylebox_override("normal", ThemeFactory.make_flat(ThemeFactory.C_BG, ThemeFactory.C_BORDER, 1, 2))
	sq.add_theme_color_override("font_color", Color.WHITE)
	sq.text_submitted.connect(func(txt): _ah_query = txt; show_auctions())
	hb.add_child(sq)

	var sell_b := ThemeFactory.make_button("SELL PLAYER", "success", 13)
	sell_b.pressed.connect(func(): _open_sell_modal())
	var ref_b := ThemeFactory.make_button("REFRESH", "metallic", 13)
	ref_b.pressed.connect(func(): GameStore.refresh_auction_market(); show_auctions())
	hb.add_child(sell_b); hb.add_child(ref_b); bar.add_child(hb); v.add_child(bar)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14)
	var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 16); pad.add_theme_constant_override("margin_top", 14)
	pad.add_child(row); sc.add_child(pad); v.add_child(sc)

	var now_s := int(Time.get_unix_time_from_system())
	for lot in GameStore.auction_listings:
		if _ah_tab == "My Auctions" and lot["seller"] != "local": continue
		if _ah_tab == "My Bids" and lot["highestBidder"] != "local": continue
		if _ah_tab == "Browse" and lot["status"] != "active": continue
		var tpl: Dictionary = GameStore.player_by_id.get(lot["templateId"], {})
		if tpl.is_empty(): continue
		if not _ah_query.is_empty() and not (tpl["firstName"] + " " + tpl["lastName"]).to_lower().contains(_ah_query.to_lower()): continue

		var p := PanelContainer.new(); p.custom_minimum_size = Vector2(260, 526)
		p.add_theme_stylebox_override("panel", ThemeFactory.make_flat(Color("#0e0b0f"), ThemeFactory.C_SUCCESS_TEXT if lot["status"] == "sold" else ThemeFactory.C_BORDER, 2, 3))
		var cv := VBoxContainer.new(); cv.alignment = BoxContainer.ALIGNMENT_CENTER; cv.add_theme_constant_override("separation", 6)
		var rem := maxi(0, int(lot["expiresAt"]) - now_s)
		var item := ThemeFactory.make_player_card(tpl, -1, GameStore.is_upgrade_over_lineup(tpl), Vector2(232, 306))
		item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(item)
		var clock := ThemeFactory.make_label("ITEM SOLD" if lot["status"] == "sold" else "%02d : %02d : %02d" % [int(rem/3600), int(rem/60)%60, rem%60], 23, ThemeFactory.C_SUCCESS_TEXT, true)
		clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
			bb.pressed.connect(func(): GameStore.bid_auction(lot["id"], nxt_bid); show_auctions())
			var bn := ThemeFactory.make_button("BUY", "metallic", 14, ThemeFactory.C_SUCCESS_TEXT); bn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bn.pressed.connect(func(): GameStore.buy_now_auction(lot["id"]); show_auctions())
			br.add_child(bb); br.add_child(bn); cv.add_child(br)
		p.add_child(cv); row.add_child(p)

	_sell_modal = PanelContainer.new(); _sell_modal.visible = false
	_sell_modal.set_anchors_preset(Control.PRESET_CENTER)
	_sell_modal.offset_left = -330; _sell_modal.offset_right = 330; _sell_modal.offset_top = -150; _sell_modal.offset_bottom = 150
	_sell_modal.add_theme_stylebox_override("panel", ThemeFactory.make_flat(ThemeFactory.C_SURFACE, ThemeFactory.C_BORDER, 2, 4))
	add_child(_sell_modal)

func _open_sell_modal() -> void:
	for c in _sell_modal.get_children(): c.queue_free()
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var h := HBoxContainer.new()
	h.add_child(ThemeFactory.make_label("SELL BENCH PLAYER (10% TAX)", 18, Color.WHITE, true))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sp)
	var xb := ThemeFactory.make_button("CLOSE", "danger", 12); xb.pressed.connect(func(): _sell_modal.visible = false)
	h.add_child(xb); v.add_child(h)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10)
	sc.add_child(row); v.add_child(sc)
	var picked := {"id": ""}
	var cards_ref := []
	for inst in GameStore.player_instances:
		if inst["status"] != "bench": continue
		var tpl: Dictionary = GameStore.player_by_id[inst["templateId"]]
		if not tpl.get("isAuctionable", true): continue
		var card := ThemeFactory.make_player_card(tpl, -1, false, Vector2(98, 134))
		var hit := Button.new(); hit.flat = true; hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.pressed.connect(func(): picked["id"] = inst["id"]; for cr in cards_ref: cr.modulate = Color.WHITE; card.modulate = Color(1.2, 1.2, 0.8))
		card.add_child(hit); row.add_child(card); cards_ref.append(card)

	var form := HBoxContainer.new(); form.add_theme_constant_override("separation", 8)
	var s_in := LineEdit.new(); s_in.text = "2000"; s_in.custom_minimum_size = Vector2(90, 32)
	var b_in := LineEdit.new(); b_in.text = "4500"; b_in.custom_minimum_size = Vector2(90, 32)
	var pb := ThemeFactory.make_button("POST AUCTION (4H)", "success", 13)
	pb.pressed.connect(func():
		if not picked["id"].is_empty() and GameStore.post_auction(picked["id"], int(s_in.text), int(b_in.text), 4):
			_sell_modal.visible = false; show_auctions()
	)
	form.add_child(ThemeFactory.make_label("START:", 12)); form.add_child(s_in)
	form.add_child(ThemeFactory.make_label("BIN:", 12)); form.add_child(b_in)
	form.add_child(pb); v.add_child(form)
	_sell_modal.add_child(v); _sell_modal.visible = true
