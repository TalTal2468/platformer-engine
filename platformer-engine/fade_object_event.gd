class_name FadeObjectEvent extends Event

@export var connected_objects: Array[Node2D] = []
@export var start_objects_faded := false
@export var disable_object_hitbox_on_fade := true
@export var fade_duration := 0.2
var active_tweens: Array[Tween] = []

func _ready() -> void:
	if start_objects_faded: fade_objects_out(0.0)

func activate() -> void:
	if connected_objects:
		if start_objects_faded: fade_objects_in()
		else: fade_objects_out()

func deactivate() -> void:
	if connected_objects:
		if start_objects_faded: fade_objects_out()
		else: fade_objects_in()

func fade_objects_out(custom_duration := -1.0) -> void:
	for tween in active_tweens: tween.kill()
	active_tweens.clear()
	for object in connected_objects:
		var acting_duration = fade_duration if custom_duration < 0.0 else custom_duration
		if object is CanvasItem:
			var fade_tween = create_tween()
			fade_tween.tween_property(object, "modulate:a", 0.0, acting_duration)
			if disable_object_hitbox_on_fade:
				fade_tween.tween_callback(set_hitbox.bind(object, false))
			active_tweens.append(fade_tween)

func fade_objects_in() -> void:
	for tween in active_tweens: tween.kill()
	active_tweens.clear()
	for object in connected_objects:
		if object is CanvasItem:
			if disable_object_hitbox_on_fade: set_hitbox(object, true)
			var fade_tween = create_tween()
			fade_tween.tween_property(object, "modulate:a", 1.0, fade_duration)
			active_tweens.append(fade_tween)

func set_hitbox(object, state: bool) -> void:
	if object is CollisionShape2D or object is CollisionPolygon2D:
		object.set_deferred("disabled", not state)
	else: for object_child in object.get_children():
		set_hitbox(object_child, state)
