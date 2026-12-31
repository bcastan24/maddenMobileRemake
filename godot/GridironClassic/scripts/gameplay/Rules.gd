extends RefCounted

# Kicks that are simulated rather than played. Yard lines count from the kicking team's own
# goal going in, and from the receiving team's own goal coming out. Skills run from 0 to 1.
const TOUCHBACK := 20 # Punts, interceptions and fumbles in the end zone, missed short field goals.
const KICKOFF_TOUCHBACK := 25

static func punt(power: float, accuracy: float, from: int) -> Dictionary:
	var gross := randfn(38.0+14.0*power,3.6)
	# With a short field he takes something off it and aims for the corner.
	var room := 100.0-from
	if gross>room-9.0: gross = minf(gross,room-randf_range(3,11)+randfn(0,(1.0-accuracy)*7.0+1.5))
	gross = clampf(gross,18,70)
	if from+gross>=100 or (from+gross>94 and randf()<.45-.3*accuracy):
		return {"distance":100-from,"yard":TOUCHBACK,"back":0,"text":"%d yd punt, touchback" % (100-from)}
	var distance := roundi(gross)
	var back := 0
	# A deep, high kick is fair caught; an outkicked coverage is run back.
	if randf()>.42+.25*accuracy and from+distance<88: back = roundi(randf_range(2,17)*(1.0-.35*accuracy))
	return {"distance":distance,"yard":clampi(100-from-distance+back,1,99),"back":back,
		"text":"%d yd punt, %s" % [distance,"%d yd return" % back if back>0 else "no return"]}

static func kickoff() -> Dictionary:
	if randf()<.56: return {"yard":KICKOFF_TOUCHBACK,"text":"touchback"}
	var yard := randi_range(16,34) if randf()>.04 else randi_range(40,68)
	return {"yard":yard,"text":"kickoff returned to the %d" % (yard if yard<=50 else 100-yard)}

# After a safety the team that gave it up kicks from its own 20.
static func free_kick() -> int:
	return randi_range(30,46)

# The other team takes over where the ball was lost. A ball lost in its end zone comes out.
static func takeover(spot: float) -> int:
	return TOUCHBACK if spot>=100 else clampi(100-roundi(spot),1,99)

static func missed_field_goal(line: int) -> int:
	return maxi(TOUCHBACK,107-line) # Spot of the hold, seven yards back.

static func yard_name(yard: int) -> String:
	return "midfield" if yard==50 else ("own %d" % yard if yard<50 else "opponent %d" % (100-yard))
