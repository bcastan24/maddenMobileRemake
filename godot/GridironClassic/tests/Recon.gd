extends Node

const Ratings = preload("res://scripts/gameplay/Ratings.gd")

func _ready() -> void:
	if "--verify-shots" not in OS.get_cmdline_user_args():
		get_tree().quit(1)
		return
	seed(2016)
	var profile := GameStore.profile
	var now := int(Time.get_unix_time_from_system())
	profile.stamina = 10
	profile.staminaUpdatedAt = now-610
	GameStore._refresh_stamina_clock()
	assert(profile.stamina==12 and profile.staminaUpdatedAt==now-10)
	profile.coins = 5000000
	var receipt := GameStore.purchase_pack("pack_pro",false)
	assert(receipt!="" and profile.coins==4992500)
	assert(GameStore.open_sealed(receipt).size()==6)
	assert(GameStore.open_sealed(receipt).is_empty() and profile.coins==4992500)
	var gift := GameStore.seal_pack("pack_pro",now+300)
	assert(GameStore.open_sealed(gift).is_empty())
	assert(not GameStore.available({"availableUntil":now-1}))
	print("Verified stamina accrual, timed eligibility and one-use pack receipts")
	var lot: Dictionary = GameStore.auction_listings[0]
	var balance: int = profile.coins
	var price: int = lot.startPrice+1
	GameStore.bid_auction(lot.id,price)
	assert(profile.coins==balance-price)
	GameStore._outbid(lot)
	GameStore._outbid(lot)
	assert(profile.coins==balance)
	lot.buyNowPrice = price+2000
	GameStore.bid_auction(lot.id,price+500)
	GameStore.buy_now_auction(lot.id)
	assert(profile.coins==balance-lot.buyNowPrice)
	assert(not GameStore.get_instance("won_"+lot.id).is_empty())
	var sale := GameStore.get_instance("won_"+lot.id)
	assert(GameStore.post_auction(sale.id,1000,3000,4))
	var listing: Dictionary = GameStore.auction_listings[0]
	listing.expiresAt = now-1
	listing.currentBid = 1501
	listing.highestBidder = "bot"
	GameStore.refresh_auction_market()
	balance = profile.coins
	GameStore.claim_auction(listing.id)
	GameStore.claim_auction(listing.id)
	assert(profile.coins==balance+1350 and sale.status=="sold")
	print("Verified outbid refund, bid credit, tax and single claim")
	var exchange: Dictionary = GameStore.sets.filter(func(s): return s.id=="set_gold_upgrade")[0]
	for card in GameStore.players:
		if card.tier=="silver": GameStore.player_instances.append({"id":card.id,"templateId":card.id,"status":"bench"})
	var low := GameStore.eligible_players(exchange)
	low[0].status = "roster"
	GameStore.auto_add_set(exchange)
	assert(GameStore.set_progress[exchange.id].slots["1"].id==low[1].id)
	assert(low[0].status=="roster" and low[1].status=="setLocked")
	assert(GameStore.quicksell_items([low[1].id],[])==0)
	GameStore.unslot_set(exchange,1)
	assert(low[1].status=="bench")
	GameStore.collectibles_inv.trophy_bronze = 5
	var count := int(GameStore.collectibles_inv.get("trophy_silver",0))
	GameStore.auto_add_set(GameStore.sets[0])
	GameStore.claim_set(GameStore.sets[0])
	assert(GameStore.collectibles_inv.trophy_silver==count+1)
	var wheel: Dictionary = GameStore.sets.filter(func(s): return s.id=="wheel_pro")[0]
	GameStore.collectibles_inv.trophy_silver = 3
	GameStore.auto_add_set(wheel)
	GameStore.claim_set(wheel)
	assert(GameStore.set_locked(wheel))
	print("Verified bench order, escrow, trophy reward and cooldown")
	var wr := {"x":0,"y":10,"hasBall":false,"ratings":Ratings.resolve({"baseOvr":99})}
	var db := {"x":0,"y":9.7,"ratings":Ratings.resolve({"baseOvr":99})}
	var ball := {"tx":0,"ty":10,"sx":0,"sy":0,"lob":false}
	assert(is_equal_approx(Ratings.speed(wr),9.3))
	assert(Ratings.catch_result(wr,db,ball,.96)=="pick")
	db.y = 13
	assert(Ratings.catch_result(wr,db,ball,.96)=="catch")
	wr.x = 4
	assert(Ratings.catch_result(wr,db,ball,.01)=="out")
	print("Verified speed, interception positioning, clean catch and reach")
	var field = load("res://scripts/gameplay/FootballField3D.gd").new()
	field.configure_match({"kind":"season","startDefense":true})
	field.down = 4
	field.ytg = 6
	field.ball_yardline = 27
	assert(field._fourth_down()=="punt")
	field.ball_yardline = 80
	assert(field._fourth_down()=="kick")
	field.quarter = 4
	field.clock_sec = 20
	field.cpu_score = 7
	field.user_score = 14
	assert(field._fourth_down()=="play")
	field.free()
	var match_data := GameStore.start_h2h_match("Local","DAL",85)
	profile.fans = 9999900
	for i in range(3): GameStore.complete_h2h_drive(match_data.id,7)
	assert(match_data.status=="completed" and profile.history.size()==3)
	assert(GameStore.collectibles_inv.col_h2h_master==1)
	GameStore.complete_h2h_drive(match_data.id,7)
	assert(profile.history.size()==3)
	print("Verified fourth-down decisions, three drives, history and promotion")
	# Run real formations on both sides of the ball without screen capture or a save.
	var game = load("res://scenes/Gameplay3D.tscn").instantiate()
	game.configure_match({"kind":"season","startDefense":true})
	add_child(game)
	game.set_physics_process(false)
	for defense in ["def_43_cover2","def_43_cover3","def_nickel_c4","def_43_blitz","def_dime_man"]:
		game.is_defense_turn = true
		game.quarter = 4
		game.clock_sec = 38
		game.cpu_score = 0
		game.user_score = 7
		game.down = 1
		game.ball_yardline = 35
		var call: Dictionary = GameStore.plays.filter(func(play): return play.id==defense)[0]
		game.select_play(call)
		assert(game.phase=="huddleBreak")
		for frame in range(52): game._physics_process(1.0/60)
		game.snap_ball()
		assert(game.phase=="liveQB")
		for frame in range(240):
			game._physics_process(1.0/60)
			if game.phase in ["playOver","gameEnded"]: break
		assert(game._read_index>0 and game.phase!="liveQB")
		await get_tree().process_frame
	print("Verified hurry-up quarterback decisions against five defensive calls")
	game.queue_free()
	await get_tree().process_frame
	get_tree().quit()
