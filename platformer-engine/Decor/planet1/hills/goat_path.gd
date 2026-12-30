class_name GoatPath extends GrovePuzzle
## THE GOAT PATH: a slope of loose stones under a ridge. Nothing on it holds, except where a goat has stood: it treads the loose bits
## off, and its prints stay. Goats keep away from the cadet, so where the cadet lands decides where the goats go next, and so what holds
## next. Always the same way, nothing in it is chance: a goat closer than FRIGHT goes to the ledge within its reach that is farthest from the
## cadet, the nearest goat first. The whistler's call makes them stand still for one jump. Down on the ground everything starts again.
## (The ledges were found with a search: the shortest way for a cadet with nothing bought is 14 jumps.) The node is the slope's lower left corner.
@export var ledges := PackedVector2Array()
@export var solid := PackedInt32Array()               ## these hold from the start
@export var herd := PackedInt32Array()                ## where the goats stand
@export var whistler := -1                            ## the ledge of the one that whistles
@export var top := Rect2()                            ## standing in here is over the ridge
@export var edge := Vector2.ZERO                      ## the sill of the gap in the ridge, up there
@export var last := -1                                ## the ledge below the gap: a goat on it kicks the stones out of the gap
const FRIGHT := 300.0
const HALF := 54.0
const HOP := 0.46
var bodies: Array[StaticBody2D] = []
var at: Array[int] = []                              # goat -> ledge, as it will be once they have all jumped
var goats: Array = []                                # {p, from, to, u, line: ledges to go, left, k}
var prints := 0                                      # what holds, as bits
var shown := 0                                       # ... and where a goat has already come down
var on := -1                                         # the cadet's ledge
var calm := false
var low := 0.0
var give := {}                                       # ledge -> how long ago it gave way
var wake := 0.0
var goes := 0
var hint_key := ""
var hint_to := -2
var heap := CollisionShape2D.new()                   # what fills the gap
var gone := -1.0                                     # seconds since it came down

func set_up() -> void:
	for i in ledges.size():
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(HALF * 2.0, 16)
		s.shape = r
		s.position = Vector2(0, 8)
		s.one_way_collision = true
		b.add_child(s)
		b.position = ledges[i]
		add_child(b)
		bodies.append(b)
	for i in herd.size(): goats.append({"p": ledges[herd[i]], "from": Vector2.ZERO, "u": 1.0, "line": [], "left": i % 2 == 0, "k": 0.37 * i + 0.2})
	var b := StaticBody2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(96, 204)
	heap.shape = r
	heap.position = edge + Vector2(62, -102)
	b.add_child(heap)
	add_child(b)
	fresh_start()

func restore() -> void:
	prints = (1 << ledges.size()) - 1
	shown = prints
	for g: Dictionary in goats: g.p = edge + Vector2(90.0 + 130.0 * goats.find(g), 0)
	hold_on()
	gone = 9.0
	heap.set_deferred("disabled", true)

func base() -> int:
	var b := 0
	for i in solid: b |= 1 << i
	for i in herd: b |= 1 << i
	if whistler >= 0: b |= 1 << whistler
	return b

func fresh_start() -> void:
	at.assign(Array(herd))
	prints = base()
	shown = prints
	on = -1
	calm = false
	goes = 0
	for i in goats.size(): if (goats[i].p as Vector2).distance_to(ledges[herd[i]]) > 4.0: goats[i].line = [herd[i]]
	hold_on()

func hold_on() -> void: for i in bodies.size(): (bodies[i].get_child(0) as CollisionShape2D).set_deferred("disabled", shown >> i & 1 == 0)

# ---------------------------------------------------------------- how goats think
static func goat_goes(a: Vector2, b: Vector2) -> bool: return absf(a.x - b.x) <= 330.0 and absf(a.y - b.y) <= 230.0
static func one_jump(a: Vector2, b: Vector2) -> bool:
	var dx := absf(a.x - b.x)
	var dy := a.y - b.y
	return dx <= 290.0 and dy <= 150.0 and dy >= -330.0 and not (dx < 70.0 and dy > 40.0)

## Where they all are once the cadet has landed on `c`: [ledges, what holds, the steps: [goat, ledge]].
func flee(from: Array, c: int, held: int) -> Array:
	var g := from.duplicate()
	var steps := []
	for turn in 8:
		var moved := false
		var order := range(g.size())
		order.sort_custom(func(a: int, b: int) -> bool: return ledges[g[a]].distance_to(ledges[c]) < ledges[g[b]].distance_to(ledges[c]))
		for i: int in order:
			var d := ledges[g[i]].distance_to(ledges[c])
			if d >= FRIGHT: continue
			var best := -1
			var far := d + 1.0
			for j in ledges.size():
				if j == c or j in g or not goat_goes(ledges[g[i]], ledges[j]): continue
				var e := ledges[j].distance_to(ledges[c])
				if e > far:
					far = e
					best = j
			if best < 0: continue
			g[i] = best
			held |= 1 << best
			steps.append([i, best])
			moved = true
		if not moved: break
	return [g, held, steps]

