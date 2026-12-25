class_name Hologram extends Node2D
## Floor projector showing a spinning wireframe planet with an orbiting moon and a caption.
## The display flickers, bobs and glitches now and then.

@export var tint := Color(0.12, 0.68, 0.92)
@export var caption := "ARRO":
	set(v):
		caption = v
		if is_node_ready(): $Display/Caption.text = v
@export var glitch_chance := 0.35   # glitches per second, roughly

const RING_RADIUS := Vector2(21, 10)
@onready var display: Node2D = $Display
@onready var globe: AnimatedSprite2D = $Display/Globe
@onready var moon: CanvasItem = $Display/Moon
var t := 0.0
var glitch := 0.0
var base_pos := Vector2.ZERO

func _ready() -> void:
	base_pos = display.position
	$Display/Caption.text = caption
	globe.play()
	t = randf() * 10.0

func _process(delta: float) -> void:
	t += delta
	var a := 0.88 + 0.06 * sin(t * 11.0) + 0.04 * sin(t * 27.0)
	glitch -= delta
	if glitch <= 0.0 and randf() < delta * glitch_chance: glitch = 0.09
	var shift := 0.0
	if glitch > 0.0:
		a *= 0.35
		shift = 2.0
	display.position = base_pos + Vector2(shift, round(sin(t * 1.7) * 1.5))
	display.modulate = Color(tint.r, tint.g, tint.b, a)
	var u := t * 1.1
	moon.position = globe.position + Vector2(RING_RADIUS.x * cos(u), RING_RADIUS.y * sin(u)) - Vector2(1, 1)
	# hide the moon while it passes behind the planet
	moon.visible = not (sin(u) < 0.0 and absf(cos(u) * RING_RADIUS.x) < 12.0)
