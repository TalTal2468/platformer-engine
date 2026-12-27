class_name LabArt
@warning_ignore_start("shadowed_variable")
## How the builders' laboratory is drawn: hull plates, windows, ribs, bulkheads, tanks, decks. Everything takes the
## node to draw on first. Colours are flat; the wear on them (scuffs, streaks, a dithered shade, growth) is pixel art
## laid over them. `rot` (0..1) is how far gone a place is.

const PALE := Color8(158, 176, 180)
const HULL := Color8(104, 124, 134)
const SHADE := Color8(70, 88, 102)
const EDGE := Color8(28, 38, 52)
const DARK := Color8(15, 21, 32)
const GLOW := Color(0.36, 1.0, 0.86)
const HALO := preload("res://Assets/Planet1/cave_halo.png")
## The wear at 0, 0, the growth at 0, 64, the dithered shade at 0, 96 and a white patch. Flat colour is drawn from it as
## well (box): with one picture for everything a whole wall goes to the screen in one go.
const ATLAS := preload("res://Assets/Planet2/lab_atlas.png")
const WHITE := Rect2(114, 74, 8, 8)
const SLEEPER := preload("res://Assets/Planet1/sleeper_closed.png")
const CORAL := preload("res://Assets/Planet2/coral_stag.png")
const TANK := Vector2(76, 104)

static func box(on: Node2D, r: Rect2, c: Color) -> void:
	on.draw_texture_rect_region(ATLAS, r, WHITE, c)

## A node of its own for a piece of a drawing, so that only the pieces in sight are drawn.
static func piece(on: Node2D, how: Callable, z := 1) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.z_as_relative = false
	n.draw.connect(func() -> void: how.call(n))
	on.add_child(n, false, Node.INTERNAL_MODE_FRONT)      # under everything else the lab holds
	return n

## The solid floors, in front of the seabed, long ones in lengths.
static func decks(on: Node2D, rects: Array[Rect2], tone := 1.0) -> void:
	for r: Rect2 in rects:
		var x := r.position.x
		while x < r.end.x:
			var w := 708.0 if r.end.x - x > 1000.0 else r.end.x - x
			piece(on, deck.bind(Rect2(x, r.position.y, w, r.size.y), tone), 2)
			x += w

static func shade_of(c: Color, tone: float) -> Color:
	return Color(c.r * tone, c.g * tone, c.b * tone)

## Scuffs and the dithered shade along the foot of something, at 2 world px to an art pixel.
static func worn(on: Node2D, r: Rect2, amount := 1.0) -> void:
	var at := Vector2(fposmod(r.position.x * 0.37 + r.position.y, 60.0), fposmod(r.position.y * 0.61 + r.position.x * 0.13, 20.0)).floor()
	var n := Vector2(minf(r.size.x / 2.0, 160.0 - at.x), minf(r.size.y / 2.0, 64.0 - at.y)).floor()
	on.draw_texture_rect_region(ATLAS, Rect2(r.position, n * 2.0), Rect2(at, n), Color(1, 1, 1, amount))
	var h := minf(20.0, floorf(r.size.y / 4.0) * 2.0)
	var x := 0.0
	while x < r.size.x:
		var w := minf(128.0, r.size.x - x)
		on.draw_texture_rect_region(ATLAS, Rect2(r.position.x + x, r.end.y - h, w, h), Rect2(0, 106.0 - h / 2.0, w / 2.0, h / 2.0), Color(1, 1, 1, amount))
		x += w

static func plate(on: Node2D, r: Rect2, tone := 1.0) -> void:
	box(on, r, EDGE)
	var face := Rect2(r.position, r.size - Vector2(2, 2))
	box(on, face, shade_of(HULL, tone))
	box(on, Rect2(r.position, Vector2(face.size.x, 2)), shade_of(PALE, tone))
	box(on, Rect2(r.position, Vector2(2, face.size.y)), shade_of(HULL.lerp(PALE, 0.4), tone))
	if r.size.x > 24.0 and r.size.y > 16.0:
		worn(on, face)
		if r.size.x > 40.0: for q: Vector2 in [Vector2(6, 6), Vector2(r.size.x - 10.0, 6), Vector2(6, r.size.y - 12.0), Vector2(r.size.x - 10.0, r.size.y - 12.0)]:
			box(on, Rect2(r.position + q, Vector2(2, 2)), shade_of(PALE, tone))
			box(on, Rect2(r.position + q + Vector2(0, 2), Vector2(2, 2)), EDGE)

