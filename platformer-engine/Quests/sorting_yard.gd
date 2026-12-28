class_name SortingYard extends SideRoom
## ASTRA-4's old sorting yard, a cavern under the mine: timber frames, lanterns, and four tracks that run into each other at
## a tunnel, a bridge and a hoist. The carts and the clock are the CartTable's.

const LINE := -196.0                       # where the tracks run together
const LANES := [-72.0, -24.0, 24.0, 72.0]
const BLOCKS := [Rect2(250, -290, 130, 290), Rect2(530, -290, 170, 290), Rect2(860, -290, 120, 290)]      # tunnel, bridge, hoist
const WOOD := Color8(116, 72, 52)
const INK := Color8(22, 15, 22)

## How high a lane runs at x: together at the blocks, apart between them.
static func rail(x: float, lane: int) -> float:
	var off := INF
	for r: Rect2 in BLOCKS: off = minf(off, maxf(maxf(r.position.x - x, x - r.end.x), 0.0))
	return LINE + LANES[lane] * smoothstep(0.0, 1.0, clampf(off / 58.0, 0.0, 1.0))

func _draw() -> void:
	surround()
	b(0, -size.y, size.x, size.y, Color8(38, 25, 31))
	for layer_ in 3:                                                               # the cavern goes on behind: rock faces, paler the nearer
		var tone: Color = [Color8(50, 33, 39), Color8(64, 42, 46), Color8(80, 53, 52)][layer_]
		for i in int(size.x / 14.0) + 1:
			var x := i * 14.0
			var top := 60.0 + layer_ * 26.0 + 46.0 * absf(sin(x * 0.006 * (1.0 + layer_ * 0.4) + layer_ * 1.7)) + dice(i, layer_) * 12.0
			var low := 330.0 - layer_ * 78.0 + 40.0 * sin(x * 0.008 + layer_ * 2.1) + dice(i, 5.0 + layer_) * 14.0
			b(x, -size.y, 14, snappedf(top * (1.0 - layer_ * 0.32), 4.0), tone); b(x, -snappedf(low, 4.0), 14, snappedf(low, 4.0), tone)
			b(x, -snappedf(low, 4.0), 14, 4, tone.lightened(0.14))
			if dice(i, 12.0 + layer_) > 0.8: b(x + 4, -low * 0.6, 8, 4, tone.darkened(0.25))
	draw_set_transform(Vector2(0, -size.y), 0.0, Vector2(2, 2))                    # the grain of the rock over it
	draw_texture_rect(ROCK[0], Rect2(Vector2.ZERO, size / 2.0), true, Color(1.5, 1.05, 0.9, 0.42))
	draw_set_transform(Vector2.ZERO)
	for i in 16: b(dice(i, 21.0) * size.x, -20.0 - dice(i, 22.0) * 120.0, 30 + int(dice(i, 23.0) * 5.0) * 8, 4, Color8(112, 74, 64) if i % 2 else Color8(44, 28, 34))      # ledges, cracks
	for i in 9:                                                                    # veins of what they dug for
		var x := 40.0 + i * 140.0 + dice(i, 1.0) * 50.0
		draw_texture_rect(GEMS[i % 2], Rect2(x, -size.y + 60.0 + dice(i, 2.0) * 30.0 if i % 3 else -120.0 - dice(i, 3.0) * 60.0, 36, 33), false, Color(0.62, 0.62, 0.7))
	chasm()
	for i in 7:                                                                    # timber frames
		var x := 20.0 + i * (size.x - 40.0) / 6.0
		if i > 0 and i < 6: x += [0, -10, 40, 0, -40, 14][i]
		beam(x - 9, -size.y, 18, size.y)
		for s: float in [-1.0, 1.0]: for k in 7: b(x + s * (12.0 + k * 9.0) - 6.0, -size.y + 88 - k * 9, 12, 14, INK); b(x + s * (12.0 + k * 9.0) - 4.0, -size.y + 90 - k * 9, 8, 10, WOOD.darkened(0.1))
	b(0, -size.y + 14, size.x, 26, INK); b(0, -size.y + 16, size.x, 22, WOOD); b(0, -size.y + 16, size.x, 4, WOOD.lightened(0.25))
	for i in int(size.x / 46.0): b(i * 46 + 18, -size.y + 24, 20, 2, WOOD.darkened(0.3)); b(i * 46 + 4, -size.y + 30, 12, 2, WOOD.darkened(0.3))
	for i in int(size.x / 58.0):                                                   # posts under the tracks
		var x := 30.0 + i * 58.0
		if BLOCKS.any(func(r: Rect2) -> bool: return x > r.position.x - 12.0 and x < r.end.x + 12.0): continue
		var top := rail(x, 0)
		b(x, top, 10, -top, INK); b(x + 2, top, 6, -top, WOOD.darkened(0.25)); b(x + 2, top, 2, -top, WOOD.darkened(0.02))
	for lane in 4:
		var x := 0.0
		while x < size.x:
			var y := snappedf(rail(x, lane), 2.0)
			b(x, y + 4, 4, 6, WOOD.darkened(0.42)); if int(x / 4.0) % 5 < 2: b(x, y + 2, 4, 10, WOOD.lightened(0.08))
			b(x, y - 2, 4, 6, INK); b(x, y - 2, 4, 2, Color8(206, 214, 220)); b(x, y, 4, 2, Color8(122, 126, 142))
			x += 4.0
	hoist()
	for i in 5:                                                                    # heaps of sorted ore, tubs, tools
		var x: float = [70.0, 420.0, 760.0, 1030.0, 1160.0][i]
		var c: Color = [Color8(206, 116, 70), Color8(88, 190, 132), Color8(150, 116, 214), Color8(92, 160, 220), Color8(206, 116, 70)][i]
		for row in 5: for k in 9 - row * 2: b(x - 40.0 + row * 9.0 + k * 9.0 + dice(k, row) * 3.0, -9.0 - row * 8.0, 10, 9, c.darkened(0.5 - 0.4 * dice(k * 3 + row, i)))
		for k in 3: b(x - 24.0 + k * 20.0, -20.0 - k % 2 * 12.0, 4, 4, c.lightened(0.5))
	for x: float in [160.0, 178.0, 1094.0]: b(x, -34, 18, 34, INK); b(x + 2, -32, 14, 30, Color8(150, 78, 52)); b(x + 2, -32, 4, 30, Color8(206, 122, 74)); b(x, -26, 18, 2, INK); b(x, -10, 18, 2, INK)
	for q: Array in [[470.0, 1.0], [486.0, -1.0]]: for k in 9: b(q[0] + q[1] * k * 2.0, -52 + k * 6, 4, 6, WOOD.lightened(0.1))
	b(460, -58, 22, 6, Color8(150, 160, 172)); b(478, -56, 16, 10, Color8(150, 160, 172))
	ground(Color8(140, 92, 70), Color8(94, 60, 54), Color8(50, 32, 38))
	for i in 60: b(dice(i, 5.0) * size.x, 10 + int(dice(i, 6.0) * 5.0) * 6, 6 + dice(i, 7.0) * 14.0, 4, Color8(122, 80, 66) if i % 2 else Color8(66, 42, 44))

