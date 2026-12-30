class_name ShadeKit extends RefCounted
## Sails of tent cloth on tall poles, and the shadow they throw: in the morning it falls to the right, in the evening to the left, and one
## column further for every step the sail hangs higher. Cold Shade and the door in the mountain go by the same rule.
const CLOTH := [Color8(232, 122, 58), Color8(250, 214, 170), Color8(232, 122, 58), Color8(214, 98, 48)]
const INK := Color8(44, 40, 52)

## Whether the sail (x: its first column, y: how many it is wide) hanging at `high` shades column `c`, `down` steps over the ground.
static func shades(sail: Vector2, high: int, c: int, down: int, morning: bool) -> bool:
	var d := high - down
	if d < 1: return false
	var from := sail.x + (d if morning else -d)
	return c >= from and c < from + sail.y

static func safe(sails: PackedVector2Array, highs: PackedInt32Array, c: int, down: int, morning: bool) -> bool:
	for i in sails.size(): if shades(sails[i], highs[i], c, down, morning): return true
	return false

## A sail between its two poles. at: the left end of its lower edge; wide: how long; foot: how far down the poles go.
static func sail(on: CanvasItem, at: Vector2, wide: float, foot: float, clock: float, picked: bool) -> void:
	for x: float in [10.0, wide - 14.0]:
		on.draw_rect(Rect2(at.x + x - 2, at.y - 14, 10, foot + 14), INK)
		on.draw_rect(Rect2(at.x + x, at.y - 12, 6, foot + 10), Color8(128, 92, 70))
		on.draw_rect(Rect2(at.x + x, at.y - 12, 2, foot + 10), Color8(176, 132, 96))
	var n := int(wide / 8.0)
	for k in n:
		var sag := roundf(sin(PI * (k + 0.5) / n) * 9.0 / 2.0) * 2.0 + roundf(sin(clock * 2.6 - k * 0.5)) * 2.0
		var c: Color = CLOTH[int(k / 3.0) % 4]
		on.draw_rect(Rect2(at.x + k * 8.0, at.y - 16 + sag, 8, 26), INK)
		on.draw_rect(Rect2(at.x + k * 8.0, at.y - 14 + sag, 8, 20), c)
		on.draw_rect(Rect2(at.x + k * 8.0, at.y - 14 + sag, 8, 4), c.lightened(0.25))
		on.draw_rect(Rect2(at.x + k * 8.0, at.y + 2 + sag, 8, 4), c.darkened(0.22))
	if picked:
		for s: float in [-1.0, 1.0]:
			var x := at.x + (0.0 if s < 0.0 else wide)
			on.draw_rect(Rect2(x - 3 + s * 12.0, at.y - 30, 6, 44), PixelUI.GOLD)
			on.draw_rect(Rect2(minf(x + s * 12.0, x), at.y - 30, 12, 6), PixelUI.GOLD)
			on.draw_rect(Rect2(minf(x + s * 12.0, x), at.y + 8, 12, 6), PixelUI.GOLD)

## The shadow it throws, in steps, down to `foot`. step: how wide a column is, high: how high one step.
static func shadow(on: CanvasItem, at: Vector2, wide: float, foot: float, step: float, high: float, morning: bool, a: float) -> void:
	var n := int(foot / 10.0)
	for k in n: on.draw_rect(Rect2(roundf((at.x + (1.0 if morning else -1.0) * step * k * 10.0 / high) / 2.0) * 2.0, at.y + k * 10.0, wide, 10), Color(0.2, 0.26, 0.56, a))

static func sun(on: CanvasItem, at: Vector2) -> void:
	for q: Array in [[64, 0.1], [48, 0.16]]: on.draw_rect(Rect2(at - Vector2(q[0], q[0]), Vector2(q[0], q[0]) * 2.0), Color(1.0, 0.86, 0.5, q[1]))
	for q: Array in [[-32, -14, 64, 28], [-14, -32, 28, 64], [-26, -26, 52, 52]]: on.draw_rect(Rect2(at.x + q[0], at.y + q[1], q[2], q[3]), Color8(255, 226, 140))
	on.draw_rect(Rect2(at - Vector2(16, 16), Vector2(32, 32)), Color8(255, 246, 214))

## The list of keys, top right.
static func keys(help: Node2D, acts: Array) -> void:
	var size := help.get_viewport_rect().size
	var box := Rect2(size.x - 316, roundf(size.y * Letterbox.SHARE) + 14.0, 300, 12 + acts.size() * 23)
	help.draw_rect(box, Color(0.05, 0.08, 0.12, 0.8))
	help.draw_rect(Rect2(box.position, Vector2(3, box.size.y)), PixelUI.GOLD)
	for i in acts.size():
		help.draw_string(GroveKit.FONT, box.position + Vector2(14, 26 + i * 23), acts[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD)
		help.draw_string(GroveKit.FONT, box.position + Vector2(98, 26 + i * 23), acts[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

static func rules(help: Node2D, lines: Array) -> void:
	var at := Vector2(16, roundf(help.get_viewport_rect().size.y * Letterbox.SHARE) + 14.0)
	list(help, at, lines, PixelUI.TEAL)

static func wide(lines: Array) -> float:
	var w := 0.0
	for s: String in lines: w = maxf(w, GroveKit.FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x)
	return w + 26.0

static func list(help: Node2D, at: Vector2, lines: Array, edge: Color, last := Color.TRANSPARENT) -> void:
	help.draw_rect(Rect2(at, Vector2(wide(lines), 12 + lines.size() * 23)), Color(0.05, 0.08, 0.12, 0.8))
	help.draw_rect(Rect2(at, Vector2(3, 12 + lines.size() * 23)), edge)
	for i in lines.size(): help.draw_string(GroveKit.FONT, at + Vector2(14, 26 + i * 23), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, last if last.a > 0.0 and i == lines.size() - 1 else PixelUI.TEXT)