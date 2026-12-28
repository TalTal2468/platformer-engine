extends Node
## Autoload: Field. The cadet's suit and the drone that goes with it; both stay the same from planet to planet.
##
## The suit has one RESERVE, whatever the planet eats at: warmth in ARCADIA's peaks, air under TRITUS's sea. A new planet
## joins in by putting a node in the "suit_reserve" group with a method suit_refill(share: float), multiplying what it
## takes by Field.drain() and what it gives back by Field.refill().
##
## The drone has one bar of POWER. X spends it on what that drone does; it comes back by itself.
##
## Two drones can be equipped (J, at any time): the MAIN one is the one X is for; the SUPPORT one comes along and
## does its everyday job. V swaps the two. Drones that are owned but not equipped stay in the ship.

signal notice(message: String)
signal swapped

const DRONES := ["ojos", "finch", "iris", "mason", "lumen", "patch", "magpie"]
## job: what it does all the time; power / act: what X does, for `cost` power (`costs`: less with every mark). The numbers are per mark (MK 1, 2, 3).
const CARD := {
	"ojos": {"title": "OJOS", "role": "PUZZLES", "color": Color8(158, 230, 104), "job": "Spots puzzles, counts what is done.",
		"power": "HINT", "act": "Says what a puzzle wants. MK 2 marks its parts. MK 3 points to one place, if you have tried.", "cost": 50.0, "costs": [50.0, 45.0, 40.0], "reach": [500, 650, 800], "time": [8.0, 10.0, 12.0]},
	"finch": {"title": "FINCH", "role": "FINDER", "color": Color8(246, 186, 72), "job": "Points to coins and ore.",
		"power": "SWEEP", "act": "Marks everything of value around you.", "cost": 25.0, "reach": [420, 640, 900]},
	"iris": {"title": "IRIS", "role": "GUIDE", "color": Color8(78, 206, 214), "job": "Tells you what is near.",
		"power": "SCAN", "act": "Names dangers, secrets and shelter, through walls.", "cost": 30.0, "reach": [600, 850, 1150]},
	"mason": {"title": "MASON", "role": "BUILDER", "color": Color8(244, 142, 62), "job": "Helps you push crates.",
		"power": "BUILD", "act": "On land a platform. Underwater a dome that hides you.", "cost": 40.0, "reach": [96, 112, 136], "time": [3.5, 4.5, 6.0]},
	"lumen": {"title": "LUMEN", "role": "LIGHT", "color": Color8(255, 232, 150), "job": "Lights up dark places.",
		"power": "FLARE", "act": "A flare that keeps hunters off and keeps you warm.", "cost": 35.0, "reach": [200, 250, 310], "time": [7.0, 9.0, 12.0]},
	"patch": {"title": "PATCH", "role": "MEDIC", "color": Color8(238, 92, 92), "job": "Extends suit reserve. Emergency rescue.",
		"power": "TOP UP", "act": "Refills your warmth or air, and seals leaks.", "cost": 60.0, "reach": [25, 35, 50], "saves": [0.1, 0.15, 0.2]},
	"magpie": {"title": "MAGPIE", "role": "COLLECTOR", "color": Color8(176, 166, 240), "job": "Pulls in coins that are close.",
		"power": "FETCH", "act": "Brings you the nearest coins, from behind walls too.", "cost": 30.0, "reach": [480, 700, 950], "pull": [70, 100, 140], "count": [4, 7, 12]},
}
## Flight effects are equipment properties, not planet properties. All missions read
## the same profile. Both fitted models contribute their specialist perk.
const FLIGHT_EFFECTS := {
	"ojos":"ROUTE GUIDANCE", "finch":"EXTRA SALVAGE", "iris":"SLOW ROTORS",
	"mason":"WIDE GATES", "lumen":"LONGER BRAKE", "patch":"IMPACT SHIELD",
	"magpie":"LONG REACH",
}
const FLIGHT_STATS := {
	"gate": ["mason", [0,16,32,48]],
	"rotor_speed": ["iris", [1.0,.82,.63,.46]],
	"brake": ["lumen", [1.4,2.1,3.0,4.1]],
	"cooldown": ["lumen", [5.0,4.8,4.7,4.6]],
	"shield": ["patch", [0,1,2,3]],
	"capture_bonus": ["magpie", [0,8,16,24]],
	"salvage": ["finch", [0,3,6,9]],
}

