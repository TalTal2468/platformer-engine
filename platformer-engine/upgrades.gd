extends Node
## Autoload: Upgrades
## The RPG upgrade catalogue and the levels the player has bought.
## Levels live here so they survive scene changes; the shop UI reads this
## and Player re-reads it whenever "changed" fires.

signal changed
signal purchased(id: String, new_level: int)

const CATEGORIES: Array[String] = ["Suit", "Movement", "Jump", "Dash", "Wall", "Tools", "Utility", "Drones"]

## Every upgrade here has to be worth something on every planet: they act on the cadet, the suit (one reserve: warmth on
## ARCADIA, air on TRITUS), the drone's power, or what is found. See Field for how a new planet joins in.
##
## Per-level meaning of "unit":
##   "percent" -> get_multiplier(id) = 1 + per_level * level  (may be negative)
##   "seconds" -> flat seconds added per level (read with get_level)
##   "px"      -> flat pixels per level (read with get_level)
##   "flat"    -> read the level directly
##
## BALANCE (Tests/balance_test.gd holds it): bought out, a cadet jumps a little over twice as high as a new one, not five times.
## Every level is made for a cadet without upgrades. What changes how one gets about (Air Walker, Deep Fins, Power Dash, Wall Demon)
## costs about a planet's worth of coins, and all of it together more than the planets have to give.
const DEFS := {
	# ---- Suit
	"suit_reserve": {"name": "Suit Reserve", "category": "Suit",
		"description": "Cold and thin air drain your suit 7% slower.",
		"max_level": 4, "base_cost": 8, "cost_step": 6, "per_level": -0.07, "unit": "percent"},
	"quick_recharge": {"name": "Quick Recharge", "category": "Suit",
		"description": "Warmth, air and drone power come back 12% faster.",
		"max_level": 3, "base_cost": 10, "cost_step": 8, "per_level": 0.12, "unit": "percent"},
	"power_cell": {"name": "Power Cell", "category": "Suit",
		"description": "Your drones hold 15 more power.",
		"max_level": 3, "base_cost": 10, "cost_step": 8, "per_level": 15, "unit": "flat"},
	"shield": {"name": "Emergency Shield", "category": "Suit",
		"description": "Survive one deadly hit. Back in 240 / 150 seconds.",
		"max_level": 2, "base_cost": 70, "cost_step": 60, "per_level": 1, "unit": "flat"},
	"second_wind": {"name": "Second Wind", "category": "Suit",
		"description": "Come back where you last stood safely, not at the checkpoint.",
		"max_level": 1, "base_cost": 90, "cost_step": 0, "per_level": 1, "unit": "flat"},
	# ---- Movement: on foot and in the water
	"move_speed": {"name": "All-Terrain Boots", "category": "Movement",
		"description": "Run and swim 4% faster.",
		"max_level": 5, "base_cost": 8, "cost_step": 7, "per_level": 0.04, "unit": "percent"},
	"fins": {"name": "Deep Fins", "category": "Movement",
		"description": "Dive with no depth limit, and swim a little faster.",
		"max_level": 1, "base_cost": 80, "cost_step": 0, "per_level": 1, "unit": "flat"},
	"push_power": {"name": "Strong Arms", "category": "Movement",
		"description": "Push crates 15% faster, and bigger ones easily.",
		"max_level": 4, "base_cost": 7, "cost_step": 5, "per_level": 0.15, "unit": "percent"},
	"elasticity": {"name": "Elastic Body", "category": "Movement",
		"description": "Change size 10% faster and shrink 0.05 smaller.",
		"max_level": 3, "base_cost": 10, "cost_step": 7, "per_level": 0.1, "unit": "percent"},
	# ---- Jump
	"jump_height": {"name": "Spring Legs", "category": "Jump",
		"description": "Jump with 3% more power.",
		"max_level": 5, "base_cost": 9, "cost_step": 8, "per_level": 0.03, "unit": "percent"},
	"air_jumps": {"name": "Air Walker", "category": "Jump",
		"description": "One extra jump in mid-air.",
		"max_level": 1, "base_cost": 100, "cost_step": 0, "per_level": 1, "unit": "flat"},
	"gravity": {"name": "Feather Fall", "category": "Jump",
		"description": "Gravity pulls 3% weaker, so jumps hang longer.",
		"max_level": 3, "base_cost": 12, "cost_step": 9, "per_level": -0.03, "unit": "percent"},
	"coyote_time": {"name": "Coyote Grace", "category": "Jump",
		"description": "Jump 0.02 s later after walking off a ledge.",
		"max_level": 3, "base_cost": 7, "cost_step": 5, "per_level": 0.02, "unit": "seconds"},
	# ---- Dash
	"dash_speed": {"name": "Dash Engine", "category": "Dash",
		"description": "Dash 5% faster.",
		"max_level": 4, "base_cost": 9, "cost_step": 7, "per_level": 0.05, "unit": "percent"},
	"dash_reach": {"name": "Dash Reach", "category": "Dash",
		"description": "Dash lasts 0.01 s longer.",
		"max_level": 4, "base_cost": 9, "cost_step": 7, "per_level": 0.01, "unit": "seconds"},
	"dash_cooldown": {"name": "Quick Recovery", "category": "Dash",
		"description": "Dash recharges 6% faster.",
		"max_level": 4, "base_cost": 8, "cost_step": 6, "per_level": -0.06, "unit": "percent"},
	"phantom_dash": {"name": "Power Dash", "category": "Dash",
		"description": "Three bursts in one dash, once until you land: through brush and strong currents.",
		"max_level": 1, "base_cost": 130, "cost_step": 0, "per_level": 1, "unit": "flat"},
	# ---- Wall
	"wall_push": {"name": "Wall Jumper", "category": "Wall",
		"description": "Wall jumps push 6% further from the wall.",
		"max_level": 4, "base_cost": 7, "cost_step": 5, "per_level": 0.06, "unit": "percent"},
	"wall_cling": {"name": "Wall Cling", "category": "Wall",
		"description": "Slide down walls 0.15 s longer before slipping.",
		"max_level": 3, "base_cost": 7, "cost_step": 5, "per_level": 0.15, "unit": "seconds"},
	"wall_master": {"name": "Wall Demon", "category": "Wall",
		"description": "Climb one wall: two more wall jumps before you have to land.",
		"max_level": 1, "base_cost": 120, "cost_step": 0, "per_level": 2, "unit": "flat"},
	# ---- Tools: what the cadet works, sees and finds with
	"bright_lamp": {"name": "Bright Lamp", "category": "Tools",
		"description": "Your headlamp reaches 15% further in the dark.",
		"max_level": 3, "base_cost": 8, "cost_step": 6, "per_level": 0.15, "unit": "percent"},
	"field_tools": {"name": "Field Tools", "category": "Tools",
		"description": "More pickaxe swings, more wood, and crusts break easier.",
		"max_level": 3, "base_cost": 10, "cost_step": 7, "per_level": 1, "unit": "flat"},
	"salvager": {"name": "Salvager", "category": "Tools",
		"description": "Ore pays 1 more coin, and hidden places pay 2 more.",
		"max_level": 3, "base_cost": 12, "cost_step": 9, "per_level": 1, "unit": "flat"},
	"builders_range": {"name": "Long Reach", "category": "Tools",
		"description": "Build 40 px further away, and your drones reach 8% further.",
		"max_level": 3, "base_cost": 8, "cost_step": 6, "per_level": 40, "unit": "px"},
	# ---- Utility: coins
	"magnet": {"name": "Coin Magnet", "category": "Utility",
		"description": "Coins within 40 px more fly to you, and faster.",
		"max_level": 3, "base_cost": 10, "cost_step": 8, "per_level": 40, "unit": "px"},
	"greed": {"name": "Greed", "category": "Utility",
		"description": "Coins you pick up are worth 15% more.",
		"max_level": 4, "base_cost": 16, "cost_step": 12, "per_level": 0.15, "unit": "percent"},
	"crit_coins": {"name": "Lucky Coin", "category": "Utility",
		"description": "8% chance a coin pays double.",
		"max_level": 3, "base_cost": 14, "cost_step": 11, "per_level": 0.08, "unit": "percent"},
	"haggler": {"name": "Haggler", "category": "Utility",
		"description": "Shop prices drop 5%.",
		"max_level": 3, "base_cost": 15, "cost_step": 12, "per_level": -0.05, "unit": "percent"},
	# ---- Drones: two can be equipped. X uses the main one's power, V swaps them (see Field.CARD)
	"ojos": {"name": "Ojos   /   Puzzle Helper", "category": "Drones", "badge": "HIGHLY RECOMMENDED, BUY HIM FIRST",
		"description": "Stuck on a puzzle? X tells you what it wants, never the answer. Guides drone flight.",
		"max_level": 3, "base_cost": 4, "cost_step": 6, "per_level": 1, "unit": "flat"},
	"finch": {"name": "Finch   /   Finder", "category": "Drones",
		"description": "Points to coins and ore. X marks valuables. Bonus flight salvage.",
		"max_level": 3, "base_cost": 6, "cost_step": 7, "per_level": 1, "unit": "flat"},
	"iris": {"name": "Iris   /   Guide", "category": "Drones",
		"description": "Tells you what is near. X names dangers and secrets. Slows flight rotors.",
		"max_level": 3, "base_cost": 10, "cost_step": 9, "per_level": 1, "unit": "flat"},
	"mason": {"name": "Mason   /   Builder", "category": "Drones",
		"description": "Helps push crates. X builds a platform or dive dome. Widens flight gates.",
		"max_level": 3, "base_cost": 14, "cost_step": 11, "per_level": 1, "unit": "flat"},
	"lumen": {"name": "Lumen   /   Light", "category": "Drones",
		"description": "Lights the dark. X repels hunters with light. Extends flight brake.",
		"max_level": 3, "base_cost": 10, "cost_step": 9, "per_level": 1, "unit": "flat"},
	"patch": {"name": "Patch   /   Medic", "category": "Drones",
		"description": "Your suit lasts longer. Emergency rescue and X suit refill. Shields flight.",
		"max_level": 3, "base_cost": 14, "cost_step": 11, "per_level": 1, "unit": "flat"},
	"magpie": {"name": "Magpie   /   Collector", "category": "Drones",
		"description": "Pulls coins in. X fetches coins through walls. Extends flight reach.",
		"max_level": 3, "base_cost": 12, "cost_step": 9, "per_level": 1, "unit": "flat"},
}

