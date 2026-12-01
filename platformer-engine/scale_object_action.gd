extends Node

@export var connected_objects: Node2D = null
@export var new_scale := Vector2.ONE
var original_scale = Vector2.ONE

func _ready() -> void:
	if connected_objects:
		original_scale = connected_objects.scale

func on_press():
	if connected_objects: scale_objects(new_scale)

func on_release():
	if connected_objects: scale_objects(original_scale)

func scale_objects(target_scale: Vector2) -> void:
	connected_objects.scale = target_scale

# need to make this use a tween to grow / shrink
