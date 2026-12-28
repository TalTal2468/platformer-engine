class_name BulletRail extends Node2D
## Retrania's high speed line: the viaduct (its rails at this node's height) and the trains on it. One comes by every
## `every` seconds or so, near track to the right, far track to the left: sixteen carriages in a few seconds, as long as the sound of it lasts, all lit
## windows, pushing the air ahead of it.

const TRAIN := preload("res://Assets/earth/city/train.png")
const RAIL := preload("res://Assets/earth/city/rail.png")
const CAR := Vector2(132, 26)

@export var from_x := -2400.0
@export var to_x := 4300.0
@export var every := 9.0
@export var speed := 1500.0
@export var carriages := 16
@export var size := 2.0
@export var viaduct := true
@export var loud := true
@export var shade := Color.WHITE

const OUT := 2600.0                      # a train starts, and is gone, this far from the middle of the picture

var runs := [{"x": 0.0, "wait": 1.5, "on": false, "way": 1.0, "heard": false}, {"x": 0.0, "wait": 6.0, "on": false, "way": -1.0, "heard": false}]
var beams: Node2D
var glow: Node2D

func _ready() -> void:
	add_to_group("bullet_rail")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if viaduct:
		beams = Node2D.new()                                   # drawn once
		beams.draw.connect(func() -> void:
			var x := from_x
			while x < to_x:
				beams.draw_texture_rect(RAIL, Rect2(x, 0, RAIL.get_width() * size, RAIL.get_height() * size), false, shade)
				x += RAIL.get_width() * size)
		add_child(beams)
	glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)

func long() -> float: return carriages * CAR.x * size

## How long one is heard: from just before it is here until its last carriage is out of the picture, and a breath more.
func passing() -> float: return 0.9 + (long() + get_viewport_rect().size.x / get_global_transform_with_canvas().get_scale().x / 2.0) / speed + 0.8

## The middle of what the camera sees, along the line.
func middle() -> float:
	return (get_global_transform_with_canvas().affine_inverse() * (get_viewport_rect().size / 2.0)).x

func _process(delta: float) -> void:
	var mid := middle()
	for t: Dictionary in runs:
		if t.on:
			t.x += t.way * speed * delta
			var to_go: float = (mid - t.x) * t.way
			if loud and not t.heard and to_go < speed * 0.9:         # heard coming, loudest as it goes by
				t.heard = true
				if to_go > -speed: Sfx.play_part(self, "train_passing", -23.0 if t.way > 0.0 else -27.0, 6.4, passing(), 1.15, Sfx.nature_bus())
			if to_go < -OUT - long():
				t.on = false
				t.wait = every * randf_range(0.7, 1.4)
		else:
			t.wait -= delta
			if t.wait <= 0.0:
				t.on = true
				t.heard = false
				t.x = mid - t.way * OUT
	queue_redraw()
	glow.queue_redraw()

## Where the nose of that train is.
func nose(t: Dictionary) -> float: return t.x

func _draw() -> void:
	for i in [1, 0]:
		var t: Dictionary = runs[i]
		if not t.on: continue
		var y := -24.0 * size - (5.0 * size if i == 1 else 0.0)
		var tint := shade if i == 0 else shade * Color(0.72, 0.74, 0.86)
		for k in carriages:
			var end := k == 0 or k == carriages - 1
			var mid: float = nose(t) - t.way * (k + 0.5) * CAR.x * size
			var flip: float = t.way * (-1.0 if k == carriages - 1 else 1.0)
			draw_set_transform(Vector2(mid, y), 0.0, Vector2(size * flip, size))
			draw_texture_rect_region(TRAIN, Rect2(-CAR.x / 2.0, 0, CAR.x, CAR.y), Rect2(0.0 if end else CAR.x, 0, CAR.x, CAR.y), tint)
	draw_set_transform(Vector2.ZERO)

func draw_glow() -> void:
	for i in 2:
		var t: Dictionary = runs[i]
		if not t.on: continue
		var y := -13.0 * size - (5.0 * size if i == 1 else 0.0)
		var n := nose(t)
		for k in 4:                                            # its lamps, far down the line
			var far := (150.0 - k * 34.0) * size
			glow.draw_colored_polygon(PackedVector2Array([Vector2(n, y + 6.0 * size), Vector2(n + t.way * far, y - far * 0.06), Vector2(n + t.way * far, y + 12.0 * size), Vector2(n, y + 9.0 * size)]), Color(1.0, 0.97, 0.85, 0.07) * shade)
		glow.draw_rect(Rect2(minf(n, n - t.way * long()), y - 3.0 * size, long(), 5.0 * size), Color(1.0, 0.85, 0.55, 0.14) * shade)
		glow.draw_rect(Rect2(minf(n, n - t.way * long()), y + 11.0 * size, long(), 2.0 * size), Color(0.35, 0.9, 1.0, 0.5) * shade)
		var tail: float = n - t.way * long()
		for k in 12: glow.draw_rect(Rect2(tail - t.way * k * 16.0 * size - (0.0 if t.way > 0.0 else -16.0 * size) - 16.0 * size, y + 5.0 * size, 16.0 * size, 2.0 * size), Color(1.0, 0.2, 0.25, 0.5 * (1.0 - k / 12.0)) * shade)
