class_name LongFlight extends GrovePuzzle
## One big seed, and the wind over the whole treetop. It rises by itself; with S held its threads fold, it sinks, and the wind gets
## less hold of it. At every height the wind blows another way, so steering is choosing how high to be. Three brushes with a tree
## and it has no threads left. Solved on the far side. Later the seed waits on whichever side the cadet is, and flies both ways.
## The node is where the seed rests, its mat level with the ground.

const FAR := 5640.0                      ## where it lands
const TOP := -760.0
const LOW := 60.0
const LANES := [[-760.0, -520.0], [-520.0, -280.0], [-280.0, 130.0]]
## Stretch by stretch: from, to, the wind in the high, the middle and the low lane.
const WIND := [[0.0, 1050.0, 330.0, 270.0, 190.0], [1050.0, 2100.0, -130.0, 120.0, 310.0], [2100.0, 3330.0, 330.0, 150.0, -150.0], [3330.0, 4560.0, 290.0, 290.0, 150.0], [4560.0, 5730.0, 300.0, 330.0, 250.0]]
const GUSTY := 3                         ## in this stretch the wind turns round in the two upper lanes now and then
const GUST := [5.6, 1.1, 3.0]             ## how often; when it starts to show and when it is over
const LIFT := [2060.0, 2520.0]            ## warm air going up
const TREES := [[800.0, -170.0], [1950.0, -20.0], [2790.0, -360.0], [3160.0, -230.0], [3640.0, -90.0], [4040.0, -170.0], [4420.0, -80.0], [5120.0, -120.0]]       # x, its top
const CLUMPS := [[1540.0, -500.0, 190.0, 110.0], [3160.0, -690.0, 170.0, 90.0], [4800.0, -620.0, 180.0, 80.0]]         # boughs of trees higher than all the others
const HUGE := preload("res://Assets/Planet1/tree_huge.png")

var pad: AnimatableBody2D
var shape: CollisionShape2D
var at := Vector2.ZERO
var speed := Vector2.ZERO
var flying := false
var way := 1.0                              # 1 out, -1 back (only once it is solved)
var fold := 0.0
var threads := 3
var safe := 0.0                             # just brushed a tree
var boarded := 0.0
var left := 0.0
var gust := 0.0
var blown := []                             # how far the wind has gone, stretch by stretch and lane by lane (for its streaks)
var best := 0.0
var back: Node2D

func set_up() -> void:
	for s in WIND: blown.append([0.0, 0.0, 0.0])
	pad = AnimatableBody2D.new()
	shape = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(170, 14)
	shape.shape = s
	shape.position = Vector2(0, 7)
	shape.one_way_collision = true
	pad.add_child(shape)
	pad.z_index = 2
	pad.draw.connect(draw_seed)
	add_child(pad)
	back = Node2D.new()                          # the tall trees stand behind the cadet
	back.z_index = -1
	back.draw.connect(draw_trees)
	add_child(back)

func lane(y: float) -> int: return 0 if y < LANES[0][1] else 1 if y < LANES[1][1] else 2
func stretch(x: float) -> int:
	for i in WIND.size(): if x < WIND[i][1]: return i
	return WIND.size() - 1

func gusting() -> bool: return gust > GUST[1] and gust < GUST[2] and not solved
func wind(i: int, l: int) -> float: return -230.0 if i == GUSTY and l < 2 and gusting() else WIND[i][2 + l] * way
func aboard() -> bool: return player.is_on_floor() and absf(player.global_position.x - pad.global_position.x) < 100.0 and absf(player.global_position.y - pad.global_position.y) < 16.0

func rest(right: bool) -> void:
	flying = false
	at = Vector2(FAR if right else 0.0, 0)
	speed = Vector2.ZERO
	fold = 0.0
	threads = 3
	left = 0.0
	boarded = 0.0
	shape.set_deferred("disabled", false)

