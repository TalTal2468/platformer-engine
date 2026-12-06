class_name ToggleObjectMovementEvent extends Event

@export var connected_objects: Array[Node] = []

func activate():
	if connected_objects: toggle_movement(connected_objects)

func deactivate():
	if connected_objects: toggle_movement(connected_objects)

func toggle_movement(objects: Array[Node]) -> void:
	for object in objects: if object:
		if object is Platform or object is Spike:
			object.moving = not object.moving
		else: toggle_movement(object.get_children())
