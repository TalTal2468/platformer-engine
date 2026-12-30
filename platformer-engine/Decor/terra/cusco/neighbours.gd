class_name Neighbours
## The people who live up the slope behind Alto Cusco, suited like everybody, in shawls and hats of their own: somebody at the window, watering the flowers, waving, shaking out a
## rug, two of them talking, a cat on the sill, someone passing behind the curtain, and smoke from the kitchens.
## AndesSky paints them on its city; the places are windows in city.png (their upper left corner, in its own pixels).

const WIDE := 1600                    # the city's picture, before it comes round again
const SILLS: Array[Vector2i] = [      # windows with flowers under them
	Vector2i(380, 331), Vector2i(1123, 445), Vector2i(1360, 312), Vector2i(66, 410), Vector2i(494, 367), Vector2i(176, 350), Vector2i(1372, 469), Vector2i(1166, 444),
	Vector2i(1277, 479), Vector2i(118, 452), Vector2i(1533, 459), Vector2i(825, 451), Vector2i(432, 348), Vector2i(1221, 338), Vector2i(431, 406), Vector2i(12, 524),
	Vector2i(1481, 530), Vector2i(1039, 482), Vector2i(1024, 350), Vector2i(996, 456), Vector2i(862, 334), Vector2i(1571, 411), Vector2i(642, 475), Vector2i(738, 413),
	Vector2i(1506, 420), Vector2i(1373, 342), Vector2i(1318, 455), Vector2i(410, 493), Vector2i(1093, 405), Vector2i(288, 464), Vector2i(1450, 353), Vector2i(1546, 489),
	Vector2i(219, 463), Vector2i(741, 469), Vector2i(1281, 396), Vector2i(690, 474), Vector2i(764, 447), Vector2i(464, 433), Vector2i(535, 481), Vector2i(617, 407),
	Vector2i(9, 466), Vector2i(1264, 449), Vector2i(369, 405), Vector2i(508, 408), Vector2i(1017, 518), Vector2i(583, 363), Vector2i(1327, 378), Vector2i(353, 484)]
const CURTAINS: Array[Vector2i] = [   # and without
	Vector2i(234, 516), Vector2i(986, 418), Vector2i(106, 475), Vector2i(677, 338), Vector2i(483, 510), Vector2i(842, 405), Vector2i(238, 399), Vector2i(919, 413),
	Vector2i(1454, 482), Vector2i(956, 480), Vector2i(1128, 495), Vector2i(878, 380), Vector2i(1001, 396), Vector2i(803, 477), Vector2i(1551, 341)]
const CHIMNEYS: Array[Vector2i] = [Vector2i(126, 419), Vector2i(233, 497), Vector2i(426, 451), Vector2i(786, 429), Vector2i(686, 441), Vector2i(963, 448)]
const SUIT: Array[Color] = [Color8(232, 226, 216), Color8(224, 128, 104), Color8(110, 176, 178), Color8(240, 196, 104), Color8(168, 134, 206)]
const EYES: Array[Color] = [Color8(150, 226, 255), Color8(255, 220, 130), Color8(150, 255, 214), Color8(255, 180, 214)]
const WOOL: Array[Color] = [Color8(216, 62, 92), Color8(44, 158, 152), Color8(240, 170, 60), Color8(120, 78, 176), Color8(236, 112, 64), Color8(70, 112, 190)]
enum {LOOK, COMES, WATERS, WAVES, CAT, TALK, RUG}

## top: where the picture's top is (px); off: how far along it is (its own pixels); p: how big one of them is
static func paint(c: CanvasItem, view: Rect2, top: float, off: float, p: float, t: float) -> void:
	c.draw_set_transform(Vector2(view.position.x, top), 0.0, Vector2(p, p))
	var wide := view.size.x / p
	for q in CHIMNEYS: if seen(q, off, wide): smoke(c, at(q, off), t + q.x)
	for i in CURTAINS.size(): if seen(CURTAINS[i], off, wide): shadow(c, at(CURTAINS[i], off), t + i * 7.3, i)
	for i in SILLS.size(): if seen(SILLS[i], off, wide): neighbour(c, at(SILLS[i], off), t + i * 5.7, i)
	c.draw_set_transform(Vector2.ZERO)

