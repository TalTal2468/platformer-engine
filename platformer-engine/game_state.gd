extends Node
## Autoload (name it GameState). Remembers progress between scenes.

signal wood_changed(new_amount: int)
signal coins_changed(new_amount: int)

var solved := {}   # e.g. {"guardian_1": true}
var insight := 1   # RPG stat: number of hints per duel

var wood_count: int = 0
var coins: int = 0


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


# ---------------------------------------------------------------- the journey (see Ship/)
const STARS := preload("res://Ship/star_system.gd")

var planets_done := {}     # planets whose story is finished, e.g. {"arcadia": true}
var ship_seen := false     # the opening cutscene aboard the ship has played
var news := ""             # a planet finished since the star map was last open (it plays the unlock)
var taken := {}            # coins picked up and ore paid for, so revisiting a planet doesn't pay twice


func finish_planet(id: String) -> void:
	if planets_done.has(id): return
	planets_done[id] = true
	news = id


func planet_unlocked(id: String) -> bool:
	var needs: String = STARS.find(id).needs
	return needs == "" or planets_done.has(needs)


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
