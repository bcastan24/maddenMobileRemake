extends RefCounted

# Older catalog rows share THA across distances, CAT for catching and HTP for power.
const SOURCES := {
	"CTH":"CAT","POW":"HTP","TAS":"THA","TAM":"THA","TAD":"THA","TOR":"THA",
	"JKM":"AGI","SPM":"ELU","SFA":"STR","CAR":"AWR","BCV":"AWR","JMP":"AGI",
	"SPC":"CIT","PBK":"STR","RBK":"STR","IBL":"STR","BKS":"TAK","PMV":"STR",
	"FMV":"AGI","PUR":"SPD","PLR":"AWR","MCV":"ZCV","PRS":"STR","PMB":"AGI"
}
const KEYS := "SPD ACC AGI STR AWR CTH CIT SPC RTE JMP CAR TRK ELU BCV SPM JKM SFA PBK RBK IBL THP TAS TAM TAD TOR TAK POW BKS PUR PLR MCV ZCV PRS PMV FMV KPW KAC PMB"

# Blocking and block shedding, as an offset from the overall for each position:
# pass block, run block, impact block, block shedding, power moves, finesse moves.
const TRENCH := ["PBK","RBK","IBL","BKS","PMV","FMV"]
const TRENCH_BY_POSITION := {
	"OT":[2,-1,0,-46,-48,-50],"OG":[0,2,1,-44,-44,-52],"C":[1,1,-1,-45,-46,-52],
	"TE":[-16,-9,-7,-34,-42,-42],"FB":[-14,-6,0,-32,-40,-44],"HB":[-24,-30,-26,-44,-46,-42],"WR":[-36,-26,-25,-44,-50,-44],
	"DE":[-46,-44,-40,0,-1,2],"DT":[-42,-38,-36,1,2,-6],"OLB":[-44,-40,-32,-3,-7,0],"MLB":[-46,-40,-30,-1,-8,-10],
	"CB":[-52,-44,-40,-24,-34,-28],"S":[-50,-42,-34,-14,-26,-22],
}

# No two cards are alike: each leans a few points toward one skill and away from another,
# always the same way for the same card.
static func trench(position: String, overall: int, key: String) -> Dictionary:
	var offsets: Array = TRENCH_BY_POSITION.get(position,[-50,-50,-50,-50,-50,-50])
	var seed_ := absi(key.hash()) if key!="" else -1
	var lean := (seed_%9)-4 if seed_>=0 else 0
	var style := (seed_/9%9)-4 if seed_>=0 else 0
	var shifts := [lean,-lean,style,lean,style,-style]
	var result := {}
	for i in TRENCH.size(): result[TRENCH[i]] = clampi(overall+int(offsets[i])+shifts[i],20,99)
	return result

# ---------- One man blocking another ----------
# Both sides in rating points. A pass rusher leads with whichever move he is better at.
static func block_power(blocker: Dictionary, run: bool) -> float:
	var r: Dictionary = blocker.ratings
	return .65*r.RBK+.2*r.STR+.15*r.IBL if run else .75*r.PBK+.25*r.STR

static func shed_power(rusher: Dictionary, run: bool) -> float:
	var r: Dictionary = rusher.ratings
	if run: return .65*r.BKS+.2*r.STR+.15*r.PMV
	return .4*r.BKS+maxf(.45*r.PMV+.15*r.STR,.45*r.FMV+.15*r.AGI)

# Above zero the defender is the better man. One is the gap between a 50 and a 99.
static func duel(rusher: Dictionary, blocker: Dictionary, run: bool) -> float:
	return (shed_power(rusher,run)-block_power(blocker,run))/49.0

# How much well-timed work it takes to get off a block. Even ratings take one good move and
# every 13 points the blocker is better by takes another, up to four.
static func shed_need(edge: float) -> float:
	return clampf(1.0-edge*49.0/13.0,.35,4.0)

