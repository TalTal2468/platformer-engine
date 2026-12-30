extends "res://Tests/grove_test.gd"
## The three side quests of the grown wood, played with real key presses.
##   godot --headless --fixed-fps 60 --path . --script res://Tests/grove_quests_test.gd -- <new|max> <pan|spill|prints|eleventh|lights> ...
var quests: Node

func go() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	gs = root.get_node("GameState")
	quests = root.get_node("Quests")
	gs.saving = false
	gs.planets_done["arcadia"] = true
	gs.planets_reached["arcadia"] = true
	quests.xp = 5000
	var up := root.get_node("Upgrades")
	var a := OS.get_cmdline_user_args()
	maxed = a[0] == "max"
	up.levels = {}
	if maxed: for id: String in up.get_ids(): up.levels[id] = up.get_max_level(id)
	for id in a.slice(1):
		print("  -- ", id, " (", a[0], ")")
		await call(id)
	print("FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)

func take(id: String, camp: String) -> void:
	quests.state.erase(id)
	quests.found.erase(id)
	quests.flags.erase("coredrill")
	quests.state.erase("grove")
	check(not quests.offered(id), id + " isn't offered before the wood's story is done")
	quests.state["grove"] = "done"
	check(quests.offered(id) and quests.accept(id), id + " is offered after it")
	await start(camp, ROOMS.values() + ["HeartChain"])
	quests.air = "arcadia"

func handed(id: String) -> void:
	check(quests.ready_to_hand_in(id), id + " can be handed in")
	check(quests.finish(id) and quests.done(id), id + " is done")

func put(at: Vector2) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	await tick(20)

func floor_at(ahead: Vector2, deep: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(p.global_position + ahead, p.global_position + ahead + Vector2(0, deep))
	q.collision_mask = p.collision_mask
	q.exclude = [p.get_rid()]
	return not level.get_world_2d().direct_space_state.intersect_ray(q).is_empty()

## Leftwards with the pan. careful: slides down the wall over the river's pit, and warms up at the roots.
func run_back(pan: Node, careful: bool) -> Array:
	var hop := 0
	var log := []
	var last := 11
	var warmed := {}
	for i in 3000:
		var x: float = p.global_position.x
		if not pan.carrying or x < 10140.0: break
		if pan.drops != last:
			log.append("%d at %s" % [pan.drops, p.global_position.round()])
			last = pan.drops
		var fl: bool = p.is_on_floor()
		var dir := -1.0
		if careful:
			for w in pan.warm:
				if x > w.x - 170.0 and x < w.x + 40.0 and fl and not warmed.has(w):
					if pan.heat > 0.97: warmed[w] = pan.heat
					dir = 0.0 if absf(x - w.x) < 40.0 else 1.0
			if x > 14430.0 and x < 14580.0 and p.global_position.y > -1310.0 and p.global_position.y < -1130.0 and not fl: dir = 1.0         # against the wall, down
			if x > 14540.0 and x < 14600.0 and fl: dir = 0.0 if absf(p.velocity.x) > 60.0 else -1.0
			if not fl and x > 13350.0 and x < 13480.0: dir = 1.0 if p.velocity.x < -60.0 else 0.0                 # onto the last pillar, not over it
			if not fl and x > 14360.0 and x < 14440.0: dir = 1.0 if p.velocity.x < -60.0 else 0.0                 # and onto the floating tree
		hold(dir)
		if careful and fl and x > 14530.0 and x < 14610.0: hop = 0
		elif hop > 0: hop -= 1
		elif fl and dir != 0.0 and (p.is_on_wall() or not floor_at(Vector2(-60, -20), 520.0)) or fl and x > 15060.0 and x < 15125.0 and p.global_position.y < -1250.0 or not fl and p.is_on_wall() and p.velocity.y > 60.0 and dir < 0.0 and (x > 14600.0 or x < 13960.0): hop = 26 if (x > 14600.0 or not careful) and not maxed else 14
		key(KEY_SPACE, hop > 4)
		if i % 120 == 0: print("plan ", p.global_position.round(), " heat %.2f drops %d" % [pan.heat, pan.drops])
		await tick()
	hold(0.0)
	key(KEY_SPACE, false)
	await still()
	return log

func pan() -> void:
	await take("warm", "CampHollow2")
	var s = level.get_node("SapTap")
	var d = level.get_node("CoreDrill")
	await put(d.global_position + Vector2(0, -30))
	await tap(KEY_F)
	check(not quests.flags.has("coredrill") and p.can_move, "without sap the drill stays cold")
	await put(s.global_position + Vector2(0, -30))
	await tap(KEY_F)
	check(s.carrying and s.drops == 11, "the pan is full")
	frames = 0
	var log := await run_back(s, true)
	check(s.carrying and s.enough(), "at the drill in %d s with %d drops, heat %.2f, spilled: %s" % [frames / 60, s.drops, s.heat, log])
	if not s.carrying: return
	await walk(d.global_position.x)
	await tap(KEY_F)
	check(quests.flags.has("coredrill") and not s.carrying, "in it goes, and it runs")
	await tick(300)
	await tap(KEY_F)
	check(d.busy, "the glass is over the core")
	for k: Key in [KEY_A, KEY_D]:
		key(k, true)
		await tick(200)
		key(k, false)
	check(d.won, "all of it seen")
	await tap(KEY_F)
	check(p.can_move and quests.has("warm", "CoreDrill"), "and it is kept")
	handed("warm")

func spill() -> void:                                     # what it doesn't forgive
	await take("warm", "CampHollow2")
	var s = level.get_node("SapTap")
	var fill := func() -> void:
		await put(s.global_position + Vector2(0, -30))
		await tap(KEY_F)
		await tick(10)
	await fill.call()
	await tap(KEY_SPACE, 20)
	await tick(80)
	check(s.drops == 11, "a jump on level ground spills nothing")
	for i in 3: await tap(KEY_A)
	check(not p.is_dashing and s.drops == 11, "no dashing with the pan")
	p.global_position = Vector2(16500, -1200)
	s.from = -1200.0
	await tick(80)
	check(s.drops == 7, "a long drop does (%d)" % s.drops)
	var d = level.get_node("CoreDrill")
	p.global_position = Vector2(16500, -1200)
	s.from = -1200.0
	await tick(80)
	s.heat = 1.0
	await put(d.global_position + Vector2(0, -30))
	await tap(KEY_F)
	check(not quests.flags.has("coredrill") and s.carrying and s.drops == 3, "three drops aren't enough")
	s.heat = 0.02
	await tick(90)
	check(not s.carrying and p.can_dash, "cold: gone, and the hands are free again")
	await fill.call()
	s.heat = 0.3
	await put(Vector2(14170, -826))
	await tick(80)
	check(s.heat > 0.95, "the old root warms it up")
	await put(Vector2(14965, -1150))
	await tick(60)
	check(not s.carrying, "the river puts an end to it")
	await fill.call()
	p.has_flashed_red = true
	p.die()
	await tick(30)
	check(not s.carrying, "and so does dying")
	await alive()

func prints() -> void:
	await take("eleventh", "CampCaps3")
	for n in ["Prints2", "Prints1", "Prints2", "Prints3"]:
		var t = level.get_node(n)
		await put(t.global_position + Vector2(0, -30))
		var first: bool = quests.has("eleventh", "Prints1")
		await tap(KEY_F)
		if n == "Prints2" and not first:
			check(not t.busy, "one can't begin in the middle")
			continue
		check(t.busy, n + ": kneeling down")
		var most := 0
		for k in 60:                                                     # one wrong turn first, then the right way
			if t.won: break
			var o: Array = t.open()
			most = maxi(most, o.size())
			var want: int = t.right_one()
			if k == 2 and o.size() > 1: want = o.filter(func(q: int) -> bool: return q != want)[0]
			if want < 0 or not want in o: want = o[0]
			while t.open()[t.pick] != want: await tap(KEY_D)
			await tap(KEY_F)
		check(t.won, "%s followed to its end, %d prints, up to %d to choose from, slips left over %d" % [n, t.trail.size(), most, t.slips])
		await tap(KEY_F)
		check(quests.has("eleventh", n) and p.can_move, "and kept")

func eleventh() -> void:
	await take("eleventh", "CampWay")
	var e = level.get_node("Eleventh")
	await put(Vector2(1540, -590))
	check(e.modulate.a < 0.05, "nobody there before the prints are read")
	quests.found["eleventh"] = ["Prints1", "Prints2", "Prints3"]
	await put(Vector2(1870, -310))
	await tick(80)
	check(e.modulate.a > 0.9, "there it stands")
	await put(Vector2(1540, -590))
	hold(-1.0)
	for i in 60:
		if e.phase == e.OFF: break
		await tick()
	hold(0.0)
	check(e.phase == e.OFF and not quests.has("eleventh", "Eleventh"), "running at it: gone")
	await put(Vector2(1870, -310))
	await tick(330)
	check(e.phase != e.OFF, "it comes back once one steps back")
	await put(Vector2(1540, -590))
	frames = 0
	var bursts := 0
	while not quests.has("eleventh", "Eleventh") and frames < 60 * 50 and e.phase != e.OFF:
		var d: float = p.global_position.x - e.global_position.x
		if d > 118.0 and p.velocity.length() < 10.0 and e.phase == e.GRAZES and e.noise < 0.2 and e.long - e.t > 0.6:
			hold(-1.0)
			await tick(7)
			hold(0.0)
			bursts += 1
			print("plan step d %d noise %.2f phase %d floor %s" % [p.global_position.x - e.global_position.x, e.noise, e.phase, p.is_on_floor()])
		await tick(4)
	check(quests.has("eleventh", "Eleventh"), "near to it in %d s and %d steps" % [frames / 60, bursts])
	handed("eleventh")

func lights() -> void:
	await take("lights", "CampCanopy3")
	var s = level.get_node("ThreeLights")
	var r = level.get_node("LongFlight")
	hold(1.0)
	await until(func() -> bool: return quests.flags.has("lights_film"), 200)
	hold(0.0)
	await tick(30)
	check(not p.can_move, "a short film of the lights")
	await tap(KEY_ESCAPE)
	await tick(20)
	check(p.can_move, "it can be skipped")
	await walk(r.global_position.x)
	await tick(40)
	frames = 0
	var trips := 0
	var pressed := 0
	var round_ := -1.0
	while not s.gone() and frames < 60 * 150:
		if p.is_dead:
			print("plan fell off")
			await alive()
			continue
		if not r.flying:                                                   # board it
			print("plan boards ", r.pad.global_position.round(), p.global_position.round(), " can move ", p.can_move, " aboard ", r.aboard())
			await walk(r.pad.global_position.x)
			await tick(40)
			if r.flying: trips += 1
			continue
		var goal: Array = []
		for k in ["Box1", "Box2", "Box3"]:
			if not quests.has("lights", k) and (goal.is_empty() or absf(s.BOXES[k][0].x - r.at.x) < absf(goal[0].x - r.at.x)): goal = s.BOXES[k]
		var to: Vector2 = goal[0]
		var y: float = to.y
		if (r.at.x - to.x) * r.way > 60.0 and r.at.x > 2150.0 and r.at.x < 3250.0: round_ = 1.0            # past it: low, and back
		if (r.at.x - to.x) * r.way < -240.0 or r.at.x < 2150.0 or r.at.x > 3300.0: round_ = -1.0
		if round_ > 0.0: y = -200.0 if r.way > 0.0 else -200.0
		elif r.at.x < 2100.0: y = r.height(r.at.x)
		elif r.at.x > 3330.0: y = r.height(r.at.x)
		key(KEY_S, r.at.y + r.speed.y * 0.16 < y)
		if s.seen(goal[1], r.at) == 0 and s.seen(goal[2], r.at) == 0 and s.line_t > 1.2:
			pressed += 1
			await tap(KEY_F)
		if absf(p.global_position.x - r.pad.global_position.x) > 30.0: hold(signf(r.pad.global_position.x - p.global_position.x))
		else: hold(0.0)
		if frames % 120 == 0: print("plan ", r.at.round(), " threads ", r.threads, " found ", quests.found.get("lights", []))
		await tick()
	key(KEY_S, false)
	check(s.gone(), "three boxes in %d s, %d flights, %d tries" % [frames / 60, trips + 1, pressed])
	if s.gone(): handed("lights")
