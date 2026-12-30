@tool
class_name HillsPlant extends Node2D
## What grows and lies about in the foothills, in the green of the place where it stands. Tall ones move a little in the wind.
enum What {FERN, FERNS, BERRIES, SHRUB, HEATHER, GRASS, STONES, ROCK, SLAB, THISTLE}
@export var what := What.FERN
@export var flip := false
@export var big := 2.0
const ART := preload("res://Assets/Planet1/hills/plants.png")
const SOFT := [What.FERN, What.HEATHER, What.GRASS, What.THISTLE]
var clock := 0.0
var bend := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = global_position.x * 0.013
	set_process(what in SOFT and not Engine.is_editor_hint())

func _process(delta: float) -> void:
	clock += delta
	var now := roundf(sin(clock * 1.3) * 2.0 + sin(clock * 2.9) * 0.8)
	if now != bend:
		bend = now
		queue_redraw()

func _draw() -> void:
	var y := HillsGround.green(global_position.x) * 40
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1 if flip else 1, 1))
	for k in 4:                                          # in four strips: the top leans the most
		draw_texture_rect_region(ART, Rect2(-24.0 * big + bend * (3 - k) * 0.7, (-38.0 + k * 10.0) * big, 48.0 * big, 10.0 * big), Rect2(what * 48, y + k * 10, 48, 10))
