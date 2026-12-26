extends Node
## Run inventory, with the same lifetime as GameState. Mission ore belongs to MiningState.
signal notice(message: String)
signal changed

const RANKS := [0, 40, 110, 210]
const RELICS := ["Sun sail", "Echo coil", "Ember core"]
const PINE_JOB := "Ridge crew"
const RIG_JOB := "Iron run"
const TRIAL := "Switchback"
var xp := 0
var level := 1
var pines := 0
var iron_delivered := 0
var completed := {}
var tether := false
var found: Array[int] = []
var hearts := 3
const DRONES := ["finch", "mole", "patch"]
var active := ""

func deploy(id: String) -> bool:
	if id != "" and (id not in DRONES or Upgrades.get_level(id) == 0): return false
	active = id
	changed.emit()
	return true

func drone_stat(id: String, rank: int) -> int:
	var index := clampi(rank,1,3) - 1
	match id:
		"finch": return [320, 520, 760][index]
		"mole": return [440, 680, 960][index]
		"patch": return [45, 30, 18][index]
	return 0

func max_hearts() -> int:
	return 3 + Upgrades.get_level("reserve_cell")

func earn(amount: int) -> void:
	xp += amount
	var old := level
	while level < RANKS.size() and xp >= RANKS[level]:
		level += 1
	if old != level:
		notice.emit("LEVEL %d   /   TERRA TIER %d OPEN" % [level, level])
	changed.emit()

func fell() -> void:
	pines += 1
	earn(6)
	if pines >= 10:
		complete(PINE_JOB, "Reserve cell")

func delivered(count: int) -> void:
	# Count the actual iron in the rig, never a second visit with the same ore.
	iron_delivered = maxi(iron_delivered, count)
	if iron_delivered >= 2:
		complete(RIG_JOB, "Power reel")

func complete(job: String, unlock := "") -> void:
	if completed.has(job): return
	completed[job] = true
	GameState.add_coins(8)
	earn(16)
	var bonus := "   /   " + unlock if unlock != "" else ""
	notice.emit(job + "   +8 COINS" + bonus)

func discover(id: int) -> void:
	if id in found: return
	found.append(id)
	notice.emit(RELICS[id] + " ONLINE   /   J  FIELD KIT")
	changed.emit()

func heal() -> bool:
	if hearts >= max_hearts() or hearts <= 0: return false
	hearts += 1
	changed.emit()
	return true
