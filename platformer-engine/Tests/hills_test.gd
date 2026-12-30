extends "res://Tests/grove_test.gd"
## Plays the foothills (hills.tscn) with real key presses: rings, swings, chains, the ropeway and the anchor wall.
##   godot --headless --fixed-fps 60 --path . --script res://Tests/hills_test.gd -- <new|max> <part> ...
## Parts: post cable chains low ropeway wall wrong nooks gate saves cheat_<suit>
var power

func start(camp: String, _solved := []) -> void:
	var arch := camp == "Arch"                             # (behind the pond: no camp there)
	if arch: camp = "CampPlateau"
	gs.grove = {"hill_camp": camp, "seen": {"hills": true}, "solved": {}, "films": {}}
	change_scene_to_file("res://hills.tscn")
	await scene_changed
	await tick(20)
	level = current_scene
	p = get_first_node_in_group("player")
	p.apply_upgrades()
	power = p.get_node("SuitPower")
	if arch:
		p.global_position = Vector2(10080, -562)
		p.get_node("PlayerSpawnPoint").global_position = p.global_position
	await tick(20)
	frames = 0

func keys_off() -> void:
	for k in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_C, KEY_SPACE]: key(k, false)

func aim(d: Vector2, up := true) -> void:
	hold(signf(d.x) if absf(d.x) > 40.0 else 0.0)
	key(KEY_S, power.hung == null and not p.is_on_floor() and d.y > absf(d.x) * 0.3)
	key(KEY_W, up and power.hung != null and d.y < 260.0)            # (W is a jump, too: only while hanging)

## Gets hold of that ring, from the ground, from the air or from another ring, and hangs on (C stays down).
func ring_to(r: HookRing, limit := 260) -> bool:
	var press := 0
	var c := 0
	if power.hung != null and power.hung != r:
		var d: Vector2 = r.global_position - p.global_position
		hold(signf(d.x) if absf(d.x) > 40.0 else 0.0)
		key(KEY_W, d.y < 260.0)
		await tick(3)
		key(KEY_C, false)
		await tick(2)
	for i in limit:
		if power.hung == r: return true
		if p.is_dead: break
		var d: Vector2 = r.global_position - power.chest_at()
		aim(d)
		if c > 0: c -= 1
		if power.catching == null and c == 0 and power.ring == r:
			key(KEY_C, true)
			c = 12
		elif power.catching == null and c == 0: key(KEY_C, false)
		if press > 0:
			press -= 1
			if press == 0: key(KEY_SPACE, false)
		elif power.catching == null and power.ring != r and (p.is_on_floor() and (d.length() < 700.0) or p.velocity.y > -40.0 and p.jumps > 0 and (d.y < 60.0 or absf(d.x) > 420.0)):
			key(KEY_SPACE, true)
			press = 7
		await tick()
	if power.hung != r: print("     lost ", r.name, " at ", (p.global_position - r.global_position).round(), " v ", p.velocity.round(), " jumps ", p.jumps, " ring ", power.ring, " catching ", power.catching, " dead ", p.is_dead)
	if power.hung == r: return true
	keys_off()
	return false

## Lets go and flies to a place to stand, with whatever is left.
func land(x: float, limit := 260, up := true) -> bool:
	var press := 0
	hold(signf(x - p.global_position.x))
	if power.hung:
		key(KEY_W, up)
		await tick(3)
		key(KEY_C, false)
		await tick(2)
	key(KEY_W, false)
	for i in limit:
		var d = x - p.global_position.x
		hold(signf(d) if absf(d) > 26.0 else 0.0)
		if p.is_on_floor() or p.is_dead: break
		if press > 0:
			press -= 1
			if press == 0: key(KEY_SPACE, false)
		elif p.velocity.y > 0.0 and p.jumps > 0 and absf(d) > 60.0:
			key(KEY_SPACE, true)
			press = 7
		await tick()
	key(KEY_SPACE, false)
	var ok = p.is_on_floor() and not p.is_dead
	await still()
	return ok

func rings_of(n: String) -> Array: return level.get_node(n).rings

