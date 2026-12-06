class_name RespawnBoxEvent extends Event

@export var connected_boxes: Array[Node] = []

func activate() -> void:
	if connected_boxes: reset_boxes(connected_boxes)

func reset_boxes(objects: Array[Node]) -> void:
	for object in objects: if object:
		if object is Pushable:
			object.reset_box()
		else: reset_boxes(object.get_children())
