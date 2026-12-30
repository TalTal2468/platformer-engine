class_name FrozenFalls extends GrovePuzzle
## THE FROZEN FALLS: a river that stopped halfway down. Nothing holds on that ice but the rocks frozen into it. The hook flies straight until
## it bites, and pulls the cadet along until something stops them: there is no letting go halfway. A cracked rock doesn't pull, it comes out,
## and falls straight down until it lies on something: from then on it holds as well as any other. F lets go: down to the foot, and
## the falls are as they were. (Found with a search: the shortest way up is 14 moves, five of them pull a rock out.)
## The node is the foot of the falls, at the left.
@export var rows := PackedStringArray()             ## # rock, o cracked, . ice; the cadet starts in the lower left corner
@export var out_row := 2                            ## in this row the right bank is open
const CELL := 96.0
const FOOT := Vector2(0, 28)
const PACE := 1250.0
const ART := preload("res://Assets/Planet1/gorge/rocks.png")
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const CICLES := preload("res://Assets/Planet1/gorge/icicles.png")
const DIRS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var wide := 13
var high := 9
var firm := {}                                    # cells
var loose := {}                                   # cell -> which rock
var fell: Array = []                              # rocks on their way: {x, y, to, v, k}
var landed := {}                                  # cell -> which rock
var at := Vector2i.ZERO
var climbing := false
var moving := {}                                  # {t, from, to, dir, stone, out, reach}
var moves := 0
var before := {}
var hold := 0.0
var home_ := {}
var known := {}
var riding := -1.0

func set_up() -> void:
	high = rows.size()
	wide = rows[0].length()
	for y in high: for x in wide:
		if rows[y][x] == "#": firm[Vector2i(x, y)] = (x * 7 + y * 3) % 4
		elif rows[y][x] == "o": home_[Vector2i(x, y)] = 4 + (x + y) % 3
	fresh()

func fresh() -> void:
	loose = home_.duplicate()
	landed.clear()
	fell.clear()
	at = Vector2i(0, high - 1)
	moves = 0

func spot(c: Vector2i) -> Vector2: return Vector2((c.x + 0.5) * CELL, (c.y - high + 0.5) * CELL)
func rock(c: Vector2i) -> bool: return firm.has(c) or landed.has(c)

## What a hook thrown that way does: {} nothing, or {to: cell, out: bool} or {stone: cell, to: where it comes to lie}, or {no: why not}.
static func throw(from: Vector2i, d: Vector2i, holds: Callable, cracked: Callable, size: Vector2i, open: int) -> Dictionary:
	var c := from
	while true:
		var n := c + d
		if n.y < 0: return {"no": "air", "at": c}
		if n.y >= size.y or n.x < 0: break
		if n.x >= size.x:
			if c.y == open: return {"to": Vector2i(size.x, c.y), "out": true}
			break
		if holds.call(n): break
		if cracked.call(n):
			var z := n
			while z.y + 1 < size.y and not holds.call(z + Vector2i.DOWN) and not cracked.call(z + Vector2i.DOWN) and z + Vector2i.DOWN != from: z.y += 1
			if z + Vector2i.DOWN == from or z == from: return {"no": "head", "at": n}
			return {"stone": n, "to": z}
		c = n
	return {} if c == from else {"to": c, "out": false}

func look(d: Vector2i) -> Dictionary: return throw(at, d, rock, func(c: Vector2i) -> bool: return loose.has(c), Vector2i(wide, high), out_row)

func work(delta: float) -> void:
	for f: Dictionary in fell: drop(f, delta)
	fell = fell.filter(func(f: Dictionary) -> bool: return not f.has("down"))
	var me := to_local(player.global_position)
	widen(climbing or riding >= 0.0, 0.62, delta)
	if riding >= 0.0:
		up_the_rope(delta)
		return
	if not climbing:
		player.camera.offset = player.camera.offset.move_toward(Vector2.ZERO, delta * 900.0) if hold > 0.0 else player.camera.offset
		hold = maxf(hold - delta, 0.0)
		if player.is_on_floor() and me.x > 10.0 and me.x < CELL * 1.7 and absf(me.y) < 30.0:
			if solved:
				if ask("UP YOUR ROPE", to_global(Vector2(CELL * 0.5, -150))): start_ride()
			elif ask("ONTO THE ICE", to_global(Vector2(CELL * 0.5, -150))): begin()
		return
	if player.is_dead:
		leave()
		return
	var mid := Vector2(wide * CELL / 2.0, -high * CELL / 2.0 + 30.0)
	player.camera.offset = player.camera.offset.lerp(mid - me + Vector2(0, 240), minf(delta * 3.0, 1.0))
	player.camera.zoom = player.camera.zoom.lerp(Vector2.ONE * player.base_zoom, minf(delta * 5.0, 1.0))
	player.velocity = Vector2.ZERO
	if not moving.is_empty():
		go_on(delta)
		return
	player.global_position = to_global(spot(at) + FOOT)
	if Input.is_action_pressed("interact") and not down_before:
		if moves > 2: failed()
		let_go()
		return
	var d := Vector2i(int(AstraBeacon.pressed(KEY_D, KEY_RIGHT) - AstraBeacon.pressed(KEY_A, KEY_LEFT)), int(AstraBeacon.pressed(KEY_S, KEY_DOWN) - AstraBeacon.pressed(KEY_W, KEY_UP)))
	if d.x != 0: d.y = 0
	var same: bool = before.get("d", Vector2i.ZERO) == d
	before = {"d": d}
	if d == Vector2i.ZERO or same: return
	send(d)