var levels := {}


func get_ids() -> Array:
	return DEFS.keys()


func get_def(id: String) -> Dictionary:
	return DEFS.get(id, {})


func get_level(id: String) -> int:
	return int(levels.get(id, 0))


func get_max_level(id: String) -> int:
	var def := get_def(id)
	return int(def.get("max_level", 0))


func is_maxed(id: String) -> bool:
	return get_level(id) >= get_max_level(id)


## Cost of the next level, or -1 when the upgrade is maxed or unknown.
func get_cost(id: String) -> int:
	if not DEFS.has(id) or is_maxed(id):
		return -1
	var def: Dictionary = DEFS[id]
	var cost: int = int(def["base_cost"]) + int(def["cost_step"]) * get_level(id)
	# Haggler knocks a slice off every price
	var haggle: float = 1.0 + float(DEFS["haggler"]["per_level"]) * get_level("haggler")
	return maxi(1, roundi(cost * haggle))


func can_buy(id: String) -> bool:
	var cost := get_cost(id)
	return cost >= 0 and GameState.coins >= cost


func buy(id: String) -> bool:
	if not can_buy(id):
		return false

	var cost := get_cost(id)
	if not GameState.spend_coins(cost):
		return false

	levels[id] = get_level(id) + 1
	if id in Field.DRONES: Field.take_along(id)
	purchased.emit(id, levels[id])
	changed.emit()
	return true