static func resolve(card: Dictionary, boosts: Array = []) -> Dictionary:
	var stats: Dictionary = card.get("stats",{})
	if card.has("position") and not stats.has("PBK"):
		stats = stats.merged(trench(card.position,int(card.get("baseOvr",75)),str(card.get("id",""))))
	var result := {}
	for key in KEYS.split(" "):
		result[key] = int(stats.get(key,stats.get(SOURCES.get(key,key),card.get("baseOvr",75))))
	for bonus in boosts:
		var key: String = {"CAT":"CTH","HTP":"POW"}.get(bonus.stat,bonus.stat)
		for stat in result:
			if stat == key or (key == "THA" and SOURCES.get(stat) == key):
				result[stat] = clampi(result[stat]+int(bonus.amt),0,99)
	return result

static func norm(value: float) -> float:
	return clampf((value-50.0)/49.0,0,1)

static func skill(player: Dictionary, key: String) -> float:
	return norm(player.ratings[key])

static func speed(p: Dictionary) -> float:
	return (6.2+3.1*skill(p,"SPD"))*(.94 if p.hasBall else 1.0)

# Shuffling around the pocket, ball up and ready to throw. PMB (pocket mobility) is a skill of
# its own: a statue with quick feet still slides well, and a sprinter has to run to use his speed.
static func pocket_speed(p: Dictionary) -> float:
	return 3.3+1.9*skill(p,"PMB")

static func steer(p: Dictionary, desired: Vector2, delta: float, route := false) -> Vector2:
	var v := Vector2(p.vx,p.vy)
	var agility := skill(p,"RTE" if route else "AGI")
	var accel := 9.0 + 9.5*skill(p,"ACC")
	if desired.length_squared() < .01: return v.move_toward(Vector2.ZERO,delta*accel*1.65)
	if v.length() < .2: return v.move_toward(desired,delta*accel)
	var turn := v.angle_to(desired)
	var rate := delta*(5.5+7.0*agility)
	if absf(turn) > PI/3 and not p.get("plant",false):
		v *= .55+.35*agility
		p.plant = true
	elif absf(turn) < .35:
		p.plant = false
	return v.normalized().rotated(clampf(turn,-rate,rate))*move_toward(v.length(),desired.length(),accel*delta)

# How much further away a man effectively is when he goes for a ball in the air.
static func reach(defender: Dictionary) -> float:
	return 1.7 if str(defender.get("role","")).begins_with("DL") else 1.0

static func catch_result(wr: Dictionary, defender: Dictionary, ball: Dictionary, roll: float) -> String:
	var at := Vector2(ball.tx,ball.ty)
	var reach := 1.15+(float(wr.get("height",1.8))-1.8)*.5+skill(wr,"JMP")*.35
	if at.distance_to(Vector2(wr.x,wr.y)) > reach: return "out"
	var offset := Vector2(defender.x-wr.x,defender.y-wr.y)*reach(defender)
	if offset.length() > 2.2:
		return "catch" if roll < .76+.23*skill(wr,"CTH") else "drop"
	var offense := .55*skill(wr,"CIT")+.25*skill(wr,"CTH")+.20*skill(wr,"SPC")
	if ball.lob: offense += .12*skill(wr,"JMP")
	var defense := .45*skill(defender,"ZCV" if defender.get("zone",false) else "MCV")+.30*skill(defender,"POW")+.25*skill(defender,"CTH")
	var margin := offense-defense*clampf(1-offset.length()/2.2,.15,1)
	var lane := (at-Vector2(ball.sx,ball.sy)).normalized()
	var can_pick := offset.dot(lane) <= .35 and absf(offset.cross(lane)) < 1.0
	if margin >= .15: return "catch" if roll < clampf(.84+margin*.14,.85,.95) else "drop"
	if margin >= -.10:
		if roll < .55: return "traffic"
		return "pick" if can_pick and roll >= .90 else "swat"
	if can_pick and roll < .15+.20*skill(defender,"CTH"): return "pick"
	return "drop" if roll > .75 else "swat"
