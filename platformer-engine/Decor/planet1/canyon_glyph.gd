class_name CanyonGlyph extends Node2D
## A carved stone panel in the canyon wall with the token's bolt on it. It glows as the token is carried near the
## rim (a hint where to throw it), and blazes once the storm has come. StormCanyon sets wake (0..1).

@export var texture: Texture2D = preload("res://Assets/Planet1/glyph.png")
@export var glow_texture: Texture2D = preload("res://Assets/Planet1/glyph_glow.png")
@export var pixel_scale := 2

var wake := 0.0
var shown := 0.0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	clock += delta
	shown = move_toward(shown, wake, delta * 1.5)
	queue_redraw()

func _draw() -> void:
	var size := Vector2(texture.get_size()) * pixel_scale
	draw_texture_rect(texture, Rect2(-size / 2.0, size), false)
	var a := shown * (0.7 + 0.3 * sin(clock * 3.0))
	if a <= 0.01: return
	draw_texture_rect(glow_texture, Rect2(-size / 2.0, size), false, Color(1, 1, 1, a))
	for i in 3: draw_circle(Vector2.ZERO, 16.0 + i * 10.0, Color(Totem.COLORS[0], 0.07 * a / (i + 1)))
