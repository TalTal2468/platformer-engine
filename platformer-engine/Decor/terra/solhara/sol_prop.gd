@tool
class_name SolProp extends Node2D
## A thing in Solhara's plaza, standing on the ground here: 0 palm, 1 lamp, 2 bench, 3 jars, 4 flag, 5 flowers, 6 lantern,
## 7 crates.

const PROPS := preload("res://Assets/earth/solhara/props.png")
@export_range(0, 7) var kind := 0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = position.x * 0.013
	set_process(kind in [0, 1, 4, 6] and not Engine.is_editor_hint())

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	if kind == 4:
		draw_texture_rect_region(PROPS, Rect2(-20, -200, 4, 200), Rect2(250, 0, 2, 100))
		for i in 15:
			var y := roundf(sin(clock * 4.0 - i * 0.6) * i * 0.3) * 2.0
			draw_texture_rect_region(PROPS, Rect2(-16 + i * 4, -200 + y, 4, 60), Rect2(252 + i * 2, 0, 2, 30))
		return
	if kind == 0:                                                      # its head moves in the wind
		var s := 2.0 * roundf(sin(clock * 1.1) * 1.2)
		for j in 25: draw_texture_rect_region(PROPS, Rect2(-60 + roundf(s * (1.0 - j / 25.0) / 2.0) * 2.0, -200 + j * 8, 120, 8), Rect2(0, j * 4, 60, 4))
		return
	if kind in [1, 6]:
		var at := Vector2(0, -170) if kind == 1 else Vector2(0, -26)
		for k in 4: draw_rect(Rect2(at.x - 18 - k * 11, at.y - 20 - k * 10, 36 + k * 22, 40 + k * 20), Color(1.0, 0.76, 0.42, 0.045 + 0.008 * sin(clock * 3.0)))
	draw_texture_rect_region(PROPS, Rect2(-60, -200, 120, 200), Rect2(kind * 60, 0, 60, 100))
