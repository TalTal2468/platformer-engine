class_name AmberBlock extends GrovePuzzle
## Old amber fills the way from floor to roof, and somebody laid things in it. An ember from the warm spring melts one piece at a time,
## and only so many of them. Stones in it can't be melted: with nothing left underneath they drop, never on the cadet, and shut a way
## or make a step. Solved on the far side with all three things. The node is the block's lower left corner.

const CELL := 120.0
const COLS := 6
const ROWS := 4
const HOT := 11                               ## how many pieces an ember melts (it can be done with 9)
const START := "##B##oo##o##.##C###Ao#o#"     ## from the lowest row up: # amber, o stone, . a bubble, A B C the things
const SPRING := -118.0                         ## where the spring is
const THINGS := {"A": "A lamp. The wick's been trimmed. Whoever put it away meant to light it again.", "B": "Two cups, one inside the other. Each of them would fit on my thumb.",
	"C": "A little tree, cut out of wood. It's been held so much that all its edges are gone."}

var cells := START
var warm := 0
var has := false                              # the ember
var got: Array = []
var floor_cell := Vector2i(-1, 0)
var target := Vector2i(-9, 0)
var melting := {}                            # cell -> 0..1
var drop := {}                               # stones on their way down: cell -> px still to go
var flash := 0.0
var melted := 0
var shapes: Array = []
var glad := 0.0                               # solved: what is left runs off (0..1)
var plan_for := ""
var plan := []

func set_up() -> void:
	z_index = 2
	var b := StaticBody2D.new()
	add_child(b)
	for i in COLS * ROWS:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(CELL, CELL)
		c.shape = s
		c.position = at(Vector2i(i % COLS, i / COLS)) + Vector2(CELL, CELL) / 2.0
		b.add_child(c)
		shapes.append(c)
	var c := CollisionShape2D.new()                 # the old amber over it: too hard for any ember
	var s := RectangleShape2D.new()
	s.size = Vector2(COLS * CELL, 2600)
	c.shape = s
	c.position = Vector2(COLS * CELL / 2.0, -ROWS * CELL - 1300.0)
	b.add_child(c)
	solid()

func restore() -> void:
	got = ["A", "B", "C"]
	glad = 1.0
	cells = settle(only_stones(cells), Vector2i(-1, 0))[0]
	solid()

func only_stones(g: String) -> String:
	for k: String in "#ABC": g = g.replace(k, ".")
	return g

func at(c: Vector2i) -> Vector2: return Vector2(c.x * CELL, -(c.y + 1) * CELL)       # its upper left corner
static func look(g: String, c: Vector2i) -> String: return "F" if c.y < 0 else ("." if c.x < 0 or c.x >= COLS else "F") if c.y >= ROWS or c.x < 0 or c.x >= COLS else g[c.y * COLS + c.x]
static func put(g: String, c: Vector2i, v: String) -> String:
	g[c.y * COLS + c.x] = v
	return g

func solid() -> void: for i in shapes.size(): (shapes[i] as CollisionShape2D).set_deferred("disabled", cells[i] == ".")

func cell_of(p: Vector2) -> Vector2i: return Vector2i(clampi(floori(p.x / CELL), -1, COLS), clampi(floori((-p.y + 25.0) / CELL), 0, ROWS - 1))