## Everything it adds at the level it has: seconds, px, or a plain number.
func get_bonus(id: String) -> float: return float(DEFS[id]["per_level"]) * get_level(id)


## Multiplier-style upgrades (unit "percent"): stat * get_multiplier(id).
func get_multiplier(id: String) -> float:
	if not DEFS.has(id):
		return 1.0
	return 1.0 + float(DEFS[id]["per_level"]) * get_level(id)


## Short text describing the bonus the player has right now.
func get_effect_text(id: String) -> String:
	var def := get_def(id)
	if def.is_empty():
		return ""

	var level := get_level(id)
	var per_level := float(def["per_level"])
	var unit: String = def.get("unit", "flat")

	match unit:
		"percent":
			var total := per_level * level * 100.0
			if is_zero_approx(total):
				return "No bonus yet"
			return "%s%d%% now" % ["+" if total >= 0.0 else "", roundi(total)]
		"seconds":
			var total_seconds := per_level * level
			if is_zero_approx(total_seconds):
				return "No bonus yet"
			return "%s%.2f s now" % ["+" if total_seconds >= 0.0 else "", total_seconds]
		"px":
			return "%d px now" % roundi(per_level * level)
		_:
			return "Lv %d / %d" % [level, int(def["max_level"])]


## Wipes every purchase (used by tests / a new game).
func reset() -> void:
	levels.clear()
	Field.reset()
	changed.emit()