func beam(x: float, y: float, w: float, h: float) -> void:
	b(x, y, w, h, INK); b(x + 2, y, w - 4, h, WOOD); b(x + 2, y, 4, h, WOOD.lightened(0.22)); b(x + w - 6, y, 4, h, WOOD.darkened(0.25))
	for i in int(h / 38.0): b(x + 6, y + 12 + i * 38 + dice(i, x) * 10.0, 2, 14, WOOD.darkened(0.35))

## Behind the bridge the ground is gone: far below, something glows, and water falls past.
func chasm() -> void:
	var r: Rect2 = BLOCKS[1]
	for i in 12:
		var w := r.size.x + 70.0 - absf(i - 5.0) * 6.0
		b(r.get_center().x - w / 2.0 + dice(i, 2.0) * 10.0, -290 + i * 25, w, 26, Color8(14, 12, 26).lerp(Color8(20, 52, 72), clampf(i / 11.0, 0.0, 1.0)))
	for i in 10: b(r.position.x - 30.0 + i * 24.0, -26 - dice(i, 8.0) * 30.0, 14, 8, Color8(44, 120, 132, 120))

## The hoist: an iron frame with a cage on chains, its wheel under the roof.
func hoist() -> void:
	var r: Rect2 = BLOCKS[2]
	for x: float in [r.position.x - 8.0, r.end.x - 8.0]:
		b(x, -350, 16, 350, INK); b(x + 2, -348, 12, 348, Color8(82, 96, 112)); b(x + 2, -348, 4, 348, Color8(150, 166, 180))
		for i in 11: b(x + 6, -336 + i * 32, 4, 4, INK)
	b(r.position.x - 14, -362, r.size.x + 28, 18, INK); b(r.position.x - 12, -360, r.size.x + 24, 14, Color8(214, 150, 60))
	for i in int((r.size.x + 24) / 24.0): for k in 7: b(r.position.x - 12 + i * 24 + k * 2, -360 + k * 2, 8, 2, Color8(40, 34, 40))

