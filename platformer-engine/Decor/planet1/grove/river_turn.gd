class_name RiverTurn extends GrovePuzzle
## A river runs overhead in a hollow trunk, and comes down through the first of three gaps that is open. A round stone lies in each of
## the first two: pulled aside, it lets the river down there, and nothing is left for the gaps further on. A fall carries the cadet
## back, but under the first two lies a pool, and the roots across the next doorway only curl up while their pool is full enough.
## A pool runs dry slowly: fill it, send the river on, and go. The node stands on the ground left of it all.

const FILL := 3.4                        ## seconds for a pool to fill, and to run dry
const DRY := 13.0
const OPEN := 0.45                       ## how full it is when the roots let go
const TOP := -790.0                      ## the river's bed
const FROM := -1000.0
const GAPS := [-350.0, 205.0, 475.0]
const WIDE := [110.0, 110.0, 90.0]
const FEET := [250.0, -250.0, -500.0]                                 # what each fall lands on when nothing is there
const POOLS := [Rect2(-480, 12, 260, 238), Rect2(80, -488, 250, 238)]       # full
const DOORS := [Rect2(-220, -630, 90, 130), Rect2(330, -630, 90, 130)]
const PULLS := [[-560.0, -62.0, 0], [-88.0, -562.0, 0], [34.0, -562.0, 1]]      # x, y, the stone it moves
const DECKS := [[-232.0, 124.0], [-16.0, 150.0]]                      # what floats: how high over the water one stands, how wide

var open := [false, false]
var rolled := [0.0, 0.0]
var level := [0.0, 0.0]
var head := [TOP, TOP, TOP]                 # each fall: its upper and lower end
var foot := [TOP, TOP, TOP]
var reach: float = GAPS[2]                       # how far along the bed the river is
var drunk := 0.0                           # solved: the tree takes it all
var way := [0.0, 0.0]                      # the doorways: 0 shut, 1 open
var pulled := [0.0, 0.0, 0.0]
var came := 0.0
var decks: Array = []
var bars: Array = []
var water: Array = []
var front: Node2D
var sound: AudioStreamPlayer2D

func set_up() -> void:
	z_index = 2
	ladder.call_deferred(false)
	for i in 2:
		var w := SwimWater.new()
		w.size = Vector2(POOLS[i].size.x, 0)
		add_child(w)
		water.append(w)
		var d := AnimatableBody2D.new()
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(DECKS[i][1], 14)
		c.shape = s
		c.position = Vector2(0, 7)
		c.one_way_collision = true
		d.add_child(c)
		add_child(d)
		decks.append(d)
		bars.append(solid(DOORS[i]))
	solid(Rect2(FROM, TOP, 1680, 40))
	front = Node2D.new()
	front.z_index = 4
	front.draw.connect(draw_front)
	add_child(front)
	sound = AudioStreamPlayer2D.new()
	sound.stream = Sfx.looped("waterfall")
	sound.bus = Sfx.nature_bus()
	sound.volume_db = -16.0
	sound.max_distance = 1500.0
	add_child(sound)
	sound.play()
	place()

func solid(r: Rect2) -> CollisionShape2D:
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	b.add_child(c)
	add_child(b)
	return c

## Once it is solved: two roots to climb out by, for whoever comes back this way and falls in.
func ladder(on: bool) -> void:
	for n: String in ["RiverRoot1", "RiverRoot2"]:
		var g := get_node_or_null("../Ground/" + n) as GroveGround
		if g == null: continue
		g.visible = on
		g.shape.set_deferred("disabled", not on)

func restore() -> void:
	ladder.call_deferred(true)
	level = [1.0, 1.0]
	way = [1.0, 1.0]
	drunk = 1.0
	reach = 680.0
	for b: CollisionShape2D in bars: b.set_deferred("disabled", true)
	place()

## Which gap the river goes down: 0, 1 or 2; 3 once the tree drinks it.
func goes() -> int: return 3 if solved else 0 if open[0] else 1 if open[1] else 2
func runs(i: int) -> bool: return foot[i] > head[i] + 4.0
func surface(i: int) -> float: return POOLS[i].end.y - POOLS[i].size.y * level[i]
func lands(i: int) -> float: return surface(i) if i < 2 else FEET[2]