const REGEN := 4.5                      # power a second
const SHIELD_WAIT := [150.0, 80.0]       # seconds until the shield is back, per level

var active := ""                        # the main drone ("": only the Scout)
var support := ""                       # and the one that helps
var power := 100.0
var shield_left := 0.0                  # until the shield is ready again
var safe_left := 0.0                    # just saved: nothing can hurt the cadet yet
var patch_left := 0.0                    # automatic field rescue recharge
var domed := 0.0                        # in Mason's dome

func _process(delta: float) -> void:
	power = minf(power + REGEN * refill() * delta, max_power())
	shield_left = maxf(shield_left - delta, 0.0)
	patch_left = maxf(patch_left - delta, 0.0)
	safe_left = maxf(safe_left - delta, 0.0)
	domed = maxf(domed - delta, 0.0)

func owned(id: String) -> bool: return id in DRONES and Upgrades.get_level(id) > 0
func equipped(id: String) -> bool: return id != "" and (active == id or support == id)

func equipped_rank(id:String) -> int:
	return clampi(Upgrades.get_level(id),0,3) if equipped(id) else 0

func flight_stat(key:String) -> float:
	var definition: Array = FLIGHT_STATS[key]
	return float(definition[1][equipped_rank(definition[0])])

func flight_profile() -> Dictionary:
	var mark := maxi(equipped_rank(active),equipped_rank(support))
	var profile := {}
	for key in FLIGHT_STATS: profile[key] = flight_stat(key)
	# Every upgrade also improves basic flight handling, even the salvage model.
	profile["speed"] = [1.0,1.04,1.08,1.12][mark]
	profile["accel"] = [1450.0,1800.0,2200.0,2700.0][mark]
	profile["hull"] = [16.0,14.0,12.0,10.0][mark]
	profile["strike_radius"] = [22.0,21.0,20.0,19.0][mark]
	profile["recovery"] = [1.3,1.5,1.8,2.1][mark]
	profile["capture"] = [34.0,38.0,42.0,46.0][mark]+profile["capture_bonus"]
	return profile

## Put a drone in a slot (0 main, 1 support); "" empties it. A drone that is in the other slot changes places with this one.
func equip(id: String, slot := 0) -> bool:
	if id != "" and not owned(id): return false
	var other := support if slot == 0 else active
	var mine := active if slot == 0 else support
	if id != "" and id == other: other = mine
	if slot == 0:
		active = id
		support = other
	else:
		support = id
		active = other
	if active == "":                                      # nobody helps nobody
		active = support
		support = ""
	swapped.emit()
	return true

func deploy(id: String) -> bool: return equip(id, 0)

## Just bought: into the first slot that is free. False if both are taken.
func take_along(id: String) -> bool:
	if equipped(id): return true
	if active != "" and support != "": return false
	return equip(id, 0 if active == "" else 1)

func swap_drones() -> void:
	if support == "":
		notice.emit("EQUIP A SECOND DRONE TO SWAP   /   J  DRONES" if active != "" else "NO DRONE EQUIPPED   /   J  DRONES")
		return
	equip(support, 0)

## One of a drone's numbers at its mark ("reach", "time", ...).
func stat(id: String, what := "reach", rank := -1) -> float:
	if not CARD.has(id) or not CARD[id].has(what): return 0.0
	var r := rank if rank >= 0 else Upgrades.get_level(id)
	var v := float(CARD[id][what][clampi(r, 1, 3) - 1])
	return v * (1.0 + 0.08 * Upgrades.get_level("builders_range")) if what == "reach" and id != "patch" else v

## What X costs with this drone, at its mark.
# Training lasts the same expedition as bought ranks. A support unit trains too.
var training := {}

func bond(id:String) -> int:
	return int(training.get(id,0))

func train(id:String,points:int) -> void:
	if not owned(id):return
	var before=bond(id)
	training[id]=mini(12,before+points)
	for n in [4,8,12]:
		if before<n and bond(id)>=n:
			notice.emit("%s   /   POWER COST DOWN %d%%"%[id.to_upper(),n*2])