func chain_of(n: String, order: Array) -> bool:
	for i: int in order:
		if not await ring_to(rings_of(n)[i]):
			print("     lost at ring ", i + 1, " at ", p.global_position)
			return false
	return true

func tries(what: Callable, n := 5) -> int:
	for i in n:
		if await what.call(): return i + 1
		keys_off()
		await alive()
		await still()
	return 0

func part(id: String) -> void:
	root.get_node("Suits").worn = "hook"
	if id.begins_with("skip_"):
		await skip(id.substr(5))
		return
	if id.begins_with("cheat"):
		await cheat(id.substr(6))
		return
	await Callable(self, "t_" + id).call()
	keys_off()

func t_post() -> void:
	await start("CampFoot")
	var n := await tries(func() -> bool:
		await walk(1230.0)
		if not await ring_to(level.get_node("RingPost/Ring1")): return false
		return await land(1600.0) and p.global_position.y < -500.0)
	check(n > 0, "up the first cliff by the ring, try %d, %d s" % [n, frames / 60])

func t_cable() -> void:
	await start("CampLedge")
	var n := await tries(func() -> bool:
		await walk(2190.0)
		return await chain_of("Cable", [0, 1, 2, 3, 4, 5, 6]) and await land(6840.0) and p.global_position.x > 6680.0)
	check(n > 0 and level.get_node("Cable").solved, "over the ravine on seven rings, try %d, %d s" % [n, frames / 60])

func t_chains() -> void:
	await start("Arch")
	var room = level.get_node("Chains")
	for way: Array in [[3, 2, 1, 4, 5, 6], [0, 1, 4, 5, 6]]:
		room.solved = false
		gs.grove.solved.clear()
		var n := await tries(func() -> bool:
			await walk(room.global_position.x + room.rings[way[0]].position.x - (60.0 if way[0] == 3 else -20.0))
			await tick(60)
			var ok := await chain_of("Chains", way)
			if ok and way.size() == 5:                     # and down past the low one
				keys_off()
				await tick(4)
				for i in 90:
					await tick()
					if power.ring == room.rings[3] and p.global_position.y > room.rings[3].global_position.y - 330.0: key(KEY_C, true)
					if power.hung or p.is_on_floor(): break
				ok = room.got.has(room.rings[3]) or room.solved
				if not ok: print("     past it: ", (p.global_position - room.rings[3].global_position).round(), " torn ", room.rings[3].torn, " got ", room.got.size(), " floor ", p.is_on_floor())
			await tick(4)
			keys_off()
			return ok)
		check(n > 0 and room.solved, "the chains, way %s, try %d, %d s" % [way, n, frames / 60])
		await still()
	await tick(120)
	await walk(11950.0, 20.0, 900)
	check(p.global_position.x > 11850.0, "the grate is open")

func t_low() -> void:                                             # two of the three, then the ground: nothing is kept
	await start("Arch")
	var room = level.get_node("Chains")
	await walk(room.global_position.x + 440.0)
	await chain_of("Chains", [3, 2, 1, 4])
	check(room.got.size() == 2, "two markers")
	keys_off()
	await still()
	await tick(60)
	check(room.got.is_empty() and not room.solved and not room.rings.any(func(r) -> bool: return r.torn), "on the ground they are all as before")
	await walk(11950.0, 20.0, 400)
	check(p.global_position.x < 11750.0, "the grate stays shut")