## A row of plates of uneven widths.
static func plates(on: Node2D, r: Rect2, rng: RandomNumberGenerator, tone := 1.0) -> void:
	var x := r.position.x
	while x < r.end.x:
		var w := minf(snappedf(rng.randf_range(70, 150), 2.0), r.end.x - x)
		if r.end.x - x - w < 30.0: w = r.end.x - x
		plate(on, Rect2(x, r.position.y, w, r.size.y), tone * [0.92, 0.97, 1.0, 1.03][rng.randi() % 4])
		x += w

## A room's back wall. wins: [from, to] of each window, all between `top` and `low`; those are left open.
## ribs reach the floor `deck`.
static func wall(on: Node2D, r: Rect2, wins: Array, top: float, low: float, deck: float, rng: RandomNumberGenerator, tone := 1.0) -> void:
	plates(on, Rect2(r.position.x, r.position.y + 24.0, r.size.x, top - r.position.y - 24.0), rng, 0.9 * tone)
	var x := r.position.x
	for w: Array in wins + [[r.end.x, r.end.x]]:                        # between the windows
		if w[0] > x: plates(on, Rect2(x, top, w[0] - x, low - top), rng, tone)
		x = w[1]
	# under them: a sill, plates, a run of pipes, plates down to the floor
	box(on, Rect2(r.position.x, low, r.size.x, 8), shade_of(PALE, 0.9 * tone))
	box(on, Rect2(r.position.x, low + 8.0, r.size.x, 4), shade_of(SHADE, tone))
	box(on, Rect2(r.position.x, low + 12.0, r.size.x, 2), EDGE)
	var y := low + 14.0
	var row := minf(56.0, floorf((r.end.y - y) / 4.0) * 2.0)
	plates(on, Rect2(r.position.x, y, r.size.x, row), rng, 0.86 * tone)
	y += row
	if r.end.y - y > 40.0:
		box(on, Rect2(r.position.x, y, r.size.x, 22), DARK)
		for k in 3:
			box(on, Rect2(r.position.x, y + 3.0 + k * 6.0, r.size.x, 4), shade_of([SHADE, Color8(58, 92, 98), SHADE.darkened(0.25)][k], tone))
			box(on, Rect2(r.position.x, y + 3.0 + k * 6.0, r.size.x, 2), shade_of([HULL, Color8(74, 116, 120), SHADE][k], tone))
		for k in int(r.size.x / 120.0): box(on, Rect2(r.position.x + 50.0 + k * 120.0, y, 8, 22), EDGE.lightened(0.1))
		y += 22.0
	while y < r.end.y:
		var h := minf(62.0, r.end.y - y)
		if r.end.y - y - h < 20.0: h = r.end.y - y
		plates(on, Rect2(r.position.x, y, r.size.x, h), rng, 0.76 * tone)
		y += h
	# the ceiling: a dark duct, and the lamps' housings
	box(on, Rect2(r.position, Vector2(r.size.x, 24)), DARK)
	box(on, Rect2(r.position.x, r.position.y + 6.0, r.size.x, 8), EDGE.lightened(0.08))
	box(on, Rect2(r.position.x, r.position.y + 6.0, r.size.x, 2), shade_of(SHADE, 0.8 * tone))
	box(on, Rect2(r.position.x, r.position.y + 22.0, r.size.x, 2), shade_of(SHADE, tone))
	for w: Array in wins: window(on, Rect2(w[0], top, w[1] - w[0], low - top), tone)
	# ribs from floor to ceiling, spreading where they meet them
	x = r.position.x
	for w: Array in wins + [[r.end.x, r.end.x]]:
		if w[0] >= r.end.x: rib(on, r.end.x - 12.0, r.position.y, deck, tone)
		else: rib(on, (x + w[0]) / 2.0 if x > r.position.x else r.position.x + 12.0, r.position.y, deck, tone)
		x = w[1]