func work(delta: float) -> void:
	gust = fposmod(gust + delta, GUST[0])
	for i in WIND.size(): for l in 3: blown[i][l] += wind(i, l) * delta * 1.25
	safe = maxf(safe - delta, 0.0)
	var me := to_local(player.global_position)
	widen(flying and threads > 0 and not player.is_dead, 0.58, delta)
	var sky := (owner as Grove).sky
	if not solved and inside() and sky.hour < 0.7: sky.hour = minf(move_toward(sky.hour, 0.41 if flying else 0.345, delta * (0.008 if flying else 0.03)), 0.41)       # the sun waits for this one
	if flying: fly(delta)
	else:
		if solved: rest(me.x > FAR / 2.0) if (at.x > FAR / 2.0) != (me.x > FAR / 2.0) else null
		boarded = boarded + delta if aboard() else 0.0
		at.y = 3.0 * sin(clock * 1.5)
		if boarded > 0.35 and player.can_move:
			flying = true
			way = -1.0 if at.x > FAR / 2.0 else 1.0
			gust = 3.2
			Sfx.play_part(self, "leaves", -14.0, 0.0, 1.6, 0.9)
	pad.position = at.round()
	GroveView.breeze = move_toward(GroveView.breeze, clampf(speed.x / 260.0, -1.0, 1.0) if flying else 0.45, delta * 2.0)
	if not solved and me.x > FAR + 95.0 and player.is_on_floor() and me.y < 60.0:
		finish()
		MiningState.say(self, "All the way across, on one seed. I never want to land again.")
	if absf(me.x - at.x) < 1600.0: pad.queue_redraw()
	back.queue_redraw()

func fly(delta: float) -> void:
	var on := aboard()
	left = 0.0 if on else left + delta
	if player.is_dead or (left > 2.0 and not (at.x > FAR - 120.0)):                  # nobody on it: it drifts home
		rest(solved and to_local(player.global_position).x > FAR / 2.0)
		return
	if threads <= 0:                                                  # no threads left: down it goes
		speed.y = minf(speed.y + 900.0 * delta, 700.0)
		at += speed * delta
		if at.y > 200.0: shape.set_deferred("disabled", true)
		return
	var down := on and (Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S))
	fold = move_toward(fold, 1.0 if down else 0.0, delta * 5.0)
	var i := stretch(at.x)
	var want := Vector2(wind(i, lane(at.y)) * lerpf(1.0, 0.5, fold), lerpf(-105.0, 215.0, fold))
	if at.x > LIFT[0] and at.x < LIFT[1]: want.y -= 170.0
	if at.y <= TOP + 40.0: want.y = maxf(want.y, 0.0)
	if at.y >= LOW - 30.0: want.y = minf(want.y, -30.0)
	var end := FAR if way > 0.0 else 0.0
	if absf(end - at.x) < 420.0 and (end - at.x) * way > -10.0:                          # the last bit: down, and in against the rim
		want = Vector2(clampf((end - at.x) * 1.4, -230.0, 230.0), clampf((0.0 - at.y) * 1.6, -230.0, 230.0))
		if absf(end - at.x) < 6.0 and absf(at.y) < 6.0: want = Vector2.ZERO
	speed.x = move_toward(speed.x, want.x, delta * (420.0 if safe <= 0.0 else 160.0))
	speed.y = move_toward(speed.y, want.y, delta * 520.0)
	at += speed * delta
	at.x = clampf(at.x, 0.0, FAR)
	at.y = clampf(at.y, TOP, LOW)
	if absf(end - at.x) < 8.0 and not on: rest(way > 0.0)
	if safe <= 0.0: brush()

