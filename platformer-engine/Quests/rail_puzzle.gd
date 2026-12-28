class_name RailPuzzle extends QuestConsole
## THE OLD LINE: pieces of track to turn until the power runs from the left to the platform on the right.

const COLS := 6
const ROWS := 4
const CELL := 74.0
const AT := Vector2(148, 62)
## "-" a straight piece, "L" a curve, "." nothing; the power comes in on the left of row 1 and must leave on the right of row 2.
const PIECES := ["-L-LL.", "-LL-L-", "LLLLL-", ".LL-LL"]
var turned := []                    # quarter turns of every piece
var power := {}
var pick := Vector2i(0, 1)

func begin() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	turned.clear()
	for i in COLS * ROWS: turned.append(r.randi() % 4)
	flow()

## The two sides a piece joins (0 up, 1 right, 2 down, 3 left).
func ends(p: Vector2i) -> Array:
	if p.x < 0 or p.y < 0 or p.x >= COLS or p.y >= ROWS: return []
	var t: int = turned[p.y * COLS + p.x]
	match PIECES[p.y][p.x]:
		"-": return [(1 + t) % 4, (3 + t) % 4]
		"L": return [t % 4, (1 + t) % 4]
	return []

const SIDES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
func flow() -> bool:
	power.clear()
	var at := Vector2i(0, 1)
	var from := 3
	while from in ends(at) and not power.has(at):
		power[at] = true
		var two := ends(at)
		var out: int = two[0] if two[1] == from else two[1]
		if at == Vector2i(COLS - 1, 2) and out == 1: return true
		at += SIDES[out]
		from = (out + 2) % 4
	return false

func turn() -> void:
	if PIECES[pick.y][pick.x] == ".": return
	turned[pick.y * COLS + pick.x] = (turned[pick.y * COLS + pick.x] + 1) % 4
	blip(520.0 + 40.0 * power.size())
	if flow(): win()

func key(code: Key) -> void:
	var w := way(code)
	if w != Vector2i.ZERO: pick = Vector2i(posmod(pick.x + w.x, COLS), posmod(pick.y + w.y, ROWS))
	elif code in [KEY_F, KEY_SPACE, KEY_ENTER]: turn()

func click(at: Vector2) -> void:
	var c := Vector2i(((at - AT) / CELL).floor())
	if c.x < 0 or c.y < 0 or c.x >= COLS or c.y >= ROWS: return
	pick = c
	turn()

func paint() -> void:
	for y in ROWS: for x in COLS:
		var r := Rect2(AT + Vector2(x, y) * CELL, Vector2(CELL - 4, CELL - 4))
		box(r, Color(0.06, 0.12, 0.14) if PIECES[y][x] != "." else Color(0.03, 0.07, 0.09))
		var on := power.has(Vector2i(x, y))
		var c := r.get_center()
		var tint := PixelUI.GOLD if on else Color8(96, 116, 130)
		var two := ends(Vector2i(x, y))
		if not two.is_empty():
			var a := Vector2(SIDES[two[0]])
			var z := Vector2(SIDES[two[1]])
			for d: Vector2 in [a, z]: for k in 3:                   # sleepers
				var across := Vector2(absf(d.y), absf(d.x))
				box(Rect2(c + d * (8.0 + k * 11.0) - Vector2(2, 2) - across * 14.0, Vector2(4, 4) + across * 28.0), tint.darkened(0.5))
			if a == -z: for s: float in [-9.0, 9.0]: line(c - a * 35.0 + Vector2(a.y, a.x) * s, c + a * 35.0 + Vector2(a.y, a.x) * s, tint)
			else: for s: float in [-9.0, 9.0]:
				line(c + a * 35.0 + z * s, c + (a + z) * s, tint)
				line(c + (a + z) * s, c + z * 35.0 + a * s, tint)
		if Vector2i(x, y) == pick and not won: view.draw_rect(r.grow(1.0), PixelUI.TEXT, false, 2.0)
	for q: Array in [[AT.x - 52.0, 1, "POWER"], [AT.x + COLS * CELL + 4.0, 2, "LAMPS"]]:
		var on: bool = q[2] == "POWER" or won
		box(Rect2(q[0], AT.y + q[1] * CELL + 12, 44, 32), PixelUI.GOLD if on else PixelUI.BORDER_DIM)
		write(Vector2(q[0], AT.y + q[1] * CELL + 4), q[2], 10, PixelUI.TEXT)

func about() -> String: return "Start at POWER. Follow the bright track: where it stops, turn the next piece."
func advice() -> String: return "%d PIECES HAVE POWER. TURN THE NEXT" % power.size()
func line(a: Vector2, z: Vector2, c: Color) -> void: box(Rect2(a, Vector2.ZERO).expand(z).grow(2.0), c)
