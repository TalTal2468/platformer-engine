class_name CheckpointEvent extends Event
## Moves the player's respawn point to respawn_point (or to the parent node if none is set).

@export var respawn_point: Node2D

func activate() -> void:
	var player = get_tree().get_first_node_in_group("player")
	var target: Node2D = respawn_point if respawn_point else get_parent() as Node2D
	if player and target:
		player.get_node("PlayerSpawnPoint").global_position = target.global_position
