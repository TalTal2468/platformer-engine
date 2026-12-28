class_name KilnMirrors extends VulcanRoom
## THE KILN MIRRORS: a lamp throws a ray along the kiln wall, and each mirror
## turns it a quarter turn. Turn the three mirrors so the ray lands in the gold
## bowl at the bottom of the wall.

const ORIGIN := Vector2(120, -360)
const CELL := Vector2(180, 120)
const COLS := 4
const ROWS := 3
const MIRRORS := [Vector2i(1, 1), Vector2i(1, 0), Vector2i(3, 0)]
const TITLE := "THE KILN MIRRORS"
const SLASH := [3, 2, 1, 0]                 # right, down, left, up: a "/" mirror turns the ray to the next
const BACK := [1, 0, 3, 2]                  # a "\" mirror

var tilt := [1, 1, 0]                       # 0 = "/", 1 = "\"
var beam: Array = []

func _init():
	kind = 3

func title() -> String: return TITLE

func status() -> String:
	return "MIRRORS  %s" % ["".join(tilt.map(func(t): return "/" if t == 0 else "\\"))]

func cell(c: int, r: int) -> Vector2:
	return ORIGIN + Vector2(c * CELL.x + CELL.x * 0.5, r * CELL.y + CELL.y * 0.5)

func mirror_at(c: int, r: int) -> int:
	for i in 3:
		if MIRRORS[i].x == c and MIRRORS[i].y == r: return i
	return -1

func trace() -> void:
	beam.clear()
	var c := 0
	var r := 1
	var d := 0
	var guard := 0
	while guard < 40:
		guard += 1
		if c < 0 or c >= COLS or r < 0 or r >= ROWS:
			return
		beam.append(cell(c, r))
		var mi := mirror_at(c, r)
		if mi >= 0:
			d = (SLASH if tilt[mi] == 0 else BACK)[d]
		c += [1, 0, -1, 0][d]
		r += [0, 1, 0, -1][d]

func exit_cell() -> Vector2i:
	var c := 0
	var r := 1
	var d := 0
	for guard in 40:
		if c < 0 or c >= COLS or r < 0 or r >= ROWS: return Vector2i(c, r)
		var mi := mirror_at(c, r)
		if mi >= 0: d = (SLASH if tilt[mi] == 0 else BACK)[d]
		c += [1, 0, -1, 0][d]
		r += [0, 1, 0, -1][d]
	return Vector2i(c, r)

## Where the cadet stands to reach a mirror: just left of a lower one, just right of an upper one.
func spot(i: int) -> Vector2:
	var c = cell(MIRRORS[i].x, MIRRORS[i].y)
	return Vector2(c.x + (50.0 if MIRRORS[i].y == 0 else -50.0), -30.0)

func think(dt: float, p: Node) -> void:
	for i in 3:
		if ask("F  /  TURN THE %s MIRROR" % ("UPPER" if MIRRORS[i].y == 0 else "LOWER"), spot(i), 56.0):
			tilt[i] = 1 - tilt[i]
			Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -14)
			trace()
			if exit_cell() == Vector2i(3, 3): solve("THE RAY LANDS IN THE GOLD BOWL")

func _draw():
	art.c = self
	# the kiln wall: a grid of dark panes
	for c in COLS:
		for r in ROWS:
			var q = ORIGIN + Vector2(c * CELL.x, r * CELL.y)
			art.block(q + Vector2(4, 4), CELL - Vector2(8, 8), ART.INK)
			art.block(q + Vector2(10, 10), CELL - Vector2(20, 20), ART.SLATE)
	# the lamp on the left, throwing along row 1
	art.block(ORIGIN + Vector2(-70, 50), Vector2(46, 70), ART.INK)
	art.block(ORIGIN + Vector2(-64, 56), Vector2(34, 40), ART.RUST)
	art.label(ORIGIN + Vector2(-48, 150), "LAMP", ART.BRASS, 16)
	# the gold bowl at the bottom of the last column
	var bowl = cell(3, ROWS - 1) + Vector2(0, 80)
	art.block(bowl + Vector2(-40, -6), Vector2(80, 18), ART.INK)
	art.block(bowl + Vector2(-32, 0), Vector2(64, 12), ART.BRASS)
	art.label(bowl + Vector2(0, 40), "RECEIVER", ART.BRASS, 16)
	# the mirrors
	for i in 3:
		var p = cell(MIRRORS[i].x, MIRRORS[i].y)
		art.block(p + Vector2(-44, -44), Vector2(88, 88), ART.INK)
		art.block(p + Vector2(-38, -38), Vector2(76, 76), ART.SLATE)
		art.gear(p + Vector2(0, 46), 12, 0.0, false)
		draw_mirror(p, tilt[i])

func draw_mirror(p: Vector2, t: int):
	art.c = self
	if t == 0:
		art.line(p + Vector2(-26, 26), p + Vector2(26, -26), ART.FOIL, 7)
	else:
		art.line(p + Vector2(-26, -26), p + Vector2(26, 26), ART.FOIL, 7)

func draw_glow():
	art.c = glow
	# the ray, drawn from cell to cell
	for i in range(beam.size() - 1):
		art.line(beam[i], beam[i + 1], Color("ffd27a"), 5)
	if beam.size() > 0:
		art.disk(beam[0], 9, ART.FOIL)
	for i in 3:
		var p = cell(MIRRORS[i].x, MIRRORS[i].y)
		if tilt[i] == 0: art.line(p + Vector2(-26, 26), p + Vector2(26, -26), ART.WHITE, 4)
		else: art.line(p + Vector2(-26, -26), p + Vector2(26, 26), ART.WHITE, 4)
	var bowl = cell(3, ROWS - 1) + Vector2(0, 80)
	art.bloom(bowl, 46, Color("ffd27a66"))
	if exit_cell() == Vector2i(3, 3):
		art.bloom(bowl, 80, Color("ffe09b88"))