func place() -> void:
	for i in 2:
		var y := surface(i)
		(water[i] as SwimWater).position = Vector2(POOLS[i].position.x, y)
		(water[i] as SwimWater).size = Vector2(POOLS[i].size.x, POOLS[i].end.y - y)
		if player and (water[i] as SwimWater).inside: player.water_top = to_global(Vector2(0, y)).y
		(decks[i] as AnimatableBody2D).position = Vector2(GAPS[i], minf(y + 2.0 * sin(clock * 1.6 + i), POOLS[i].end.y - 30.0) + DECKS[i][0]).round()

func work(delta: float) -> void:
	var to := goes()
	var end: float = GAPS[to] if to < 3 else 690.0
	reach = minf(reach + 900.0 * delta, end) if reach < end else end
	drunk = move_toward(drunk, 1.0 if solved else 0.0, delta)
	for i in 3:
		if to == i and reach >= GAPS[i]:
			if not runs(i):
				head[i] = TOP
				foot[i] = TOP + 5.0
			head[i] = TOP
			foot[i] = minf(foot[i] + 1300.0 * delta, lands(i))
		elif runs(i): head[i] = minf(head[i] + 1300.0 * delta, foot[i])
	for i in 2:
		rolled[i] = move_toward(rolled[i], 1.0 if open[i] else 0.0, delta * 2.2)
		var filling: bool = solved or runs(i) and foot[i] >= lands(i) - 8.0
		level[i] = clampf(level[i] + (delta / FILL if filling else -delta / DRY), 0.0, 1.0)
		var me := to_local(player.global_position)
		var within: bool = DOORS[i].grow_individual(34, 60, 34, 10).has_point(me)
		if within and way[i] > 0.5 or level[i] > OPEN: way[i] = move_toward(way[i], 1.0, delta * 2.4)
		else: way[i] = move_toward(way[i], 0.0, delta * 1.6)
		(bars[i] as CollisionShape2D).set_deferred("disabled", way[i] > 0.5 or (within and way[i] > 0.0))
	place()
	widen(inside(), 0.56, delta)
	push(delta)
	var mid: int = mini(to, 2)
	sound.position = Vector2(GAPS[mid], lands(mid))
	sound.volume_db = move_toward(sound.volume_db, -40.0 if solved else -15.0, delta * 20.0)
	for k in PULLS.size(): pulled[k] = move_toward(pulled[k], 0.0, delta * 2.5)
	front.queue_redraw()
	if solved or not inside(): return
	var at := to_local(player.global_position)
	if at.x > 545.0 and at.y > -60.0 and player.is_on_floor():
		finish()
		ladder(true)
		MiningState.say(self, "Look at that. The tree's drinking the whole river. I think it was only thirsty.")
		return
	for k in PULLS.size():
		var p: Array = PULLS[k]
		if absf(at.x - p[0]) < 52.0 and absf(at.y - 25.0 - p[1]) < 90.0 and player.is_on_floor():
			if ask(("ROLL THE %s STONE " % ["FIRST", "SECOND"][p[2]]) + ("BACK" if open[p[2]] else "ASIDE"), to_global(Vector2(p[0], p[1])) + Vector2(0, -90)):
				open[p[2]] = not open[p[2]]
				pulled[k] = 1.0
				Sfx.play_part(self, "stones_falling", -15.0, 0.0, 1.0, 0.8)
				if open[p[2]] and reach > GAPS[goes()]: reach = GAPS[goes()]
			return

## A fall carries whoever walks into it back to the left.
func push(delta: float) -> void:
	var at := to_local(player.global_position)
	for i in 3:
		var half: float = WIDE[i] / 2.0 + 14.0
		var x: float = at.x - GAPS[i]
		if absf(x) > half + 40.0 and absf(x) < 400.0: if i == nearest(at.x): came = signf(x)
		if not runs(i) or absf(x) > half or player.is_dead or at.y < head[i] or at.y - 50.0 > (POOLS[i].end.y if i < 2 and foot[i] >= lands(i) - 8.0 else foot[i]): continue         # (down in the pool, too)
		player.is_dashing = false
		player.dash_bursts = 0
		player.velocity.x = -360.0
		if came < 0.0: player.global_position.x = minf(player.global_position.x, global_position.x + GAPS[i] - half + 6.0)
		else: player.global_position.x -= 460.0 * delta

