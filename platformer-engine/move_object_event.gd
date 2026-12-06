class_name MoveObjectEvent extends Event

@export var connected_objects: Array[Node2D] = []
@export var offset: Vector2 = Vector2.ZERO
@export var move_duration := 1.0
@export var change_global_position := false

var active_tweens: Array[Tween] = []
var original_positions: Array[Vector2]
var property: String

func _ready() -> void:
	property = "global_position" if change_global_position else "position"
	original_positions.resize(connected_objects.size())
	for i in range(connected_objects.size()):
		var object = connected_objects[i]
		if object: original_positions[i] = object.get(property)

func activate() -> void:
	move_to(offset)

func deactivate() -> void:
	move_to(Vector2.ZERO)

func move_to(given_offset):
	for tween in active_tweens: tween.kill()
	active_tweens.clear()
	for i in range(connected_objects.size()):
		var object =  connected_objects[i]
		if object:
			var movement_tween = create_tween()
			movement_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			movement_tween.set_trans(Tween.TRANS_SINE)
			movement_tween.tween_property(object, property, original_positions[i] + given_offset, move_duration)
			active_tweens.append(movement_tween)
