class_name SetPlayerSpawnpointEvent extends Event

@onready var player = get_tree().get_first_node_in_group("player")
@export var new_position := Vector2(0, 0)

func activate() -> void:
	if player:
		var player_spawn_point = player.get_node("PlayerSpawnPoint") as Marker2D
		player_spawn_point.global_position = new_position
