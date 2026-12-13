class_name SetBoxSpawnPointEvent extends Event

@export var boxes_and_locations: Dictionary[Pushable, Vector2]

func activate() -> void:
	for box in boxes_and_locations: if box != null:
		box.get_node("BoxSpawnPoint").global_position = boxes_and_locations[box]
