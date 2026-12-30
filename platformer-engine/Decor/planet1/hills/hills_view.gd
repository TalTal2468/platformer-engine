class_name HillsView extends CanvasLayer
## What lies behind the foothills: the mountain, which grows as one comes nearer, two rows of hills, green downs with pines, clouds, and a
## bird of prey going round. Day and night go by as outside the wood. Drawn in screen pixels from where the camera is (see GroveView).
const PEAK := preload("res://Assets/Planet1/hills/peak.png")
const RIDGE := preload("res://Assets/Planet1/hills/ridge.png")
const HILLS := preload("res://Assets/Planet1/hills/hills2.png")
const MEADOW := preload("res://Assets/Planet1/hills/meadow.png")
const BIRD := preload("res://Assets/Planet1/hills/bird.png")
const CLOUDS := preload("res://Assets/Planet1/grove/clouds.png")
@export var tint: NodePath
@export var eye_y := -500.0
@export var road := 19000.0                 ## how long the way through is
var art: Node2D
var clock := 0.0
var hour := 0.06

func _ready() -> void:
	add_to_group("hills_view")
	layer = -100
	process_priority = 100
	art = Node2D.new()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.draw.connect(draw_all)
	add_child(art)

func at_hour(what: int) -> Color:
	var h := GroveView.HOURS
	for i in range(1, h.size()):
		if hour <= h[i][0]: return (h[i - 1][what] as Color).lerp(h[i][what], (hour - h[i - 1][0]) / (h[i][0] - h[i - 1][0]))
	return h[0][what]

func night() -> float: return clampf((0.75 - at_hour(3).r) / 0.35, 0.0, 1.0)

func _process(delta: float) -> void:
	clock += delta
	hour = fposmod(hour + delta / GroveView.DAY_LONG, 1.0)
	var t := get_node_or_null(tint) as CanvasModulate
	if t: t.color = at_hour(3)
	art.queue_redraw()

func lay(tex: Texture2D, eye: Vector2, size: Vector2, fx: float, fy: float, base: float, c: Color, drift := 0.0, under := Color.TRANSPARENT) -> void:
	var w := tex.get_width() * 2.0
	var y := roundf(size.y / 2.0 + base - eye.y * fy)
	var x := roundf(-fposmod(eye.x * fx + drift, w))
	while x < size.x:
		art.draw_texture_rect(tex, Rect2(x, y, w, tex.get_height() * 2.0), false, c)
		x += w
	var low := y + tex.get_height() * 2.0
	if under.a > 0.0 and low < size.y: art.draw_rect(Rect2(0, low, size.x, size.y - low), under * c)

func draw_all() -> void:
	var size := art.get_viewport_rect().size
	var eye := get_viewport().get_canvas_transform().affine_inverse() * (size / 2.0) - Vector2(0, eye_y)
	var top := at_hour(1)
	var low := at_hour(2)
	var c := at_hour(3)
	for i in 14: art.draw_rect(Rect2(0, floorf(size.y * i / 14.0), size.x, ceilf(size.y / 14.0) + 1), top.lerp(low, i / 13.0))
	var dark := night()
	if dark > 0.0: for i in 90:
		var p := Vector2(GroveView_r(i * 1.7) * size.x, GroveView_r(i * 3.1 + 5.0) * size.y * 0.62).snapped(Vector2(2, 2))
		art.draw_rect(Rect2(p, Vector2(2, 2) if i % 9 else Vector2(4, 4)), Color(1.0, 0.98, 0.9, dark * (0.5 + 0.5 * sin(clock * 1.4 + i))))
	lay(CLOUDS, eye, size, 0.015, 0.02, -330.0, Color(c, 0.9), clock * 5.0)
	# the mountain: once only, a little nearer with every step
	var u := clampf(eye.x / road, 0.0, 1.0)
	var k := 1.35 + 0.6 * u
	var s := PEAK.get_size() * k
	var at := Vector2(size.x * (0.74 - 0.2 * u) - s.x / 2.0, size.y / 2.0 + 230.0 - s.y - eye.y * 0.035).round()
	art.draw_texture_rect(PEAK, Rect2(at, s.round()), false, c.lerp(low, 0.12))
	art.draw_rect(Rect2(0, at.y + s.y, size.x, 200), Color8(134, 183, 189) * c)
	if dark > 0.3:                                                  # one small light, high up on it. Nobody lives there
		var q := at + Vector2(505, 178) * k
		if fmod(clock, 7.0) > 0.4: for r: Array in [[7.0, 0.16], [3.0, 0.9]]: art.draw_rect(Rect2(q - Vector2(r[0], r[0]), Vector2(r[0], r[0]) * 2.0), Color(0.5, 1.0, 0.88, r[1] * dark))
	lay(RIDGE, eye, size, 0.06, 0.05, -10.0, c.lerp(low, 0.08), 0.0, Color8(143, 195, 196))
	bird(eye, size, c)
	lay(CLOUDS, eye, size, 0.05, 0.05, -170.0, Color(c, 0.6), clock * 9.0 + 500.0)
	var dry := c * Color.WHITE.lerp(Color(1.1, 1.0, 0.8), u)          # the further up, the drier
	lay(HILLS, eye, size, 0.13, 0.09, 40.0, dry, 0.0, Color8(111, 159, 132))
	lay(MEADOW, eye, size, 0.27, 0.16, 120.0, dry, 0.0, Color8(106, 154, 90))

func GroveView_r(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func bird(eye: Vector2, size: Vector2, c: Color) -> void:
	var a := clock * 0.32
	var p := Vector2(size.x * 0.4 + cos(a) * 260.0 - fposmod(eye.x * 0.03, 200.0), size.y * 0.27 + sin(a) * 46.0 - eye.y * 0.04).snapped(Vector2(2, 2))
	var turn := cos(a)                                              # it soars, leans into the turn, and beats its wings now and then
	var f := 0
	if fmod(clock, 9.0) > 7.0: f = 2 + int(clock * 9.0) % 4
	elif absf(turn) > 0.75: f = 1
	art.draw_texture_rect_region(BIRD, Rect2(p - Vector2(32, 16), Vector2(-64.0 if turn < 0.0 else 64.0, 32)), Rect2(f * 64, 0, 64, 32), c.lerp(Color(0.6, 0.76, 0.78), 0.25))