static func at(q: Vector2i, off: float) -> Vector2: return Vector2(fposmod(q.x - off + 40.0, WIDE) - 40.0, q.y)
static func seen(q: Vector2i, off: float, wide: float) -> bool: return at(q, off).x < wide + 20.0

static func bit(c: CanvasItem, o: Vector2, x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(o + Vector2(x, y), Vector2(w, h)), col)

## Helmet and shoulders at the window (7 x 9), `turn`: -1 left, 0 out, 1 right.
static func bust(c: CanvasItem, o: Vector2, i: int, x: float, y: float, turn: int) -> void:
	var suit := SUIT[i % 5]
	var wool := WOOL[(i * 5) % 6]
	var low := 9.0                                              # nothing below the sill
	if y + 6.0 < low:                                           # a striped shawl
		bit(c, o, x - 1.0, y + 6.0, 7, low - y - 6.0, wool)
		if y + 7.0 < low: bit(c, o, x - 1.0, y + 7.0, 7, 1, wool.lightened(0.5) if i % 2 else Color8(250, 226, 170))
	bit(c, o, x, y, 5, 1, suit.lightened(0.2))
	if y + 1.0 < low: bit(c, o, x - 1.0, y + 1.0, 7, minf(5.0, low - y - 1.0), suit)
	if y + 2.0 < low: bit(c, o, x + turn, y + 2.0, 5, minf(3.0, low - y - 2.0), Color8(34, 30, 62))
	if y + 3.0 < low: for e: float in [1.0, 3.0]: bit(c, o, x + turn + e, y + 3.0, 1, 1 if y + 4.0 >= low else 2, EYES[i % 4])
	match i % 4:
		0:                                                      # a felt hat
			bit(c, o, x - 1.0, y, 7, 1, Color8(84, 50, 48))
			bit(c, o, x + 1.0, y - 2.0, 3, 2, Color8(122, 74, 58))
		1:                                                      # a knitted cap with flaps
			bit(c, o, x, y - 1.0, 5, 2, wool)
			bit(c, o, x + 2.0, y - 2.0, 1, 1, Color8(250, 226, 170))
			if y + 2.0 < low: bit(c, o, x - 1.0, y + 1.0, 1, 2, wool)

