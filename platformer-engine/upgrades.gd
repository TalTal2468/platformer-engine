extends Node
## Autoload: Upgrades
## The RPG upgrade catalogue and the levels the player has bought.
## Levels live here so they survive scene changes; the shop UI reads this
## and Player re-reads it whenever "changed" fires.

signal changed
signal purchased(id: String, new_level: int)

const CATEGORIES: Array[String] = ["Movement", "Jump", "Dash", "Wall", "Power", "Mining", "Utility", "Drones"]

## Per-level meaning of "unit":
##   "percent" -> get_multiplier(id) = 1 + per_level * level  (may be negative)
##   "seconds" -> flat seconds added per level (read with get_level)
##   "px"      -> flat pixels per level (read with get_level)
##   "flat"    -> read the level directly
const DEFS := {
	"finch": {
		"name": "Finch   /   Coin scout", "category": "Drones",
		"description": "Points to coins within 320 / 520 / 760 px.",
		"max_level": 3, "base_cost": 4, "cost_step": 4,
	},
	"mole": {
		"name": "Mole   /   Ore radar", "category": "Drones",
		"description": "Tracks ore and seams within 440 / 680 / 960 px.",
		"max_level": 3, "base_cost": 5, "cost_step": 4,
	},
	"patch": {
		"name": "Patch   /   Medic", "category": "Drones",
		"description": "On Arcadia, heal one heart every 45 / 30 / 18 s.",
		"max_level": 3, "base_cost": 8, "cost_step": 5,
	},
	"reserve_cell": {
		"name": "Reserve cell", "category": "Utility",
		"description": "Add one permanent heart on Arcadia.",
		"max_level": 1, "base_cost": 6, "cost_step": 0,
		"job": "Ridge crew",
	},
	"power_reel": {
		"name": "Power reel", "category": "Movement",
		"description": "Reel in the tether 35% faster.",
		"max_level": 1, "base_cost": 6, "cost_step": 0,
		"job": "Iron run",
	},
	"move_speed": {
		"name": "Swift Boots",
		"category": "Movement",
		"description": "Run 8% faster and accelerate quicker.",
		"max_level": 5,
		"base_cost": 4,
		"cost_step": 3,
		"per_level": 0.08,
		"unit": "percent",
	},
	"gravity": {
		"name": "Feather Fall",
		"category": "Movement",
		"description": "Gravity pulls 6% weaker, so jumps hang longer.",
		"max_level": 3,
		"base_cost": 8,
		"cost_step": 5,
		"per_level": -0.06,
		"unit": "percent",
	},
	"elasticity": {
		"name": "Elastic Body",
		"category": "Movement",
		"description": "Change size 10% faster and shrink 0.08 smaller.",
		"max_level": 3,
		"base_cost": 7,
		"cost_step": 5,
		"per_level": 0.10,
		"unit": "percent",
	},
	"jump_height": {
		"name": "Spring Legs",
		"category": "Jump",
		"description": "Jump with 8% more power.",
		"max_level": 5,
		"base_cost": 5,
		"cost_step": 4,
		"per_level": 0.08,
		"unit": "percent",
	},
	"air_jumps": {
		"name": "Air Walker",
		"category": "Jump",
		"description": "One extra jump in mid-air.",
		"max_level": 2,
		"base_cost": 18,
		"cost_step": 22,
		"per_level": 1.0,
		"unit": "flat",
	},
	"coyote_time": {
		"name": "Coyote Grace",
		"category": "Jump",
		"description": "Jump 0.03 s later after walking off a ledge.",
		"max_level": 3,
		"base_cost": 6,
		"cost_step": 4,
		"per_level": 0.03,
		"unit": "seconds",
	},
	"dash_speed": {
		"name": "Dash Engine",
		"category": "Dash",
		"description": "Dash 12% faster.",
		"max_level": 4,
		"base_cost": 6,
		"cost_step": 4,
		"per_level": 0.12,
		"unit": "percent",
	},
	"dash_reach": {
		"name": "Dash Reach",
		"category": "Dash",
		"description": "Dash lasts 0.03 s longer.",
		"max_level": 4,
		"base_cost": 6,
		"cost_step": 4,
		"per_level": 0.03,
		"unit": "seconds",
	},
	"dash_cooldown": {
		"name": "Quick Recovery",
		"category": "Dash",
		"description": "Dash recharges 10% faster.",
		"max_level": 4,
		"base_cost": 5,
		"cost_step": 4,
		"per_level": -0.10,
		"unit": "percent",
	},
	"wall_push": {
		"name": "Wall Jumper",
		"category": "Wall",
		"description": "Wall jumps push 12% further from the wall.",
		"max_level": 4,
		"base_cost": 5,
		"cost_step": 4,
		"per_level": 0.12,
		"unit": "percent",
	},
	"wall_cling": {
		"name": "Wall Cling",
		"category": "Wall",
		"description": "Slide down walls 0.25 s longer before slipping.",
		"max_level": 3,
		"base_cost": 5,
		"cost_step": 4,
		"per_level": 0.25,
		"unit": "seconds",
	},
	"wall_master": {
		"name": "Wall Demon",
		"category": "Wall",
		"description": "Infinite wall jumps: chain walls forever.",
		"max_level": 1,
		"base_cost": 60,
		"cost_step": 0,
		"per_level": 1.0,
		"unit": "flat",
	},
	"push_power": {
		"name": "Strong Arms",
		"category": "Power",
		"description": "Push boxes 25% faster and push bigger boxes easily.",
		"max_level": 4,
		"base_cost": 5,
		"cost_step": 4,
		"per_level": 0.25,
		"unit": "percent",
	},
	"greed": {
		"name": "Greed",
		"category": "Utility",
		"description": "Every coin is worth 1 more.",
		"max_level": 4,
		"base_cost": 10,
		"cost_step": 8,
		"per_level": 1.0,
		"unit": "flat",
	},
	"magnet": {
		"name": "Coin Magnet",
		"category": "Utility",
		"description": "Coins within 60 px fly to you.",
		"max_level": 3,
		"base_cost": 8,
		"cost_step": 6,
		"per_level": 60.0,
		"unit": "px",
	},
	"fins": {
		"name": "Fins",
		"category": "Movement",
		"description": "Swim 30% faster and dive with no depth limit.",
		"max_level": 1,
		"base_cost": 14,
		"cost_step": 0,
		"per_level": 1.0,
		"unit": "flat",
	},
	"phantom_dash": {
		"name": "Phantom Dash",
		"category": "Dash",
		"description": "One extra dash in mid-air before you land.",
		"max_level": 1,
		"base_cost": 26,
		"cost_step": 0,
		"per_level": 1.0,
		"unit": "flat",
	},
	"sharp_pickaxe": {
		"name": "Tempered Pick",
		"category": "Mining",
		"description": "Every pickaxe you find is good for one more swing.",
		"max_level": 3,
		"base_cost": 8,
		"cost_step": 5,
		"per_level": 1.0,
		"unit": "flat",
	},
	"deep_pockets": {
		"name": "Deep Pockets",
		"category": "Mining",
		"description": "Every lump of ore is worth one more coin.",
		"max_level": 3,
		"base_cost": 8,
		"cost_step": 6,
		"per_level": 1.0,
		"unit": "flat",
	},
	"thermal_lining": {
		"name": "Thermal Lining",
		"category": "Mining",
		"description": "The cold drains your suit 15% slower in the peaks.",
		"max_level": 3,
		"base_cost": 9,
		"cost_step": 6,
		"per_level": -0.15,
		"unit": "percent",
	},
	"ore_sense": {
		"name": "Ore Sense",
		"category": "Mining",
		"description": "Lumps of ore glint when you are close to them.",
		"max_level": 1,
		"base_cost": 12,
		"cost_step": 0,
		"per_level": 1.0,
		"unit": "flat",
	},
	"lumberjack": {
		"name": "Lumberjack",
		"category": "Utility",
		"description": "Every tree you fell gives one more wood.",
		"max_level": 3,
		"base_cost": 6,
		"cost_step": 4,
		"per_level": 1.0,
		"unit": "flat",
	},
	"builders_range": {
		"name": "Long Reach",
		"category": "Utility",
		"description": "Place bridge blocks 40 px further away.",
		"max_level": 3,
		"base_cost": 6,
		"cost_step": 4,
		"per_level": 40.0,
		"unit": "px",
	},
	"haggler": {
		"name": "Haggler",
		"category": "Utility",
		"description": "Shop prices drop 10%.",
		"max_level": 3,
		"base_cost": 10,
		"cost_step": 8,
		"per_level": -0.10,
		"unit": "percent",
	},
	"insight": {
		"name": "Insight",
		"category": "Utility",
		"description": "One more hint per duel.",
		"max_level": 3,
		"base_cost": 8,
		"cost_step": 6,
		"per_level": 1.0,
		"unit": "flat",
	},
	"second_wind": {
		"name": "Second Wind",
		"category": "Utility",
		"description": "Respawn on the last safe ground you stood on, not the checkpoint.",
		"max_level": 1,
		"base_cost": 30,
		"cost_step": 0,
		"per_level": 1.0,
		"unit": "flat",
	},
	"crit_coins": {
		"name": "Lucky Coin",
		"category": "Utility",
		"description": "15% chance a coin pays double.",
		"max_level": 3,
		"base_cost": 8,
		"cost_step": 6,
		"per_level": 0.15,
		"unit": "percent",
	},
	"magnet_speed": {
		"name": "Magnet Pull",
		"category": "Utility",
		"description": "Coins fly to you 35% faster.",
		"max_level": 3,
		"base_cost": 6,
		"cost_step": 4,
		"per_level": 0.35,
		"unit": "percent",
	},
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


## Keep the full pip count visible. Show the next requirement beside the price.
func requirement(id: String) -> String:
	if id in Field.DRONES: return ""
	var job: String = get_def(id).get("job", "")
	if job != "" and not Field.completed.has(job): return job
	var tier := maxi(1, get_level(id))
	if id in ["crit_coins", "magnet_speed", "dash_reach"]: tier = maxi(tier, 2)
	if id in ["wall_master", "second_wind"]: tier = maxi(tier, 3)
	if id == "phantom_dash": tier = 4
	return "LV %d" % tier if tier > Field.level else ""


func can_buy(id: String) -> bool:
	var cost := get_cost(id)
	return cost >= 0 and requirement(id).is_empty() and GameState.coins >= cost


func buy(id: String) -> bool:
	if not can_buy(id):
		return false

	var cost := get_cost(id)
	if not GameState.spend_coins(cost):
		return false

	levels[id] = get_level(id) + 1
	GameState.insight = 1 + get_level("insight")
	if id == "reserve_cell": Field.heal()
	if id in Field.DRONES: Field.deploy(id)
	purchased.emit(id, levels[id])
	changed.emit()
	return true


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
	Field.deploy("")
	changed.emit()