# ---------------------------------------------------------------- what moves
func draw_live() -> void:
	var r: Rect2 = BLOCKS[1]
	for i in 16:                                                                   # the water behind the bridge
		var y := fposmod(clock * 170.0 + i * 41.0, 288.0)
		l(r.position.x + 20.0 + i * 8.5, -288.0 + y, 4, minf(46.0, 288.0 - y), Color(0.42, 0.78, 0.86, 0.32 + 0.2 * (i % 3)))
	for i in 7: l(r.position.x - 6.0 + i * 28.0 + sin(clock + i) * 6.0, -18.0 - absf(sin(clock * 1.4 + i * 2.0)) * 8.0, 24, 10, Color(0.7, 0.95, 1.0, 0.14))
	var iron := Color8(120, 134, 148)                                              # the bridge in front of it
	var deck := LINE + 8.0
	l(r.position.x - 10, deck, r.size.x + 20, 14, INK); l(r.position.x - 10, deck + 2, r.size.x + 20, 10, WOOD.lightened(0.05)); l(r.position.x - 10, deck + 2, r.size.x + 20, 3, WOOD.lightened(0.3))
	for i in 6:
		var x := r.position.x + i * r.size.x / 5.0
		for k in 8: l(x - 3 + (k * 4 if i < 3 else -k * 4), deck + 14 + k * 6, 6, 8, iron.darkened(0.35))
		l(x - 2, deck - 40, 4, 40, iron.darkened(0.15))
	l(r.position.x - 4, deck - 42, r.size.x + 8, 5, INK); l(r.position.x - 4, deck - 41, r.size.x + 8, 3, iron)
	var c := Vector2(BLOCKS[2].get_center().x, -330)                               # the hoist's wheel
	var way := clock * (2.4 if lit > 0.5 or busy_line() else 0.0)
	for k in 16: var p := (c + Vector2.from_angle(k * TAU / 16.0) * 20.0).round(); l(p.x - 4, p.y - 4, 8, 8, Color8(150, 166, 180))
	for k in 4: for d in 4: var p := (c + Vector2.from_angle(way + k * PI / 2.0) * (d * 5.0)).round(); l(p.x - 2, p.y - 2, 4, 4, Color8(214, 150, 60))
	for x: float in [c.x - 44.0, c.x + 40.0]: for k in 17: l(x, -318 + k * 8 + fposmod(way * 4.0, 8.0), 4, 5, Color8(96, 104, 118))
	for i in 6:                                                                    # lanterns, swinging a little
		var x := 120.0 + i * 206.0 + roundf(sin(clock * 0.9 + i) * 2.0)
		var warm := Color(1.0, 0.76, 0.4) if lit < 0.5 else Color(1.0, 0.92, 0.62)
		l(x - 1, -size.y + 38, 2, 30, INK); l(x - 8, -size.y + 68, 16, 4, INK); l(x - 7, -size.y + 72, 14, 16, warm); l(x - 3, -size.y + 72, 6, 16, Color(1, 1, 0.86)); l(x - 8, -size.y + 88, 16, 4, INK)
		for k in 5: Pix.disc(live, Vector2(x, -size.y + 80), 30.0 + k * 26.0, Color(warm, (0.05 + 0.035 * lit) * (0.92 + 0.08 * sin(clock * 5.0 + i * 2.0))), 6.0)
	for i in 14:                                                                   # dust in the light
		var p := Vector2(fposmod(i * 97.0 + clock * (6.0 + i % 4), size.x), -40.0 - fposmod(i * 53.0 + clock * 4.0, 300.0)).snapped(Vector2(2, 2))
		l(p.x, p.y, 2, 2, Color(1.0, 0.88, 0.66, 0.34))

func busy_line() -> bool:
	for t in get_tree().get_nodes_in_group("cart_tables"): if t.phase == CartTable.RUNS: return true
	return false
