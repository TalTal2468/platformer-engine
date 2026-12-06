class_name ScaleObjectEvent extends Event

@export var connected_objects: Array[Node2D] = []
@export var new_scale := Vector2.ONE
@export var scale_duration := 0.2

var original_scales: Array[Vector2]
var active_tweens: Array[Tween]

func _ready() -> void:
	original_scales.resize(connected_objects.size())
	for i in range(connected_objects.size()):
		original_scales[i] = connected_objects[i].scale

func activate():
	if connected_objects: scale_objects(new_scale)

func deactivate():
	if connected_objects: rescale_objects()

func scale_objects(target_scale: Vector2) -> void:
	for tween in active_tweens: tween.kill()
	active_tweens.clear()
	for object in connected_objects:
		if object is CanvasItem:
			var scale_tween = create_tween()
			scale_tween.set_trans(Tween.TRANS_SINE)
			scale_tween.tween_property(object, "scale", target_scale, scale_duration)
			active_tweens.append(scale_tween)

func rescale_objects() -> void:
	for tween in active_tweens: tween.kill()
	active_tweens.clear()
	for i in range(connected_objects.size()):
		if connected_objects[i] is CanvasItem:
			var scale_tween = create_tween()
			scale_tween.set_trans(Tween.TRANS_SINE)
			scale_tween.tween_property(connected_objects[i], "scale", original_scales[i], scale_duration)
			active_tweens.append(scale_tween)