func work(delta: float) -> void:
	flash = maxf(flash - delta * 1.6, 0.0)
	widen(inside(), 0.72, delta)
	for c: Vector2i in drop.keys():
		drop[c] = maxf(drop[c] - 900.0 * delta, 0.0)
		if drop[c] <= 0.0:
			drop.erase(c)
			Sfx.play_part(self, "stones_falling", -16.0, 0.0, 0.5, 0.8)
	if solved:
		if glad == 0.0:                                   # what is left runs off, and the stones come to rest
			cells = only_stones(cells)
			solid()
			fall()
		glad = minf(glad + delta * 0.5, 1.0)
		return
	for c: Vector2i in melting.keys():
		melting[c] += delta / 0.4
		if melting[c] >= 1.0:
			melting.erase(c)
			melt(c)
	fall()
	target = Vector2i(-9, 0)
	if player.is_dead:
		if has: begin(false)
		return
	if not inside(): return
	var me := to_local(player.global_position)
	if player.is_on_floor(): floor_cell = cell_of(me)
	if absf(me.x - SPRING) < 62.0 and me.y > -40.0:
		if ask("TAKE A WARM EMBER" if not has else "START AGAIN, WITH A FRESH EMBER", to_global(Vector2(SPRING, -130))): begin(false)
		return
	if me.x > COLS * CELL + 8.0 and player.is_on_floor():
		if got.size() == 3:
			finish()
			player.can_move = true
			MiningState.say(self, "They weren't lost. Somebody laid them in the sap one at a time, so they'd keep.")
			return
		if melting.is_empty() and told < 9 and has:
			told = 9
			MiningState.say(self, "The way's still shut. There's something left in there.")
	if not has or not melting.is_empty(): return
	if warm <= 0:
		if me.x > -20.0 and player.is_on_floor() and ask("THE EMBER IS COLD - START AGAIN", player.global_position + Vector2(0, -110)):
			failed()
			begin(true)
		return
	target = pick(me)
	if target.x > -9 and ask("MELT" if melted > 3 else "MELT     (HOLD S: BELOW ME     JUMP: OVER ME)", to_global(at(target) + Vector2(CELL / 2.0, -34 if target.y > floor_cell.y or target.y >= floor_cell.y and target.x != floor_cell.x else CELL + 8))): start(target)

## The piece the ember would melt now: in front, under one's feet, or, in a jump, overhead.
func pick(me: Vector2) -> Vector2i:
	var c := floor_cell
	var to := c + Vector2i(1 if player.player_visuals.scale.x > 0.0 else -1, 0)
	if not player.is_on_floor():
		if cell_of(me).x != c.x: return Vector2i(-9, 0)
		to = c + Vector2i(0, 1)
	elif Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S): to = c + Vector2i(0, -1)
	return to if can_melt(cells, c, to) else Vector2i(-9, 0)

static func can_melt(g: String, from: Vector2i, to: Vector2i) -> bool:
	if to.x < 0 or to.x >= COLS or to.y < 0 or to.y >= ROWS or ((from.x < 0 or from.x >= COLS) and to.y != from.y): return false
	return look(g, to) not in [".", "o"]

func start(c: Vector2i) -> void:
	melting[c] = 0.0
	warm -= 1
	melted += 1
	Sfx.play_part(self, "water_splash", -22.0, 0.0, 0.6, 0.5)

func melt(c: Vector2i) -> void:
	var was := look(cells, c)
	cells = put(cells, c, ".")
	Puff.burst(self, at(c) + Vector2(CELL, CELL) / 2.0, Vector2(50, 50), 24, GroveKit.SAP, 0.8, Vector2(20, 110), 180.0, 300.0, Vector2(4, 6), 0.9)
	if THINGS.has(was):
		got.append(was)
		GroveKit.chime(self, -15.0, 0.9 + 0.12 * got.size())
		MiningState.say(self, THINGS[was])
	solid()
	fall()

## Stones with nothing under them drop at once, but wait over the cadet.
func fall() -> void:
	var moved := true
	var box := Rect2(to_local(player.global_position) - Vector2(23, 51), Vector2(46, 52))
	while moved:
		moved = false
		for x in COLS: for y in range(1, ROWS):
			var c := Vector2i(x, y)
			var low := Vector2i(x, y - 1)
			if look(cells, c) != "o" or look(cells, low) != "." or Rect2(at(low), Vector2(CELL, CELL)).intersects(box): continue
			cells = put(put(cells, c, "."), low, "o")
			drop[low] = drop.get(c, 0.0) + CELL
			drop.erase(c)
			moved = true
			solid()

## It all closes up again, with a new ember in hand. `carried`: the sap brings the cadet back out to the spring.
func begin(carried: bool) -> void:
	cells = START
	got.clear()
	melting.clear()
	drop.clear()
	warm = HOT
	has = not player.is_dead
	told = mini(told, 8) if told >= 9 else told
	flash = 1.0
	if carried or to_local(player.global_position).x > -20.0 and not player.is_dead:
		player.global_position = to_global(Vector2(SPRING, -4))
		player.velocity = Vector2.ZERO
	solid()
	GroveKit.chime(self, -20.0, 0.7)
	for i in 2: Puff.burst(self, Vector2(SPRING, -20), Vector2(40, 10), 12, GroveKit.SAP, 0.8, Vector2(40, 120), 40.0, 200.0, Vector2(2, 4), 0.9)