static func neighbour(c: CanvasItem, o: Vector2, t: float, i: int) -> void:
	var skin := SUIT[i % 5].darkened(0.12)                            # (their gloves)
	var turn := [0, 0, -1, 0, 1, 1, 0, -1][int(t / 1.7) % 8] as int
	match i % 7:
		LOOK:
			bust(c, o, i, 1, 2, turn)
			bit(c, o, 0, 8, 7, 1, WOOL[(i * 5) % 6].darkened(0.15))                       # leaning on folded arms
			bit(c, o, 5 if turn >= 0 else 1, 8, 2, 1, skin)
		COMES:
			var k := fposmod(t, 21.0)
			var up := clampf(minf(k - 3.0, 15.0 - k) * 3.0, 0.0, 1.0)
			if up > 0.0: bust(c, o, i, 2, 2.0 + roundf((1.0 - up) * 7.0), turn)
		WATERS:
			var k := fposmod(t, 14.0)
			var tip := k < 6.0
			bust(c, o, i, 1, 2, 1 if tip else turn)
			bit(c, o, 5, 6.0 if tip else 7.0, 2, 1, skin)
			bit(c, o, 7, 5.0 if tip else 6.0, 3, 3, Color8(96, 190, 206))
			bit(c, o, 10, 6.0 if tip else 5.0, 1, 1, Color8(150, 226, 236))
			if tip: for d in 3: bit(c, o, 10.0 + d % 2, 7.0 + fposmod(t * 9.0 + d * 1.7, 4.0), 1, 1, Color8(150, 220, 250))
		WAVES:
			var k := fposmod(t, 17.0)
			bust(c, o, i, 1, 2, 0 if k < 3.0 else turn)
			if k < 3.0:
				var way := 1.0 if int(t * 5.0) % 2 else 0.0
				bit(c, o, 6, 4, 1, 4, WOOL[(i * 5) % 6].darkened(0.1))
				bit(c, o, 6.0 + way, 2, 1, 2, skin)
			else: bit(c, o, 1, 8, 5, 1, WOOL[(i * 5) % 6].darkened(0.15))
		CAT:
			var fur := [Color8(236, 150, 72), Color8(48, 44, 66), Color8(232, 228, 238)][i % 3] as Color
			bit(c, o, 1, 6, 5, 3, fur)
			bit(c, o, 4, 4, 3, 3, fur)
			bit(c, o, 4, 3, 1, 1, fur)
			bit(c, o, 6, 3, 1, 1, fur)
			if fposmod(t, 4.3) > 0.3: bit(c, o, 5, 5, 1, 1, Color8(150, 240, 150))
			var flick := int(t * 1.6) % 5
			bit(c, o, 0, 9, 1, 3 if flick != 2 else 2, fur.darkened(0.15))
			if flick == 2: bit(c, o, -1, 11, 1, 1, fur.darkened(0.15))
		TALK:
			var says := int(t / 2.3) % 2
			bust(c, o, i, -2, 2.0 - (1.0 if says == 0 and int(t * 4.0) % 3 == 0 else 0.0), 0)
			bust(c, o, i + 3, 5, 3.0 - (1.0 if says == 1 and int(t * 4.0) % 3 == 0 else 0.0), 0)
		RUG:
			var k := fposmod(t, 16.0)
			var beat := int(t * 6.0) % 2 if k < 4.0 else 0
			bust(c, o, i, 2, 2.0 + beat, 0)
			for r in 5:
				var x := float(beat) if r > 2 else 0.0
				bit(c, o, 1.0 + x, 9.0 + r, 6, 1, [WOOL[i % 6], Color8(250, 226, 170), WOOL[(i + 2) % 6], WOOL[(i + 2) % 6], Color8(250, 226, 170)][r])
			if k < 4.0: for d in 4: bit(c, o, 2.0 + fposmod(d * 3.3 + t * 2.0, 8.0), 14.0 + fposmod(t * 6.0 + d * 2.0, 6.0), 1, 1, Color(0.9, 0.86, 0.8, 0.5))

## Someone crosses the room, or stands about in it.
static func shadow(c: CanvasItem, o: Vector2, t: float, i: int) -> void:
	var k := fposmod(t, 13.0 + i % 4 * 2.0)
	var x := -5.0 + k * 3.4 if k < 1.6 else (0.4 if k < 7.0 else 0.4 + (k - 7.0) * 3.6)
	if i % 2: x = 3.0 - x
	x = roundf(x)
	var dark := Color8(104, 62, 66)
	for r: Rect2 in [Rect2(x + 1.0, 2, 3, 3), Rect2(x, 5, 5, 3)]:
		var in_it := r.intersection(Rect2(0, 0, 7, 8))
		if in_it.size.x > 0.0: bit(c, o, in_it.position.x, in_it.position.y, in_it.size.x, in_it.size.y, dark)

static func smoke(c: CanvasItem, o: Vector2, t: float) -> void:
	bit(c, o, -1, -3, 3, 5, Color8(96, 52, 58))
	bit(c, o, -2, -4, 5, 1, Color8(58, 36, 54))
	for k in 6:
		var a := fposmod(t * 0.13 + k / 6.0, 1.0)
		var r := 1.0 + floorf(a * 3.2)
		var q := Vector2(roundf(sin(a * 5.0 + t * 0.3) * 2.0 + a * 11.0), roundf(-5.0 - a * 30.0))
		var col := Color(0.84, 0.82, 0.94, 0.34 * (1.0 - a))
		bit(c, o, q.x - r, q.y - r + 1.0, r * 2.0 + 1.0, r * 2.0 - 1.0, col)
		bit(c, o, q.x - r + 1.0, q.y - r, r * 2.0 - 1.0, r * 2.0 + 1.0, col)
