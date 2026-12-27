@tool
class_name NordProp extends Node2D
@warning_ignore_start("integer_division")
## A thing on Nordhavn's quay, standing on the ground here: 0 lamp, 1 bench, 2 kick sled, 3 fire basket, 4 flag, 5 tree
## with lights, 6 crates, 7 mooring post, 8 a marker out on the ice with a crow's nest on it (top at -`tall`).

const PROPS := preload("res://Assets/earth/nordhavn/props.png")
@export_range(0, 8) var kind := 0
@export var tall := 690.0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = position.x * 0.013
	set_process(kind in [0, 3, 4, 8] and not Engine.is_editor_hint())
	if kind != 8 or Engine.is_editor_hint(): return
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(108, 14)
	shape.shape = rect
	shape.position = Vector2(0, -tall + 7)
	shape.one_way_collision = true
	body.add_child(shape)
	add_child(body)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	match kind:
		8:
			for y in range(0, int(tall), 28):
				var c := Color8(196, 60, 56) if (y / 28) % 4 < 2 else Color8(214, 220, 234)
				draw_rect(Rect2(-10, -y - 28, 20, 28), c.darkened(0.12))
				draw_rect(Rect2(-10, -y - 28, 6, 28), c)
				draw_rect(Rect2(6, -y - 28, 4, 28), c.darkened(0.4))
			for k in 8: draw_rect(Rect2(-54 + k * 5, -tall + 14 + k * 4, 108 - k * 10, 4), Color8(44, 60, 96))
			draw_rect(Rect2(-54, -tall, 108, 14), Color8(82, 108, 150))
			draw_rect(Rect2(-54, -tall, 108, 4), Color8(214, 230, 248))
			for x: float in [-44.0, 40.0]:
				draw_rect(Rect2(x, -tall + 5, 4, 6), Color(0.5, 1.0, 0.9) if fposmod(clock, 1.2) < 0.6 else Color(0.2, 0.5, 0.6))
			for k in 4: draw_rect(Rect2(-40 + k * 8, -6 - k * 4, 80 - k * 16, 8), Color8(214, 230, 248) if k > 1 else Color8(150, 176, 216))
		4:
			draw_texture_rect_region(PROPS, Rect2(-2, -200, 6, 200), Rect2(269, 0, 3, 100))
			for i in 14:
				var y := roundf(sin(clock * 4.0 - i * 0.6) * i * 0.35) * 2.0
				draw_texture_rect_region(PROPS, Rect2(4 + i * 4, -200 + y, 4, 100), Rect2(272 + i * 2, 0, 2, 50))
		_:
			if kind == 0: for k in 4: draw_rect(Rect2(-14 - k * 10, -186 - k * 8, 30 + k * 20, 28 + k * 18), Color(1.0, 0.82, 0.5, 0.045 + 0.008 * sin(clock * 3.0)))
			if kind == 3:                                       # the fire in it
				for k in 5: draw_rect(Rect2(-24 - k * 10, -76 - k * 9, 48 + k * 20, 60 + k * 14), Color(1.0, 0.5, 0.2, 0.05 + 0.01 * sin(clock * 11.0)))
				for i in 9:
					var h := 10.0 + 26.0 * absf(sin(clock * 5.0 + i * 1.7)) * (1.0 - absf(i - 4) / 6.0)
					var x := -22.0 + i * 5.0
					draw_rect(Rect2(floorf(x / 2.0) * 2.0, -46.0 - roundf(h / 2.0) * 2.0, 6, h), Color8(236, 96, 48))
					draw_rect(Rect2(floorf(x / 2.0) * 2.0, -46.0 - roundf(h / 4.0) * 2.0, 6, h * 0.5), Color8(255, 206, 110))
				for i in 6:
					var u := fposmod(clock * 0.5 + i * 0.17, 1.0)
					draw_rect(Rect2((Vector2(sin(i * 3.0 + u * 5.0) * 16.0, -60.0 - u * 110.0) / 2.0).floor() * 2.0, Vector2(2, 2)), Color(1.0, 0.7, 0.3, 1.0 - u))
			draw_texture_rect_region(PROPS, Rect2(-60, -200, 120, 200), Rect2(kind * 60, 0, 60, 100))