# ---------------------------------------------------------------- the shortest way, for Ojos and the test
static func settle(g: String, p: Vector2i) -> Array:
	var moved := true
	while moved:
		moved = false
		for x in COLS: for y in range(1, ROWS):
			if g[y * COLS + x] == "o" and g[(y - 1) * COLS + x] == "." and p != Vector2i(x, y - 1):
				g[y * COLS + x] = "."
				g[(y - 1) * COLS + x] = "o"
				moved = true
		while p.y > 0 and look(g, p + Vector2i(0, -1)) == ".":
			p.y -= 1
			moved = true
	return [g, p]

static func ways(g: String, p: Vector2i) -> Array:
	var out := []
	for d: int in [1, -1]:
		var x := p.x + d
		if x < -1 or x > COLS: continue
		for up in 3:
			if up > 0 and look(g, p + Vector2i(0, up)) != ".": break
			if (x < 0 or x >= COLS) and up > 0: break
			if look(g, Vector2i(x, p.y + up)) == "." and (up == 0 or look(g, Vector2i(x, p.y + up - 1)) != "."): out.append(Vector2i(x, p.y + up))
	return out

## Every step from here with the fewest pieces melted: [["go" or "melt", cell], ...]; empty if it can't be done any more.
func answer() -> Array:
	var from := floor_cell if inside() else Vector2i(-1, 0)
	var key := cells + str(from)
	if key == plan_for: return plan
	plan_for = key
	plan = []
	var line := [[cells, from, -1, null]]              # grid, cell, where it came from, what was done
	var now := [0]
	var seen := {}
	var done := -1
	for depth in HOT + 1:
		var next := []
		var i := 0
		while i < now.size() and done < 0:
			var n: int = now[i]
			i += 1
			var g: String = line[n][0]
			var p: Vector2i = line[n][1]
			var k := g + str(p.x) + str(p.y)
			if seen.has(k): continue
			seen[k] = true
			if p.x == COLS and not (g.contains("A") or g.contains("B") or g.contains("C")): done = n
			for w: Vector2i in ways(g, p):
				var s := settle(g, w)
				line.append([s[0], s[1], n, ["go", w]])
				now.append(line.size() - 1)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if can_melt(g, p, p + d):
					var s := settle(put(g, p + d, "."), p)
					line.append([s[0], s[1], n, ["melt", p + d]])
					next.append(line.size() - 1)
		if done >= 0: break
		now = next
	while done > 0:
		plan.push_front(line[done][3])
		done = line[done][2]
	return plan

func eye() -> Dictionary:
	var pieces := []
	for i in COLS * ROWS: if THINGS.has(cells[i]): pieces.append([to_global(at(Vector2i(i % COLS, i / COLS)) + Vector2(60, 60)), "SOMETHING LAID IN IT"])
	var todo := answer().filter(func(s: Array) -> bool: return s[0] == "melt")
	var steps := [[to_global(Vector2(SPRING, -60)), "TAKE AN EMBER HERE"]] if not has or todo.is_empty() or todo.size() > warm else [[to_global(at(todo[0][1]) + Vector2(60, 60)), "MELT THIS ONE NEXT"]]
	return {"title": title, "goal": goal, "pieces": pieces, "steps": steps, "done": got.size(), "of": 3}