static func rib(on: Node2D, mid: float, top: float, low: float, tone := 1.0) -> void:
	var x := roundf(mid / 2.0) * 2.0
	var y := top
	while y < low:
		var d := minf(y - top, low - 4.0 - y)
		var w := 20.0 + 4.0 * roundf(5.5 * pow(clampf(1.0 - d / 64.0, 0.0, 1.0), 2.2))
		var notch := int(y - top) % 48 < 4
		box(on, Rect2(x - w / 2.0 - 2.0, y, w + 4.0, 4), EDGE)
		if not notch:
			box(on, Rect2(x - w / 2.0, y, w, 4), shade_of(HULL, 1.08 * tone))
			box(on, Rect2(x - w / 2.0, y, 2, 4), shade_of(PALE, 1.05 * tone))
			box(on, Rect2(x + w / 2.0 - 6.0, y, 6, 4), shade_of(SHADE, tone))
			box(on, Rect2(x + w / 2.0 - 8.0, y + (2.0 if int(y / 4.0) % 2 else 0.0), 2, 2), shade_of(SHADE, tone))      # a dithered turn into the shade
		y += 4.0
	box(on, Rect2(x - 2.0, top + 60.0, 4, low - top - 120.0), DARK)

## A window's frame, its corners cut in steps, and a pixel or two of shine on the glass.
static func window(on: Node2D, g: Rect2, tone := 1.0) -> void:
	for e: Array in [[8.0, EDGE], [6.0, shade_of(HULL, 1.12 * tone)], [4.0, shade_of(SHADE, tone)], [2.0, EDGE]]:
		var o := g.grow(e[0])
		for s: Rect2 in [Rect2(o.position, Vector2(o.size.x, e[0])), Rect2(o.position.x, o.end.y - e[0], o.size.x, e[0]), Rect2(o.position, Vector2(e[0], o.size.y)), Rect2(o.end.x - e[0], o.position.y, e[0], o.size.y)]: box(on, s, e[1])
	box(on, Rect2(g.position + Vector2(-6, -6), Vector2(g.size.x + 12.0, 2)), shade_of(PALE, tone))
	for k in 4:
		var n := 16.0 - k * 4.0
		for right: bool in [false, true]:
			for low: bool in [false, true]:
				var at := Vector2(g.end.x - n if right else g.position.x, g.end.y - (k + 1) * 4.0 if low else g.position.y + k * 4.0)
				box(on, Rect2(at, Vector2(n, 4)), shade_of(HULL if not low else SHADE, tone))
				box(on, Rect2(at.x - 2.0 if right else at.x + n, at.y, 2, 4), EDGE)
	var shine := Color(0.62, 0.86, 0.88, 0.16 * tone)
	for q: Array in [[34.0, 5], [46.0, 3]]: for k in int(q[1]): box(on, Rect2(g.position + Vector2(q[0] - k * 4.0, 14.0 + k * 4.0), Vector2(4, 4)), shine)
	for k in 3: box(on, Rect2(g.end - Vector2(28.0 + k * 4.0, 30.0 - k * 4.0), Vector2(4, 4)), shine)

static func bulkhead(on: Node2D, r: Rect2, tone := 1.0) -> void:
	box(on, r, EDGE)
	box(on, Rect2(r.position.x + 2.0, r.position.y, r.size.x - 4.0, r.size.y - 2.0), shade_of(HULL, 0.92 * tone))
	box(on, Rect2(r.position.x + 2.0, r.position.y, 4, r.size.y - 2.0), shade_of(PALE, tone))
	box(on, Rect2(r.end.x - 12.0, r.position.y, 10, r.size.y - 2.0), shade_of(SHADE, tone))
	var y := r.position.y + 40.0
	var from := r.position.y
	while y < r.end.y + 58.0:
		var end := minf(y, r.end.y - 2.0)
		if end - from > 16.0: worn(on, Rect2(r.position.x + 6.0, from, r.size.x - 10.0, end - from))
		if y < r.end.y - 20.0: box(on, Rect2(r.position.x + 2.0, y, r.size.x - 4.0, 2), EDGE)
		from = y + 2.0
		y += 58.0
	box(on, Rect2(r.position.x - 4.0, r.end.y - 12.0, r.size.x + 8.0, 12), EDGE)
	box(on, Rect2(r.position.x - 2.0, r.end.y - 12.0, r.size.x + 4.0, 8), shade_of(HULL, 1.05 * tone))
	box(on, Rect2(r.position.x - 2.0, r.end.y - 12.0, r.size.x + 4.0, 2), shade_of(PALE, tone))

