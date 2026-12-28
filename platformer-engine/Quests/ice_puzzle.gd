class_name IcePuzzle extends QuestConsole
## COLD STORE: a frozen floor seen from above. A crate slides until something stops it; it has to stop on the hatch.

## S the crate, G the hatch, # something frozen fast.
@export var floor_plan: PackedStringArray = []
const CELL := 50.0
const AT := Vector2(95, 58)
var crate := Vector2i.ZERO
var from := Vector2.ZERO
var u := 1.0
var slides := 0

func spot(what: String) -> Vector2i:
	for y in floor_plan.size(): if what in floor_plan[y]: return Vector2i(floor_plan[y].find(what), y)
	return Vector2i.ZERO

func _init() -> void: wide = Vector2(740, 540)
func begin() -> void:
	crate = spot("S")
	u = 1.0
	slides = 0

func open_ice(p: Vector2i) -> bool: return p.y >= 0 and p.y < floor_plan.size() and p.x >= 0 and p.x < floor_plan[0].length() and floor_plan[p.y][p.x] != "#"

func slide(p: Vector2i, d: Vector2i) -> Vector2i:
	while open_ice(p + d): p += d
	return p

func key(code: Key) -> void:
	if code == KEY_T: begin()
	var w := way(code)
	if w == Vector2i.ZERO or u < 1.0: return
	var to := slide(crate, w)
	if to == crate: return
	from = Vector2(crate)
	crate = to
	u = 0.0
	slides += 1
	blip(500.0)

func click(at: Vector2) -> void:
	var d := (at - AT) / CELL - Vector2(crate) - Vector2(0.5, 0.5)
	key(([KEY_LEFT, KEY_RIGHT][int(d.x > 0.0)]) if absf(d.x) > absf(d.y) else ([KEY_UP, KEY_DOWN][int(d.y > 0.0)]))

func run(delta: float) -> void:
	if u >= 1.0: return
	u = minf(u + delta * 14.0 / maxf(from.distance_to(Vector2(crate)), 1.0), 1.0)
	if u >= 1.0 and crate == spot("G"): win()

func paint() -> void:
	write(Vector2(500, 40), "SLIDES  %d" % slides, 20, PixelUI.TEXT_DIM)
	write(Vector2(580, 524), "T  START AGAIN", 20, PixelUI.TEXT_DIM)
	view.draw_rect(Rect2(AT - Vector2(6, 6), Vector2(floor_plan[0].length(), floor_plan.size()) * CELL + Vector2(12, 12)), Color8(60, 84, 130))
	for y in floor_plan.size(): for x in floor_plan[0].length():
		var r := Rect2(AT + Vector2(x, y) * CELL, Vector2(CELL, CELL))
		box(r, Color8(176, 212, 242) if (x + y) % 2 else Color8(190, 222, 248))
		if SideRoom.dice(x, y) > 0.6: box(Rect2(r.position + Vector2(10, 14 + (x * 7) % 20), Vector2(22, 2)), Color(1, 1, 1, 0.7))
		match floor_plan[y][x]:
			"#":
				box(r.grow(-2.0), Color8(52, 72, 116)); box(r.grow(-5.0), Color8(92, 122, 176)); box(Rect2(r.position + Vector2(5, 5), Vector2(40, 8)), Color8(236, 248, 255))
			"G":
				box(r.grow(-3.0), Color8(38, 52, 88)); box(r.grow(-9.0), PixelUI.GOLD if fmod(clock, 1.0) < 0.6 else PixelUI.GOLD.darkened(0.3)); box(r.grow(-15.0), Color8(38, 52, 88))
	var at := AT + from.lerp(Vector2(crate), u) * CELL if u < 1.0 else AT + Vector2(crate) * CELL
	box(Rect2(at + Vector2(4, 6), Vector2(42, 42)), Color8(74, 44, 34)); box(Rect2(at + Vector2(6, 4), Vector2(38, 38)), Color8(206, 122, 66)); box(Rect2(at + Vector2(6, 4), Vector2(38, 5)), Color8(244, 178, 116))
	for k in 3: box(Rect2(at + Vector2(11 + k * 11, 12), Vector2(4, 26)), Color8(150, 82, 48))

func about() -> String: return "Think backwards: which ice block could stop the crate on the hatch, and how does it get in line with it?"
func way_out() -> Array:
	var todo := [[crate if busy else spot("S"), []]]
	var seen := {}
	while not todo.is_empty():
		var s: Array = todo.pop_front()
		if s[0] == spot("G"): return s[1]
		if seen.has(s[0]): continue
		seen[s[0]] = true
		for d: Array in [[Vector2i.LEFT, "LEFT"], [Vector2i.RIGHT, "RIGHT"], [Vector2i.UP, "UP"], [Vector2i.DOWN, "DOWN"]]: todo.append([slide(s[0], d[0]), s[1] + [d[1]]])
	return []
func advice() -> String:
	var w := way_out()
	return "NOW " + ", ".join(w.slice(0, 1)) if not w.is_empty() else ""