func nearest(x: float) -> int:
	var best := 0
	for i in 3: if absf(GAPS[i] - x) < absf(GAPS[best] - x): best = i
	return best

# ---------------------------------------------------------------- how it looks
const INK := Color8(62, 34, 34)

func bark(on: CanvasItem, r: Rect2, c := Color.WHITE) -> void:
	on.draw_texture_rect_region(GroveGround.FILLS[1], r, Rect2(r.position / 2.0, r.size / 2.0), c)

func _draw() -> void:
	for i in 2:                                                # roots drink from the pool, up to the doorway they keep shut
		var d: Rect2 = DOORS[i]
		for k in 3:
			var a := Vector2(d.position.x - 6.0 - k * 9.0, d.position.y - 8.0 + k * 5.0)
			var z := Vector2(d.position.x - 14.0 - k * 13.0, POOLS[i].end.y - 6.0)
			GroveKit.cord(self, a, z, 0.0, INK, 8.0)
			GroveKit.cord(self, a, z, 0.0, Color8(126, 62, 62), 4.0)
			var wet: float = clampf((POOLS[i].end.y - surface(i)) / (z.y - a.y) + way[i], 0.0, 1.0)
			if wet > 0.02: GroveKit.cord(self, a, z, 0.0, Color(0.55, 0.95, 0.92, 0.85), 2.0, 1.0 - wet, 1.0)
		draw_roots(d, way[i])
	draw_tree(decks[0].position, DECKS[0][1])
	draw_log(decks[1].position, DECKS[1][1])
	for k in PULLS.size():                                  # the long roots that move the stones
		var p: Array = PULLS[k]
		var y0 := TOP + 30.0
		var y1: float = p[1] + 14.0 * sin(pulled[k] * PI)
		GroveKit.cord(self, Vector2(p[0], y0), Vector2(p[0], y1), 0.0, INK, 8.0)
		GroveKit.cord(self, Vector2(p[0], y0), Vector2(p[0], y1), 0.0, Color8(148, 78, 78), 4.0)
		for q: Array in [[22.0, INK], [18.0, Color8(168, 90, 84)]]: for s in 14: draw_rect(Rect2((Vector2(p[0], y1 + 18.0) + Vector2.from_angle(TAU * s / 14.0) * Vector2(16, 18)).snapped(Vector2(2, 2)) - Vector2.ONE * (q[0] - 12.0) / 2.0, Vector2.ONE * (q[0] - 12.0)), q[1])

## The hollow trunk the river runs in, hung from roots.
func draw_bed(on: CanvasItem) -> void:
	var x := FROM + 40.0
	while x < 680.0:
		var gap := false
		for g: float in GAPS: gap = gap or absf(g - x) < 60.0
		if not gap: for s: float in [-10.0, 10.0]: GroveKit.cord(on, Vector2(x + s * 3.0, TOP - 1300.0), Vector2(x + s, TOP + 4.0), 0.0, INK if s < 0.0 else Color8(103, 55, 55), 6.0)
		x += 170.0
	var from := FROM
	for i in 4:
		var to: float = GAPS[i] - WIDE[i] / 2.0 if i < 3 else 700.0
		on.draw_rect(Rect2(from, TOP - 6, to - from, 52), INK)
		bark(on, Rect2(from + 2, TOP + 8, to - from - 4, 34))
		on.draw_rect(Rect2(from + 2, TOP + 8, to - from - 4, 4), Color8(168, 90, 84))
		on.draw_rect(Rect2(from + 2, TOP + 34, to - from - 4, 8), Color8(103, 55, 55))
		on.draw_texture_rect_region(GroveGround.TOPS[0], Rect2(from, TOP - 14, to - from, 24), Rect2(fposmod(from, 256.0) / 2.0, 0, (to - from) / 2.0, 12), Color(1, 1, 1, 0.9))
		if i < 3: from = GAPS[i] + WIDE[i] / 2.0
	for i in 3:                                               # behind each gap, the far side of the trunk
		var r := Rect2(GAPS[i] - WIDE[i] / 2.0, TOP - 4, WIDE[i], 26)
		on.draw_rect(r, Color8(76, 42, 42))
		on.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color8(126, 62, 62))

