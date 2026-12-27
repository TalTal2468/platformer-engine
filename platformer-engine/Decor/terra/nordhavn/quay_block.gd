@tool
class_name QuayBlock extends StoneBlock
## Nordhavn's ground: a quay of concrete slabs, or the shore's own rock (`rock`), with snow on whatever is open to the sky.
## Works as a StoneBlock does (size, back, cover, found).

const QUAY := preload("res://Assets/earth/nordhavn/quay.png")
const SHORE := preload("res://Assets/earth/nordhavn/cliff.png")
const SNOW := preload("res://Assets/earth/nordhavn/snow.png")

func _draw() -> void:
	var o := global_position
	var e := o + size
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	draw_texture_rect_region(SHORE if rock else QUAY, Rect2(Vector2.ZERO, size / 2.0), Rect2(o / 2.0, size / 2.0), Color(0.45, 0.45, 0.6) if back else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	for i in 12:                                                    # darker the deeper, whichever block it is
		var y := maxf(60.0 + i * 26.0 - o.y, 0.0)
		if y < size.y: draw_rect(Rect2(0, y, size.x, size.y - y), Color(0.04, 0.05, 0.13, 0.1))
	if back:
		for s in open(o.x, e.x, false, o.y - 1.0): for i in 5: draw_rect(Rect2(s.x - o.x, 0, s.y - s.x, 40 - i * 8), Color(0.02, 0.03, 0.1, 0.13))
		return
	var ink := Color8(20, 24, 50)
	for s in open(o.y, e.y, true, o.x - 1.0): side(s.x - o.y, s.y - s.x, 0.0, 1.0, Color(0.7, 0.85, 1.0, 0.3), ink)
	for s in open(o.y, e.y, true, e.x + 1.0): side(s.x - o.y, s.y - s.x, size.x, -1.0, Color(0.02, 0.04, 0.16, 0.32), ink)
	for s in open(o.x, e.x, false, e.y + 1.0):
		draw_rect(Rect2(s.x - o.x, size.y - 4, s.y - s.x, 4), ink)
		for i in int((s.y - s.x) / 26.0):                          # icicles
			var h := 6.0 + 8.0 * floorf(4.0 * fposmod((s.x + i * 26.0) * 0.0137, 1.0))
			var x := s.x - o.x + 6.0 + i * 26.0 + 2.0 * floorf(5.0 * fposmod((s.x + i) * 0.377, 1.0))
			draw_rect(Rect2(x, size.y, 4, h * 0.6), Color8(150, 200, 236))
			draw_rect(Rect2(x, size.y + h * 0.6, 2, h * 0.4), Color8(196, 230, 248))
	for s in open(o.x, e.x, false, o.y - 1.0):
		var from := s.x - o.x
		var w := s.y - s.x
		if not rock:                                                # the edge: steel, striped for the trucks, and lamps let in under it
			draw_rect(Rect2(from, 6, w, 14), Color8(52, 62, 98))
			draw_rect(Rect2(from, 6, w, 2), Color8(150, 172, 206))
			for x in range(int(ceilf(s.x / 24.0)) * 24, int(s.y) - 12, 24): draw_rect(Rect2(x - o.x, 10, 12, 6), Color8(196, 146, 62))
			draw_rect(Rect2(from, 18, w, 4), Color8(26, 24, 48))
			for x in range(int(ceilf(s.x / 96.0)) * 96 + 20, int(s.y) - 24, 96):
				for k in 3: draw_rect(Rect2(x - o.x - 6 - k * 6, 24 - k * 2, 28 + k * 12, 14 + k * 8), Color(0.4, 1.0, 0.95, 0.06))
				draw_rect(Rect2(x - o.x, 26, 16, 6), Color(0.45, 0.95, 0.92))
				draw_rect(Rect2(x - o.x, 26, 16, 2), Color(0.88, 1.0, 1.0))
		draw_set_transform(Vector2(from, -14), 0.0, Vector2(2, 2))
		draw_texture_rect_region(SNOW, Rect2(0, 0, w / 2.0, 14), Rect2(s.x / 2.0, 0, w / 2.0, 14))
		draw_set_transform(Vector2.ZERO)