func t_ropeway() -> void:
	await start("CampMeadow")
	var rope = level.get_node("Ropeway")
	await walk(rope.global_position.x - 170.0)
	await tap(KEY_F)
	await tick(100)
	check(rope.started(), "the rings run")
	var n := await tries(func() -> bool:
		await walk(rope.global_position.x - 40.0)
		var goal: float = rope.global_position.x + 3260.0
		var walls := [[13330.0, 13430.0, -890.0], [15050.0, 15150.0, 0.0]]
		for hop in 14:
			var next = null
			for i in 400:                                 # the first one in reach that goes the right way
				var best = null
				for r in rope.rings: if r.open() and r != power.last_ring and r.global_position.x > p.global_position.x + 20.0 and r.global_position.distance_to(power.chest_at()) < (390.0 if p.global_position.y < -700.0 or p.global_position.x < 10300.0 else 500.0) and (best == null or r.global_position.x < best.global_position.x): best = r
				if best:
					next = best
					break
				if not p.is_on_floor(): break
				await tick()
			if next == null and not p.is_on_floor() and p.jumps > 0:          # the jump that is left
				await tap(KEY_SPACE, 8)
				for r in rope.rings: if r.open() and r.global_position.x > p.global_position.x + 20.0 and (next == null or r.global_position.x < next.global_position.x): next = r
			if next == null:
				print("     nothing in reach at ", p.global_position.round(), " v ", p.velocity.round(), " dead ", p.is_dead, " hop ", hop)
				return false
			if not await ring_to(next): return false
			print("     on ", next.name, " at ", p.global_position.round(), " ", frames / 60, " s")
			while power.hung:                              # ride, until something is in the way
				var x: float = p.global_position.x
				if x > goal - 260.0: return await land(goal + 40.0)
				if x > 13230.0 and x < 13340.0: break
				if x > 15022.0 and x < 15060.0: break
				if power.hung.strain > 3.6:                    # five seconds is all it holds: over to the ring in front
					var on: HookRing = power.hung
					var ahead = null
					for r in rope.rings: if r.open() and r.position.x > on.position.x + 60.0 and (ahead == null or r.position.x < ahead.position.x): ahead = r
					if ahead == null or not await ring_to(ahead): return false
				await tick()
			if p.global_position.x < 13600.0:
				if not await land(13380.0):
					print("     missed the rock at ", p.global_position.round())
					return false
			else:                                          # drop under the hanging rock, and on
				hold(0.0)
				key(KEY_W, false)
				key(KEY_C, false)
				while p.global_position.y < -800.0 and not p.is_dead: await tick()
				hold(1.0)
				while p.global_position.x < 15140.0 and p.global_position.y < -300.0 and not p.is_dead: await tick()
				print("     past the hanging rock at ", p.global_position.round(), " jumps ", p.jumps)
				if not await land(15305.0, 260, false): return false
		return false, 6)
	check(n > 0 and rope.solved, "the ropeway, try %d, %d s" % [n, frames / 60])

func anchors(list: Array) -> void:
	var w = level.get_node("FirstWall")
	await walk(w.global_position.x + w.board.x)
	await tap(KEY_F)
	await tick(70)
	check(w.looking, "looking at the wall")
	for i in w.put.duplicate(): w.set_anchor(i, false)
	for i: int in list:
		w.cursor = i
		await tap(KEY_F)
	await tap(KEY_E)
	await tick(70)
	check(not w.looking and p.can_move and w.put.size() == list.size(), "%d anchors in" % list.size())

func climb_wall(order: Array) -> bool:
	var w = level.get_node("FirstWall")
	await walk(w.global_position.x + w.spots[order[0]].x + 10.0)
	for i: int in order:
		if not await ring_to(w.rings[i]): return false
	hold(1.0)
	key(KEY_W, true)
	await tick(3)
	key(KEY_C, false)
	await tick(18)
	key(KEY_SPACE, true)
	await tick(7)
	key(KEY_SPACE, false)
	for i in 30:
		await tick()
		if power.aim != Vector2.INF: break
	print("     hook ", power.aim, " from ", p.global_position.round(), " jumps ", p.jumps)
	key(KEY_W, false)
	key(KEY_C, true)
	var high := INF
	for i in 120:
		await tick()
		high = minf(high, p.global_position.y)
		if i == 6: key(KEY_C, false)
		if power.pulling <= 0.0 and p.jumps > 0 and p.velocity.y > -60.0: key(KEY_SPACE, true)
		if p.is_on_floor(): break
	keys_off()
	await still()
	if p.global_position.y > w.global_position.y - 1800.0: print("     not over the lip: highest ", int(high), " (the top is ", int(w.global_position.y - 1900.0), ")")
	return p.global_position.y < w.global_position.y - 1800.0

