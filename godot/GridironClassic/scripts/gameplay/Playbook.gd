extends RefCounted

# Where everybody lines up and what each coverage does. Plays themselves live in
# data/seed_catalog.json, written by tools/build_playbook.py.

# [yards right of the ball, yards from the line]. Negative is left and backward.
const BASE := {"WR1":[-15,-.5],"WR2":[15,-.5],"TE":[6.5,-.8],"FB":[1.8,-4.4],"HB":[-1.6,-6.6],"QB":[0,-1.8]}
const FORMATIONS := {
	"I Form Pro": {"FB":[1.2,-4.4],"HB":[0,-6.5]},
	"Strong I": {"FB":[2.2,-4.4],"HB":[0,-6.5]},
	"Weak I": {"FB":[-2.2,-4.4],"HB":[0,-6.5]},
	"Goal Line Heavy": {"WR1":[-6.4,-.8],"WR2":[9.0,-.8],"FB":[1.2,-4.2],"HB":[0,-6.2]},
	"Singleback Ace": {"FB":[-6.5,-.8],"HB":[0,-6.4]},
	"Singleback Doubles": {"FB":[-9.5,-1.0],"HB":[0,-6.4]},
	"Singleback Bunch": {"WR1":[-14,-.5],"WR2":[11,-1.5],"TE":[9,-.6],"FB":[7,-1.5],"HB":[0,-6.4]},
	"Pistol": {"FB":[-2.6,-3.4],"HB":[0,-7.0],"QB":[0,-4.2]},
	"Shotgun Doubles": {"FB":[-9.5,-1.0],"HB":[-2.1,-4.9],"QB":[0,-4.6]},
	"Shotgun Spread": {"FB":[-9.5,-1.0],"TE":[8.5,-1.0],"HB":[2.1,-4.9],"QB":[0,-4.6]},
	"Shotgun Trips": {"WR2":[16,-.5],"TE":[11.5,-1.0],"FB":[7.5,-1.0],"HB":[-2.1,-4.9],"QB":[0,-4.6]},
	"Shotgun Bunch": {"WR1":[-14,-.5],"WR2":[12,-1.5],"TE":[10,-.6],"FB":[8,-1.5],"HB":[-2.1,-4.9],"QB":[0,-4.6]},
	"Shotgun Empty": {"WR1":[-16.5,-.5],"WR2":[16.5,-.5],"HB":[-9.5,-1.0],"FB":[11.5,-1.0],"QB":[0,-4.8]},
}

const FRONT := {"DL1":[-3.5,1],"DL2":[-1,1],"DL3":[1.5,1],"DL4":[4,1],"LB1":[-4.5,4.5],"LB2":[0,4.8],"LB3":[4.5,4.5],"CB1":[-15,4],"CB2":[15,4],"S1":[-7,12],"S2":[7,12]}
const FRONTS := {
	"4-3 Over": {},
	"4-3 Under": {"DL1":[-4,1],"DL2":[-1.5,1],"DL3":[1,1],"DL4":[3.5,1],"LB3":[5.8,1.5]},
	"4-3 Stack": {"LB1":[-3.6,5],"LB2":[0,5],"LB3":[3.6,5]},
	"4-6 Bear": {"DL1":[-3.6,1],"DL2":[-1.2,1],"DL3":[1.2,1],"DL4":[3.6,1],"LB1":[-5.5,1.4],"LB3":[5.5,1.4],"LB2":[-1.6,4.6],"S2":[3.4,7.0],"S1":[0,13]},
	"3-4 Odd": {"DL1":[-3.2,1],"DL2":[0,1],"DL3":[3.2,1],"DL4":[5.9,1.3],"LB1":[-5.9,1.5],"LB2":[-1.8,4.8],"LB3":[1.8,4.8]},
	"3-4 Bear": {"DL1":[-2.1,1],"DL2":[0,1],"DL3":[2.1,1],"DL4":[5.0,1.2],"LB1":[-5.0,1.3],"LB2":[-1.7,4.4],"LB3":[1.7,4.4],"S2":[6,8]},
	"Nickel 4-2-5": {"DL1":[-4.4,1],"DL2":[-1.3,1],"DL3":[1.3,1],"DL4":[4.4,1],"LB1":[-2.2,4.8],"LB2":[2.2,4.8],"LB3":[8,4.5]},
	"Nickel 2-4-5": {"DL1":[-5.4,1.3],"DL2":[-1.4,1],"DL3":[1.4,1],"DL4":[5.4,1.3],"LB1":[-1.9,4.6],"LB2":[1.9,4.6],"LB3":[8,4.5]},
	"Nickel 3-3-5": {"DL1":[-3,1],"DL2":[0,1],"DL3":[3,1],"DL4":[5.8,1.4],"LB1":[-3.2,4.6],"LB2":[.8,4.8],"LB3":[8,4.5]},
	"Dime 4-1-6": {"DL1":[-4.6,1],"DL2":[-1.4,1],"DL3":[1.4,1],"DL4":[4.6,1],"LB1":[-7.5,5],"LB2":[0,4.8],"LB3":[8,5],"S1":[-7,14],"S2":[7,14]},
	"Dime 3-2-6": {"DL1":[-3.2,1],"DL2":[0,1],"DL3":[3.2,1],"DL4":[5.8,1.4],"LB1":[-7.5,5],"LB2":[-.8,4.8],"LB3":[8,5],"S1":[-7,14],"S2":[7,14]},
	"Goal Line": {"DL1":[-3.2,1],"DL2":[-1,1],"DL3":[1.2,1],"DL4":[3.4,1],"LB1":[-5.2,1.5],"LB2":[0,3.4],"LB3":[5.2,1.5],"CB1":[-15,2.5],"CB2":[15,2.5],"S1":[-4,6],"S2":[4,6]},
}

