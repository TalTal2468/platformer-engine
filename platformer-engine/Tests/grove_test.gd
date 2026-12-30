extends SceneTree
## Plays the grown wood (grove.tscn) with real key presses, room by room: walks, jumps, bounces, carries, pours and turns the wind.
##   godot --headless --fixed-fps 60 --path . --script res://Tests/grove_test.gd -- <new|max> <part> ...
## Parts: caps1 caps2 caps3 scale1 lean falls1 river sap1 climbing amber canopy1 canopy2 flight chain ride end nooks gates force gap saves camps out route1 route2

const ROOMS := {"caps1": "Caps1", "caps2": "Caps2", "caps3": "Caps3", "scale1": "Scale1", "lean": "LeaningTree", "falls1": "Falls1", "river": "RiverTurn", "sap1": "Sap1", "climbing": "SapClimb", "amber": "AmberBlock", "canopy1": "Canopy1", "canopy2": "Canopy2", "flight": "LongFlight", "chain": "HeartChain", "ride": "HeartChain"}
const GATES := {"caps1": "Gate1", "caps2": "Gate2", "caps3": "Gate3", "scale1": "Gate4", "lean": "Gate5", "river": "Gate6", "sap1": "Gate7", "climbing": "Gate8", "amber": "Gate9", "canopy1": "Gate10", "canopy2": "Gate11", "flight": "Gate12"}
var bad := 0
var p
var level
var maxed := false
var gs: Node
var frames := 0

func _init() -> void: go()

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: bad += 1

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func tick(n := 1) -> void:
	for i in n: await physics_frame
	frames += n

func hold(dir: float) -> void:
	key(KEY_D, dir > 0.0)
	key(KEY_A, dir < 0.0)

func tap(k: Key, n := 3) -> void:
	key(k, true)
	await tick(n)
	key(k, false)
	await tick(2)

func kind_of(n: Node) -> String: return n.get_script().resource_path.get_file().get_basename()

func still() -> void:
	hold(0.0)
	for i in 200:
		await tick()
		if p.is_on_floor() and absf(p.velocity.x) < 5.0: return

## Walks to x (world), hopping over whatever is in the way.
func walk(x: float, near := 10.0, limit := 700) -> bool:
	var stuck := 0
	for i in limit:
		var d = x - p.global_position.x
		if absf(d) < near and p.is_on_floor() and absf(p.velocity.x) < 60.0: break
		hold(signf(d) if absf(d) > near * 0.6 and not (absf(p.velocity.x) > 60.0 and absf(d) < absf(p.velocity.x) * 0.07 and p.velocity.x * d > 0.0) else 0.0)
		if p.is_on_wall() and p.is_on_floor() and absf(d) > near: stuck = 1
		if stuck > 0:
			stuck += 1
			key(KEY_SPACE, stuck < 20 or stuck > 26 and stuck < 40)
			if stuck > 60: stuck = 0
		await tick()
		if p.is_dead: await alive()
	key(KEY_SPACE, false)
	await still()
	return absf(x - p.global_position.x) < near * 3.0

func alive() -> void:
	hold(0.0)
	key(KEY_SPACE, false)
	for i in 240:
		await tick()
		if not p.is_dead and not p.has_flashed_red: break
	await tick(20)

func fall_time(to_y: float) -> float:                      # until the feet are at that height, coming down
	var g = 1800.0 * p.gravity_multiplier
	var h = to_y - p.global_position.y
	var root = p.velocity.y * p.velocity.y + 2.0 * g * h
	return -1.0 if root < 0.0 else (-p.velocity.y + sqrt(root)) / g

## Through the air to a place, using the jumps left when they are needed. True when `there` says so.
func fly(to: Callable, there: Callable, limit := 260, floor_ends := false) -> bool:
	var press := 0
	for i in limit:
		if there.call(): return true
		var t: Vector2 = to.call()
		var d = t.x - p.global_position.x
		var fall := fall_time(t.y)
		var need: float = absf(d) / p.speed
		hold(0.0 if absf(d) < 8.0 or absf(p.velocity.x) > 60.0 and absf(d) < absf(p.velocity.x) * 0.1 and signf(d) == signf(p.velocity.x) else signf(d))
		if press > 0:
			press -= 1
			if press == 0: key(KEY_SPACE, false)
		elif p.is_on_floor():
			if floor_ends and i > 6: return there.call()
			key(KEY_SPACE, true)
			press = 6
		elif p.jumps > 0 and p.velocity.y > -30.0 and (fall < need + 0.06 or fall < 0.0) and absf(d) > 40.0 or p.jumps > 0 and fall < 0.0 and p.velocity.y > -30.0:
			key(KEY_SPACE, true)
			press = 6
		await tick()
		if p.is_dead: break
	key(KEY_SPACE, false)
	return there.call()

func onto(n: Node2D, dy := 0.0) -> bool:
	var ok := await fly(func() -> Vector2: return n.global_position + Vector2(0, dy), func() -> bool: return p.is_on_floor() and absf(p.global_position.y - n.global_position.y) < 14.0 and absf(p.global_position.x - n.global_position.x) < 100.0)
	if ok: await tick(4)
	hold(0.0)
	key(KEY_SPACE, false)
	return ok

