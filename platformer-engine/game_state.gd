extends Node
## Autoload (name it GameState). Remembers progress between scenes.

signal wood_changed(new_amount: int)
signal coins_changed(new_amount: int)
signal style_changed(new_amount: int)

var solved := {}   # e.g. {"guardian_1": true}
var insight := 1   # RPG stat: number of hints per duel

var wood_count: int = 0
var coins: int = 0
var style_coins: int = 0   # customization coins, from quests: only for looks (the ship's fittings)


func add_wood(amount: int) -> void:
	if amount <= 0:
		return

	wood_count += amount
	wood_changed.emit(wood_count)


func spend_wood(amount: int) -> bool:
	if amount <= 0 or amount > wood_count:
		return false

	wood_count -= amount
	wood_changed.emit(wood_count)
	return true


func add_coins(amount: int) -> void:
	if amount <= 0:
		return

	coins += amount
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount <= 0 or amount > coins:
		return false

	coins -= amount
	coins_changed.emit(coins)
	return true


func add_style(amount: int) -> void:
	if amount <= 0: return
	style_coins += amount
	style_changed.emit(style_coins)


func spend_style(amount: int) -> bool:
	if amount <= 0 or amount > style_coins: return false
	style_coins -= amount
	style_changed.emit(style_coins)
	return true


# ---------------------------------------------------------------- the journey (see Ship/)
const STARS := preload("res://Ship/star_system.gd")

var planets_done := {}     # planets whose story is finished, e.g. {"arcadia": true}
var ship_seen := false     # the opening cutscene aboard the ship has played
var news := ""             # a planet finished since the star map was last open (it plays the unlock)
var planets_reached := {}  # planets the cadet has landed on: those stay open for good
var taken := {}            # coins picked up and ore paid for, so revisiting a planet doesn't pay twice
var grove := {}            # ARCADIA's second path: what is solved and seen there, and the last camp (see Decor/planet1/grove)

## Which planets are finished and reached is kept on disk, so closing the game (or starting it in the middle) doesn't
## lock them again. (Coins, upgrades, quests and the rest: Quests/progress.gd.) Not while a tool script runs the game, so tests never touch it.
var save_path := "user://planets.json"
var saving := not OS.get_cmdline_args().has("--script")


func _ready() -> void:
	load_planets()


func load_planets() -> void:
	if not saving or not FileAccess.file_exists(save_path): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary: return
	for id: String in data.get("done", []): planets_done[id] = true
	for id: String in data.get("reached", []): planets_reached[id] = true


func save_planets() -> void:
	if not saving: return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"done": planets_done.keys(), "reached": planets_reached.keys()}))


func finish_planet(id: String) -> void:
	if planets_done.has(id): return
	planets_done[id] = true
	news = id
	save_planets()


## The cadet has landed there (every planet's PlanetLink says so).
func reach_planet(id: String) -> void:
	ship_seen = true          # nobody gets there without the ship
	if planets_reached.has(id): return
	planets_reached[id] = true
	save_planets()


func planet_unlocked(id: String) -> bool:
	var needs: String = STARS.find(id).needs
	return needs == "" or planets_done.has(needs) or planets_reached.has(id)


## Marks something in the level as taken for good. False if it already was, on an earlier visit.
func take(node: Node) -> bool:
	var key := take_key(node)
	if taken.has(key): return false
	taken[key] = true
	return true


func was_taken(node: Node) -> bool:
	return taken.has(take_key(node))


func take_key(node: Node) -> String:
	var level := node.owner if node.owner else node.get_tree().current_scene
	return "%s:%s" % [level.scene_file_path, level.get_path_to(node)]