func t_wall() -> void:
	await start("CampWall")
	var q = root.get_node("Quests")
	q.flags.erase("gear_got")
	var w = level.get_node("FirstWall")
	await walk(w.global_position.x + w.board.x)
	await tap(KEY_F)
	check(not w.looking, "no anchors without Astrid's gear")
	q.flags["gear_got"] = true
	await tick(30)
	await anchors([0, 1, 2, 3])
	var n := await tries(func() -> bool: return await climb_wall([0, 1, 2, 3]), 6)
	check(n > 0 and w.solved and q.flags.has("climb_wall"), "up the first wall, try %d, %d s" % [n, frames / 60])

func t_wrong() -> void:
	await start("CampWall")
	root.get_node("Quests").flags["gear_got"] = true
	level.get_node("View").hour = 0.1
	var w = level.get_node("FirstWall")
	await anchors([0, 4, 2, 3])
	check(not await climb_wall([0, 4, 2, 3]) and w.broke != "" and 4 not in w.put, "the cracked rock breaks")
	keys_off()
	await still()
	check(w.holds(1) and not w.holds(8) and w.holds(0) and not w.holds(5), "ice holds in the shade, not in the sun")
	level.get_node("View").hour = 0.72
	check(w.holds(8), "at night it all holds")
	check(gs.grove.anchors.size() == 3, "the other three are kept")

func t_nooks() -> void:
	await start("CampLedge")
	var a := await tries(func() -> bool:
		await walk(2250.0)
		hold(1.0)
		for i in 60:
			await tick()
			if p.global_position.x > 2315.0: break
		hold(0.0)
		if not await ring_to(level.get_node("Cable/Ring8"), 80): return false
		hold(-1.0)
		key(KEY_S, true)
		await tick(3)
		key(KEY_C, false)
		await tick(60)
		keys_off()
		return p.is_on_floor() and absf(p.global_position.y + 150.0) < 30.0)
	check(a > 0, "into the niche below the cable, try %d" % a)
	await walk(2160.0)
	await tap(KEY_F)
	check(root.get_node("Crew").archive.has("hill"), "it is in Ivo's archive")
	var out := await tries(func() -> bool:
		await walk(2270.0)
		if not await ring_to(level.get_node("Cable/Ring8"), 80): return false
		return await land(2150.0) and p.global_position.y < -500.0)
	check(out > 0, "and out again, try %d" % out)
	await start("Arch")
	var room = level.get_node("Chains")
	var b := await tries(func() -> bool:
		await walk(room.global_position.x - 530.0)
		await tick(60)
		if not await chain_of("Chains", [0, 1, 4, 5, 6]): return false
		hold(1.0)
		key(KEY_W, true)
		await tick(3)
		key(KEY_C, false)
		key(KEY_W, false)
		await tick(13)
		hold(0.0)
		await tick(3)
		key(KEY_SPACE, true)
		await tick(7)
		key(KEY_SPACE, false)
		await tick(14)
		hold(1.0)
		await tick(2)
		key(KEY_C, true)
		await tick(30)
		key(KEY_C, false)
		for i in 60:
			if p.jumps > 0 and p.velocity.y > -40.0: key(KEY_SPACE, true)
			await tick()
			if p.is_on_floor(): break
		keys_off()
		return p.is_on_floor() and p.global_position.y < -1900.0, 3)
	check(b > 0, "onto the arch, to the chair, try %d" % b)

func t_saves() -> void:
	await start("CampWall")
	check(p.global_position.distance_to(level.get_node("CampWall").global_position) < 40.0, "starts at the last camp")
	await walk(p.global_position.x - 500.0, 20.0, 200)
	check(root.get_node("Quests").flags.has("climb_in"), "the first step is ticked")
	var err := false
	for n in ["Cable", "Chains", "Ropeway", "FirstWall"]: gs.grove.solved[n] = true
	gs.grove = JSON.parse_string(JSON.stringify(gs.grove))
	change_scene_to_file("res://hills.tscn")
	await scene_changed
	await tick(30)
	level = current_scene
	for n in ["Cable", "Chains", "Ropeway", "FirstWall"]: err = err or not level.get_node(n).solved
	check(not err and level.get_node("Ropeway").started() and level.get_node("FirstWall").put.size() == 4, "solved stays solved, after saving too")