func draw_stone(on: CanvasItem, i: int) -> void:
	var r := 34.0
	var u := smoothstep(0.0, 1.0, rolled[i])
	var at := Vector2(GAPS[i] - 96.0 * u, TOP + 4.0 - 30.0 * u - 14.0 * sin(u * PI))
	for y in range(int(-r), int(r), 2):
		var half := snappedf(sqrt(r * r - y * y) * 1.25, 2.0)
		on.draw_rect(Rect2(at.x - half - 2, at.y + y, half * 2 + 4, 2), Color8(84, 74, 68))
		on.draw_rect(Rect2(at.x - half, at.y + y, half * 2, 2), Color8(190, 176, 160) if y < -12 else Color8(158, 144, 130) if y < 12 else Color8(124, 110, 100))
	for k in 5:                                               # worn marks that turn with it
		var a := TAU * k / 5.0 - u * 3.0
		on.draw_rect(Rect2((at + Vector2.from_angle(a) * 20.0).snapped(Vector2(2, 2)) - Vector2(4, 2), Vector2(8, 4)), Color8(104, 92, 84))
	on.draw_rect(Rect2(at.x - 30, at.y - r - 4, 34, 6), Color8(25, 152, 124))
	on.draw_rect(Rect2(at.x - 22, at.y - r - 8, 18, 4), Color8(58, 176, 130))

func draw_roots(d: Rect2, up: float) -> void:                      # the roots across a doorway, curling away
	draw_texture_rect_region(GroveGround.FILLS[2], d, Rect2((d.position + global_position) / 2.0, d.size / 2.0), Color(0.4, 0.38, 0.42))
	for i in 7:
		var x := d.position.x + 7.0 + i * (d.size.x - 14.0) / 6.0
		var l := (d.size.y + 4.0) * (1.0 - smoothstep(0.0, 1.0, clampf(up * 1.4 - (i % 3) * 0.12, 0.0, 1.0)))
		var y := 0.0
		while y < l:
			var xx := snappedf(x + 6.0 * sin(y * 0.055 + i * 1.9), 2.0)
			var yy := d.position.y + y if i % 2 == 0 else d.end.y - y - 8.0
			draw_rect(Rect2(xx - 6, yy, 14, 8), INK)
			draw_rect(Rect2(xx - 4, yy, 8, 8), Color8(110, 58, 54))
			draw_rect(Rect2(xx - 4, yy, 2, 8), Color8(176, 104, 92))
			y += 8.0

func draw_tree(at: Vector2, wide: float) -> void:                  # a dead tree, floating upright, with a flat broken crown
	var h := -DECKS[0][0] + 30.0
	for s: float in [-1.0, 1.0]: for k in 2: GroveKit.bough(self, at + Vector2(s * (24.0 + k * 10.0), 26.0 + k * 62.0), s > 0.0)
	for y in range(0, int(h), 6):
		var half := snappedf(17.0 + 12.0 * pow(y / h, 2.0) + 24.0 * exp(-y / 16.0) + 2.0 * sin(y * 0.3), 2.0)
		draw_rect(Rect2(at.x - half - 3, at.y + y, half * 2 + 6, 6), INK)
		bark(self, Rect2(at.x - half, at.y + y, half * 2, 6))
		draw_rect(Rect2(at.x - half, at.y + y, 4, 6), Color8(103, 55, 55))
		draw_rect(Rect2(at.x + half - 6, at.y + y, 6, 6), Color8(168, 90, 84))
	for s: float in [-1.0, 1.0]: for k in 7: draw_rect(Rect2(at.x + s * (26 + k * 7) - 5, at.y + h - 8 + snappedf(5.0 * sin(k * 1.4), 2.0), 10, 8), Color8(103, 55, 55))
	draw_rect(Rect2(at.x - wide / 2.0 - 2, at.y, wide + 4, 18), INK)
	bark(self, Rect2(at.x - wide / 2.0, at.y + 2, wide, 12))
	draw_texture_rect_region(GroveGround.TOPS[0], Rect2(at.x - wide / 2.0, at.y - 8, wide, 32), Rect2(0, 0, wide / 2.0, 16))