## A specimen tank standing on `at`. what: "broken" (its glass burst out), "sleeper", "coral", or anything drawn elsewhere.
static func tank(on: Node2D, at: Vector2, what: String, tone := 1.0, tall := TANK.y) -> void:
	for e: Array in [[46.0, 14.0, EDGE], [44.0, 12.0, shade_of(HULL, tone)]]: box(on, Rect2(at.x - e[0], at.y - e[1], e[0] * 2.0, e[1]), e[2])
	box(on, Rect2(at.x - 44.0, at.y - 12.0, 88, 2), shade_of(PALE, tone))
	on.draw_texture_rect_region(ATLAS, Rect2(at.x - 44.0, at.y - 10.0, 88, 10), Rect2(0, 101, 44, 5))
	var g := Rect2(at.x - TANK.x / 2.0, at.y - 14.0 - tall, TANK.x, tall)
	box(on, Rect2(g.position - Vector2(4, 14), Vector2(TANK.x + 8.0, 14)), EDGE)
	box(on, Rect2(g.position - Vector2(2, 12), Vector2(TANK.x + 4.0, 10)), shade_of(HULL, tone))
	box(on, Rect2(g.position - Vector2(2, 12), Vector2(TANK.x + 4.0, 2)), shade_of(PALE, tone))
	box(on, Rect2(g.position + Vector2(14, -20), Vector2(TANK.x - 28.0, 8)), EDGE)
	box(on, Rect2(g.position + Vector2(16, -18), Vector2(TANK.x - 32.0, 6)), shade_of(SHADE, tone))
	box(on, g, Color(0.03, 0.07, 0.1, 0.9))
	if what == "broken":
		for q: Array in [[0, 40], [8, 28], [16, 34], [24, 14], [48, 12], [56, 22], [64, 48], [70, 60]]:    # what's left of the glass
			var w := 6.0 if q[0] == 70 else 8.0
			box(on, Rect2(g.position.x + q[0], g.end.y - q[1], w, q[1]), Color(0.4, 0.6, 0.62, 0.3))
			box(on, Rect2(g.position.x + q[0], g.end.y - q[1], w, 2), Color(0.62, 0.78, 0.78, 0.8))
		for k in 7: box(on, Rect2(at + Vector2(-60 + k * 19, -4), Vector2(6 if k % 2 else 4, 2)), Color(0.55, 0.72, 0.72, 0.8))
	if what == "sleeper": on.draw_texture_rect(SLEEPER, Rect2(at + Vector2(-18, -112), Vector2(36, 96)), false, Color(0.62, 0.85, 0.82))
	if what == "coral": on.draw_texture_rect(CORAL, Rect2(at + Vector2(-36, -76), Vector2(72, 62)), false, Color(0.75, 0.85, 0.9))

static func desk(on: Node2D, at: Vector2, tone := 1.0) -> void:
	box(on, Rect2(at + Vector2(-44, -40), Vector2(88, 10)), EDGE)
	box(on, Rect2(at + Vector2(-42, -40), Vector2(84, 6)), shade_of(HULL, 1.1 * tone))
	box(on, Rect2(at + Vector2(-42, -40), Vector2(84, 2)), shade_of(PALE, tone))
	box(on, Rect2(at + Vector2(-10, -30), Vector2(20, 30)), EDGE)
	box(on, Rect2(at + Vector2(-8, -30), Vector2(14, 30)), shade_of(HULL, tone))
	box(on, Rect2(at + Vector2(-34, -72), Vector2(44, 28)), EDGE)              # a screen, long dead
	box(on, Rect2(at + Vector2(-32, -70), Vector2(40, 24)), DARK)
	box(on, Rect2(at + Vector2(-14, -44), Vector2(6, 4)), shade_of(SHADE, tone))
	box(on, Rect2(at + Vector2(20, -50), Vector2(8, 10)), shade_of(Color8(92, 146, 146), tone))
	box(on, Rect2(at + Vector2(32, -46), Vector2(6, 6)), shade_of(Color8(74, 114, 122), tone))