## Another suit, with everything bought, as far over the ravines as it gets: the best of many ways to fly.
func cheat(suit: String) -> void:
	for big: float in [1.0, 2.0]:
		await start("CampLedge")
		root.get_node("Suits").worn = suit
		p.apply_upgrades()
		var far := 0.0
		var low := 0.0
		for way in 6:
			await alive()
			p.global_position = Vector2(2100, -562)
			p.velocity = Vector2.ZERO
			if big != 1.0 and p.scale.x < 1.5: p.initiate_size_change(big)
			await tick(20 if big == 1.0 else 90)
			hold(1.0)
			while p.global_position.x < 2285.0: await tick()
			var t := 0
			while not p.is_dead and t < 420 and not p.has_flashed_red:
				t += 1
				var phase := t % (16 + way * 6)
				key(KEY_SPACE, phase < 8)
				key(KEY_SHIFT, p.velocity.y > 0.0 and t % 22 < 4 or way % 2 == 1 and t % 30 < 4)
				key(KEY_C, (p.velocity.y > 120.0 or p.jumps <= 0) and t % 20 < 16)
				if p.global_position.x > far: low = p.global_position.y
				far = maxf(far, p.global_position.x)
				await tick()
				if p.is_on_floor() and p.global_position.x > 6600.0: break
			keys_off()
			key(KEY_SHIFT, false)
		print("     size ", p.scale, " at y ", int(low))
		if suit == "hook": print("     (its own way over: on the old cable's rings, %d px)" % (far - 2300.0))
		else: check(far < 6100.0, "%s, size %.0f, gets %d of 4400 px over the first ravine" % [suit, big, far - 2300.0])

func go() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	gs = root.get_node("GameState")
	gs.saving = false
	gs.planets_done["arcadia"] = true
	gs.planets_reached["arcadia"] = true
	var args := OS.get_cmdline_user_args()
	maxed = args.size() > 0 and args[0] == "max"
	var up = root.get_node("Upgrades")
	for id: String in up.get_ids(): up.levels[id] = 0
	root.get_node("Suits").earned = 99
	if maxed or " cheat" in " ".join(args): max_out(up)
	for a in args.slice(1): await part(a)
	print("FAILED: ", bad)
	quit(bad)

func max_out(up: Node) -> void: for id: String in up.get_ids(): up.levels[id] = up.get_max_level(id)

func t_gorge() -> void:                                           # off the end, into the fog
	await start("CampTop")
	hold(1.0)
	for i in 900:
		await tick()
		if p.global_position.y > -2600.0: break
	hold(0.0)
	var most := -9999.0
	for i in 400:
		await tick()
		most = maxf(most, p.global_position.y)
		if i > 60 and p.is_on_floor() and not p.is_dead and p.global_position.x < level.gorge - 100.0: break
	check((p.global_position.distance_to(level.get_node("CampTop").global_position) < 60.0 or maxed and p.is_on_floor()) and most > -2500.0, "the gorge sends the cadet back to the camp (at %s, was as low as %d)" % [p.global_position.round(), most])

func t_gate() -> void:                                            # from ARCADIA up into the hills and back, and what bars the way
	var q = root.get_node("Quests")
	var s = root.get_node("Suits")
	q.flags["storm_gone"] = true
	q.flags.erase("gear_got")
	q.state = {"grove": "done", "gears": "done", "tritus": "done"}
	q.found["blink"] = {"StarBowl": true}
	load("res://Decor/planet1/hills/rubble_gate.gd").arriving = true
	change_scene_to_file("res://planet_1.tscn")
	await scene_changed
	await tick(40)
	p = get_first_node_in_group("player")
	var g = current_scene.get_node("Gameplay/RubbleGate")
	check(p.global_position.distance_to(g.global_position) < 260.0 and p.can_move, "standing behind the stone, no landing film")
	await tap(KEY_F)
	check(not g.leaving, "not without the climbing gear")
	q.flags["gear_got"] = true
	s.worn = "field"
	s.packed = ""
	await tap(KEY_F)
	check(not g.leaving, "not without the Hook Suit")
	s.packed = "hook"
	await tap(KEY_F)
	await scene_changed
	await tick(40)
	check(current_scene.scene_file_path == "res://hills.tscn", "up into the hills with the suit packed")
	p = get_first_node_in_group("player")
	await walk(-390.0, 20.0)
	await tap(KEY_F)
	await scene_changed
	await tick(40)
	p = get_first_node_in_group("player")
	check(current_scene.scene_file_path == "res://planet_1.tscn" and p.global_position.x > 20500.0 and p.can_move, "and down again")