# ---------------------------------------------------------------- the four kinds
func caps(r: Node) -> void:
	for go_round in 4:
		await still()
		var plan = r.answer()
		if go_round == 0: print("     plan ", plan, "  ", plan.size(), " bounces")
		var first = r.caps[plan[0]]
		await walk(first.global_position.x - 90.0 if plan.size() < 2 or r.caps[plan[1]].position.x >= first.position.x else first.global_position.x + 90.0)
		for i: int in plan:
			var n = r.path.size()
			var c = r.caps[i]
			var hit := await fly(func() -> Vector2: return c.global_position, func() -> bool: return r.path.size() != n or r.solved, 200, n > 0)
			if not hit or (not r.solved and (r.path.is_empty() or r.path[-1] != i)): break
		if r.solved: break
	hold(0.0)

func carry(r: Node, s: Node, b: Node) -> void:
	for i in 9:
		if r.held == null:
			await walk(s.global_position.x, 8.0)
			if absf(p.global_position.x - s.global_position.x) > 18.0:                # ran past it: a run-up, and once more
				await walk(s.global_position.x - 60.0, 12.0)
				continue
			await tap(KEY_F)
		if r.held != s and r.held != null:                   # picked up its neighbour: put it down again
			await tap(KEY_F)
			continue
		await walk(b.global_position.x, 14.0)
		await tap(KEY_F)
		if s.bowl == b: return

func scale(r: Node) -> void:
	for i in r.bowls.size(): for s: int in r.fill_with[i]: await carry(r, r.seeds[s], r.bowls[i])
	for i in 400:
		if r.solved: break
		await tick()

func sap(r: Node) -> void:
	for i in 14:
		if r.solved: break
		var todo = r.answer()
		if i == 0: print("     plan ", todo.map(func(s: Array) -> String: return s[0] if s[0] == "pour" else "turn " + s[1].name))
		var s: Array = todo[0]
		var part = r.tap if s[0] == "pour" else s[1]
		var grip = part.global_position + Vector2(0, part.handle)
		if grip.y < p.global_position.y - 260.0:
			if part.name == "Fork3" and not r.get_node("Step").full and not maxed:       # the step first
				for f in ["Fork1", "Fork2"]:
					if not r.get_node(f).to_right: await pull(r, r.get_node(f))
				await pull(r, r.tap)
			var step = r.get_node("Step")
			if step.full: await onto(step, -step.high)
			if step.full:
				for q in 3:
					if p.is_on_floor() and absf(p.global_position.y - (step.global_position.y - step.high)) < 14.0: break
					await walk(step.global_position.x + 130.0)
					await fly(func() -> Vector2: return step.global_position + Vector2(0, -step.high), func() -> bool: return p.is_on_floor() and p.global_position.y < step.global_position.y - step.high + 14.0)
			var was: bool = part.to_right
			await fly(func() -> Vector2: return grip + Vector2(0, 30), func() -> bool:
				if p.global_position.distance_to(grip + Vector2(0, 25)) < 66.0: key(KEY_F, true)
				return part.to_right != was, 200)
			key(KEY_F, false)
			await still()
		else: await pull(r, part)
	hold(0.0)

func pull(r: Node, part: Node) -> void:
	var was := [part.to_right, r.filled.size(), r.ran]
	await walk(part.global_position.x, 16.0)
	await tap(KEY_F)
	if part.kind == 0:
		for i in 400:
			await tick()
			if r.ran < 0.0: break
		await tick(70)
	elif part.to_right == was[0]: print("     could not turn ", part.name)

func touch(r: Node, b: Node) -> bool:
	return await fly(func() -> Vector2: return b.global_position + Vector2(0, 40), func() -> bool: return b.lit, 200, true)

func pad(r: Node, n: int) -> Node: return r.get_node("Leaf%d" % n)
func until(what: Callable, n := 700) -> bool:
	for i in n:
		if what.call(): return true
		await tick()
	return false

func turn_wind(r: Node, v: String, way: float) -> void:
	await walk(r.get_node(v).global_position.x, 14.0)
	if r.wind != way: await tap(KEY_F)

## For the treetops: tries `how` until the room is solved, from the last camp after every fall.
func again(r: Node, how: Callable, times := 5) -> void:
	for i in times:
		if r.solved: return
		if p.is_dead or p.has_flashed_red: await alive()
		await still()
		await how.call(r)
	hold(0.0)

func canopy1(r: Node) -> void:
	for e: Array in [[1, 0], [2, 1], [3, 0], [4, 1], [5, 0]]:
		var side := 1.0 if pad(r, e[0]).side == 0 else -1.0
		if e[0] < 5:                                            # jump just as the wind turns this leaf's way
			await until(func() -> bool: return r.wind == -side and r.since > r.period - 0.45 or p.is_dead)
		if not await onto(pad(r, e[0])): return
		if e[0] in [2, 3, 4]:
			var b = r.get_node("Bud%d" % (e[0] - 1))
			if not b.lit: await fly(func() -> Vector2: return b.global_position + Vector2(0, 40), func() -> bool: return b.lit, 60)
			if not await onto(pad(r, e[0])): return

func canopy2(r: Node) -> void:
	var a := [r.get_node("Bud1"), r.get_node("Bud2"), r.get_node("Bud3")]
	if not a[0].lit:
		await turn_wind(r, "Vane1", -1.0)
		await turn_wind(r, "Vane1", 1.0)
		if not await onto(pad(r, 1)): return
		if not await onto(pad(r, 3)): return
		await touch(r, a[0])
	if p.global_position.x < r.global_position.x - 120.0:
		await fly(func() -> Vector2: return r.global_position + Vector2(-20, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.x - r.global_position.x) < 90.0)
	if absf(p.global_position.x - r.global_position.x) > 100.0: return
	if not a[1].lit:
		await turn_wind(r, "Vane2", 1.0)
		await turn_wind(r, "Vane2", -1.0)
		if not await onto(pad(r, 4)): return
		if not await onto(pad(r, 5)): return
		await touch(r, a[1])
		if not await onto(pad(r, 5)): return
		await onto(pad(r, 4))
		await fly(func() -> Vector2: return r.global_position + Vector2(20, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.x - r.global_position.x) < 90.0)
	if absf(p.global_position.x - r.global_position.x) > 100.0: return
	if not a[2].lit:
		await turn_wind(r, "Vane2", -1.0)
		await turn_wind(r, "Vane2", 1.0)
		await walk(r.global_position.x + 60.0)
		if not await onto(pad(r, 6)): return
		await touch(r, a[2])

