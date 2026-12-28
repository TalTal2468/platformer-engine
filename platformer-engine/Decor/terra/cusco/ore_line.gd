class_name OreLine extends RefCounted
## Far across the valley from Alto Cusco: a dark ridge with a railway along it. Out of one tunnel, over a viaduct on tall stone
## legs, into the next, an ore train goes, small and slow: down to the coast with its wagons full, and up again empty.
## AndesSky draws it between the snows and the green hills. All in art pixels, two of the world's.

const W := 1000
const H := 330
const LINE := 74                       # the rails, this far down the picture
const LEFT := -260.0                   # the picture's left edge, along the line (world px)
const PACE := 26.0
const WAGONS := 15
const ORES := [Color8(198, 118, 72), Color8(92, 176, 158), Color8(214, 168, 92)]      # copper, its green, and gold
## The shoulders of the ridge: middle, top, how steep; the line goes through them.
const ROCKS := [[-20.0, 8.0, 0.62], [96.0, 34.0, 0.9], [420.0, 16.0, 0.62], [470.0, 34.0, 0.7], [800.0, 14.0, 0.66], [905.0, 30.0, 0.6], [1010.0, 6.0, 0.6]]

static var pictures := {}
var x := 0.0                           # its nose, along the line
var way := 1.0
var on := false
var wait := 6.0
var clock := 0.0
var heard := false

func long() -> float: return (22.0 + WAGONS * 13.0) * 2.0

## True once, when it comes out into the open.
func step(delta: float) -> bool:
	clock += delta
	if not on:
		wait -= delta
		if wait > 0.0: return false
		on = true
		heard = false
		x = LEFT if way > 0.0 else LEFT + W * 2.0
		return false
	x += way * PACE * delta
	if (way > 0.0 and x - long() > LEFT + W * 2.0) or (way < 0.0 and x + long() < LEFT):
		on = false
		way = -way
		wait = randf_range(25.0, 60.0)
	if not heard and ((way > 0.0 and x > LEFT + 330.0) or (way < 0.0 and x < LEFT + 1420.0)):
		heard = true
		return true
	return false

static func dice(a: float, b := 0.0) -> float: return SideRoom.dice(a, b)
static func f(im: Image, px: float, y: float, w: float, h: float, c: Color) -> void: im.fill_rect(Rect2i(int(px), int(y), int(w), int(h)), c)

## Where the rock begins at x.
static func rock(px: int) -> int:
	var top := 400.0
	for q: Array in ROCKS: top = minf(top, q[1] + absf(px - q[0]) * q[2] * (1.0 + 0.8 * minf(absf(px - q[0]) / 90.0, 1.0)))
	return int(top + 3.0 * dice(px / 5, 1.0) + 5.0 * dice(px / 17, 2.0) + 1.5 * dice(px, 3.0))

## Where the line goes through the rock: [from, to]. Two that are nearly one are one; it goes round what is too small.
static func tunnels(tops: Array) -> Array:
	var out := []
	for px in W:
		if tops[px] > LINE - 20: continue
		if not out.is_empty() and px - out[-1][1] < 44: out[-1][1] = px + 1
		else: out.append([px, px + 1])
	return out.filter(func(q: Array) -> bool: return q[1] - q[0] > 50)

