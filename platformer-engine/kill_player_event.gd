class_name KillPlayerEvent extends Event

@onready var player = get_tree().get_first_node_in_group("player")

func activate() -> void: if player: player.die()