func canopy3(r: Node) -> void:
	var a := [r.get_node("Bud1"), r.get_node("Bud2"), r.get_node("Bud3")]
	await turn_wind(r, "Vane1", -1.0)
	await until(func() -> bool: return pad(r, 1).gone <= 0.0)
	await tap(KEY_F)
	if not await onto(pad(r, 1)): return
	await until(func() -> bool: return pad(r, 1).gone >= 379.0 or p.is_dead)
	if not await fly(func() -> Vector2: return r.global_position + Vector2(75, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.x - r.global_position.x - 75.0) < 70.0): return
	if not a[0].lit:                                          # back with the first seed, under its bud
		await turn_wind(r, "Vane2", 1.0)
		await until(func() -> bool: return pad(r, 1).gone >= 379.0)
		await tap(KEY_F)
		if not await onto(pad(r, 1)): return
		await until(func() -> bool: return absf(p.global_position.x - a[0].global_position.x) < 40.0 or p.is_dead)
		await touch(r, a[0])
		if not await onto(pad(r, 1)): return
		await until(func() -> bool: return pad(r, 1).gone <= 1.0 or p.is_dead)
		await fly(func() -> Vector2: return r.global_position + Vector2(-640, 0), func() -> bool: return p.is_on_floor() and p.global_position.x < r.global_position.x - 585.0)
		return
	for q: Array in [[2, -1.0, a[2]], [1, 1.0, a[1]]]:
		if q[2].lit: continue
		await turn_wind(r, "Vane2", -1.0)
		await until(func() -> bool: return pad(r, 2).gone <= 0.0)
		if q[1] < 0.0:                                           # the silver one: straight up from the seed where it rests
			if not await onto(pad(r, 2)): return
			await touch(r, q[2])
			if not await onto(pad(r, 2)): return
			await fly(func() -> Vector2: return r.global_position + Vector2(75, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.x - r.global_position.x - 75.0) < 70.0)
		else:
			await tap(KEY_F)
			if not await onto(pad(r, 2)): return
			await until(func() -> bool: return absf(p.global_position.x - q[2].global_position.x) < 40.0 or p.is_dead)
			await touch(r, q[2])

func lean(r: Node) -> void:                                   # up onto the high branches, then to and fro in time with it
	for t in 6:
		if p.is_on_floor() and p.global_position.y < r.global_position.y - 300.0: break
		await onto(r.limbs[0 if p.global_position.y > r.global_position.y - 100.0 else 2])
	var side := -1
	var top := 0.0
	for i in 60 * 45:
		if r.going or r.solved or p.is_dead or p.global_position.y > r.global_position.y - 40.0: break
		if r.lean * side > 0.0 and r.speed * side < 1.2 or r.speed * side < -0.3: side = -side
		var l = r.limbs[3 if side > 0 else 2]
		var o = r.limbs[2 if side > 0 else 3]
		var off: float = l.global_position.x + side * 60.0 - p.global_position.x
		hold(signf(off) if absf(off) > 16.0 else 0.0)
		key(KEY_SPACE, p.is_on_floor() and (p.global_position.x - o.global_position.x) * side > 60.0 and off * side > 150.0 or not p.is_on_floor() and p.velocity.y < (-620.0 if maxed else 0.0))
		if r.lean > top + 0.05:
			top = r.lean
			if int(top * 10) % 4 == 0: print("     plan lean ", snappedf(top, 0.01), " torn ", r.torn, " after ", i / 60, " s")
		await tick()
	hold(0.0)
	key(KEY_SPACE, false)
	print("     plan lean ends torn ", r.torn, " at ", (p.global_position - r.global_position).round())
	await until(func() -> bool: return r.solved, 300)

func river(r: Node) -> void:                                  # does what the room itself says is next
	for i in 60:
		if r.to_local(p.global_position).x > 560.0 or p.is_dead: return
		var n: Array = r.next()
		if n[0] == "wait": await tick(20)
		elif n[0] == "pull":
			var was: Array = r.open.duplicate()
			await walk(r.global_position.x + r.PULLS[n[1]][0], 14.0)
			await tap(KEY_F)
			print("     plan pull ", n[1], " zone ", r.zone(), " open ", r.open, " level ", r.level.map(func(q: float) -> float: return snappedf(q, 0.01)))
			if r.open == was: await tick(10)
		elif r.zone() == 0:                                           # onto the drowned tree, and up through the doorway
			await fly(func() -> Vector2: return r.decks[0].global_position + Vector2(-10, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.y - r.decks[0].global_position.y) < 14.0, 200)
			print("     plan on the tree ", (p.global_position - r.global_position).round(), " level ", r.level[0])
			await fly(func() -> Vector2: return r.to_global(Vector2(-250 if p.global_position.y > r.global_position.y - 520.0 else -150, -502)), func() -> bool: return p.is_on_floor() and absf(p.global_position.y - r.global_position.y + 500.0) < 12.0, 200)
			print("     plan up ", (p.global_position - r.global_position).round(), " level ", r.level[0])
		else:
			for x: float in [205.0, 300.0, 400.0]:
				await fly(func() -> Vector2: return r.to_global(Vector2(x, -505)), func() -> bool: return p.global_position.x > r.global_position.x + x - 30.0, 120)
			await walk(r.global_position.x + 645.0, 14.0, 300)
			print("     plan out ", (p.global_position - r.global_position).round(), " level ", r.level[1])