static func ridge() -> ImageTexture:
	if pictures.has("ridge"): return pictures.ridge
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var dark := Color8(70, 62, 118)
	var mid := Color8(92, 80, 140)
	var lit := Color8(196, 140, 158)
	var tops := []
	for px in W: tops.append(rock(px))
	var holes := tunnels(tops)
	for px in W:                                              # the line is cut into the slope: before a tunnel it runs on a ledge
		if holes.any(func(q: Array) -> bool: return px >= q[0] and px < q[1]): tops[px] = mini(tops[px], LINE - 21 - int(3.0 * dice(px / 4, 8.0)))
		elif tops[px] < LINE + 5: tops[px] = LINE + 5
	# the viaduct first; the rock stands before its ends
	var stone := Color8(128, 112, 160)
	for px in range(12, W, 24):
		for y in range(LINE + 4, H):
			var w := 5 + (y - LINE) / 46
			var c := stone.lerp(mid, clampf((y - LINE) / 210.0, 0.0, 1.0))
			f(im, px - w / 2, y, w, 1, c); f(im, px - w / 2, y, 1, 1, c.lightened(0.22)); f(im, px + w - w / 2 - 1, y, 1, 1, c.darkened(0.28))
			if (y - LINE) % 34 == 30: f(im, px - w / 2 - 1, y, w + 2, 2, c.lightened(0.12))
		for k in range(-12, 12):                              # the arch to the next leg
			var h := int(sqrt(maxf(100.0 - k * k, 0.0)))
			f(im, px + 12 + k, LINE + 3, 1, 11 - h, stone.darkened(0.08))
	f(im, 0, LINE, W, 1, Color8(214, 184, 190)); f(im, 0, LINE + 1, W, 3, stone); f(im, 0, LINE + 3, W, 1, stone.darkened(0.3))
	for px in W:
		var top: int = tops[px]
		if top >= H: continue
		for y in range(top, H):
			var d := y - top
			# which side is in the light: the edge between them wanders, and leans over as it goes down
			var from := clampi(px - int(d * 0.16 + 7.0 * sin(y * 0.09) + 9.0 * (dice(y / 6, 4.0) - 0.5) + 5.0 * sin(y * 0.23 + 1.0)) + 4, 0, W - 1)
			var slope: int = tops[mini(from + 9, W - 1)] - tops[maxi(from - 9, 0)]
			var light := slope < -2
			var c := mid if light else dark
			if light and d < 12 + 16.0 * dice(px / 7, 6.0) + 6.0 * dice(px / 2, 7.0): c = lit.lerp(mid, clampf(d / 30.0, 0.0, 0.8))
			elif d < 2: c = Color8(140, 112, 160)
			# folds in the rock, running down and away from the summit
			var fold := fposmod(px * (1.0 if light else -1.0) + y * 0.8 + 6.0 * sin(y * 0.06 + px * 0.02), 31.0)
			if d > 5 and fold < 2.0 + 2.0 * dice(px / 9, y / 12) and dice(px / 14, y / 17) > 0.4: c = c.darkened(0.16)
			elif d > 5 and fold > 27.0 and dice(px / 14, y / 17 + 9) > 0.5: c = c.lightened(0.08)
			im.set_pixel(px, y, c.lerp(Color8(88, 84, 150), clampf((y - 150) / 170.0, 0.0, 0.8)))
	for q: Array in holes: for side in 2:                     # a tunnel mouth, seen from the side: the line goes in behind its stones
		var out := 1 if side == 0 else -1                      # (which way is in)
		var at: int = q[0] if side == 0 else q[1] - 1
		if at < 3 or at > W - 4: continue
		for k in 11:
			var px := at + out * k
			var c := Color8(172, 150, 180) if k > 3 else Color8(28, 24, 54)
			f(im, px, LINE - 15 + (3 - k if k < 3 else 0), 1, 19, c.darkened(0.12 if k > 8 else 0.0))
			if k > 3: for y: int in [-11, -6, -1]: f(im, px, LINE + y, 1, 1, c.darkened(0.22))
			if k < 4: f(im, px, LINE, 1, 4, stone)
		f(im, at - (1 if side == 0 else 11), LINE - 18, 13, 3, Color8(196, 172, 192)); f(im, at - (1 if side == 0 else 11), LINE - 16, 13, 1, Color8(120, 104, 148))
		for k in 22:                                             # and a wall that holds the slope back
			var px := at + out * (11 + k)
			f(im, px, LINE - 13 + k / 2, 1, 17 - k / 2, Color8(134, 118, 158)); f(im, px, LINE - 13 + k / 2, 1, 1, Color8(176, 154, 182))
			if k % 6 == 3: f(im, px, LINE - 11 + k / 2, 1, 14 - k / 2, Color8(112, 98, 142))
		f(im, at + out * 5, LINE - 21, 1, 3, Color8(120, 104, 148)); f(im, at + out * 4, LINE - 22, 3 if out > 0 else 2, 2, Color8(255, 222, 146))
	for px in W: if tops[px] >= LINE + 4: f(im, px, LINE, 1, 1, Color8(214, 184, 190))
	pictures["ridge"] = ImageTexture.create_from_image(im)
	return pictures.ridge

