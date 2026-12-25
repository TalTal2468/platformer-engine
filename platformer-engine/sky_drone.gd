class_name SkyDrone
extends Sprite2D
## A small drone cruising the Terra sky. Flies along a lane, bobs, blinks its light.

@export var speed := 60.0
@export var lane_y := -220.0
@export var x_min := -300.0
@export var x_max := 3300.0
@export var direction := 1.0
@export var bob := 8.0
@export var light_period := 0.9

var clock := 0.0
var phase := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -5
	phase = fmod(absf(position.x) * 0.013, TAU)
	position.y = lane_y
	if direction < 0.0:
		scale.x = -scale.x


func _process(delta: float) -> void:
	clock += delta
	position.x += speed * direction * delta

	if direction > 0.0 and position.x > x_max:
		position.x = x_min
	elif direction < 0.0 and position.x < x_min:
		position.x = x_max

	position.y = lane_y + sin(clock * 1.3 + phase) * bob

	var blink := 0.72 + 0.28 * sin(clock * light_period * TAU + phase)
	modulate = Color(1.0, 1.0, 1.0, blink)