func flight(r: Node) -> void:                                  # aims for the height the room calls good, a little ahead
	if p.global_position.x < r.global_position.x + r.FAR - 200.0:
		await walk(r.global_position.x - 150.0, 16.0)
		await fly(func() -> Vector2: return r.pad.global_position, func() -> bool: return r.aboard(), 200)
	hold(0.0)
	key(KEY_SPACE, false)
	await tick(30)
	var far := 0.0
	for i in 60 * 50:
		if p.is_dead or p.has_flashed_red or not r.flying or absf(r.at.x - r.FAR) < 12.0: break
		var off: float = r.pad.global_position.x - p.global_position.x
		hold(signf(off) if absf(off) > 24.0 else 0.0)
		key(KEY_S, r.at.y < r.height(r.at.x + 190.0) - 6.0 or r.stretch(r.at.x) == r.GUSTY and r.gusting() and r.at.y < -300.0)
		if r.at.x > far + 700.0: far = r.at.x; print("     plan at ", r.at.round(), " threads ", r.threads, " after ", i / 60, " s")
		await tick()
	key(KEY_S, false)
	print("     plan flight ends ", r.at.round(), " threads ", r.threads, " dead" if p.is_dead else "", " ", r.flying, " ", r.to_local(p.global_position).round(), p.has_flashed_red)
	if not p.is_dead: await fly(func() -> Vector2: return r.to_global(Vector2(r.FAR + 170.0, 0)), func() -> bool: return p.is_on_floor() and r.to_local(p.global_position).x > r.FAR + 110.0, 200)

func amber(r: Node) -> void:
	await walk(r.global_position.x + r.SPRING, 14.0)
	await tap(KEY_F)
	for i in 60:
		if r.solved or p.is_dead: return
		var todo: Array = r.answer()
		if todo.is_empty(): break
		var s: Array = todo[0]
		var c: Vector2i = s[1]
		if i == 0: print("     plan ", todo.filter(func(q: Array) -> bool: return q[0] == "melt").map(func(q: Array) -> Vector2i: return q[1]))
		if s[0] == "go":
			var goal: Vector2 = r.at(c) + Vector2(60, 119)
			if c.x < 0 or c.x >= r.COLS: goal.x = -50.0 if c.x < 0 else 752.0
			if c.y > r.floor_cell.y: await fly(func() -> Vector2: return r.to_global(goal), func() -> bool: return p.is_on_floor() and absf(r.to_local(p.global_position).y - goal.y) < 8.0, 120)
			await walk(r.global_position.x + goal.x, 12.0, 160)
		else:
			var d: Vector2i = c - r.floor_cell
			var warm: int = r.warm
			if d.x != 0:
				hold(d.x)
				await tick(4)
				hold(0.0)
				await tick(3)
				await tap(KEY_F)
			elif d.y < 0:
				key(KEY_S, true)
				await tick(3)
				await tap(KEY_F)
				key(KEY_S, false)
			else:
				key(KEY_SPACE, true)
				await tick(5)
				await tap(KEY_F)
				key(KEY_SPACE, false)
				await still()
			if r.warm == warm: print("     could not melt ", c, " from ", r.floor_cell)
			await until(func() -> bool: return r.melting.is_empty() and r.drop.is_empty(), 80)
			await still()
	print("     plan ends at ", r.floor_cell, " warm ", r.warm, " got ", r.got)

## Nobody gets over to the far side of the long flight without the seed.
func gap() -> void:
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a in ["sprint", "glider", "hook", "pioneer"])
	for suit: String in (only if only else ["sprint", "glider", "hook", "pioneer"]) if maxed else [root.get_node("Suits").worn]:
		root.get_node("Suits").worn = suit
		await start("CampCanopy3")
		var r = level.get_node("LongFlight")
		r.at.y = 900.0
		r.set_physics_process(false)
		var far := 0.0
		for i in 900:
			hold(1.0)
			key(KEY_SPACE, i % 34 < 22 or suit == "glider" and i > 60)
			if i % 40 == 20 and p.can_dash_internal and p.dash_cooldown_timer <= 0.0: p.start_dash(1.0)
			if i % 24 == 3: key(KEY_C, true)
			if i % 24 == 14: key(KEY_C, false)
			await tick()
			if p.has_flashed_red or p.is_dead: break
			far = maxf(far, p.global_position.x - r.global_position.x)
		hold(0.0)
		key(KEY_SPACE, false)
		check(far < r.FAR - 500.0, "%s, without the seed: as far as %d of %d" % [suit, far, r.FAR])

