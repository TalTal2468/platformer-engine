class_name SetPlayerSpawnPointEvent extends Event

@onready var player = get_tree().get_first_node_in_group("player")
@export var new_position := Vector2(0, 0)

func activate() -> void:
	if player: player.get_node("PlayerSpawnPoint").global_position = new_position