func begin() -> void:
	fresh()
	climbing = true
	hold = 0.8
	before = {"d": Vector2i.ZERO}
	player.freeze_player()
	player.set_physics_process(false)
	player.global_position = to_global(spot(at) + FOOT)
	player.anim.play("wall_slide")
	Field.notice.emit("W A S D  THROW THE HOOK   /   F  LET GO, AND START AGAIN")

func leave() -> void:
	climbing = false
	moving = {}
	player.set_physics_process(true)
	player.can_move = true
	player.velocity = Vector2.ZERO

func let_go() -> void:
	Sfx.play_part(self, "sand", -20.0, 0.0, 0.8, 1.4)
	var was := player.global_position
	leave()
	for k in 6: Puff.burst(self, to_local(was).lerp(spot(Vector2i(0, high - 1)), k / 5.0), Vector2(14, 14), 5, Color8(220, 242, 252), 0.6, Vector2(20, 90), 180.0, 300.0, Vector2(2, 6), 0.9)
	fresh()
	player.global_position = to_global(Vector2(CELL * 0.5, -2))

func send(d: Vector2i) -> void:
	face(d)
	var r := look(d)
	if r.is_empty():
		Sfx.play(self, ShipSfx.blip(170.0), -24.0)
		return
	Sfx.play(player, preload("res://Assets/Sounds/dock_clamp.wav"), -18.0)
	if r.has("no"):
		moving = {"t": 0.0, "dir": d, "no": r.no, "reach": spot(r.at) + Vector2(d) * CELL * 0.4}
		return
	if r.has("stone"): moving = {"t": 0.0, "dir": d, "stone": r.stone, "land": r.to, "reach": spot(r.stone) - Vector2(d) * 40.0}
	else:
		var to: Vector2i = r.to
		moving = {"t": 0.0, "dir": d, "to": to, "out": r.out, "reach": spot(to) + Vector2(d) * (CELL * 0.45 if not r.out else 0.0)}
	moves += 1

func face(d: Vector2i) -> void:
	if d.x != 0: player.player_visuals.scale.x = absf(player.player_visuals.scale.x) * d.x * player.gravity_direction

func go_on(delta: float) -> void:
	moving.t += delta
	var line_t := clampf((moving.reach as Vector2).distance_to(spot(at)) / 2600.0, 0.05, 0.3)
	if moving.t < line_t: return
	if moving.has("no"):
		if moving.t > line_t * 2.0:
			if moving.no == "air" and not GameState.grove.get("seen", {}).has("ice_air"):
				GroveKit.keep("seen", "ice_air")
				MiningState.say(self, "Nothing up there for the hook to bite into.", true)
			elif moving.no == "head": MiningState.say(self, "That one's cracked, and it's right over my head. No.", true)
			moving = {}
		return
	if moving.has("stone"):
		if not moving.has("pulled"):
			moving.pulled = true
			var k: int = loose[moving.stone]
			loose.erase(moving.stone)
			landed[moving.land] = k
			fell.append({"at": spot(moving.stone), "to": spot(moving.land), "v": 0.0, "k": k, "cell": moving.land, "wait": 0.22})
			Sfx.play_part(self, "stones_falling", -16.0, 0.4, 0.6, 1.3)
			Puff.burst(self, spot(moving.stone), Vector2(24, 24), 12, Color8(206, 176, 136), 0.6, Vector2(30, 130), 180.0, 600.0, Vector2(2, 6), 0.9)
			if not GameState.grove.get("seen", {}).has("ice_stone"):
				GroveKit.keep("seen", "ice_stone")
				MiningState.say(self, "It came out! And where it landed, it's stuck fast. That could hold me now.", true)
		if moving.t > line_t + 0.35 and fell.is_empty(): moving = {}
		return
	var goal_: Vector2 = spot(moving.to) + FOOT
	if moving.out: goal_ = Vector2(wide * CELL + 70.0, (out_row + 1 - high) * CELL - 2.0)
	var me := to_local(player.global_position)
	if player.anim.animation != "jump": player.anim.play("jump")
	me = me.move_toward(goal_, PACE * delta)
	player.global_position = to_global(me)
	if me.distance_to(goal_) > 1.0: return
	if moving.out:
		leave()
		hold = 1.2
		player.global_position = to_global(goal_)
		finish()
		return
	at = moving.to
	moving = {}
	player.anim.play("wall_slide")
	Sfx.play_part(self, "pickaxe", -22.0, 0.0, 0.3, 1.7)
	Puff.burst(self, spot(at) + Vector2(before.d) * 40.0, Vector2(6, 6), 7, Color8(232, 248, 255), 0.4, Vector2(30, 120), 180.0, 500.0, Vector2(2, 4), 0.95)