## Running, jumping, dashing and hooking at it without turning anything gets nobody out of it.
func force() -> void:
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a in ["sprint", "glider", "hook", "pioneer"])
	for suit: String in (only if only else ["sprint", "glider", "hook", "pioneer"]) if maxed else [root.get_node("Suits").worn]:
		for open in [[false, true], [true, false], [false, false]]:
			root.get_node("Suits").worn = suit
			await start("CampBreak2")
			var r = level.get_node("RiverTurn")
			r.open = open
			await tick(40)
			var far := -9999.0
			for q in 2:
				if q == 1: p.global_position = r.to_global(Vector2(0, -504)); p.velocity = Vector2.ZERO
				for i in 300:
					hold(1.0)
					key(KEY_S, i % 100 > 60)
					key(KEY_SPACE, i % 34 < 22)
					if i % 40 == 20 and p.can_dash_internal and p.dash_cooldown_timer <= 0.0: p.start_dash(1.0)
					if i % 24 == 3: key(KEY_C, true)
					if i % 24 == 14: key(KEY_C, false)
					await tick()
					far = maxf(far, p.global_position.x - r.global_position.x)
			hold(0.0)
			key(KEY_SPACE, false)
			key(KEY_S, false)
			check(not r.solved and far < 545.0, "%s, stones %s: as far as %d" % [suit, open, far])

func climbing(r: Node) -> void:
	await still()
	await until(func() -> bool: return r.now == 0, 200)
	await walk(r.global_position.x + r.root_at, 16.0)
	await tap(KEY_F)
	for n in 6:
		var l = level.get_node("Ground/ClimbLedge%d" % (n + 1))
		var x: float = (l.points[0].x + l.points[1].x) / 2.0
		var y: float = l.points[0].y
		var need: int = [-1, 0, 1, 1, 2, 2][n]                     # only from the amber: wait until it has set there
		await until(func() -> bool: return p.is_dead or need < 0 or r.stop > need or r.stop == need and r.now == 2, 500)
		for t in 3:
			if p.is_dead or absf(p.global_position.y - y) < 10.0: break
			await fly(func() -> Vector2: return Vector2(x, y), func() -> bool: return p.is_on_floor() and absf(p.global_position.y - y) < 10.0)
			hold(0.0)
		await still()
		print("     plan ledge ", n + 1, " at ", int(r.global_position.y - p.global_position.y), " sap ", int(r.level), " dead" if p.is_dead else "")
		if p.is_dead: await alive(); return
	await until(func() -> bool: return r.melt >= 1.0 and r.now == 2 or p.is_dead, 500)
	await walk(r.global_position.x + 560.0, 16.0)
	print("     plan out ", (p.global_position - r.global_position).round(), " melt ", r.melt, " stop ", r.stop, " ", r.now)
	await tick(10)

func ride(r: Node) -> void: await chain(r, true)

func chain(r: Node, late := false) -> void:
	for i in 40:
		if r.solved or r.open and not late: return
		var n = r.next()
		print("     plan ", n[0], " ", n[1].name if n[1] else "", "  sap ", r.filled.map(func(q): return str(q.name)), " A ", r.pull(0), " B ", r.pull(1))
		match n[0]:
			"turn": await pull(r, n[1])
			"put", "drop":
				if n[1]: await walk(n[1].global_position.x, 10.0)
				else: await walk(p.global_position.x + 260.0)
				await tap(KEY_F)
			"take":
				if r.seed.position.y < -300.0:
					await onto(r.step, -r.step.high)
					await fly(func() -> Vector2: return r.seed.global_position + Vector2(-10, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.y - r.seed.global_position.y) < 14.0)
				else: await walk(r.seed.global_position.x, 10.0)
				await tap(KEY_F)
			"pour":
				await walk(r.tap.global_position.x, 16.0)
				await tap(KEY_F)
				if r.open and r.b.full:                         # and now run
					await walk(r.limbs[1].global_position.x + 150.0, 20.0)
					print("     plan at the branch, ", int(r.long(r.run) - r.ran), " px of sap to go")
					await onto(r.limbs[1])
					await until(func() -> bool: return r.limbs[1].position.y < -605.0, 700)
				else: await until(func() -> bool: return r.ran < 0.0, 900); await tick(60)
			"water":
				if p.global_position.y > r.global_position.y - 900.0: await fly(func() -> Vector2: return level.get_node("Ground/WaterLedge").points[1] + Vector2(-60, 0), func() -> bool: return p.is_on_floor() and p.global_position.y < r.global_position.y - 930.0)
				print("     plan up at ", (p.global_position - r.global_position).round(), " branch ", r.limbs[1].position.round())
				await walk(r.global_position.x + r.turner.x, 20.0, 100)
				await tap(KEY_F)

func falls(r: Node) -> void:
	if r.name == "Falls1":
		check(not await push_through(r, "Fall1"), "the fall lets nobody through while it runs")
		for s in r.seeds: await carry(r, s, r.bowls[0])
	else:
		check(not await push_through(r, "Fall1"), "the first fall lets nobody through")
		await carry(r, r.seeds[0], r.bowls[0])
		await tick(70)
		await carry(r, r.seeds[1], r.bowls[1])
		check(r.seeds[1].bowl == r.bowls[1], "the second seed went through under the bough")
		check(not await push_through(r, "Fall2"), "the second fall still runs")
		await carry(r, r.seeds[0], r.bowls[2])
		check(r.seeds[0].bowl == r.bowls[2], "back for the first, and through again")
		await carry(r, r.seeds[1], r.bowls[2])
	await tick(80)
	await walk(r.global_position.x + r.past + 30.0)

