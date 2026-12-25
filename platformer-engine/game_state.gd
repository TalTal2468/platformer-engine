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
