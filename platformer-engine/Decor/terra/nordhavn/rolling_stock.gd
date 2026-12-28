class_name RollingStock extends RefCounted
## The engines and wagons of Nordhavn's freight line, drawn once each. Four engines, each after a kind that really hauls
## freight in Europe, with a railway of its own on the side: a square Swedish electric, a smooth German one, a hunched
## six-axled diesel, and a French one with a "broken nose". Art pixels (two of the world's); the nose to the right; the rails
## at the lower edge. Wheels are apart, since they turn.

const H := 44                          # height of every picture
const ENGINE := 108
const WAGON := 66
## name, body, second colour, letters, wheels (their middles), how its horn sounds, wired or not
const ENGINES := [
	{"name": "GREEN KARGO", "body": Color8(34, 98, 74), "trim": Color8(232, 204, 92), "ink": Color8(240, 244, 236), "wheels": [18, 32, 76, 90], "horn": 0.8, "wire": true},
	{"name": "DEE BEE", "body": Color8(202, 44, 50), "trim": Color8(236, 240, 246), "ink": Color8(248, 248, 250), "wheels": [18, 32, 76, 90], "horn": 0.92, "wire": true},
	{"name": "HEKTOR RAIL", "body": Color8(92, 100, 118), "trim": Color8(236, 124, 48), "ink": Color8(248, 150, 70), "wheels": [13, 24, 35, 73, 84, 95], "horn": 0.68, "wire": false},
	{"name": "FRETTE", "body": Color8(206, 214, 224), "trim": Color8(40, 134, 158), "ink": Color8(26, 84, 112), "wheels": [13, 24, 35, 73, 84, 95], "horn": 1.02, "wire": true}]
const KINDS := ["flat", "tank", "wood", "van", "hopper"]
const PAINT := [Color8(86, 100, 134), Color8(134, 76, 62), Color8(62, 104, 96)]      # of the frames
const WHEELS := [9, 21, 45, 57]        # a wagon's
const DARK := Color8(30, 36, 54)
const IRON := Color8(66, 76, 102)
const STEEL := Color8(152, 166, 192)
const SNOW := Color8(230, 240, 252)
const GLASS := Color8(32, 48, 76)

static var made := {}

static func f(im: Image, x: float, y: float, w: float, h: float, c: Color) -> void: im.fill_rect(Rect2i(int(x), int(y), int(w), int(h)), c)
static func dice(a: float, b := 0.0) -> float: return SideRoom.dice(a, b)

static func engine(i: int) -> ImageTexture: return keep("engine%d" % i, func() -> Image: return draw_engine(i))
static func wagon(kind: String, paint: int) -> ImageTexture: return keep(kind + str(paint), func() -> Image: return draw_wagon(kind, PAINT[paint]))
## `turn`: one of eight, an eighth of the way round each.
static func wheel(big: bool, turn: int) -> ImageTexture: return keep("wheel%s%d" % [big, turn], func() -> Image: return draw_wheel(9 if big else 7, turn))

static func keep(n: String, how: Callable) -> ImageTexture:
	if not made.has(n): made[n] = ImageTexture.create_from_image(how.call())
	return made[n]

## Tyre, web and hub, and the bright mark on the tyre by which one sees it go round.
static func draw_wheel(d: int, turn: int) -> Image:
	var im := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d / 2.0
	for y in d: for x in d:
		var v := Vector2(x + 0.5 - r, y + 0.5 - r)
		var l := v.length()
		if l > r + 0.1: continue
		var c := Color8(84, 94, 120)
		if l > r - 1.2: c = STEEL if v.y < 0.6 else Color8(112, 124, 152)
		elif l < 1.2: c = STEEL
		else:
			var a := fposmod(v.angle() - turn * TAU / 8.0, TAU / 2.0)
			if a < 0.62 or a > TAU / 2.0 - 0.62: c = Color8(44, 52, 74)
		im.set_pixel(x, y, c)
	return im

## The frame over a pair of wheels (or three): beam, axle boxes, springs, brake rods.
static func bogie(im: Image, at: Array, big: bool, c := IRON) -> void:
	var y := 37 if big else 38
	var a: int = at[0] - 5
	var b: int = at[-1] + 5
	f(im, a, y, b - a + 1, 2, c); f(im, a, y, b - a + 1, 1, c.lightened(0.28)); f(im, a, y + 2, 2, 1, c.darkened(0.2)); f(im, b - 1, y + 2, 2, 1, c.darkened(0.2))
	for x: int in at:
		f(im, x - 1, y, 3, 4, c.darkened(0.25)); f(im, x - 1, y + 1, 3, 2, STEEL); f(im, x, y + 2, 1, 1, DARK)
	for i in at.size() - 1:                                    # springs between the axles
		var x: int = (at[i] + at[i + 1]) / 2
		f(im, x - 2, y - 2, 5, 5, c.darkened(0.35)); for k in 3: f(im, x - 2 + k * 2, y - 2, 1, 5, STEEL if big else c.lightened(0.2))
	f(im, a + 1, y - 2, b - a - 1, 1, DARK)

