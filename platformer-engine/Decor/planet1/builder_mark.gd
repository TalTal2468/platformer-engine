class_name BuilderMark extends Node2D
## A builders' glyph cut into the rock, glowing faintly: easy to walk past. It marks a way in.

@export var texture: Texture2D = preload("res://Assets/Planet1/glyph.png")
@export var glow_texture: Texture2D = preload("res://Assets/Planet1/glyph_glow.png")
@export var tint := Color(0.75, 0.7, 0.8)
@export var strength := 0.35
@export var pixel_scale := 2

var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var size := Vector2(texture.get_size()) * pixel_scale
	draw_texture_rect(texture, Rect2(-size / 2.0, size), false, tint)
	# it breathes: slow, and now and then a little brighter
	var a := strength * (0.55 + 0.45 * sin(clock * 1.3)) * (1.6 if fmod(clock, 7.0) < 0.6 else 1.0)
	draw_texture_rect(glow_texture, Rect2(-size / 2.0, size), false, Color(0.45, 0.95, 0.85, clampf(a, 0.0, 1.0)))
