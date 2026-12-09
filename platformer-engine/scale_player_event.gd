class_name ScalePlayerEvent extends Event

@onready var player = get_tree().get_first_node_in_group("player")
@export var new_scale := 1.0
@export var reset_size_on_deactivate := true
var has_cached_original_scale := false
var original_scale := 1.0

func activate() -> void:
	if player:
		if not has_cached_original_scale:
			original_scale = player.scale.x
			has_cached_original_scale = true
		player.initiate_size_change(new_scale)

func deactivate() -> void:
	if player and reset_size_on_deactivate:
		has_cached_original_scale = false
		player.initiate_size_change(original_scale)
