@tool
class_name CuscoProp extends Node2D
## A thing on Alto Cusco's squares, standing on the ground here: 0 lamp, 1 fruit stall, 2 cloth stall, 3 urn, 4 agave,
## 5 flag, 6 bench; 7 a llama, which walks up and down `roam` px either way.

const PROPS := preload("res://Assets/earth/cusco/props.png")
const LLAMA := preload("res://Assets/earth/cusco/llama.png")
@export_range(0, 7) var kind := 0
@export var roam := 110.0
var clock := 0.0
var home := 0.0
var goal := 0.0
var rest := 0.0
var left := false
var step := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = position.x * 0.013
	home = position.x
	goal = home
	set_process(kind in [5, 7] and not Engine.is_editor_hint())
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	if kind == 7:
		rest -= delta
		if absf(goal - position.x) < 2.0:
			if rest <= -1.0: rest = 1.5 + fposmod(clock * 3.7, 3.0)
			elif rest <= 0.0:
				goal = home + roam * sin(clock * 5.3)
				step = 0.0
		elif rest <= 0.0:
			left = goal < position.x
			position.x = move_toward(position.x, goal, delta * 46.0)
			step += delta
	queue_redraw()

func _draw() -> void:
	if kind == 7:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-2 if left else 2, 2))
		draw_texture_rect_region(LLAMA, Rect2(-22, -44, 44, 44), Rect2((int(step * 6.0) % 4) * 44, 0, 44, 44))
		draw_set_transform(Vector2.ZERO)
		return
	if kind == 5:                                              # the flag, in strips, in the wind
		draw_texture_rect_region(PROPS, Rect2(-4, -200, 6, 200), Rect2(328, 0, 3, 100))
		for i in 13:
			var y := roundf(sin(clock * 4.0 - i * 0.6) * i * 0.35) * 2.0
			draw_texture_rect_region(PROPS, Rect2(2 + i * 4, -200 + y, 4, 100), Rect2(331 + i * 2, 0, 2, 50))
		return
	draw_texture_rect_region(PROPS, Rect2(-60, -200, 120, 200), Rect2(kind * 60, 0, 60, 100))