## A solid piece of floor: a deck on top; big ones show the struts and pipes they stand on.
static func deck(on: Node2D, r: Rect2, tone := 1.0) -> void:
	box(on, r, EDGE)
	if r.size.y > 100.0 and r.size.x > 100.0:
		box(on, Rect2(r.position + Vector2(2, 26), r.size - Vector2(4, 26)), shade_of(Color8(22, 30, 42), tone))
		for q: Array in [[44.0, 14.0, Color8(48, 64, 78)], [66.0, 8.0, Color8(38, 68, 76)], [118.0, 20.0, Color8(42, 56, 70)], [150.0, 6.0, Color8(62, 50, 54)]]:
			box(on, Rect2(r.position.x + 2.0, r.position.y + q[0], r.size.x - 4.0, q[1]), shade_of(q[2], tone))
			box(on, Rect2(r.position.x + 2.0, r.position.y + q[0], r.size.x - 4.0, 2), shade_of((q[2] as Color).lightened(0.2), tone))
			box(on, Rect2(r.position.x + 2.0, r.position.y + q[0] + q[1] - 2.0, r.size.x - 4.0, 2), shade_of((q[2] as Color).darkened(0.3), tone))
		var x := r.position.x + 40.0
		while x < r.end.x - 20.0:
			box(on, Rect2(x, r.position.y + 26.0, 14, r.size.y - 26.0), EDGE)
			box(on, Rect2(x + 2.0, r.position.y + 26.0, 8, r.size.y - 26.0), shade_of(Color8(40, 54, 68), tone))
			box(on, Rect2(x + 2.0, r.position.y + 26.0, 2, r.size.y - 26.0), shade_of(Color8(62, 80, 94), tone))
			for k in 7: box(on, Rect2(x + 14.0 + k * 6.0, r.position.y + 28.0 + k * 6.0, 6, 6), shade_of(Color8(32, 44, 58), tone))
			x += 118.0
	elif r.size.y > 50.0:
		box(on, Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 2)), shade_of(SHADE, tone))
		box(on, Rect2(r.position + Vector2(2, 2), Vector2(4, r.size.y - 2.0)), shade_of(HULL, tone))
		for k in int(r.size.y / 20.0): box(on, Rect2(r.position + Vector2(8, 18 + k * 20), Vector2(maxf(r.size.x - 16.0, 2.0), 2)), EDGE)
		if r.size.x > 40.0: worn(on, Rect2(r.position + Vector2(6, 22), r.size - Vector2(10, 22)))
	box(on, Rect2(r.position, Vector2(r.size.x, 4)), shade_of(PALE, tone))
	var lip := Rect2(r.position + Vector2(2, 4), Vector2(r.size.x - 4.0, minf(18.0, r.size.y - 4.0)))
	box(on, lip, shade_of(HULL, 0.88 * tone))
	var px := lip.position.x                              # the deck's plates, each with its own wear
	var k := 0
	while px < lip.end.x:
		var w := minf(52.0 + 16.0 * (k % 3), lip.end.x - px)
		if w > 12.0 and lip.size.y > 10.0: worn(on, Rect2(px, lip.position.y, w, lip.size.y))
		if px > lip.position.x: box(on, Rect2(px, lip.position.y, 2, lip.size.y), EDGE)
		px += w
		k += 1

## What grows along the foot of a wall or a thing.
static func growth(on: Node2D, from: float, to: float, y: float, amount := 1.0) -> void:
	var x := from
	while x < to:
		var w := minf(192.0, to - x)
		on.draw_texture_rect_region(ATLAS, Rect2(x, y - 64.0 * amount, w, 64.0 * amount), Rect2(0, 64, w / 2.0, 32), Color(1, 1, 1, 0.9))
		x += w

## The laboratory a node belongs to.
static func lab_of(n: Node) -> SeaLab:
	while n and not n is SeaLab: n = n.get_parent()
	return n as SeaLab

## Makes those rects solid.
static func solid(on: Node, rects: Array) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 255
	for r: Rect2 in rects:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		body.add_child(c)
	on.add_child(body)
	return body