## The next ledge on the shortest way over from here (one plain jump at a time), or -1: there is none any more.
func ahead() -> int:
	var key := "%s %d %s %d" % [on, prints, at, int(calm)]
	if key == hint_key: return hint_to
	hint_key = key
	hint_to = -1
	var queue := []
	var seen := {}
	if on < 0:
		for j in ledges.size():
			if prints >> j & 1 == 0 or -ledges[j].y > 150.0 or j in at: continue
			var f := flee(at, j, prints)
			queue.append([j, f[0], f[1], j == whistler, j])
	else: queue.append([on, at.duplicate(), prints, calm, -1])
	while not queue.is_empty() and seen.size() < 6000:
		var s: Array = queue.pop_front()
		var who: Array = s[1].duplicate()
		who.sort()
		var k := "%d %d %s %s" % [s[0], s[2], who, s[3]]
		if seen.has(k): continue
		seen[k] = true
		if one_jump(ledges[s[0]], edge + Vector2(40, 0)):
			hint_to = s[4] if s[4] >= 0 else -3
			break
		for j in ledges.size():
			if j == s[0] or s[2] >> j & 1 == 0 or j in s[1] or not one_jump(ledges[s[0]], ledges[j]): continue
			var next := [s[1], s[2]] if s[3] else flee(s[1], j, s[2])
			queue.append([j, next[0], next[1], j == whistler and not s[3], s[4] if s[4] >= 0 else j])
	return hint_to

# ---------------------------------------------------------------- the cadet on it
func work(delta: float) -> void:
	if gone >= 0.0: gone += delta
	var me := to_local(player.global_position)
	widen(inside(), 0.6, delta)
	wake = maxf(wake - delta, 0.0)
	for i: int in give.keys():
		give[i] += delta
		if give[i] > 1.4: give.erase(i)
	for g: Dictionary in goats: go_on(g, delta)
	if solved: return
	if player.is_on_floor():
		if Rect2(top.position, top.size).has_point(me):
			for g: Dictionary in goats: g.line = [-1]
			finish()
			prints = (1 << ledges.size()) - 1
			shown = prints
			hold_on()
			return
		if me.y > -30.0:                                             # the ground: the stones slide, and the goats go home
			low += delta
			if low > 0.35 and goes > 0:
				if goes > 2: failed()
				fresh_start()
			return
		low = 0.0
		for i in ledges.size(): if shown >> i & 1 and absf(me.x - ledges[i].x) < HALF + 14.0 and absf(me.y - ledges[i].y) < 14.0 and i != on: land(i)
	else:
		low = 0.0
		if player.velocity.y > 0.0: for i in ledges.size():          # nothing has stood there yet: it goes from under one's boots
			var step := player.velocity.y * delta + 4.0
			if shown >> i & 1 or give.has(i) or absf(me.x - ledges[i].x) > HALF or me.y < ledges[i].y - 2.0 or me.y > ledges[i].y + step: continue
			give[i] = 0.0
			Sfx.play_part(self, "stones_falling", -18.0, randf_range(0.0, 0.8), 0.7, 1.3)
			Puff.burst(self, ledges[i] + Vector2(0, 8), Vector2(HALF, 6), 16, Color8(170, 158, 144), 0.8, Vector2(30, 120), 180.0, 700.0, Vector2(4, 8), 0.9)
			if not GameState.grove.get("seen", {}).has("goat_loose"):
				GroveKit.keep("seen", "goat_loose")
				MiningState.say(self, "Loose, all of it. But the goats stand on it...", true)

func land(i: int) -> void:
	on = i
	goes += 1
	if not calm:
		var f := flee(at, i, prints)
		at.assign(f[0])
		prints = f[1]
		for s: Array in f[2]: goats[s[0]].line.append(s[1])
		if not f[2].is_empty() and not GameState.grove.get("seen", {}).has("goat_flee"):
			GroveKit.keep("seen", "goat_flee")
			MiningState.say(self, "They keep away from me. And where they've stood, it holds. So where I stand...", true)
	calm = i == whistler and not calm
	if calm:
		wake = 1.6
		Sfx.play(self, HillsLife.call_of(), -15.0)
		if not GameState.grove.get("seen", {}).has("goat_call"):
			GroveKit.keep("seen", "goat_call")
			MiningState.say(self, "A whistler. They all freeze when it calls. For one jump, I think.", true)

## The heap in the gap comes down. (That stays so, even if the cadet falls and starts again: but then the last ledge is loose again.)
func kicked() -> void:
	gone = 0.0
	heap.set_deferred("disabled", true)
	Sfx.play_part(self, "stones_falling", -8.0, 0.0, 2.4, 0.9)
	for k in 5: Puff.burst(self, edge + Vector2(20 + k * 18, -30 - k * 34), Vector2(20, 20), 14, [Color8(184, 168, 146), Color8(150, 136, 120)][k % 2], 1.1, Vector2(40, 220), 70.0, 900.0, Vector2(4, 12), 1.0, Vector2(-0.8, -0.5))
	MiningState.say(self, "It kicked the stones out of the gap! That's the way over.", true)

