class_name CloudsView extends RidgesView
## What lies behind it: a dark blue sky that is nearly space, the sun low over a white sea, and the heads of three far mountains in it.
func draw_all() -> void:
	var size := art.get_viewport_rect().size
	var eye := get_viewport().get_canvas_transform().affine_inverse() * (size / 2.0) - Vector2(0, eye_y)
	var top := at_hour(1).darkened(0.34)
	var low := at_hour(2).lerp(Color8(255, 226, 190), 0.28 * (1.0 - night()))
	var c := at_hour(3)
	for i in 18: art.draw_rect(Rect2(0, floorf(size.y * i / 18.0), size.x, ceilf(size.y / 18.0) + 1), top.lerp(low, smoothstep(0.0, 0.72, i / 17.0)))
	var dark := maxf(night(), 0.3)
	for i in 130:                                                  # up here a few stars never go out
		var p := Vector2(GroveView_r(i * 1.7) * size.x, GroveView_r(i * 3.1 + 5.0) * size.y * 0.5).snapped(Vector2(2, 2))
		art.draw_rect(Rect2(p, Vector2(2, 2) if i % 9 else Vector2(4, 4)), Color(1.0, 0.98, 0.9, dark * (1.0 - p.y / size.y * 1.8) * (0.55 + 0.45 * sin(clock * 1.4 + i))))
	var sun := Vector2(size.x * 0.3 - eye.x * 0.004, size.y * 0.47 - eye.y * 0.012).snapped(Vector2(2, 2))
	var day := 1.0 - night()
	for q in get_tree().get_nodes_in_group("own_sun"): if q.working if q is Rime else q.looking: day = 0.0             # (a puzzle has its own sun now)
	for q: Array in [[150.0, 0.05], [104.0, 0.08], [68.0, 0.14]]:
		for k in range(-int(q[0] / 8.0), int(q[0] / 8.0)):
			var w := roundf(sqrt(maxf(q[0] * q[0] - (k * 8.0 + 4.0) ** 2, 0.0)) / 4.0) * 4.0
			art.draw_rect(Rect2(sun.x - w, sun.y + k * 8.0, w * 2.0, 8), Color(1.0, 0.9, 0.66, q[1] * day))
	for k in range(-9, 9):
		var w := roundf(sqrt(maxf(36.0 * 36.0 - (k * 4.0 + 2.0) ** 2, 0.0)) / 2.0) * 2.0
		art.draw_rect(Rect2(sun.x - w, sun.y + k * 4.0, w * 2.0, 4), Color(1.0, 0.97, 0.84, day) if day > 0.02 else Color(0, 0, 0, 0))
	if night() > 0.0: for band in 3: for i in int(size.x / 16.0) + 1:
		var x := i * 16.0
		var y := roundf((size.y * (0.1 + band * 0.07) + sin(x * 0.004 + clock * 0.13 + band * 2.0) * 60.0 + sin(x * 0.011 - clock * 0.21 + band) * 26.0) / 4.0) * 4.0
		var a := night() * 0.2 * (0.55 + 0.45 * sin(x * 0.02 + clock * 0.6 + band * 1.3))
		for k in 4: art.draw_rect(Rect2(x, y + k * 34.0, 16, 34), Color([Color(0.4, 1.0, 0.8), Color(0.5, 0.8, 1.0), Color(0.8, 0.6, 1.0)][band], a * (1.0 - k * 0.24)))
	lay(CLOUDS, eye, size, 0.012, 0.012, -40.0, Color(c.lerp(low, 0.4), 0.7), clock * 3.0)
	lay(FAR, eye, size, 0.03, 0.02, -10.0, c.lerp(low, 0.42) * Color(0.9, 0.94, 1.0), 0.0, Color8(125, 157, 189))
	lay(SEA, eye, size, 0.05, 0.03, 60.0, c.lerp(low, 0.3), clock * 3.0, Color8(238, 245, 251) * c.lerp(low, 0.3))
	bird(eye, size, c)
	lay(NEAR, eye, size, 0.085, 0.045, 80.0, c.lerp(low, 0.16), 300.0, Color8(91, 121, 157))
	lay(SEA, eye, size, 0.12, 0.06, 190.0, c * Color(0.95, 0.97, 1.0), clock * 6.0 + 700.0, Color8(238, 245, 251))
	lay(SEA, eye, size, 0.24, 0.10, 300.0, c, clock * 10.0 + 300.0, Color8(238, 245, 251))