func draw_log(at: Vector2, wide: float) -> void:
	for y in range(0, 44, 4):
		var half := wide / 2.0 + 8.0 * sin(PI * (y + 2.0) / 44.0)
		draw_rect(Rect2(at.x - half - 2, at.y + y, half * 2 + 4, 4), INK)
		bark(self, Rect2(at.x - half, at.y + y, half * 2, 4))
		if y < 8: draw_rect(Rect2(at.x - half, at.y + y, half * 2, 4), Color(Color8(168, 90, 84), 0.7))
	for r in 3: draw_rect(Rect2(at.x + wide / 2.0 - 14 + r * 4, at.y + 8 + r * 5, 14 - r * 4, 26 - r * 10), [Color8(168, 90, 84), Color8(214, 150, 110), Color8(126, 62, 62)][r])
	draw_texture_rect_region(GroveGround.TOPS[0], Rect2(at.x - wide / 2.0 + 10, at.y - 8, wide - 50, 24), Rect2(20, 0, (wide - 50) / 2.0, 12))
	GroveKit.bough(self, at + Vector2(-wide / 2.0 + 8, -54), false)

func draw_front() -> void:
	front.draw_rect(Rect2(FROM + 60, TOP - 1300, 90, 1300), Color(0.62, 0.86, 0.9, 0.5))               # where it comes from
	streaks(FROM + 105.0, 90.0, TOP - 1300.0, TOP + 4.0)
	draw_bed(front)
	var on := reach - FROM - 60.0                              # the river in its bed
	if on > 0.0:
		front.draw_rect(Rect2(FROM + 60, TOP - 2, on, 12), Color(0.5, 0.8, 0.86, 0.95))
		front.draw_rect(Rect2(FROM + 60, TOP - 4, on, 4), Color(0.94, 1.0, 1.0))
		for k in int(on / 60.0): front.draw_rect(Rect2(snappedf(FROM + 60 + fposmod(k * 60.0 + clock * 420.0, on), 2.0), TOP + 2 + (k % 2) * 4, 22, 2), Color(1, 1, 1, 0.8))
	for i in 2: draw_stone(front, i)
	for i in 2:
		var y := snappedf(surface(i) + 6.0, 2.0)
		var r: Rect2 = POOLS[i]
		if level[i] <= 0.02: continue
		front.draw_rect(Rect2(r.position.x, y, r.size.x, r.end.y - y), Color(0.26, 0.62, 0.68, 0.5))
		front.draw_rect(Rect2(r.position.x, y + 60, r.size.x, maxf(r.end.y - y - 60, 0)), Color(0.12, 0.4, 0.5, 0.22))
		for k in int(r.size.x / 10.0): front.draw_rect(Rect2(r.position.x + k * 10, y + roundf(1.4 * sin(clock * 2.6 + k * 0.7)) * 2.0 - 2, 10, 4), Color(0.9, 1.0, 1.0, 0.9))
	for i in 3:
		if not runs(i): continue
		front.draw_rect(Rect2(GAPS[i] - WIDE[i] / 2.0, head[i], WIDE[i], foot[i] - head[i]), Color(0.62, 0.86, 0.9, 0.5))
		streaks(GAPS[i], WIDE[i], head[i], foot[i])
		for k in 14:                                           # spray where it lands
			var u := fposmod(clock * 1.7 + k * 0.37, 1.0)
			var x: float = (fposmod(sin(k * 7.7) * 91.3, 1.0) - 0.5) * (WIDE[i] + 40.0)
			front.draw_rect(Rect2(snappedf(GAPS[i] + x * (1.0 + 0.4 * u), 2.0), snappedf(foot[i] - 110.0 * u * (1.0 - u) - 4.0, 2.0), 6, 4), Color(0.95, 1.0, 1.0, 0.85 * (1.0 - u)))