# ---------------------------------------------------------------- how it looks
func rnd(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	draw_old()
	draw_spring()
	for i in COLS * ROWS:                                 # what is behind the amber, seen once it is gone
		var c := Vector2i(i % COLS, i / COLS)
		if cells[i] == ".": draw_rect(Rect2(at(c), Vector2(CELL, CELL)), Color(0.28, 0.13, 0.05, 0.34))
	for i in COLS * ROWS:
		var c := Vector2i(i % COLS, i / COLS)
		var a: float = 1.0 - smoothstep(0.0, 1.0, melting.get(c, 0.0))
		if cells[i] in ["#", "A", "B", "C"]: draw_amber(c, a)
		if cells[i] == "o": draw_stone(at(c) - Vector2(0, drop.get(c, 0.0)), i)
	for i in COLS * ROWS:
		var c := Vector2i(i % COLS, i / COLS)
		if cells[i] in ["#", "A", "B", "C"] and not melting.has(c): draw_rim(c)
	if solved and glad < 1.0:                              # what was left runs off along the floor
		var u := smoothstep(0.0, 1.0, glad)
		for k in 40: draw_rect(Rect2(snappedf(rnd(k) * COLS * CELL, 2.0), snappedf(-6.0 - rnd(k * 3.0) * 460.0 * (1.0 - u), 2.0), 14, 8), Color(GroveKit.SAP, 1.0 - u))

func draw_amber(c: Vector2i, a: float) -> void:
	var o := at(c)
	var k := c.x * 7.0 + c.y * 31.0
	draw_rect(Rect2(o, Vector2(CELL, CELL)), Color(Color(0.86, 0.5, 0.14).lerp(Color(0.92, 0.58, 0.18), rnd(k)), 0.86 * a))
	draw_rect(Rect2(o + Vector2(14, 14), Vector2(92, 92)), Color(0.98, 0.7, 0.26, 0.28 * a))
	draw_rect(Rect2(o + Vector2(20 + 40 * rnd(k), 10), Vector2(8, 80)), Color(1, 1, 0.86, 0.12 * a))
	draw_rect(Rect2(o + Vector2(34 + 40 * rnd(k), 18), Vector2(4, 56)), Color(1, 1, 0.86, 0.12 * a))
	for b in 4: draw_rect(Rect2((o + Vector2(12 + 92 * rnd(k + b), 12 + 92 * rnd(k * 2.0 + b))).snapped(Vector2(2, 2)), Vector2(4, 4) if b % 2 else Vector2(6, 6)), Color(1, 0.95, 0.75, 0.55 * a))
	if rnd(k + 9.0) < 0.3: draw_leaf(o + Vector2(30 + 50 * rnd(k + 2.0), 70), a)
	draw_rect(Rect2(o, Vector2(CELL, 2)), Color(0.66, 0.34, 0.08, 0.5 * a))              # the seams between the pieces
	draw_rect(Rect2(o, Vector2(2, CELL)), Color(0.66, 0.34, 0.08, 0.5 * a))
	var what := look(cells, c)
	if THINGS.has(what): 
		for r: Array in [[42, 0.10], [32, 0.14], [22, 0.18]]: draw_rect(Rect2(o + Vector2(60, 60) - Vector2(r[0], r[0]), Vector2(r[0], r[0]) * 2.0), Color(1.0, 0.95, 0.72, r[1] * a))
		draw_thing(what, o + Vector2(60, 88), a)

func draw_leaf(p: Vector2, a: float) -> void:
	p = p.snapped(Vector2(2, 2))
	for i in 7: draw_rect(Rect2(p + Vector2(i * 4, -i * 2 - [2, 4, 6, 6, 4, 4, 2][i]), Vector2(4, [4, 8, 12, 12, 10, 6, 2][i])), Color(0.45, 0.3, 0.1, 0.7 * a))

func draw_rim(c: Vector2i) -> void:                              # bright wherever it meets the air
	var o := at(c)
	var clear := func(d: Vector2i) -> bool: return look(cells, c + d) == "."
	if clear.call(Vector2i(0, 1)): draw_rect(Rect2(o, Vector2(CELL, 6)), Color(1.0, 0.95, 0.7))
	if clear.call(Vector2i(-1, 0)): draw_rect(Rect2(o, Vector2(4, CELL)), Color(1.0, 0.9, 0.6, 0.9))
	if clear.call(Vector2i(1, 0)): draw_rect(Rect2(o + Vector2(CELL - 4, 0), Vector2(4, CELL)), Color(0.7, 0.38, 0.1))
	if clear.call(Vector2i(0, -1)):
		draw_rect(Rect2(o + Vector2(0, CELL - 4), Vector2(CELL, 4)), Color(0.7, 0.38, 0.1))
		for k in 5: draw_rect(Rect2(o + Vector2(8 + k * 24 + 6 * floorf(3.0 * rnd(k + c.x)), CELL), Vector2(4, 4 + 4 * floorf(4.0 * rnd(k * 3.0 + c.y)))), Color(0.92, 0.6, 0.2))

func draw_stone(o: Vector2, i: int) -> void:
	o = o.snapped(Vector2(2, 2))
	for y in range(0, 120, 4):
		var u := absf(y - 58.0) / 60.0
		var inset := snappedf(2.0 + 22.0 * pow(u, 5.0) + 2.0 * floorf(3.0 * rnd(y + i)), 2.0)
		draw_rect(Rect2(o + Vector2(inset - 2, y), Vector2(CELL - inset * 2 + 4, 4)), Color8(84, 74, 68))
		draw_texture_rect_region(GroveGround.FILLS[2], Rect2(o + Vector2(inset, y), Vector2(CELL - inset * 2, 4)), Rect2(o.x / 2.0 + inset / 2.0, y / 2.0 + i * 20, (CELL - inset * 2) / 2.0, 2), Color(1.1, 1.08, 1.06) if y < 12 else Color.WHITE if y < 84 else Color(0.8, 0.78, 0.78))
	draw_rect(Rect2(o + Vector2(20, 2), Vector2(70, 4)), Color8(206, 194, 178))

func draw_thing(what: String, p: Vector2, a: float, big := 6.0) -> void:
	var maps := {"A": ["...dd...", "..d..d..", "..dddd..", ".dggggd.", ".dgyygd.", ".dgyygd.", ".dggggd.", ".dddddd.", "dddddddd"],
		"B": ["........", "bbbbbbbb", ".bccccb.", ".bbbbbb.", "dddddddd", ".dbbbbd.", ".dbbbbd.", "..dddd..", ".dddddd."],
		"C": ["...tt...", "..tttt..", "..tttt..", ".tttttt.", "...tt...", ".tttttt.", "tttttttt", "...dd...", ".dddddd."]}
	var ink := {"d": Color8(70, 38, 26), "g": Color8(190, 226, 214), "y": Color8(255, 236, 160), "b": Color8(206, 214, 204), "c": Color8(120, 134, 128), "t": Color8(108, 62, 36)}
	var m: Array = maps[what]
	for y in m.size(): for x in 8: if m[y][x] != ".": draw_rect(Rect2((p + Vector2((x - 4) * big, (y - m.size()) * big)).snapped(Vector2(2, 2)), Vector2(big, big)), Color(ink[m[y][x]], a))

func draw_old() -> void:                                          # the old amber: dark, and right up into the roof
	var w := COLS * CELL
	var top := -ROWS * CELL
	draw_rect(Rect2(0, top - 2600, w, 2600), Color(0.44, 0.22, 0.09))
	for i in 12: draw_rect(Rect2(i * 60.0 + 14.0 * rnd(i), top - 2600, 12 + 18 * floorf(2.0 * rnd(i * 3.0)), 2600), Color(0.62, 0.34, 0.12, 0.28))
	for i in 70: draw_rect(Rect2((Vector2(rnd(i) * (w - 12), top - 20.0 - rnd(i * 5.0) * 1300.0)).snapped(Vector2(2, 2)), Vector2(6, 6) if i % 3 else Vector2(10, 4)), Color(0.86, 0.56, 0.22, 0.5))
	draw_rect(Rect2(0, top - 2600, 6, 2600), Color(0.8, 0.5, 0.2))
	draw_rect(Rect2(w - 6, top - 2600, 6, 2600), Color(0.26, 0.12, 0.05))
	for i in 60:
		var h := 4.0 + 4.0 * floorf(5.0 * rnd(i * 1.7))
		draw_rect(Rect2(i * 12, top - 6, 12, h if look(cells, Vector2i(i / 10, ROWS - 1)) == "." else 6.0), Color(0.44, 0.22, 0.09))
	draw_rect(Rect2(0, top - 8, w, 2), Color(0.8, 0.5, 0.2, 0.7))

func draw_spring() -> void:                                        # a basin in the wood where the sap still comes up warm
	var x := SPRING
	for s: float in [-1.0, 1.0]: for q: Array in [[0, Color8(52, 28, 26)], [2, Color8(150, 90, 46)]]: draw_rect(Rect2(x + s * 46 - 14 + q[0], -26 + q[0], 28 - q[0] * 2, 30 - q[0]), q[1])
	for s: float in [-1.0, 1.0]: draw_rect(Rect2(x + s * 46 - 12, -24, 24, 4), Color8(214, 150, 84))
	draw_rect(Rect2(x - 34, -14, 68, 16), Color(0.95, 0.62, 0.2))
	for k in 17: draw_rect(Rect2(x - 34 + k * 4, -16 + roundf(1.4 * sin(clock * 3.0 + k * 0.9)) * 2.0, 4, 4), Color(1.0, 0.95, 0.7))
	for i in 3:                                                     # the three places for what was in there
		var p := Vector2(COLS * CELL + 14.0, -178.0 + i * 44.0)
		draw_rect(Rect2(p + Vector2(-2, 28), Vector2(50, 8)), Color8(52, 28, 26))
		draw_rect(Rect2(p + Vector2(0, 28), Vector2(46, 4)), Color8(214, 150, 84))
		if got.has("ABC"[i]): draw_thing("ABC"[i], p + Vector2(24, 28), 1.0, 3.0)
		else: for k in 6: draw_rect(Rect2(p + Vector2(6 + k * 6, 24), Vector2(2, 2)), Color(GroveKit.SAP, 0.6))

func draw_glow() -> void:
	for k in 5:
		var u := fposmod(clock * 0.4 + k * 0.2, 1.0)
		glow.draw_rect(Rect2(Vector2(SPRING - 26 + k * 12 + 5.0 * sin(clock * 2.0 + k), -20.0 - 70.0 * u).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(1.0, 0.86, 0.5, 0.8 * (1.0 - u)))
	glow.draw_rect(Rect2(SPRING - 60, -60, 120, 62), Color(1.0, 0.7, 0.3, 0.10 + 0.03 * sin(clock * 3.0)))
	if flash > 0.0: glow.draw_rect(Rect2(0, -ROWS * CELL, COLS * CELL, ROWS * CELL), Color(1.0, 0.86, 0.5, 0.6 * flash))
	if solved: return
	for c: Vector2i in melting: glow.draw_rect(Rect2(at(c), Vector2(CELL, CELL)), Color(1.0, 0.9, 0.5, 0.5 * sin(PI * melting[c])))
	if target.x > -9:                                               # what would melt now
		var r := Rect2(at(target) + Vector2(5, 5), Vector2(CELL - 10, CELL - 10))
		var a := 0.6 + 0.3 * sin(clock * 6.0)
		for q: Array in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
			glow.draw_rect(Rect2(q[0], Vector2(26 * q[1], 4 * q[2])).abs(), Color(1.0, 0.98, 0.8, a))
			glow.draw_rect(Rect2(q[0], Vector2(4 * q[1], 26 * q[2])).abs(), Color(1.0, 0.98, 0.8, a))
	if has and inside():                                            # the ember, and how much is left in it
		var p := to_local(player.global_position) + Vector2(0, -78)
		for k in HOT:
			var q := (p + Vector2((k - (HOT - 1) / 2.0) * 10.0, 0)).round()
			glow.draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 10)), Color(0.12, 0.06, 0.05, 0.9))
			glow.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 6)), Color(1.0, 0.8, 0.36) if k < warm else Color(0.4, 0.24, 0.16))
		var hand := to_local(player.global_position) + Vector2(24.0 * signf(player.player_visuals.scale.x), -18)
		for r: Array in [[16, 0.15], [10, 0.3], [5, 1.0]]: glow.draw_rect(Rect2((hand - Vector2(r[0], r[0])).round(), Vector2(r[0], r[0]) * 2.0), Color(1.0, 0.76, 0.36, r[1] * clampf(0.3 + float(warm) / HOT, 0.0, 1.0)))