static func buffers(im: Image, w: int) -> void:
	for side in 2:
		f(im, 1 if side == 0 else w - 4, 36, 3, 2, STEEL.darkened(0.25)); f(im, 0 if side == 0 else w - 1, 35, 1, 4, STEEL)
		f(im, 0 if side == 0 else w - 3, 39, 3, 1, DARK)

## How far the front of engine i stands back at this height.
static func nose(i: int, y: int) -> int:
	match i:
		0: return 3 if y == 17 else (2 if y < 20 else (1 if y < 25 else 0))
		1: return int((28 - y) * 0.75) if y < 28 else (0 if y < 33 else 1)
		2: return int((25 - y) * 1.05) if y < 25 else 0
	return 2 + int((y - 17) * 0.7) if y < 26 else maxi(4 - (y - 26) * 2, 0)      # the pane leans the wrong way, and the nose comes out again

static func draw_engine(i: int) -> Image:
	var im := Image.create(ENGINE, H, false, Image.FORMAT_RGBA8)
	var e: Dictionary = ENGINES[i]
	var b: Color = e.body
	var t: Color = e.trim
	f(im, 8, 35, 92, 3, DARK)                                  # what one sees between the wheels
	for y in range(17, 37):                                    # the body, row by row
		var n := nose(i, y)
		var c := b
		match i:
			0: c = t if y in [31, 32] else (b.darkened(0.28) if y > 34 else b)
			1: c = b.darkened(0.35) if y > 34 else b
			2: c = t if y > 31 and y < 35 else (b.darkened(0.3) if y >= 35 else b)
			3: c = t if y > 28 and y < 34 else (Color8(74, 86, 110) if y >= 34 else b)
		if y == 17: c = b.lightened(0.45)
		elif y < 20: c = c.lightened(0.14)
		elif y > 30: c = c.darkened(0.08)
		f(im, 4 + n, y, ENGINE - 8 - n * 2, 1, c)
		im.set_pixel(4 + n, y, c.lightened(0.18)); im.set_pixel(ENGINE - 5 - n, y, c.darkened(0.12))
	for side in 2:                                             # a cab at either end
		var at := func(x: int, w: int) -> int: return ENGINE - x - w if side == 1 else x
		for y in range(19, 26):                                    # the big pane, along the slope
			var n := nose(i, y)
			f(im, at.call(4 + n, 3 if i != 2 else 4), y, 3 if i != 2 else 4, 1, GLASS if y > 20 else Color8(110, 160, 196))
		f(im, at.call(14, 6), 20, 6, 6, GLASS); f(im, at.call(14, 6), 20, 6, 1, Color8(110, 160, 196)); f(im, at.call(16, 2), 22, 2, 3, Color8(250, 214, 130))      # the driver's side window, lamp on
		f(im, at.call(22, 1), 20, 1, 15, b.darkened(0.35)); f(im, at.call(27, 1), 20, 1, 15, b.darkened(0.35)); f(im, at.call(22, 6), 19, 6, 1, b.darkened(0.35))      # the door and its rails
		f(im, at.call(24, 2), 21, 2, 3, GLASS); f(im, at.call(21, 1), 26, 1, 8, STEEL); f(im, at.call(28, 1), 26, 1, 8, STEEL)
		for k in 2: f(im, at.call(23, 4), 37 + k * 2, 4, 1, STEEL.darkened(0.2))
		f(im, at.call(4 + nose(i, 30), 2), 30, 2, 2, Color8(255, 246, 204)); f(im, at.call(5 + nose(i, 18), 2), 18, 2, 1, Color8(255, 246, 204))      # lamps, low and high
		f(im, at.call(4, 7), 37, 7, 3, IRON); f(im, at.call(3, 7), 40, 7, 2, IRON.darkened(0.2)); f(im, at.call(3, 7), 40, 7, 1, STEEL)      # the plough
	match i:
		0:                                                         # Swedish: fluted sides, round lamps, a yellow face
			for y in range(21, 31, 2): f(im, 30, y, 48, 1, b.darkened(0.16))
			f(im, 29, 22, 50, 8, b)
			for x in range(31, 78, 12): f(im, x, 18, 9, 3, DARK.lerp(b, 0.35)); f(im, x, 18, 9, 1, STEEL.darkened(0.2))
			for side in 2: f(im, 4 if side == 0 else ENGINE - 7, 27, 3, 5, t)
		1:                                                         # German: smooth, a white sweep behind the cab, vents high up
			for y in range(18, 35): var x := 29 + int((34 - y) * 0.35); f(im, x, y, 4, 1, t); f(im, ENGINE - x - 4, y, 4, 1, t)
			for x in range(46, 62, 4): f(im, x, 18, 3, 2, b.darkened(0.4))
			f(im, 30, 34, 48, 1, t)
		2:                                                         # the diesel: ribs, louvres, a deep roof
			for x in range(32, 78, 5): f(im, x, 20, 1, 11, b.darkened(0.22)); f(im, x + 1, 20, 1, 11, b.lightened(0.1))
			f(im, 29, 22, 50, 9, b.darkened(0.12))                     # (smooth where the name stands)
			f(im, 30, 18, 48, 2, b.darkened(0.3)); for x in range(31, 78, 2): f(im, x, 18, 1, 2, DARK)
			for side in 2: for k in 4: f(im, (5 + k * 3) if side == 0 else ENGINE - 7 - k * 3, 32 + (k % 2), 2, 2, Color8(250, 214, 80))
		3:                                                         # French: steel bands, a dark mask round the panes
			for y: int in [21, 24, 27]: f(im, 30, y, 48, 1, STEEL.darkened(0.06))
			for x in range(33, 76, 9): f(im, x, 18, 6, 2, Color8(74, 86, 110))
			for side in 2: f(im, 9 if side == 0 else ENGINE - 14, 19, 5, 1, Color8(74, 86, 110)); f(im, 9 if side == 0 else ENGINE - 13, 26, 4, 1, t)
	# the roof
	if e.wire:
		f(im, 34, 15, 40, 2, IRON); f(im, 34, 15, 40, 1, STEEL.darkened(0.1)); for x: int in [38, 48, 58, 68]: f(im, x, 13, 2, 2, Color8(170, 106, 76))
		f(im, 38, 13, 32, 1, Color8(206, 146, 96))
		for x: int in [22, 78]: f(im, x, 15, 10, 1, IRON); f(im, x + 1, 14, 8, 1, STEEL.darkened(0.15))      # both collectors folded; the raised one is drawn apart
	else:
		f(im, 24, 15, 60, 2, b.darkened(0.2)); f(im, 24, 15, 60, 1, b.lightened(0.25)); f(im, 44, 12, 8, 3, DARK); f(im, 44, 12, 8, 1, STEEL)
		for x: int in [60, 70]: f(im, x, 14, 8, 1, DARK)
	for x in range(8, 100): if dice(x / 5, i + 3.0) > 0.45 and im.get_pixel(x, 16).a < 0.5: f(im, x, 16, 1, 1, SNOW)
	# below
	f(im, 42, 36, 24, 5, Color8(56, 64, 88)); f(im, 42, 36, 24, 1, STEEL.darkened(0.3)); for x: int in [47, 53, 59]: f(im, x, 37, 1, 4, DARK)
	f(im, 44, 38, 2, 1, Color8(250, 200, 80))
	var w: Array = e.wheels
	bogie(im, w.slice(0, w.size() / 2), true); bogie(im, w.slice(w.size() / 2), true)
	buffers(im, ENGINE)
	return im