func drop(f: Dictionary, delta: float) -> void:
	f.wait -= delta
	if f.wait > 0.0: return
	f.v = minf(f.v + 2400.0 * delta, 1300.0)
	f.at.y = minf(f.at.y + f.v * delta, f.to.y)
	if f.at.y < f.to.y: return
	f.down = true
	Sfx.play(self, Sfx.knock(), -13.0)
	Puff.burst(self, f.to + Vector2(0, 40), Vector2(30, 4), 12, Color8(230, 246, 255), 0.6, Vector2(40, 170), 80.0, 700.0, Vector2(2, 6), 0.9, Vector2(0, -1))

## Once it is climbed, a rope hangs down the bank.
func start_ride() -> void:
	riding = 0.0
	player.freeze_player()
	player.set_physics_process(false)
	player.anim.play("wall_slide")

func up_the_rope(delta: float) -> void:
	riding += delta / 2.4
	var a := Vector2(CELL * 0.5, -2)
	var b := Vector2(wide * CELL + 70.0, (out_row + 1 - high) * CELL - 2.0)
	var top := Vector2(CELL * 0.5, b.y - 40.0)
	var u := smoothstep(0.0, 1.0, minf(riding, 1.0))
	player.global_position = to_global(a.lerp(top, minf(u * 2.0, 1.0)) if u < 0.5 else top.lerp(b, u * 2.0 - 1.0))
	if riding < 1.0: return
	riding = -1.0
	leave()

# ---------------------------------------------------------------- pictures
func _draw() -> void:
	var w := wide * CELL
	var h := high * CELL
	draw_texture_rect(ICE, Rect2(0, -h, w, h), true, Color(0.8, 0.88, 0.96))
	for k in 5: for s: Array in [[0.0, 1.0], [w, -1.0]]: draw_rect(Rect2(s[0] if s[1] > 0.0 else w - (5 - k) * 10.0, -h, (5 - k) * 10.0, h), Color(0.12, 0.2, 0.36, 0.09))
	for k in 5: draw_rect(Rect2(0, -h, w, (5 - k) * 22.0), Color(0.12, 0.2, 0.36, 0.09))
	for x in int(w / 48.0): draw_texture_rect_region(CICLES, Rect2(x * 48.0, -h - 2, 48, 128), Rect2((x * 5 % 8) * 24, 0, 24, 64))
	for x in int(w / 16.0):                                            # its foot, where it ran out over the stones
		var t := 6.0 + 4.0 * ((x * 5) % 4)
		draw_rect(Rect2(x * 16.0, -t, 16, t + 4), Color8(214, 238, 248))
		draw_rect(Rect2(x * 16.0, -t, 16, 2), Color.WHITE)
	if solved:                                                          # the cadet's own rope
		for y in int((h - 300.0) / 8.0): draw_rect(Rect2(CELL * 0.5 + 2.0 * roundf(sin(y * 0.3 + clock)), -y * 8.0 - 8.0, 4, 8), Color8(232, 122, 58) if y % 6 else Color8(250, 226, 190))
	for c: Vector2i in firm: stone(spot(c), firm[c])
	for c: Vector2i in loose: stone(spot(c), loose[c])
	for c: Vector2i in landed: if not fell.any(func(f: Dictionary) -> bool: return f.cell == c): stone(spot(c), landed[c])
	for f: Dictionary in fell: stone(f.at + Vector2(2.0 * signf(sin(clock * 60.0)) if f.wait > 0.0 else 0.0, 0), f.k)
	if climbing and not moving.is_empty():
		var chest := to_local(player.global_position) - FOOT
		var line_t := clampf((moving.reach as Vector2).distance_to(spot(at)) / 2600.0, 0.05, 0.3)
		var u: float = minf(moving.t / line_t, 1.0)
		if moving.has("no") and moving.t > line_t: u = maxf(2.0 - moving.t / line_t, 0.0)
		if moving.has("stone") and moving.has("pulled"): u = maxf(1.0 - (moving.t - line_t) * 4.0, 0.0)
		rope(chest, chest.lerp(moving.reach, u))