func streaks(x0: float, wide: float, y0: float, y1: float) -> void:
	for i in int(wide / 6.0):
		var k := fposmod(sin(i * 12.9 + x0) * 43.7, 1.0)
		var y := y0 + fposmod(clock * (640.0 + k * 260.0) + k * 900.0, 150.0) - 150.0
		while y < y1:
			var a := maxf(y, y0)
			var z := minf(y + 40.0 + k * 60.0, y1)
			if z > a: front.draw_rect(Rect2(x0 - wide / 2.0 + i * 6.0, snappedf(a, 2.0), 2.0 + 2.0 * floorf(k * 2.0), snappedf(z - a, 2.0)), Color(0.93, 1.0, 1.0, 0.45 + 0.3 * k))
			y += 150.0
	for s: float in [-wide / 2.0 - 4.0, wide / 2.0]: front.draw_rect(Rect2(x0 + s, y0, 4, y1 - y0), Color(0.9, 1.0, 1.0, 0.35))

func dots(at: Vector2, n: int, lit: bool) -> void:
	for k in n:
		var p := (at + Vector2((k - (n - 1) / 2.0) * 16.0, 0)).round()
		glow.draw_rect(Rect2(p - Vector2(7, 7), Vector2(14, 14)), Color(GroveKit.GLOW, 0.3 if lit else 0.1))
		glow.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), GroveKit.PALE if lit else Color(0.24, 0.4, 0.38))

func draw_glow() -> void:                                          # one light: the first stone, two: the second. On a stone, its handles, its doorway
	for i in 2: dots(Vector2(GAPS[i] - 96.0 * smoothstep(0.0, 1.0, rolled[i]), TOP - 56.0 - 30.0 * rolled[i]), i + 1, open[i])
	for p: Array in PULLS: dots(Vector2(p[0], p[1] - 24.0), p[2] + 1, open[p[2]])
	for i in 2: dots(Vector2(DOORS[i].get_center().x, DOORS[i].position.y - 26.0), i + 1, way[i] > 0.5)
	if solved: return
	for i in 2:                                                    # the mark in each pool: over it, the roots let go
		var y: float = POOLS[i].end.y - POOLS[i].size.y * OPEN + 6.0
		for s: float in [0.0, 1.0]: glow.draw_rect(Rect2(lerpf(POOLS[i].position.x + 2, POOLS[i].end.x - 34, s), y, 32, 4), Color(GroveKit.PALE if level[i] > OPEN else GroveKit.SAP, 0.9))

# ---------------------------------------------------------------- for Ojos, and the test
func zone() -> int:
	var x := to_local(player.global_position).x
	return 0 if x < -175.0 else 1 if x < 375.0 else 2

## What to do now: ["pull", which], ["wait"] or ["go", to x].
func next() -> Array:
	if solved: return ["go", -90.0 if zone() == 0 else 645.0]
	match zone():
		0:
			if goes() == 0: return ["pull", 0] if level[0] > 0.97 else ["wait"]
			return ["go", -90.0] if level[0] > 0.72 else ["pull", 0]
		1:
			if goes() == 1: return ["pull", 1] if level[1] > 0.97 else ["wait"]
			if level[1] > 0.6 and goes() == 0: return ["go", 645.0]
			if goes() == 0: return ["pull", 1]
			return ["pull", 1] if level[1] > 0.6 else ["pull", 2]
	return ["go", 645.0]

func eye() -> Dictionary:
	var n := next()
	var at: Vector2 = Vector2(PULLS[n[1]][0], PULLS[n[1]][1]) if n[0] == "pull" else Vector2(GAPS[zone() if zone() < 2 else 1], -40) if n[0] == "wait" else Vector2(n[1], -560.0 if n[1] < 500.0 else -40.0)
	return {"title": title, "goal": goal, "pieces": [[to_global(Vector2(GAPS[0], TOP)), "FIRST STONE"], [to_global(Vector2(GAPS[1], TOP)), "SECOND STONE"]],
		"steps": [[to_global(at), {"pull": "PULL THIS", "wait": "LET IT FILL", "go": "NOW GO, BEFORE IT RUNS DRY"}[n[0]]]], "done": zone(), "of": 3}
