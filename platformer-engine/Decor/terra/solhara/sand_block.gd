@tool
class_name SandBlock extends StoneBlock
@warning_ignore_start("integer_division")
## Solhara's ground: sandstone with a band of turquoise tiles along its edge, the desert itself (`rock`), or one of the old
## houses (`carved`: lit windows). Works as a StoneBlock does (size, back, cover, found).

const BRICK := preload("res://Assets/earth/solhara/stone.png")
const SAND := preload("res://Assets/earth/solhara/sand.png")
const DEEP := Color8(96, 46, 84)

func _draw() -> void:
	var o := global_position
	var e := o + size
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	if rock:
		draw_rect(Rect2(Vector2.ZERO, size / 2.0), DEEP)
		draw_texture_rect_region(SAND, Rect2(0, 0, size.x / 2.0, minf(size.y / 2.0, 160.0)), Rect2(o.x / 2.0, 0, size.x / 2.0, minf(size.y / 2.0, 160.0)))
	else: draw_texture_rect_region(BRICK, Rect2(Vector2.ZERO, size / 2.0), Rect2(o / 2.0, size / 2.0), Color(0.42, 0.36, 0.52) if back else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if not rock: for i in 12:
		var y := maxf(110.0 + i * 26.0 - o.y, 0.0)
		if y < size.y: draw_rect(Rect2(0, y, size.x, size.y - y), Color(0.12, 0.05, 0.16, 0.1))
	if back:
		for s in open(o.x, e.x, false, o.y - 1.0): for i in 5: draw_rect(Rect2(s.x - o.x, 0, s.y - s.x, 40 - i * 8), Color(0.08, 0.03, 0.12, 0.13))
		return
	var ink := Color8(58, 30, 62)
	for s in open(o.y, e.y, true, o.x - 1.0): side(s.x - o.y, s.y - s.x, 0.0, 1.0, Color(1.0, 0.88, 0.66, 0.35), ink)
	for s in open(o.y, e.y, true, e.x + 1.0): side(s.x - o.y, s.y - s.x, size.x, -1.0, Color(0.14, 0.04, 0.2, 0.3), ink)
	for s in open(o.x, e.x, false, e.y + 1.0): draw_rect(Rect2(s.x - o.x, size.y - 4, s.y - s.x, 4), ink)
	if carved: windows()
	for s in open(o.x, e.x, false, o.y - 1.0):
		var from := s.x - o.x
		var w := s.y - s.x
		if rock:
			for x in range(0, int(w), 4):                              # blown into ripples
				var h := roundf(2.0 + 2.0 * sin((s.x + x) * 0.021) + 2.0 * sin((s.x + x) * 0.083)) * 2.0
				draw_rect(Rect2(from + x, -h, 4, h + 4), Color8(255, 218, 152))
				draw_rect(Rect2(from + x, -h + 4, 4, 4), Color8(246, 172, 108))
			continue
		draw_rect(Rect2(from, 0, w, 6), Color8(252, 214, 160))
		draw_rect(Rect2(from, 6, w, 4), Color8(134, 84, 96))
		draw_rect(Rect2(from, 10, w, 18), Color8(30, 92, 116))
		for x in range(int(ceilf(s.x / 24.0)) * 24, int(s.y) - 20, 24):  # tiles: a star, and a star
			var q := x - o.x
			draw_rect(Rect2(q + 6, 12, 12, 14), Color8(84, 240, 226))
			draw_rect(Rect2(q + 4, 14, 16, 10), Color8(84, 240, 226))
			draw_rect(Rect2(q + 9, 16, 6, 6), Color8(255, 206, 120))
		draw_rect(Rect2(from, 28, w, 4), Color8(134, 84, 96))

func windows() -> void:
	for y in range(56, int(size.y) - 50, 66):
		for x in range(24, int(size.x) - 40, 58):
			var on := (x / 58 + y / 66 * 3) % 4 != 1
			draw_rect(Rect2(x - 4, y - 4, 32, 46), Color8(134, 84, 96))
			draw_rect(Rect2(x, y + 4, 24, 34), Color8(255, 206, 120) if on else Color8(34, 24, 66))
			draw_rect(Rect2(x + 4, y, 16, 4), Color8(255, 206, 120) if on else Color8(34, 24, 66))
			for k in 3: draw_rect(Rect2(x + 4 + k * 7, y, 2, 38), Color8(110, 62, 82))
			for k in 3: draw_rect(Rect2(x, y + 8 + k * 10, 24, 2), Color8(110, 62, 82))
