@tool
class_name CapeProp extends Node2D
## A thing on Cape Meridian's front, standing on the ground here: 0 lamp, 1 bench, 2 flag, 3 planter, 4 model rocket,
## 5 dish; 6 to 8 the palms, which move in the wind.

const PROPS := preload("res://Assets/earth/cape/props.png")
const PALMS := preload("res://Assets/earth/cape/palms.png")
@export_range(0, 8) var kind := 0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = position.x * 0.013
	set_process(kind >= 6 and not Engine.is_editor_hint())
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	if kind < 6:
		draw_texture_rect_region(PROPS, Rect2(-44, -200, 88, 200), Rect2(kind * 44, 0, 44, 100))
		return
	var bend := sin(clock * 0.9) * 3.0 + sin(clock * 2.3) * 1.2
	for i in 17:                                              # in slices, the higher the further it leans
		var up := 1.0 - i / 17.0
		draw_texture_rect_region(PALMS, Rect2(-100 + roundf(bend * up * up) * 2.0, -340 + i * 20, 220, 20), Rect2((kind - 6) * 110, i * 10, 110, 10))
