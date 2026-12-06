extends Node

@export var connected_objects: Node2D = null
@export var new_scale := Vector2.ONE
@export var scale_duration := 0.2
var original_scale = Vector2.ONE
var scale_tween: Tween = null

func _ready() -> void:
	if connected_objects:
		original_scale = connected_objects.scale

func on_press():
	if connected_objects: scale_objects(new_scale)

func on_release():
	if connected_objects: scale_objects(original_scale)

func scale_objects(target_scale: Vector2) -> void:
	if connected_objects is CanvasItem:
		scale_tween = create_tween()
		scale_tween.set_trans(Tween.TRANS_SINE)
		scale_tween.tween_property(connected_objects, "scale", target_scale, scale_duration)