## Touching a tree, with the seed or with the cadet on it.
func brush() -> void:
	var from := Vector2.ZERO
	for t: Array in TREES:
		var deep: float = at.y + 60.0 - t[1]
		if deep > 0.0 and absf(at.x - t[0]) < reach_of(deep) + 52.0: from = Vector2(t[0], at.y + 120.0)
	for c: Array in CLUMPS: if ((at + Vector2(0, -16) - Vector2(c[0], c[1])) / Vector2(c[2] + 52.0, c[3] + 44.0)).length() < 1.0: from = Vector2(c[0], c[1])
	if from == Vector2.ZERO: return
	safe = 1.7
	if not solved: threads -= 1
	var off := (at - from).normalized()
	speed = Vector2(-way * 60.0 + off.x * 120.0, signf(off.y) * 260.0)
	Sfx.play_part(self, "leaves", -9.0, 0.0, 1.2, 1.3)
	Puff.burst(self, at, Vector2(60, 30), 26, GroveKit.PALE, 1.2, Vector2(40, 160), 180.0, 60.0, Vector2(4, 6), 0.7)
	if threads == 2: MiningState.say(self, "It lost some of its threads. Two more like that, and we're both going down.")
	if threads <= 0:
		MiningState.say(self, "That was the last of them!")
		failed()

func reach_of(deep: float) -> float: return minf(8.0 + deep * 0.42, 104.0)

## A good height at that place, for Ojos and the test.
func height(x: float) -> float:
	const PATH := [[0.0, -40.0], [420.0, -300.0], [980.0, -320.0], [1280.0, -190.0], [1700.0, -190.0], [2000.0, -240.0], [2300.0, -600.0], [2820.0, -560.0], [3020.0, -400.0], [3300.0, -390.0], [3500.0, -400.0], [4500.0, -380.0], [4650.0, -390.0], [5250.0, -390.0], [5640.0, -10.0]]
	for i in range(1, PATH.size()): if x <= PATH[i][0]: return lerpf(PATH[i - 1][1], PATH[i][1], (x - PATH[i - 1][0]) / (PATH[i][0] - PATH[i - 1][0]))
	return 0.0

func eye() -> Dictionary:
	var x := at.x + 240.0 * way
	return {"title": title, "goal": goal, "pieces": [], "steps": [[to_global(at + Vector2(0, -40)), "STEP ON"]] if not flying else [[to_global(Vector2(x, height(x))), "THIS HIGH" if not (stretch(at.x) == GUSTY and gusting()) else "FOLD UNTIL IT'S OVER"]], "done": int(clampf(at.x / FAR, 0.0, 1.0) * 5.0), "of": 5}

