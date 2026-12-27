class_name LabWindow extends Control
## The sea behind a stretch of the laboratory's wall, seen only where the wall leaves it open. The water is the real
## water of that depth (lab_view.gdshader). Now and then something goes by, a long way off: never a crowd.
## Set `area` (world px) and `passers`, then add it.

const FISH := preload("res://Assets/Planet2/kelp_fish_sheet.png")
const RAY := preload("res://Assets/Planet2/stingray.png")
const JELLY := preload("res://Assets/Planet2/jelly.png")
## How far they go before they come round again: much wider than a view, so mostly there is nothing.
const ROUND := 4600.0

var area := Rect2()
var towers := true
var ground := 330.0
## Each: where in its round it starts, its speed, how deep in the window, what, how far off (0 far .. 1 near).
var passers: Array[Array] = []
## Where the wall leaves it open (world px): a place for the leviathan's eye (Stalker).
var holes: Array[Rect2] = []
var stalked: Node2D
var clock := 0.0
var step := 0.0
var near := true
var sea: ColorRect
var life: Node2D

func _ready() -> void:
	add_to_group("lab_window")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 0
	z_as_relative = false
	position = area.position
	size = area.size
	sea = ColorRect.new()
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.size = size
	var m := ShaderMaterial.new()
	m.shader = preload("res://Decor/planet2/lab_view.gdshader")
	m.set_shader_parameter("atlas", preload("res://Assets/Planet1/terrain.png"))
	m.set_shader_parameter("box", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	m.set_shader_parameter("towers", 1.0 if towers else 0.0)
	m.set_shader_parameter("ground", ground)
	sea.material = m
	add_child(sea)
	life = Node2D.new()
	life.position = -area.position                     # (drawn in world px)
	var un := CanvasItemMaterial.new()
	un.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	life.material = un
	life.draw.connect(draw_life)
	add_child(life)

func middle() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * (get_viewport_rect().size / 2.0)

func _process(delta: float) -> void:
	var mid := middle()
	near = area.grow(700.0).has_point(mid)
	visible = near
	if not near: return
	clock += delta
	(sea.material as ShaderMaterial).set_shader_parameter("cam", mid)
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		life.queue_redraw()

func draw_life() -> void:
	var mid := middle()
	for q: Array in passers:
		var x := mid.x - ROUND / 2.0 + fposmod(q[0] + q[1] * clock - mid.x * (1.0 - q[4]), ROUND)
		if absf(x - mid.x) > 760.0: continue
		var y: float = area.position.y + q[2] + sin(clock * 0.3 + q[0]) * 14.0
		var deep := clampf((y - 1500.0) / 1500.0, 0.0, 1.0)
		var c := Color(0.17, 0.33, 0.4).lerp(Color(0.06, 0.13, 0.18), deep).lerp(Color(0.045, 0.12, 0.17), 0.5 * (1.0 - q[4]))     # the water between
		life.draw_set_transform(Vector2(x, y).snapped(Vector2(2, 2)), 0.0, Vector2(signf(q[1]) * 2.0, 2.0))
		match q[3]:
			"fish": life.draw_texture_rect_region(FISH, Rect2(-35, -23, 70, 46), Rect2(int(clock * 5.0 + q[0]) % 8 * 70, 0, 70, 46), c)
			"ray":
				life.draw_texture_rect_region(RAY, Rect2(-36, -24, 72, 48), Rect2(int(clock * 5.0 + q[0]) % 8 * 72, 0, 72, 48), c)
				for k in 22: life.draw_rect(Rect2(-22 - k, roundf(sin(clock * 2.0 - k * 0.3) * k * 0.08), 1, 1), c.darkened(0.45))
			"jelly":
				life.draw_texture_rect_region(JELLY, Rect2(-14, -10, 28, 20), Rect2(([0, 1, 2, 1][int(clock * 1.8) % 4] as int) * 28, 0, 28, 20), c.lightened(0.18))
				for a in 4: for k in 9: life.draw_rect(Rect2(-6 + a * 4 + roundf(sin(clock * 1.4 - k * 0.5 + a) * k * 0.3), 8 + k * 2, 1, 2), Color(c.lightened(0.12), 0.75 - k * 0.07))
	life.draw_set_transform(Vector2.ZERO)