func t_grip() -> void:                                            # nobody hangs on a ring for ever
	await start("CampFoot")
	await walk(1230.0)
	var r: HookRing = level.get_node("RingPost/Ring1")
	check(await ring_to(r), "hanging on the ring")
	hold(0.0)
	key(KEY_W, false)
	var n := 0
	while power.hung == r and n < 600:
		n += 1
		await tick()
	check(n > 270 and n < 310, "the hook slips after 5 s (%.1f)" % (n / 60.0))
	check(not r.open(), "and that ring is no good for a moment")
	key(KEY_C, false)
	await tick(170)
	check(r.open() and p.is_on_floor(), "but later it is")

func t_pond() -> void:
	await start("CampPlateau")
	var w = level.get_node("Pond")
	check(w.position.x == 7200.0, "the pond is where it was drawn")
	await walk(w.global_position.x + 200.0)
	await tap(KEY_F)
	await tick(70)
	check(w.phase == 1 and not p.can_move, "at the pegs")
	await tap(KEY_F)
	await tick(700)
	check(w.phase == 1 and w.stage == 0, "all at once does not lift it")
	for round_ in 3:
		var way: Array = w.now().way
		var turns: int = 0
		for r in w.rows():
			while w.row != r and turns < 9:
				turns += 1
				await tap(KEY_S)
				await tick(3)
			for k in 12:
				if w.plan[r] == way[r]: break
				await tap(KEY_D if w.plan[r] < way[r] else KEY_A)
				await tick(3)
		check(Array(w.plan).slice(0, way.size()) == way, "round %d planned with the keys" % (round_ + 1))
		await tap(KEY_F)
		var most := 0.0
		for i in 1200:
			await tick()
			most = maxf(most, w.lift)
			if w.phase == 1 or w.phase == 0: break
		print("     lifted by ", roundf(most), " of ", w.ROUNDS[round_].need * 24.0)
		check(w.stage == round_ + 1 or w.solved, "round %d lifts it" % (round_ + 1))
	await tick(80)
	check(w.solved and p.can_move, "the pond is solved")
	hold(1.0)
	var stuck := 0
	for i in 1500:
		await tick()
		stuck = stuck + 1 if absf(p.velocity.x) < 20.0 else 0
		if stuck > 8: await tap(KEY_SPACE, 9)
		if p.global_position.x > 10000.0: break
	keys_off()
	check(p.global_position.x > 9990.0, "through the water, out of it, and past the grate (%d)" % p.global_position.x)

## One jump, or two, onto a ledge.
func hop_to(at: Vector2) -> bool:
	for go_ in 2:
		var press := 0
		var dir := signf(at.x - p.global_position.x)
		var down: bool = at.y > p.global_position.y + 60.0 and absf(at.x - p.global_position.x) < 130.0
		if down:                                            # off the edge, and back in below it
			hold(dir)
			for i in 40:
				await tick()
				if not p.is_on_floor(): break
			await tick(4)
		else: key(KEY_SPACE, true)
		press = 0 if down else 14
		var left_ground := false
		for i in 150:
			await tick()
			var d: Vector2 = at - p.global_position
			hold(signf(d.x) if absf(d.x) > 16.0 else 0.0)
			if press > 0:
				press -= 1
				if press == 0: key(KEY_SPACE, false)
			elif not down and p.velocity.y > -60.0 and p.jumps > 0 and (d.y < -4.0 and p.velocity.y > 0.0 or absf(d.x) > 200.0 and d.y < 120.0):
				key(KEY_SPACE, true)
				press = 10
			if not p.is_on_floor(): left_ground = true
			elif left_ground: break
		keys_off()
		await still()
		if p.global_position.distance_to(at) < 60.0: return true
		if dir == 0.0: break
	return false