static func draw_wagon(kind: String, c: Color) -> Image:
	var im := Image.create(WAGON, H, false, Image.FORMAT_RGBA8)
	f(im, 3, 34, 60, 3, c); f(im, 3, 34, 60, 1, c.lightened(0.35)); f(im, 3, 36, 60, 1, c.darkened(0.35))
	for k in 4: f(im, 24 - k * 0 + k, 37 + k * 0.5, 18 - k * 2, 1, c.darkened(0.15 + 0.08 * k))      # it hangs deeper in the middle
	f(im, 27, 38, 5, 3, DARK); f(im, 27, 38, 5, 1, IRON.lightened(0.2)); f(im, 35, 38, 3, 2, IRON); f(im, 40, 36, 2, 2, Color8(246, 196, 84))      # air tank, brake, its handle
	for x in range(5, 62, 8): f(im, x, 35, 1, 1, c.darkened(0.3))
	f(im, 6, 35, 6, 1, Color8(236, 242, 250)); f(im, 49, 35, 8, 1, Color8(236, 242, 250))      # numbers
	match kind:
		"flat": for x: int in [3, 31, 33, 62]: f(im, x, 33, 1, 1, Color8(246, 196, 84))
		"tank":
			for y in 16:
				var w := 58 - 2 * int(maxf(absf(y - 7.5) - 4.5, 0.0) * 1.3)
				f(im, 33 - w / 2, 18 + y, w, 1, Color8(214, 224, 236).darkened([0.0, 0.0, 0.02, 0.05, 0.08, 0.11, 0.14, 0.17, 0.2, 0.24, 0.28, 0.32, 0.36, 0.42, 0.48, 0.5][y]))
			f(im, 8, 19, 50, 1, Color8(250, 253, 255)); f(im, 4, 25, 58, 2, Color8(222, 142, 60)); for x: int in [14, 33, 52]: f(im, x, 18, 1, 16, Color8(120, 134, 160))
			f(im, 29, 15, 9, 3, IRON); f(im, 29, 15, 9, 1, SNOW); f(im, 16, 16, 34, 1, STEEL); for x: int in [16, 24, 42, 49]: f(im, x, 16, 1, 2, STEEL)
			f(im, 40, 17, 1, 17, STEEL); f(im, 43, 17, 1, 17, STEEL); for y in range(19, 34, 3): f(im, 40, y, 4, 1, STEEL)
			f(im, 20, 29, 6, 4, Color8(246, 150, 50)); f(im, 20, 31, 6, 1, DARK); f(im, 7, 32, 6, 2, c); f(im, 53, 32, 6, 2, c)
		"wood":
			for r in 5: for i in 2:
				for k in 6 if r < 4 else 5:
					var b := Color8(158, 110, 78).darkened(0.25 * dice(r * 7 + k, i + 2.0))
					if k == 0: f(im, 5 + i * 28 + r % 2, 31 - r * 3, 27, 3, b); f(im, 5 + i * 28 + r % 2, 31 - r * 3, 27, 1, b.lightened(0.18)); f(im, 5 + i * 28 + r % 2, 31 - r * 3, 2, 3, Color8(226, 188, 142)); f(im, 5 + i * 28 + r % 2, 32 - r * 3, 1, 1, Color8(170, 126, 88))
					else: f(im, 7 + i * 28 + k * 4, 32 - r * 3 + k % 2, 2, 1, b.darkened(0.2))
			f(im, 5, 18, 55, 1, SNOW); for x: int in [4, 18, 31, 33, 47, 61]: f(im, x, 17, 1, 17, STEEL)
			for q: Array in [[3, 0], [61, 0]]: f(im, q[0], 16, 2, 18, c.darkened(0.1))
		"van":                                                     # sliding walls, ribbed, a round roof
			f(im, 4, 16, 58, 18, Color8(196, 206, 220)); f(im, 6, 15, 54, 1, SNOW); f(im, 4, 16, 58, 2, Color8(226, 234, 244)); f(im, 4, 32, 58, 2, Color8(140, 152, 178))
			for x in range(6, 61, 3): f(im, x, 19, 1, 13, Color8(172, 184, 204))
			f(im, 32, 16, 2, 18, Color8(96, 108, 136)); f(im, 4, 24, 58, 3, c.lightened(0.08)); f(im, 4, 16, 1, 18, Color8(120, 132, 158)); f(im, 61, 16, 1, 18, Color8(120, 132, 158))
			f(im, 28, 26, 3, 1, DARK); f(im, 36, 26, 3, 1, DARK); f(im, 44, 29, 12, 1, Color8(96, 108, 136)); f(im, 9, 29, 7, 1, Color8(96, 108, 136))
		"hopper":                                                  # steep ends, deep ribs, chutes below
			for y in 16:
				var n := int(maxf(y - 7, 0.0) * 0.9)
				f(im, 5 + n, 18 + y, 56 - n * 2, 1, c.lightened(0.16 - y * 0.018))
			f(im, 4, 17, 58, 2, c.lightened(0.4)); f(im, 7, 16, 52, 1, SNOW)
			for x in range(11, 58, 7): f(im, x, 19, 1, 14, c.darkened(0.3)); f(im, x + 1, 19, 1, 12, c.lightened(0.26))
			for x: int in [20, 38]: for k in 4: f(im, x + k, 34 + k, 9 - k * 2, 1, IRON)
			f(im, 5, 27, 1, 7, STEEL); f(im, 60, 27, 1, 7, STEEL); f(im, 27, 24, 13, 4, Color8(236, 242, 250)); f(im, 29, 25, 9, 1, c.darkened(0.3)); f(im, 29, 27, 6, 1, c.darkened(0.3))
	bogie(im, [WHEELS[0], WHEELS[1]], false); bogie(im, [WHEELS[2], WHEELS[3]], false)
	buffers(im, WAGON)
	return im
