extends Node
## Companion selection and tether ownership persist between scenes.
signal notice(message: String)
var tether := false
const DRONES := ["finch", "mole", "patch"]
var active := ""

func deploy(id: String) -> bool:
	if id != "" and (id not in DRONES or Upgrades.get_level(id) == 0): return false
	active = id
	return true

func drone_stat(id: String, rank: int) -> int:
	var index := clampi(rank,1,3) - 1
	match id:
		"finch": return [320, 520, 760][index]
		"mole": return [440, 680, 960][index]
		"patch": return [15, 30, 45][index]
	return 0
