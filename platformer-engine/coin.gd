extends Area2D
## Coin collectible: adds coins to GameState when the player touches it.
## With the Coin Magnet upgrade, nearby coins fly towards the player.

@export var value: int = 1
@export var is_collected := false

const MAGNET_PULL_SPEED := 900.0

var player: Player = null
var fetched := false          # Magpie is bringing it: it comes from anywhere


func _ready() -> void:
	add_to_group("scout_coins")
	body_entered.connect(_on_body_entered)
	player = get_tree().get_first_node_in_group("player") as Player
	if GameState.was_taken(self): queue_free()   # picked up on an earlier visit


func _physics_process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player   # on TRITUS the coins load before the cadet
	if is_collected or not is_instance_valid(player):
		return
	if player.magnet_radius <= 0.0 and not fetched:
		return
	if fetched or global_position.distance_to(player.global_position) <= player.magnet_radius:
		global_position = global_position.move_toward(
			player.global_position + Vector2(0, -20),
			MAGNET_PULL_SPEED * (1.0 + 0.35 * Upgrades.get_level("magnet")) * delta
		)


func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return

	var collector := body as Player
	if collector == null:
		return

	is_collected = true
	GameState.take(self)
	collector.collect_coin(value)
	queue_free()
