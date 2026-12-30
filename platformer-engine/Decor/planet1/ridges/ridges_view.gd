class_name RidgesView extends HillsView
## What lies behind the icy ridges: the head of the mountain, close now, two rows of white peaks, and below them all a sea of clouds, which
## the cadet climbs out of on the last ridge. By night there is a light in the sky over it.
const FAR := preload("res://Assets/Planet1/ridges/ridge_far.png")
const NEAR := preload("res://Assets/Planet1/ridges/ridge_near.png")
const SEA := preload("res://Assets/Planet1/ridges/sea.png")

func draw_all() -> void:
	var size := art.get_viewport_rect().size
	var eye := get_viewport().get_canvas_transform().affine_inverse() * (size / 2.0) - Vector2(0, eye_y)
	var top := at_hour(1)
	var low := at_hour(2)
	var c := at_hour(3)
	for i in 14: art.draw_rect(Rect2(0, floorf(size.y * i / 14.0), size.x, ceilf(size.y / 14.0) + 1), top.lerp(low, i / 13.0))
	var dark := night()
	if dark > 0.0:
		for i in 120:
			var p := Vector2(GroveView_r(i * 1.7) * size.x, GroveView_r(i * 3.1 + 5.0) * size.y * 0.62).snapped(Vector2(2, 2))
			art.draw_rect(Rect2(p, Vector2(2, 2) if i % 9 else Vector2(4, 4)), Color(1.0, 0.98, 0.9, dark * (0.5 + 0.5 * sin(clock * 1.4 + i))))
		for band in 3:                                                # the light: three curtains, in strips
			for i in int(size.x / 16.0) + 1:
				var x := i * 16.0
				var w := sin(x * 0.004 + clock * 0.13 + band * 2.0) * 60.0 + sin(x * 0.011 - clock * 0.21 + band) * 26.0
				var y := roundf((size.y * (0.13 + band * 0.07) + w) / 4.0) * 4.0
				var a := dark * 0.2 * (0.55 + 0.45 * sin(x * 0.02 + clock * 0.6 + band * 1.3))
				var tone: Color = [Color(0.4, 1.0, 0.8), Color(0.5, 0.8, 1.0), Color(0.8, 0.6, 1.0)][band]
				for k in 4: art.draw_rect(Rect2(x, y + k * 34.0, 16, 34), Color(tone, a * (1.0 - k * 0.24)))
	lay(CLOUDS, eye, size, 0.015, 0.02, -360.0, Color(c, 0.9), clock * 5.0)
	var s := PEAK.get_size() * 1.5
	var at := Vector2(size.x * 0.6 - s.x / 2.0 - eye.x * 0.009, size.y / 2.0 + 150.0 - s.y - eye.y * 0.03).round()
	art.draw_texture_rect(PEAK, Rect2(at, s.round()), false, c * Color(1.0, 0.94, 1.12))
	art.draw_rect(Rect2(0, at.y + s.y, size.x, 400), Color8(150, 184, 210) * c)
	bird(eye, size, c)
	lay(FAR, eye, size, 0.05, 0.05, -130.0, c.lerp(low, 0.16), 0.0, Color8(125, 157, 189))
	lay(CLOUDS, eye, size, 0.06, 0.05, -40.0, Color(c, 0.6), clock * 9.0 + 500.0)
	lay(SEA, eye, size, 0.09, 0.08, 170.0, c * Color(0.9, 0.95, 1.0), clock * 4.0, Color8(238, 245, 251) * Color(0.9, 0.95, 1.0))
	lay(NEAR, eye, size, 0.17, 0.10, 60.0, c, 0.0, Color8(91, 121, 157))
	lay(SEA, eye, size, 0.26, 0.15, 300.0, c, clock * 9.0 + 300.0, Color8(238, 245, 251))