# ---------------------------------------------------------------- how it looks
const INK := Color8(62, 34, 34)
func rnd(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func draw_seed() -> void:
	if safe > 0.0 and int(clock * 14.0) % 2 == 0 and threads > 0: return
	var root := Vector2(0, 92)
	for k in 27:                                              # its threads: spread out, or folded up
		if k * 3 / 27 >= threads: continue
		var a := -PI / 2.0 + (k / 26.0 - 0.5) * lerpf(2.45, 1.0, fold) + 0.04 * sin(clock * 2.4 + k)
		var l := lerpf(116.0, 150.0, fold) * (0.92 + 0.1 * rnd(k))
		for q in range(5, 22):
			var p := root + Vector2(cos(a), sin(a)) * l * q / 21.0
			pad.draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.94, 1.0, 0.95, 0.55 if q < 18 else 0.9))
		for q in 5: pad.draw_rect(Rect2((root + Vector2(cos(a + (q - 2) * 0.05), sin(a + (q - 2) * 0.05)) * l * (1.0 + 0.03 * (q % 2))).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(1.0, 1.0, 0.96, 0.9))
	for i in 28: pad.draw_rect(Rect2(-84 + i * 6, (i % 3) * 2, 6, 6), Color(0.96, 1.0, 0.96) if i % 2 else Color(0.76, 0.9, 0.86))        # the mat
	for i in 26: pad.draw_rect(Rect2(-78 + i * 6, 6 + (i % 2) * 2, 4, 4), Color(0.6, 0.78, 0.74, 0.8))
	for y in range(8, 90, 6): pad.draw_rect(Rect2(-2 + roundf(sin(y * 0.1 + clock)) * 2.0, y, 4, 6), Color8(196, 220, 190))
	for y in 17:                                              # the seed itself
		var w := snappedf(4.0 + 15.0 * sin(PI * (y + 1.0) / 19.0), 2.0)
		pad.draw_rect(Rect2(-w - 2, 86 + y * 3, w * 2 + 4, 3), Color8(62, 34, 24))
		pad.draw_rect(Rect2(-w, 86 + y * 3, w * 2, 3), Color8(150, 92, 52))
		pad.draw_rect(Rect2(-w, 86 + y * 3, w * 0.8, 3), Color8(206, 146, 88))

func seen(x: float, wide := 500.0) -> bool: return absf(to_local(player.global_position).x - x) < 1300.0 + wide

func draw_trees() -> void:
	for c: Array in CLUMPS:                                   # the giants, right up out of sight
		if not seen(c[0]): continue
		var y := -1700.0
		while y < 1100.0:
			var w := 34.0 + 12.0 * (y + 1700.0) / 1000.0
			back.draw_rect(Rect2(c[0] - w - 3, y, w * 2 + 6, 24), INK)
			back.draw_texture_rect_region(GroveGround.FILLS[1], Rect2(c[0] - w, y, w * 2, 24), Rect2(c[0] / 2.0, y / 2.0, w, 12))
			back.draw_rect(Rect2(c[0] - w, y, snappedf(w * 0.5, 2.0), 24), Color(0.23, 0.13, 0.12, 0.35))
			back.draw_rect(Rect2(c[0] + snappedf(w * 0.5, 2.0), y, snappedf(w * 0.5, 2.0), 24), Color(0.72, 0.4, 0.36, 0.25))
			y += 24.0
		for k in 9: for s: float in [-1.0, 1.0]: if absf(-1500.0 + k * 170.0 - c[1]) > 240.0 and k * 170.0 - 1500.0 < c[1]: GroveKit.bough(back, Vector2(c[0] + s * 30.0, -1500.0 + k * 170.0 + 40.0 * (k % 2)), s > 0.0)
		for r in 7:                                               # its boughs, in tiers, wider the lower
			var half: float = c[2] * (0.34 + 0.66 * (r + 1) / 7.0)
			var y1: float = c[1] - c[3] + (r + 0.2) * c[3] * 2.0 / 7.0 - 50.0
			for s: float in [-1.0, 1.0]:
				var u := half - 84.0
				while u > -30.0:
					GroveKit.bough(back, Vector2(c[0] + s * u, y1 + snappedf(u * u * 0.0007, 2.0) + 4.0 * floorf(3.0 * rnd(u + r))), s > 0.0, Color(0.84, 0.92, 0.9) if r % 2 else Color.WHITE)
					u -= 46.0
	for i in WIND.size(): for l in 3:                          # small seeds adrift in every lane: they show the wind, too
		var long: float = WIND[i][1] - WIND[i][0]
		var u := rnd(i * 7.0 + l * 3.0)
		var x: float = WIND[i][0] + fposmod(u * long + blown[i][l] * 0.8, long)
		if not seen(x): continue
		var p := Vector2(x, lerpf(LANES[l][0], LANES[l][1], 0.3 + 0.4 * u) + 14.0 * sin(clock + i)).snapped(Vector2(2, 2))
		for k in 9: for q in range(2, 5): back.draw_rect(Rect2((p + Vector2.from_angle(-PI * (0.1 + 0.1 * k)) * q * 7.0).snapped(Vector2(2, 2)), Vector2(4, 4) if q == 4 else Vector2(2, 2)), Color(0.96, 1.0, 0.96, 0.9))
		back.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(6, 12)), Color8(150, 92, 52))
	for t: Array in TREES:
		if not seen(t[0]): continue
		var h := HUGE.get_height() * 2.0
		var w := HUGE.get_width() * 2.0
		var lean := roundf(GroveView.breeze * 2.0 + sin(clock + t[0])) * 2.0
		var y: float = t[1] + h * 0.62
		while y < 1100.0:
			back.draw_rect(Rect2(t[0] - 17, y, 34, 24), INK)
			back.draw_texture_rect_region(GroveGround.FILLS[1], Rect2(t[0] - 14, y, 28, 24), Rect2(t[0] / 2.0, y / 2.0, 14, 12))
			y += 24.0
		for k in 5: for s: float in [-1.0, 1.0]: GroveKit.bough(back, Vector2(t[0] + s * 8.0, t[1] + h * 0.66 + k * 74.0 + 20.0 * s), s > 0.0)
		back.draw_texture_rect_region(HUGE, Rect2(t[0] - w / 2.0 + lean, t[1] - 8.0, w, h * 0.8), Rect2(0, 0, HUGE.get_width(), HUGE.get_height() * 0.8))

