class_name GorgeView extends HillsView
## What lies behind the gorge: up at the rim the mountain and its ridges; further down two walls of rock that slide past each other, a frozen
## fall here and there, and less and less light. The walls have no lower end.
const FAR := preload("res://Assets/Planet1/gorge/wall_far.png")
const FAR_TOP := preload("res://Assets/Planet1/gorge/wall_far_top.png")
const NEAR := preload("res://Assets/Planet1/gorge/wall_near.png")
const NEAR_TOP := preload("res://Assets/Planet1/gorge/wall_near_top.png")
const ICE := preload("res://Assets/Planet1/gorge/ice.png")

## A wall: `edge` is where its rim is on the screen when the camera is at the height of the ground at the start.
func rock(tex: Texture2D, top: Texture2D, eye: Vector2, size: Vector2, fx: float, fy: float, edge: float, c: Color, ice: Array) -> void:
	var w := tex.get_width() * 2.0
	var h := tex.get_height() * 2.0
	var y := roundf(size.y / 2.0 + edge - eye.y * fy)
	var x0 := roundf(-fposmod(eye.x * fx, w))
	var x := x0
	while x < size.x:
		if y > -200.0: art.draw_texture_rect(top, Rect2(x, y - 180.0, w, 180), false, c)
		var yy := y
		while yy < size.y:
			if yy + h > 0.0: art.draw_texture_rect(tex, Rect2(x, yy, w, h), false, c)
			yy += h
		x += w
	for q: Array in ice:                                            # falls that froze on it: [x, y, width, height] in the wall's own pixels
		var p := Vector2(q[0] - eye.x * fx, y + q[1]).round()
		if p.x > size.x or p.x + q[2] < 0.0 or p.y > size.y or p.y + q[3] < 0.0: continue
		var k := 0.0
		while k < q[2]:
			var t: float = k / q[2]
			var short: float = 60.0 * GroveView_r(k + q[0]) + 70.0 * absf(t - 0.5)
			art.draw_texture_rect_region(ICE, Rect2(p.x + k, p.y + 16.0 * absf(t - 0.4), 8, q[3] - short), Rect2(fposmod(k / 2.0, 92.0), 0, 4, minf((q[3] - short) / 2.0, 96.0)), c * Color(0.93, 0.97, 1.0))
			k += 8.0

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
	var s := PEAK.get_size() * 2.1
	var at := Vector2(size.x * 0.56 - s.x / 2.0 - eye.x * 0.012, size.y / 2.0 + 260.0 - s.y - eye.y * 0.05).round()
	art.draw_texture_rect(PEAK, Rect2(at, s.round()), false, c.lerp(low, 0.1))
	art.draw_rect(Rect2(0, at.y + s.y, size.x, 400), Color8(143, 178, 200) * c)
	bird(eye, size, c)
	lay(CLOUDS, eye, size, 0.05, 0.06, -120.0, Color(c, 0.6), clock * 9.0 + 500.0)
	var deep := clampf(eye.y / 2600.0, 0.0, 1.0)                      # the further down, the less light
	var far := c * Color.WHITE.lerp(Color(0.62, 0.68, 0.8), deep)
	far.a = 1.0
	rock(FAR, FAR_TOP, eye, size, 0.13, 0.22, 190.0, far.lerp(low, 0.1), [[360, 80, 88, 700], [1500, 200, 64, 520], [2050, 40, 112, 900]])
	var near := c * Color.WHITE.lerp(Color(0.55, 0.6, 0.74), deep)
	near.a = 1.0
	rock(NEAR, NEAR_TOP, eye, size, 0.3, 0.42, 420.0, near, [[900, 260, 104, 900], [2600, 120, 144, 1100], [3900, 300, 96, 800]])
