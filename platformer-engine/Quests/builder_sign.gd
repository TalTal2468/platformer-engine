class_name BuilderSign extends QuestConsole
## THREE OLD SIGNS: a builders' sign under one of the cities, and the groups of marks the cadet counts on it.

@export var marks: PackedInt32Array = []
var age := 0.0

func begin() -> void: age = 0.0
func run(delta: float) -> void:
	age += delta
	if age > 0.5 + total() * 0.16: win()

func total() -> int:
	var n := 0
	for m in marks: n += m
	return n

func paint() -> void:
	var n := 0
	for g in marks.size():
		var mid := Vector2(370.0 + (g - (marks.size() - 1) / 2.0) * 250.0, 210)
		view.draw_rect(Rect2(mid - Vector2(104, 112), Vector2(208, 224)), Color(0.12, 0.14, 0.18))
		view.draw_rect(Rect2(mid - Vector2(104, 112), Vector2(208, 224)), Color(0.3, 0.34, 0.4), false, 4.0)
		for i in marks[g]:
			var p := (mid + (Vector2.from_angle(-PI / 2.0 + i * TAU / marks[g]) * 62.0)).snapped(Vector2(4, 4))
			var on := age > 0.4 + n * 0.16
			n += 1
			view.draw_rect(Rect2(p - Vector2(14, 14), Vector2(28, 28)), Color(0.05, 0.06, 0.09))
			view.draw_rect(Rect2(p - Vector2(10, 10), Vector2(20, 20)), Color(0.45, 0.95, 0.85) if on else Color(0.18, 0.26, 0.28))
			if on: view.draw_rect(Rect2(p - Vector2(20, 20), Vector2(40, 40)), Color(0.45, 0.95, 0.85, 0.12))

## A slab the builders left leaning there, its marks cut into it. They glow; brighter while somebody is asked to count them.
func _draw() -> void:
	var teal := Color(0.45, 0.95, 0.85)
	var on := gone()
	var a := 1.0 if on else (0.75 + 0.25 * sin(clock * 2.2) if wanted() else 0.5)
	var w := 34.0 + marks.size() * 34.0
	var x := -w / 2.0
	for k in 3: box_at(x - 10 - k * 12, -96 - k * 5, w + 20 + k * 24, 96 + k * 5, Color(teal, 0.05 * a))
	box_at(x - 10, -8, w + 20, 8, Color8(44, 42, 60)); box_at(x - 8, -8, w + 16, 3, Color8(128, 126, 150))
	box_at(x, -80, w, 74, Color8(34, 32, 48)); box_at(x + 6, -86, w - 12, 6, Color8(34, 32, 48))
	box_at(x + 2, -78, w - 4, 70, Color8(88, 86, 108)); box_at(x + 8, -84, w - 16, 6, Color8(118, 116, 140)); box_at(x + 2, -78, 4, 70, Color8(140, 138, 164)); box_at(x + w - 8, -78, 6, 70, Color8(62, 60, 80))
	box_at(x + 8, -72, w - 16, 58, Color8(46, 46, 64)); box_at(x + 8, -72, w - 16, 2, Color8(28, 28, 42))
	for q: Array in [[4, -20, 8], [w - 22, -76, 10], [w - 12, -40, 6]]: box_at(x + float(q[0]), q[1], q[2], 2, Color8(34, 32, 48))
	for g in marks.size():
		var mid := Vector2((g - (marks.size() - 1) / 2.0) * 34.0, -44)
		box_at(roundf(mid.x) - 2, mid.y - 2, 4, 4, Color(teal, a * 0.5))
		for i in marks[g]:
			var p := (mid + Vector2.from_angle(-PI / 2.0 + i * TAU / marks[g]) * 12.0).snapped(Vector2(2, 2))
			box_at(p.x - 4, p.y - 4, 8, 8, Color(teal, 0.2 * a)); box_at(p.x - 2, p.y - 2, 4, 4, Color(teal, a))
	if on: box_at(-4, -98, 8, 4, PixelUI.GOOD)

func box_at(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)