func draw_glow() -> void:                                          # the winds: every lane has its own, and they show which way they go
	var x0 := to_local(player.global_position).x - 1150.0
	var on := 1.0 if flying else 0.6
	for i in WIND.size():
		if WIND[i][1] < x0 or WIND[i][0] > x0 + 2300.0: continue
		var long: float = WIND[i][1] - WIND[i][0]
		for l in 3:
			var v := wind(i, l)
			var c := Color(1.0, 0.96, 0.8) if v > 0.0 else Color(0.62, 0.8, 1.0)
			for k in 11:
				var u := rnd(k * 3.0 + l * 17.0 + i * 5.0)
				var x: float = WIND[i][0] + fposmod(u * long + blown[i][l] * (0.8 + 0.4 * u), long)
				var y: float = lerpf(LANES[l][0], LANES[l][1], (k + 0.5) / 11.0) + 8.0 * sin(clock * 1.5 + k)
				var w := snappedf(24.0 + absf(v) * 0.3 * (0.6 + u), 2.0)
				var a := on * (0.34 + 0.36 * u) * clampf(minf(x - WIND[i][0], WIND[i][1] - x) / 90.0, 0.0, 1.0)
				glow.draw_rect(Rect2(Vector2(x - w / 2.0, y).snapped(Vector2(2, 2)), Vector2(w, 4)), Color(c, a))
				if k % 3 == 0:                                       # a tip on some of them
					var tip := Vector2(x + signf(v) * w / 2.0, y).snapped(Vector2(2, 2))
					for q in 3: for s: float in [-1.0, 1.0]: glow.draw_rect(Rect2(tip - Vector2(signf(v) * q * 6.0, -s * q * 4.0), Vector2(6, 4)), Color(c, minf(a * 1.6, 1.0)))
		if i == GUSTY and not solved and gust < GUST[1]:              # it holds its breath, then turns
			for k in 26: glow.draw_rect(Rect2(Vector2(WIND[i][0] + rnd(k) * long, lerpf(TOP, -280.0, rnd(k * 2.0))).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.7, 0.86, 1.0, 0.8 * absf(sin(clock * 16.0 + k))))
	for k in 16:                                                   # warm air going up
		var u := fposmod(clock * 0.55 + rnd(k), 1.0)
		glow.draw_rect(Rect2(Vector2(lerpf(LIFT[0], LIFT[1], rnd(k * 5.0)), lerpf(140.0, TOP, u)).snapped(Vector2(2, 2)), Vector2(4, 40)), Color(1.0, 0.86, 0.6, on * 0.6 * sin(PI * u)))
	if flying and threads > 0:
		var p := to_local(player.global_position) + Vector2(0, -84)
		for k in 3: glow.draw_rect(Rect2((p + Vector2((k - 1) * 14.0 - 3.0, 0)).round(), Vector2(8, 8)), GroveKit.PALE if k < threads else Color(0.2, 0.3, 0.3, 0.7))
		if at.x < 700.0 and not solved: GroveKit.text(glow, "HOLD S - FOLD THE THREADS", p + Vector2(0, -24), GroveKit.PALE, 20)