func push_through(r: Node, f: String) -> bool:               # every way through: running, jumping, dashing
	var fall = r.get_node(f) as Node2D
	await walk(fall.global_position.x - 170.0)
	for i in 420:
		hold(1.0)
		key(KEY_SPACE, i % 40 < 20)
		if i % 50 == 10 and p.can_dash_internal and p.dash_cooldown_timer <= 0.0: p.start_dash(1.0)
		if i % 30 == 5: key(KEY_C, true)
		if i % 30 == 15: key(KEY_C, false)
		await tick()
		if p.global_position.x > fall.global_position.x + 90.0:
			key(KEY_SPACE, false)
			return true
	key(KEY_SPACE, false)
	key(KEY_C, false)
	await walk(fall.global_position.x - 170.0)
	return false

# ---------------------------------------------------------------- the parts
func start(camp: String, solved := []) -> void:
	gs.grove = {"camp": camp, "films": {"first": true, "wake": true}, "seen": {}, "solved": {}}
	for s: String in solved: gs.grove["seen" if s == "HeartFall" else "solved"][s] = true
	change_scene_to_file("res://grove.tscn")
	await scene_changed
	await tick(20)
	level = current_scene
	p = get_first_node_in_group("player")
	p.apply_upgrades()
	await tick(20)

func part(id: String) -> void:
	var camps := {"caps1": "CampFloor", "caps2": "CampCaps2", "caps3": "CampCaps3", "scale1": "CampTrunks", "lean": "CampTrunks2", "falls1": "CampBreak", "river": "CampBreak2", "sap1": "CampHollow", "climbing": "CampHollow2", "amber": "CampHollow3", "canopy1": "CampCanopy", "canopy2": "CampCanopy2", "flight": "CampCanopy3", "chain": "CampHeart2", "ride": "CampHeart2"}
	await start(camps[id], ["Canopy1"] if id == "canopy2" else ["HeartFall"] if id == "ride" else [])
	var r = level.get_node(ROOMS[id])
	frames = 0
	if kind_of(r) == "cap_ring": await caps(r)
	elif kind_of(r) == "root_scale": await scale(r)
	elif kind_of(r) == "sap_works": await sap(r)
	elif kind_of(r) == "fall_crossing": await falls(r)
	else: await again(r, Callable(self, id), 9)
	if id == "chain":
		check(r.open and gs.grove.seen.has("HeartFall"), "the fall is open, in %d s of pure play" % (frames / 60))
		return
	check(r.solved, "%s solved by a %s cadet in %d s of pure play" % [r.title, "maxed-out" if maxed else "default", frames / 60])
	check(gs.grove.solved.has(r.name), "... and kept")
	if GATES.has(id) and r.solved:
		var g = level.get_node(GATES[id])
		if id == "amber": await tick(120)
		var past = g.global_position.x + g.wide / 2.0 + 30.0
		if id == "scale1": await climb(r, g)
		if id == "lean": await walk(r.global_position.x - 130.0)
		for i in 6:
			if p.is_dead: await alive()
			if p.global_position.x > past: break
			await walk(past + 20.0, 20.0, 500)
			if id == "flight" or id.begins_with("canopy") and p.global_position.x < g.global_position.x - 260.0: await over(r)
		check(p.global_position.x > past - 10.0, "... and the way on is open")

## Up the branches, in the order of their height, and onto the ledge.
func climb(r, g) -> void:
	var up = r.limbs.duplicate()
	up.sort_custom(func(a, b) -> bool: return a.position.y > b.position.y)
	for i in 5:
		await still()
		if p.global_position.y < g.global_position.y + 10.0: return
		var ok := true
		for l in up:
			ok = ok and await onto(l)
			if ok: await tick(6)
		if ok: await fly(func() -> Vector2: return g.global_position + Vector2(-g.wide / 2.0 - 90.0, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.y - g.global_position.y) < 10.0)

## The rest of the way over the treetops, once a room there is solved.
func over(r: Node) -> void:
	var goal := (level.get_node({"Canopy1": "Gate10", "Canopy2": "Gate11", "LongFlight": "Gate12"}[r.name]) as Node2D).global_position + Vector2(-140, 0)
	for i in 5:
		if p.is_dead or p.has_flashed_red: await alive()
		await still()
		if r.name == "LongFlight": await flight(r)
		elif r.name == "Canopy1": await canopy1(r)
		elif r.name == "Canopy2":
			if p.global_position.x < r.global_position.x - 150.0:
				await turn_wind(r, "Vane1", 1.0)
				if not await onto(pad(r, 1)): continue
				if not await fly(func() -> Vector2: return r.global_position + Vector2(-20, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.x - r.global_position.x) < 90.0): continue
			await turn_wind(r, "Vane2", -1.0)
			if not await onto(pad(r, 4)): continue
			if not await onto(pad(r, 5)): continue
		else:
			if p.global_position.x < r.global_position.x - 150.0:
				await turn_wind(r, "Vane1", -1.0)
				await until(func() -> bool: return pad(r, 1).gone <= 0.0)
				await tap(KEY_F)
				if not await onto(pad(r, 1)): continue
				await until(func() -> bool: return pad(r, 1).gone >= 379.0 or p.is_dead)
				if not await fly(func() -> Vector2: return r.global_position + Vector2(75, 0), func() -> bool: return p.is_on_floor() and absf(p.global_position.x - r.global_position.x - 75.0) < 70.0): continue
			await turn_wind(r, "Vane2", -1.0)
			await until(func() -> bool: return pad(r, 2).gone <= 0.0)
			await tap(KEY_F)
			if not await onto(pad(r, 2)): continue
			await until(func() -> bool: return pad(r, 2).gone > 300.0 or p.is_dead)
		if await fly(func() -> Vector2: return goal, func() -> bool: return p.is_on_floor() and p.global_position.x > goal.x - 60.0): return

