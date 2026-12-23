@tool
class_name Portal extends Area2D

@export var connected_portal: Portal = null
@export var just_teleported := false

func _ready() -> void:
	body_entered.connect(on_body_entered)
	body_exited.connect(on_body_exited)
	z_index = -1

func on_body_entered(body: Node2D) -> void:
	if body is Player or body is Pushable:
		teleport(body)

func on_body_exited(body: Node2D) -> void:
	if body is Player or body is Pushable:
		just_teleported = false

func teleport(body: Node2D) -> void:
	if connected_portal and not just_teleported:
		connected_portal.just_teleported = true
		body.global_position = connected_portal.global_position

func _draw() -> void:
	for i in range(50):
		var pieces := randi_range(4, 10)
		var step := TAU / float(pieces)
		for j in range (pieces):
			var start := j * step
			var end := start + step * randf_range(0.1, 1.0)
			var red_green_color := randi_range(0, 255)
			var portal_color := Color.from_rgba8(red_green_color, 150 - red_green_color, 255)
			draw_arc(Vector2.ZERO, i, start, end, 64, portal_color, randi_range(10, 20), true)