func t_goats() -> void:
	await start("CampFar")
	var w = level.get_node("Goats")
	await walk(w.global_position.x + 1120.0)
	check(w.ahead() >= 0, "there is a way over")
	var road := []
	var n := await tries(func() -> bool:
		road.clear()
		p.global_position = Vector2(w.global_position.x + 1120.0, -762)
		await tick(80)
		for i in 40:
			var to: int = w.ahead()
			if to == -3:
				hold(1.0)
				await tick(2)
				return await hop_to(w.to_global(w.edge + Vector2(140, 0)))
			if to < 0:
				print("     no way on after ", road, " on ", w.on)
				return false
			var goal: Vector2 = w.to_global(w.ledges[to])
			if w.on < 0: await walk(goal.x + (90.0 if goal.x < p.global_position.x else -90.0))
			road.append(to)
			await tick(60)                                  # (the goats get where they are going)
			if not await hop_to(goal) or w.on != to:
				print("     missed ledge ", to, " at ", (p.global_position - goal).round(), " on ", w.on, " road ", road)
				return false
		return false, 6)
	check(n > 0 and w.solved, "over the ridge by the goats' prints, try %d, %d s, %s" % [n, frames / 60, road])
	await walk(18900.0, 20.0, 500)
	check(p.global_position.x > 18800.0 and p.global_position.y > -770.0, "and down on the other side")

func t_loose() -> void:                                          # what no goat has stood on does not hold; the ground sets it all back
	await start("CampFar")
	var w = level.get_node("Goats")
	p.global_position = w.to_global(w.ledges[2]) + Vector2(0, -120)
	await tick(60)
	check(p.global_position.y > -790.0, "loose stones do not hold")
	await tick(40)
	p.global_position = w.to_global(w.ledges[4]) + Vector2(0, -20)
	await tick(60)
	check(w.on == 4 and w.at != Array(w.herd), "on the firm one, and the goats move (%s)" % str(w.at))
	await walk(p.global_position.x + 200.0, 20.0, 80)
	await tick(120)
	check(w.at == Array(w.herd) and w.prints == w.base(), "down on the ground everything is as it was")

## With everything bought and no goats: is the ridge too high?
func t_ridge() -> void:
	for suit in ["hook", "glider", "pioneer", "sprint"]:
		await start("CampFar")
		root.get_node("Suits").worn = suit
		p.apply_upgrades()
		var w = level.get_node("Goats")
		var high := 0.0
		for x0: float in [1500.0, 1250.0, 1650.0]:
			await alive()
			await still()
			p.global_position = Vector2(w.global_position.x + x0, -762)
			await tick(10)
			for i in 420:
				key(KEY_D, i % 90 < 60)
				key(KEY_A, i % 90 >= 60)
				key(KEY_W, i % 14 < 7)
				key(KEY_C, i % 20 < 12)
				key(KEY_SHIFT, i % 40 < 4)
				await tick()
				high = minf(high, p.global_position.y + 760.0)
				if high < -1500.0: check(false, "over the top")
				if w.solved: break
			keys_off()
			key(KEY_SHIFT, false)
		check(not w.solved, "%s gets %d px up the ridge" % [suit, -high])