## Nobody gets past a gate that is shut, whatever they own.
func gates() -> void:
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a in ["sprint", "glider", "hook", "pioneer"])
	for suit: String in (only if only else ["sprint", "glider", "hook", "pioneer"]) if maxed else [root.get_node("Suits").worn]:
		root.get_node("Suits").worn = suit
		for id: String in GATES:
			var g_name: String = GATES[id]
			if g_name in ["Gate6", "Gate12"]: continue                     # always open; and whoever stands there has flown (see gap)
			await start("CampWay")
			var g = level.get_node(g_name)
			p.global_position = g.global_position + Vector2(-g.wide / 2.0 - 70.0, -6)
			await tick(20)
			var top = p.global_position.y
			for i in 330:
				hold(1.0)
				key(KEY_SPACE, i % 34 < 22)
				if i % 40 == 20 and p.can_dash_internal and p.dash_cooldown_timer <= 0.0: p.start_dash(1.0)
				if i % 24 == 3: key(KEY_C, true)
				if i % 24 == 14: key(KEY_C, false)
				await tick()
				top = minf(top, p.global_position.y)
			hold(0.0)
			key(KEY_SPACE, false)
			if p.global_position.x > g.global_position.x: check(false, "%s let a cadet in %s through" % [g_name, suit])
			if suit == "hook" or not maxed: print("     ", g_name, " got ", int(g.global_position.y - top), " up")
	check(bad == 0, "no shut gate can be passed or climbed over")

func end() -> void:
	await start("CampHeart2", ["HeartChain"])
	check(level.all_locks(), "all four lights are on")
	var before: int = gs.coins
	await walk(34500.0)
	await tick(100)
	await tap(KEY_F)
	await tick(30)
	check(level.film_on and not p.can_move, "the heart's film plays")
	for i in 2700:
		if not level.film_on: break
		await tick()
	check(not level.film_on and p.can_move, "it ends by itself")
	check(level.finished and gs.coins >= before + 60 and gs.coins <= before + 90 and root.get_node("Quests").done("grove"), "the path is done and paid, and so is its story quest (%d coins)" % (gs.coins - before))
	await walk(34680.0)
	await tap(KEY_F)
	await tick(90)
	check(p.global_position.x < 700.0, "the root road leads back to the way in")

func out() -> void:
	await start("CampWay", ["Caps1"])
	gs.grove.done = true
	gs.grove.films = {"first": true, "wake": true, "heart": true}
	await walk(30.0)
	await tap(KEY_F)
	await scene_changed
	await tick(40)
	check(current_scene.scene_file_path == "res://planet_1.tscn", "out to ARCADIA")
	p = get_first_node_in_group("player")
	var d := current_scene.find_children("*", "FallsDoor", true, false)[0]
	check(p.global_position.distance_to(d.global_position) < 60.0 and p.can_move, "standing at the falls, no landing film")
	check((d.get_node(d.totems)).solved, "the totems are still awake")
	await tap(KEY_F)
	await scene_changed
	await tick(30)
	check(current_scene.scene_file_path == "res://grove.tscn", "and in again")
	level = current_scene
	p = get_first_node_in_group("player")
	check(level.finished and level.sky.heart == 1.0, "everything is as it was left")

## Waking up at any camp has to be safe.
func camps() -> void:
	for c in ["CampWay", "CampFloor", "CampCaps2", "CampCaps3", "CampTrunks", "CampTrunks2", "CampBreak", "CampBreak2", "CampHollow", "CampHollow2", "CampHollow3", "CampCanopy", "CampCanopy2", "CampCanopy3", "CampHeart", "CampHeart2"]:
		await start(c)
		var hurt := false
		for i in 60:
			await tick()
			hurt = hurt or p.is_dead or p.has_flashed_red
		check(not hurt and p.is_on_floor() and p.global_position.distance_to(level.get_node(c).global_position) < 60.0, "safe at " + c)

## From camp to camp with everything solved: is there anything in between that can't be passed on foot?
func route1() -> void: await legs([["CampBreak2", 15800.0], ["CampWay", 1740.0], ["CampFloor", 4080.0], ["CampCaps2", 7230.0], ["CampCaps3", 9180.0], ["CampTrunks2", 12300.0], ["CampBreak", 14060.0]])
func route2() -> void: await legs([["CampCanopy3", 31760.0], ["CampHollow", 18700.0], ["CampHollow3", 20460.0], ["CampHeart", 33600.0]])
func legs(all: Array) -> void:
	for l: Array in all:
		await start(l[0], ROOMS.values())
		var lift = level.get_node("Lift")
		if l[0] == "CampBreak2": await river(level.get_node("RiverTurn"))
		if l[0] == "CampCanopy3": await flight(level.get_node("LongFlight"))
		var deaths := 0
		var t := 0
		var hop := 0
		while t < 1500 and p.global_position.x < l[1]:
			t += 1
			if p.is_dead:
				deaths += 1
				await alive()
			var at: Vector2 = p.global_position
			var carried: bool = absf(at.x - lift.global_position.x) < 100.0 and absf(at.y - lift.global_position.y) < 14.0 and lift.at < lift.rise
			var q := PhysicsRayQueryParameters2D.create(at + Vector2(66, -20), at + Vector2(66, 420))
			q.collision_mask = p.collision_mask
			q.exclude = [p.get_rid()]
			var floor_on: bool = not level.get_world_2d().direct_space_state.intersect_ray(q).is_empty()
			if carried: hold(0.0)
			else: hold(1.0)
			if hop > 0: hop -= 1
			elif not carried and (p.is_on_floor() and (p.is_on_wall() or not floor_on) or not p.is_on_floor() and p.velocity.y > 60.0 and not floor_on): hop = 26
			key(KEY_SPACE, hop > 4)
			await tick()
		key(KEY_SPACE, false)
		check(p.global_position.x >= l[1], "from %s to %d on foot, in %d s, %d falls (at %s)" % [l[0], l[1], t / 60, deaths, p.global_position.round()])