func go_on(g: Dictionary, delta: float) -> void:
	if g.u < 1.0:
		g.u = minf(g.u + delta / HOP, 1.0)
		if g.u >= 1.0:
			g.p = g.goal
			var i: int = g.get("ledge", -1)
			if i >= 0 and shown >> i & 1 == 0 and prints >> i & 1:
				shown |= 1 << i
				hold_on()
				if i == last and gone < 0.0: kicked()
				Sfx.play_part(self, "stones_falling", -24.0, randf_range(0.0, 0.8), 0.35, 1.8)
				Puff.burst(self, ledges[i] + Vector2(0, 4), Vector2(30, 4), 8, Color8(196, 184, 166), 0.6, Vector2(20, 90), 180.0, 700.0, Vector2(2, 6), 0.9)
		return
	if (g.line as Array).is_empty(): return
	var to: int = g.line.pop_front()
	g.ledge = to
	g.from = g.p
	g.goal = ledges[to] if to >= 0 else edge + Vector2(90.0 + 130.0 * goats.find(g), 0)
	g.left = g.goal.x < g.p.x
	g.u = 0.0

# ---------------------------------------------------------------- pictures
func _draw() -> void:
	if gone < 0.0: for q: Array in [[86, -14, 4], [30, -12, 3], [62, -44, 4], [22, -58, 3], [96, -66, 2], [58, -92, 4], [20, -112, 2], [94, -116, 3], [54, -142, 3], [26, -164, 2], [88, -168, 3], [54, -186, 2]]:      # the heap
		draw_texture_rect_region(ROCKS, Rect2(edge + Vector2(q[0] - 50, q[1] - 44), Vector2(100, 80)), Rect2(q[2] * 50 - 1, 116, 50, 40))
	for i in ledges.size(): ledge(i)
	if whistler >= 0:
		var up := 1.0 if not calm else clampf(wake, 0.0, 1.0)
		HillsLife.burrow(self, ledges[whistler] + Vector2(30, 2))
		HillsLife.sits(self, ledges[whistler] + Vector2(30, -8), true, up, clock, wake > 0.8)
	for g: Dictionary in goats:
		var p: Vector2 = g.p
		if g.u < 1.0: p = (g.from as Vector2).lerp(g.goal, g.u) - Vector2(0, (70.0 + absf(g.goal.y - g.from.y) * 0.25) * 4.0 * g.u * (1.0 - g.u))
		HillsLife.goat(self, p, g.left, g.u if g.u < 1.0 else -1.0, clock + g.k * 9.0, calm and not solved)

func ledge(i: int) -> void:
	var p := ledges[i]
	var firm := shown >> i & 1 == 1
	var rock := i in solid or i == whistler
	var a := 1.0
	if give.has(i): a = clampf(absf(give[i] - 0.5) * 1.6, 0.15, 1.0)
	draw_texture_rect_region(LEDGES, Rect2(p + Vector2(-64, -14), Vector2(128, 72)), Rect2(0 if rock else 64 if firm else 128 + (i % 2) * 64, 0, 64, 36), Color(1, 1, 1, a))
	if firm and not rock:                                                # hoofprints
		for k in 4: for s: float in [0.0, 4.0]: draw_rect(Rect2(p + Vector2(-34 + k * 20 + s, 4 + (k % 2) * 6), Vector2(2, 6)), Color8(70, 58, 56))

const ROCKS := preload("res://Assets/Planet1/hills/rubble.png")
const LEDGES := preload("res://Assets/Planet1/hills/ledges.png")

func draw_glow() -> void:
	if solved or not inside(): return
	if calm: for g: Dictionary in goats: GroveKit.text(glow, "!", (g.p as Vector2) + Vector2(0, -64 - 3.0 * absf(sin(clock * 5.0))), PixelUI.GOLD, 40)

func eye() -> Dictionary:
	var to := ahead()
	var pieces := goats.map(func(g: Dictionary) -> Array: return [to_global(g.p + Vector2(0, -30)), "GOAT"])
	if to == -3: return {"title": title, "goal": goal, "pieces": pieces, "steps": [[to_global(edge + Vector2(60, 0)), "OVER THE EDGE"]], "done": 9, "of": 10}
	if to < 0: return {"title": title, "goal": goal, "pieces": pieces, "steps": [[to_global(Vector2(700, 0)), "NO WAY ON FROM HERE. DOWN, AND START AGAIN"]], "done": 0, "of": 10}
	return {"title": title, "goal": goal, "pieces": pieces, "steps": [[to_global(ledges[to]), "LAND HERE NEXT"]], "done": mini(goes, 9), "of": 10}