# ---------------------------------------------------------------- without the hook, with Mason
## [where to start (x, y, how far back at most), what counts as past it]
const GAPS := {
	"cliff": [Vector2(1470, -2), 260.0, Vector2(1540, -550)],
	"cable": [Vector2(2280, -562), 160.0, Vector2(6690, -550)],
	"rope1": [Vector2(12690, -562), 160.0, Vector2(13325, -880)],
	"rope2": [Vector2(13420, -892), 60.0, Vector2(13975, -890)],
	"rope3": [Vector2(14210, -902), 180.0, Vector2(15245, -480)],
	"rope4": [Vector2(15350, -492), 60.0, Vector2(15900, -750)],
	"archl": [Vector2(9740, -562), 500.0, Vector2(9790, -1900)],
	"arch": [Vector2(11600, -562), 700.0, Vector2(11760, -1900)],
	"ridge": [Vector2(17900, -762), 900.0, Vector2(18000, -2500)],
	"wall": [Vector2(19690, -762), 300.0, Vector2(19810, -2650)]}

## Many tries at one gap, each with its own timing: jumps, dash, the suit's own power, and Mason's light wherever it helps most.
func skip(what: String) -> void:                                 # skip_<gap>:<level of Mason>
	var gap := what.get_slice(":", 0)
	await start("CampFoot")
	for n: Node in level.get_children():                             # (nobody looks: no pictures)
		if n is CanvasItem and not n.is_in_group("player") and not n.has_method("read"):
			n.visible = false
			if n.name in ["View", "Growth", "Trees", "Life"]: n.process_mode = Node.PROCESS_MODE_DISABLED
	var field = root.get_node("Field")
	var up = root.get_node("Upgrades")
	var suits = root.get_node("Suits")
	var from: Vector2 = GAPS[gap][0]
	var goal: Vector2 = GAPS[gap][2]
	for mason: int in [int(what.get_slice(":", 1))]:
		up.levels["mason"] = mason
		field.active = "mason" if mason > 0 else ""
		for suit: String in ["pioneer", "field"]:
			suits.worn = suit
			p.apply_upgrades()
			var best := Vector2(-INF, INF)
			var past := 0
			seed(hash(gap + suit))
			for go_ in 10:
				await alive()
				field.power = 100.0
				p.velocity = Vector2.ZERO
				p.global_position = from - Vector2(randf() * GAPS[gap][1], 0)
				await tick(14)
				if p.is_dead: continue
				var second := randf_range(-250, 250)
				var light := randf_range(60, 520)
				var run := randi_range(0, 9)
				var first := randf() < 0.5
				var dash_at := randf_range(-100, 500)
				var lit := 0
				var on := 0
				var press := 0
				hold(1.0)
				if first and mason > 0:
					await tap(KEY_X)
					lit += 1
				await tick(randi_range(0, 12))
				for i in 260:
					if i > 30 and p.is_on_floor() and p.global_position.y > from.y - 20.0 and gap != "rope3": break
					if p.global_position.y > from.y + 700.0: break
					if p.is_dead or p.has_flashed_red: break
					key(KEY_C, false)
					key(KEY_SHIFT, false)
					key(KEY_X, false)
					if press > 0:
						press -= 1
						if press == 0: key(KEY_SPACE, false)
					elif p.is_on_floor():
						on += 1
						if p.global_position.x > goal.x and p.global_position.y < goal.y: break
						if on > run:
							key(KEY_SPACE, true)
							press = 14
							on = 0
					elif p.is_on_wall() and i % 9 == 0 or p.jumps > 0 and p.velocity.y > second:
						key(KEY_SPACE, true)
						press = 12
					elif p.velocity.y > light and mason > 0 and lit < 4:
						key(KEY_X, true)
						lit += 1
					elif p.velocity.y > dash_at and i % 3 == 0: key(KEY_SHIFT, true)
					elif p.velocity.y > 60.0 and i % 40 < 30: key(KEY_C, true)
					if p.global_position.y < goal.y + 2000.0: best.x = maxf(best.x, p.global_position.x)
					best.y = minf(best.y, p.global_position.y)
					await tick()
				keys_off()
				key(KEY_X, false)
				key(KEY_SHIFT, false)
				if p.global_position.x > goal.x and p.global_position.y < goal.y and not p.is_dead: past += 1
			print("     SKIP %s mason %d %s: past %d of 10, got to %s, goal %s" % [gap, mason, suit, past, best.round(), goal])
			check(past == 0, "%s with mason %d and %s holds" % [gap, mason, suit]) if past > 0 else null
	field.active = ""