## The three hidden places, on foot, and back again; and what the animals do.
func nooks() -> void:
	await start("CampWay", ["SapClimb"])
	var q = root.get_node("Quests")
	for n: Array in [["NookTwelfth", Vector2(1700, 10), [Vector2(1840, -280), Vector2(1500, -560)]], ["NookCamp", Vector2(13180, -802), [Vector2(13272, -510)]], ["NookSeat", Vector2(18480, -2062), [Vector2(18540, -2380)]]]:
		p.global_position = n[1]
		await tick(30)
		var xp: int = q.xp
		for at: Vector2 in n[2]:
			for t in 5:
				if absf(p.global_position.y - at.y) < 12.0: break
				if at.y > p.global_position.y + 200.0: await walk(at.x, 14.0)
				elif n[0] == "NookSeat": await fly(func() -> Vector2: return Vector2(18598, -2380) if p.global_position.y > -2384.0 else at, func() -> bool: return p.is_on_floor() and absf(p.global_position.y - at.y) < 12.0, 200)
				else: await fly(func() -> Vector2: return at, func() -> bool: return p.is_on_floor() and absf(p.global_position.y - at.y) < 12.0, 200)
				hold(0.0)
				await still()
		await walk(level.get_node(n[0]).global_position.x + 40.0, 20.0)
		check(gs.grove.seen.has(n[0]) and q.xp > xp, "%s found on foot, +%d XP (at %s)" % [n[0], q.xp - xp, p.global_position.round()])
		if n[0] == "NookCamp":
			await walk(13274.0, 8.0)
			await fly(func() -> Vector2: return Vector2(13272 if p.global_position.y > -802.0 else 13180, -800), func() -> bool: return p.is_on_floor() and p.global_position.y < -790.0, 300)
			hold(0.0)
			check(p.global_position.y < -790.0 and not p.is_dead, "... and up out of it again")
	p.global_position = Vector2(32300, -1202)
	await tick(40)
	var herd = level.get_node("Growth").get_children().filter(func(c) -> bool: return kind_of(c) == "grove_life" and c.global_position.x == 32850.0)[0]
	await walk(32700.0)
	await tick(60)
	var near := INF
	for b in herd.beasts: near = minf(near, absf(herd.global_position.x + b.x - p.global_position.x))
	check(near > 200.0 and herd.beasts.all(func(b) -> bool: return absf(b.x) < herd.span + 60.0 and absf(b.y) < 6.0), "the mossbacks keep their distance (%d px), on the ground" % near)
	p.global_position = Vector2(20480, -2202)
	await tick(40)
	await walk(20700.0)
	await tick(60)
	var birds = level.get_node("Growth").get_children().filter(func(c) -> bool: return kind_of(c) == "grove_life" and c.global_position.x == 20790.0)[0]
	check(birds.beasts.all(func(b) -> bool: return b.do == 1 and b.y < -60.0), "the birds go up, all of them")
	check(["mossback", "leafwing"].all(func(w: String) -> bool: return q.flags.has("seen:" + w)), "both are in the log")

func saves() -> void:
	gs.grove = {"camp": "CampHollow", "films": {"first": true}, "seen": {}, "solved": {"Caps1": true, "Sap1": true}}
	var kept: Dictionary = JSON.parse_string(JSON.stringify(root.get_node("Progress").pack()))
	gs.grove = {}
	root.get_node("Progress").unpack(kept)
	check(gs.grove.camp == "CampHollow" and gs.grove.solved.has("Sap1"), "what is solved and the camp are saved")
	change_scene_to_file("res://grove.tscn")
	await scene_changed
	await tick(30)
	level = current_scene
	p = get_first_node_in_group("player")
	check(p.global_position.distance_to(level.get_node("CampHollow").global_position) < 60.0, "starts at the last camp")
	check(level.get_node("Gate1").solved and level.get_node("Gate7").solved and not level.get_node("Gate8").solved, "the gates remember")
	gs.grove = {}
	gs.planets_done.erase("arcadia")
	root.get_node("Trader/DevPanel").travel("res://planet_1.tscn", true)
	await scene_changed
	await tick(40)
	var d := current_scene.find_children("*", "FallsDoor", true, false)[0]
	check(not d.visible and not (d.get_node(d.totems)).solved, "before ARCADIA's story is done there is no second path")

func go() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	create_timer(3600, true, false, true).timeout.connect(quit.bind(9))
	gs = root.get_node("GameState")
	gs.saving = false
	gs.planets_done["arcadia"] = true
	gs.planets_reached["arcadia"] = true
	var up := root.get_node("Upgrades")
	var a := OS.get_cmdline_user_args()
	maxed = a[0] == "max"
	up.levels = {}
	if maxed: for id: String in up.get_ids(): up.levels[id] = up.get_max_level(id)
	for id in a.slice(1):
		print("  -- ", id, " (", a[0], ")")
		if id in ["sprint", "glider", "hook", "pioneer"]: continue
		if id in ["force", "gap", "gates", "end", "out", "nooks", "route1", "route2", "saves", "camps"]: await call(id)
		else: await part(id)
	print("FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)