func cost(id: String) -> float:
	var base=stat(id,"costs") if CARD[id].has("costs") else float(CARD[id].cost)*[1.0,.9,.8][clampi(Upgrades.get_level(id),1,3)-1]
	return base*(1.0-0.08*floori(bond(id)/4.0))

func drone_stat(id: String, rank: int) -> int: return int(stat(id, "reach", rank))

func max_power() -> float: return 100.0 + 25.0 * Upgrades.get_level("power_cell")

func spend(amount: float) -> bool:
	if power < amount: return false
	power -= amount
	return true

# ---------------------------------------------------------------- the suit
## What the planet takes from the reserve is multiplied by this ...
func drain() -> float:
	return Upgrades.get_multiplier("suit_reserve") * Suits.num("drain") * (1.0 - (stat("patch", "saves") if equipped("patch") else 0.0))

## ... and what comes back by this.
func refill() -> float: return Upgrades.get_multiplier("quick_recharge") * Suits.num("refill")

## Give back that share of the reserve (0..1). False when this planet asks nothing of the suit just now.
func suit_refill(share: float) -> bool:
	var did := false
	for n in get_tree().get_nodes_in_group("suit_reserve"): did = n.call("suit_refill", share) or did
	return did

func lamp_reach() -> float: return Upgrades.get_multiplier("bright_lamp") * Suits.num("lamp")

func magnet_reach() -> float: return stat("magpie", "pull") if equipped("magpie") else 0.0

# ---------------------------------------------------------------- the shield
func shield_mark() -> int: return mini(Upgrades.get_level("shield") + int(Suits.has("armour")), 2)      # (the Loader Suit has one of its own)
func has_shield() -> bool: return shield_mark() > 0

## Something is about to kill the cadet: true if the shield takes it. On land it puts them back on the last safe ground
## (so a fall is survived too); in the water it leaves them where they are, with some air.
func shield_saves(player: Player) -> bool:
	if safe_left > 0.0: return true
	if not has_shield() or shield_left > 0.0: return patch_rescue(player)
	shield_left = SHIELD_WAIT[clampi(shield_mark(), 1, 2) - 1]
	safe_left = 2.5
	if not player.in_water:
		if player.last_safe_position != Vector2.ZERO: player.global_position = player.last_safe_position
	player.velocity = Vector2.ZERO
	suit_refill(0.4)
	Sfx.play(player, preload("res://Assets/Sounds/drone_shield.wav"), -9.0)
	Puff.burst(player.get_parent(), player.global_position + Vector2(0, -25), Vector2(14, 20), 34, Color(0.5, 0.95, 1.0), 0.8, Vector2(90, 260), 180.0, 0.0, Vector2(3, 7), 0.9)
	notice.emit("SHIELD USED   /   BACK IN %d SECONDS" % int(shield_left))
	return true

## Patch can rescue the cadet on any expedition. In water, replenish the
## reserve in place. Land hazards use the last safe ground or the beacon.
func patch_rescue(player:Player, checkpoint:=false) -> bool:
	var rank := equipped_rank("patch")
	if rank==0 or patch_left>0.0 or not player.can_die: return false
	if not spend([25.0,20.0,15.0][rank-1]):return false
	patch_left=[36.0,30.0,24.0][rank-1]
	safe_left=2.5
	if not (player.in_water and not checkpoint and suit_refill([.28,.40,.55][rank-1])):
		var at := player.get_node("PlayerSpawnPoint") as Marker2D
		player.global_position=at.global_position if checkpoint or player.last_safe_position==Vector2.ZERO else player.last_safe_position
		suit_refill(.35)
	player.velocity=Vector2.ZERO
	train("patch",1)
	Sfx.play(player,preload("res://Assets/Sounds/drone_shield.wav"),-9.0)
	notice.emit("PATCH   /   EMERGENCY RECOVERY")
	return true

func push() -> float: return [1.0,1.3,1.45,1.6][equipped_rank("mason")]

func reset() -> void:
	training.clear()
	support = ""
	deploy("")
	power = 100.0
	shield_left = 0.0
	patch_left = 0.0
	safe_left = 0.0
	domed = 0.0