## This far left of the view the line is seen; how high it stands in the picture.
func paint(c: CanvasItem, view: Rect2, high: float, slide: float) -> void:
	var left := floorf((view.position.x + LEFT - slide * 0.06) / 2.0) * 2.0
	var top := roundf((view.position.y + view.size.y * 0.21 + high * 0.09) / 2.0) * 2.0 - LINE * 2.0
	if on: train(c, left - LEFT, top + LINE * 2.0)
	c.draw_texture_rect(ridge(), Rect2(left, top, W * 2.0, H * 2.0), false)

func train(c: CanvasItem, from: float, rail: float) -> void:
	var nose := floorf((from + x) / 2.0) * 2.0
	var night := CityDay.stars()
	for k in WAGONS:
		var a := nose - way * (44.0 + k * 26.0) - (24.0 if way > 0.0 else 0.0)
		c.draw_rect(Rect2(a, rail - 10.0, 24, 6), Color8(66, 58, 100)); c.draw_rect(Rect2(a, rail - 10.0, 24, 2), Color8(158, 140, 180)); c.draw_rect(Rect2(a + 2.0, rail - 4.0, 20, 2), Color8(48, 42, 80))
		for q: float in [2.0, 18.0]: c.draw_rect(Rect2(a + q, rail - 2.0, 4, 2), Color8(34, 30, 60))
		if way > 0.0:                                                 # heaped with ore
			var o: Color = ORES[(k / 5) % 3]
			c.draw_rect(Rect2(a + 2.0, rail - 12.0, 20, 2), o); c.draw_rect(Rect2(a + 6.0, rail - 14.0, 10 + 2 * (k % 2), 2), o.lightened(0.2))
	var l := nose - (42.0 if way > 0.0 else 0.0)
	c.draw_rect(Rect2(l, rail - 16.0, 42, 12), Color8(206, 96, 62)); c.draw_rect(Rect2(l, rail - 16.0, 42, 2), Color8(244, 170, 120)); c.draw_rect(Rect2(l, rail - 8.0, 42, 2), Color8(244, 214, 150)); c.draw_rect(Rect2(l + 2.0, rail - 4.0, 38, 2), Color8(48, 42, 80))
	for q: float in [4.0, 10.0, 28.0, 34.0]: c.draw_rect(Rect2(l + q, rail - 2.0, 4, 2), Color8(34, 30, 60))
	c.draw_rect(Rect2(nose - (10.0 if way > 0.0 else -4.0), rail - 14.0, 6, 4), Color8(255, 236, 170))
	c.draw_rect(Rect2(nose - (2.0 if way > 0.0 else 0.0), rail - 10.0, 2, 2), Color8(255, 250, 220))
	for k in 4: c.draw_rect(Rect2(nose + (way * k * 12.0 if way > 0.0 else -(k + 1) * 12.0), rail - 10.0, 12, 4), Color(1.0, 0.95, 0.75, (0.1 + 0.3 * night) * (1.0 - k * 0.25)))
	if fposmod(clock, 1.4) < 0.7: c.draw_rect(Rect2(nose - way * long(), rail - 10.0, 2, 2), Color8(255, 90, 80))
	for i in 7:                                                    # a little warm air over it
		var u := fposmod(clock * 0.22 + i / 7.0, 1.0)
		c.draw_rect(Rect2(floorf((nose - way * (26.0 + u * 34.0)) / 2.0) * 2.0, floorf((rail - 20.0 - u * 22.0) / 2.0) * 2.0, 2.0 + 2.0 * int(u * 4.0), 2.0 + 2.0 * int(u * 3.0)), Color(0.86, 0.82, 0.94, 0.3 * (1.0 - u)))