func stone(p: Vector2, k: int) -> void: draw_texture_rect_region(ART, Rect2((p - Vector2(48, 48)).round(), Vector2(96, 96)), Rect2(k * 48, 0, 48, 48))

func rope(a: Vector2, b: Vector2) -> void:
	var n := maxi(int(a.distance_to(b) / 3.0), 1)
	for k: Array in [[6.0, HillsKit.INK], [2.0, Color8(223, 230, 238)]]:
		for i in n: draw_rect(Rect2(a.lerp(b, float(i) / n).snapped(Vector2(2, 2)) - Vector2(k[0], k[0]) / 2.0, Vector2(k[0], k[0])), k[1])
	draw_rect(Rect2(b.snapped(Vector2(2, 2)) - Vector2(6, 6), Vector2(12, 12)), HillsKit.INK)
	draw_rect(Rect2(b.snapped(Vector2(2, 2)) - Vector2(4, 4), Vector2(8, 8)), HillsKit.AMBER)

func draw_glow() -> void:
	if not climbing or not moving.is_empty(): return
	for d: Vector2i in DIRS:                                             # where the hook would go: a small arrow each way that does something
		var r := look(d)
		if r.is_empty() or r.has("no"): continue
		var p := spot(at) + Vector2(d) * (46.0 + 3.0 * roundf(sin(clock * 5.0)))
		var side := Vector2(-d.y, d.x)
		for k in 3: glow.draw_rect(Rect2((p + Vector2(d) * k * 4.0 - side * (8.0 - k * 4.0)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), HillsKit.AMBER if r.has("stone") else GroveKit.GLOW)
		for k in 3: glow.draw_rect(Rect2((p + Vector2(d) * k * 4.0 + side * (8.0 - k * 4.0)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), HillsKit.AMBER if r.has("stone") else GroveKit.GLOW)
	var w := wide * CELL
	GroveKit.text(glow, "%d" % moves, Vector2(w - 40, -24), Color(GroveKit.PALE, 0.8), 40)

# ---------------------------------------------------------------- for Ojos
## The first throw on the shortest way up from here (index in DIRS), or -1: there is none any more.
func ahead() -> int:
	var first := [at, loose.keys(), landed.keys()]
	var key := str(first)
	if known.has(key): return known[key]
	var queue := [[at, loose.keys(), landed.keys(), -1]]
	var seen := {}
	var i := 0
	known[key] = -1
	while i < queue.size() and i < 4000:
		var s: Array = queue[i]
		i += 1
		var l: Array = s[1]
		var g: Array = s[2]
		for k in 4:
			var r := throw(s[0], DIRS[k], func(c: Vector2i) -> bool: return firm.has(c) or c in g, func(c: Vector2i) -> bool: return c in l, Vector2i(wide, high), out_row)
			if r.is_empty() or r.has("no"): continue
			var one: int = s[3] if s[3] >= 0 else k
			if r.get("out", false):
				known[key] = one
				return one
			var n := [r.to, l, g, one] if not r.has("stone") else [s[0], l.filter(func(c: Vector2i) -> bool: return c != r.stone), g + [r.to], one]
			var id := "%s %s" % [n[0], n[1]]
			if seen.has(id): continue
			seen[id] = true
			queue.append(n)
	return -1

func eye() -> Dictionary:
	if not climbing: return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(Vector2(CELL * 0.5, -50))], [to_global(spot(at))]], "steps": [[to_global(Vector2(CELL * 0.5, -50)), "START AT THE FOOT"]], "done": 0, "of": 14}
	var k := ahead()
	if k < 0: return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(Vector2(CELL * 0.5, -50))], [to_global(spot(at))]], "steps": [[to_global(spot(at)), "NO WAY UP FROM HERE. LET GO, AND START AGAIN"]], "done": 0, "of": 14}
	var r := look(DIRS[k])
	var to: Vector2i = r.get("stone", r.get("to", at))
	return {"title": title, "goal": goal, "pieces": [], "spots": [[to_global(Vector2(CELL * 0.5, -50))], [to_global(spot(at))]], "steps": [[to_global(spot(to)), "PULL THIS ONE OUT" if r.has("stone") else "THROW IT THIS WAY"]], "done": mini(moves, 13), "of": 14}