# Who fills each spot: what he is called and the lineup slot he comes from. The four DL roles
# are always the men who rush by default, so in a three-man front the fourth is a standing
# outside linebacker, and extra defensive backs come in for linebackers.
const MEN := {"DL1":["LE","DE1"],"DL2":["DT","DT1"],"DL3":["DT","DT2"],"DL4":["RE","DE2"],"LB1":["LOLB","OLB1"],"LB2":["MLB","MLB1"],"LB3":["ROLB","OLB2"],"CB1":["CB","CB1"],"CB2":["CB","CB2"],"S1":["FS","FS"],"S2":["SS","SS"]}
const THREE_DOWN := {"DL2":["NT","DT1"],"DL3":["RE","DE2"],"DL4":["ROLB","OLB2"],"LB3":["ILB","MLB_FLEX"]}
const PACKAGES := {
	"3-4 Odd": THREE_DOWN,
	"3-4 Bear": THREE_DOWN,
	"Nickel 4-2-5": {"LB1":["LOLB","OLB1"],"LB3":["NB","NICKEL"]},
	"Nickel 2-4-5": {"DL1":["LOLB","OLB1"],"DL4":["ROLB","OLB2"],"LB1":["ILB","MLB_FLEX"],"LB3":["NB","NICKEL"]},
	"Nickel 3-3-5": {"DL2":["NT","DT1"],"DL3":["RE","DE2"],"DL4":["ROLB","OLB2"],"LB3":["NB","NICKEL"]},
	"Dime 4-1-6": {"LB1":["DB","DIME"],"LB3":["NB","NICKEL"]},
	"Dime 3-2-6": {"DL2":["NT","DT1"],"DL3":["RE","DE2"],"DL4":["ROLB","OLB2"],"LB1":["DB","DIME"],"LB3":["NB","NICKEL"]},
}
const CARD_POSITION := {"LE":"DE","RE":"DE","DT":"DT","NT":"DT","LOLB":"OLB","ROLB":"OLB","MLB":"MLB","ILB":"MLB","CB":"CB","NB":"CB","DB":"CB","FS":"S","SS":"S"}

static func man(formation: String, role: String) -> Array:
	return PACKAGES.get(formation,{}).get(role,MEN[role])

# Which kind of body he is: DL, LB or DB.
static func unit(formation: String, role: String) -> String:
	var called: String = CARD_POSITION[man(formation,role)[0]]
	return "DL" if called in ["DE","DT"] else ("LB" if called.ends_with("LB") else "DB")

static func personnel(formation: String) -> String:
	var count := {"DL":0,"LB":0,"DB":0}
	for role in MEN: count[unit(formation,role)] += 1
	return "%d DL  %d LB  %d DB" % [count.DL,count.LB,count.DB]

# Landmarks for the zone defenders. Anyone a coverage leaves out plays man.
const COVER_2 := {"CB1":[-12,4],"CB2":[12,4],"LB1":[-6,9],"LB2":[0,10],"LB3":[6,9],"S1":[-10,20],"S2":[10,20]}
const ZONES := {
	"two": COVER_2,
	"tampa": {"CB1":[-13,5],"CB2":[13,5],"LB1":[-6,8],"LB2":[0,16],"LB3":[6,8],"S1":[-11,20],"S2":[11,20]},
	"three": {"CB1":[-14,21],"CB2":[14,21],"LB1":[-6,9],"LB2":[0,10],"LB3":[6,9],"S1":[0,22],"S2":[9,7]},
	"four": {"CB1":[-18,18],"CB2":[18,18],"LB1":[-6,9],"LB2":[0,10],"LB3":[6,9],"S1":[-6,21],"S2":[6,21]},
	"six": {"CB1":[-18,18],"CB2":[12,5],"LB1":[-7,9],"LB2":[0,10],"LB3":[6,8],"S1":[-6,20],"S2":[11,20]},
	"prevent": {"CB1":[-17,24],"CB2":[17,24],"LB1":[-9,13],"LB2":[0,14],"LB3":[9,13],"S1":[-7,29],"S2":[7,29]},
	"one": {"S1":[0,21]},
	"robber": {"S1":[0,21],"S2":[0,9]},
}

static func offense_spot(formation: String, role: String) -> Vector2:
	var at: Array = FORMATIONS.get(formation,{}).get(role,BASE.get(role,[0,0]))
	return Vector2(at[0],at[1])

static func front_spot(formation: String, role: String) -> Vector2:
	var at: Array = FRONTS.get(formation,{}).get(role,FRONT.get(role,[0,0]))
	return Vector2(at[0],at[1])

# Defensive calls store only the coverage and who rushes; their play art follows from that.
static func draw_defense(play: Dictionary) -> void:
	var routes := {}
	var zones: Dictionary = ZONES.get(play.shell,{})
	for role in FRONT:
		var at := front_spot(play.formation,role)
		if role in play.get("rush",[]): routes[role] = [[-signf(at.x)*minf(2,absf(at.x)),-5]]
		elif role in play.get("drop",[]): routes[role] = [[signf(at.x)*3,6]]
		elif zones.has(role): routes[role] = [[zones[role][0]-at.x,zones[role][1]]]
		elif role==play.get("spy",""): routes[role] = [[0,3]]
		elif role.begins_with("CB"): routes[role] = [[-signf(at.x)*1.5,11]]
		elif role.begins_with("S"): routes[role] = [[signf(at.x)*4,16]]
	play.routes = routes
