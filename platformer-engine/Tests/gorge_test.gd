extends "res://Tests/hills_test.gd"
## Plays the gorge (gorge.tscn) with real key presses: the winches, the echo, the slabs, the frozen falls and the gap.
##   godot --headless --fixed-fps 60 --path . --script res://Tests/gorge_test.gd -- <new|max> <part> ...
## Parts: down snowman echo loud slabs falls stuck stakes astrid rules saves door skip_<gap>:<mason level>

func start(camp: String, solved := []) -> void:
	gs.grove = {"gorge_camp": camp, "seen": {"hills": true, "gorge": true}, "solved": {}, "films": {}}
	for s: String in solved: gs.grove.solved[s] = true
	change_scene_to_file("res://gorge.tscn")
	await scene_changed
	await tick(20)
	level = current_scene
	p = get_first_node_in_group("player")
	p.apply_upgrades()
	power = p.get_node("SuitPower")
	await tick(20)
	frames = 0

## Lets the line of the winch it hangs on out to `long`, swings until it goes out far enough to that side, and lets go.
func swing_off(r: Node, long: float, x: float, limit := 1500) -> bool:
	var side := signf(x - r.global_position.x)
	for i in limit:
		if power.hung != r: return false
		key(KEY_S, r.out < long - 8.0)
		key(KEY_W, r.out > long + 8.0)
		if r.out < long - 60.0: hold(0.0)
		else:
			hold(signf(r.going.x) if absf(r.going.x) > 30.0 else side)
			var c: Vector2 = power.chest_at()
			if (c.x - x) * side > -60.0 and r.going.x * side > 60.0:
				key(KEY_C, false)
				key(KEY_S, false)
				key(KEY_W, false)
				for k in 160:
					hold(side)
					await tick()
					if p.is_on_floor() or p.is_dead or p.has_flashed_red: break
				await still()
				return p.is_on_floor() and not p.is_dead
		await tick()
	print("     never swung far enough: out ", r.out, " going ", r.going)
	return false

func t_down() -> void:
	await start("CampRim")
	var room = level.get_node("Down")
	for leg: Array in [[0, -40.0, 560.0, -40.0, 0], [1, 730.0, -100.0, 880.0, 1], [2, 640.0, 960.0, 130.0, 2], [3, 590.0, 60.0, 850.0, 3]]:
		var r = room.spools[leg[0]]
		var n := await tries(func() -> bool:
			await walk([-40.0, -100.0, 960.0, 60.0][leg[0]])
			if not await ring_to(r): return false
			return await swing_off(r, [560.0, 725.0, 750.0, 590.0][leg[0]], leg[3]) and room.shelf() == leg[4] + 1, 6)
		check(n > 0, "winch %d, down to shelf %d, try %d, %d s" % [leg[0] + 1, leg[4] + 1, n, frames / 60])
		if n == 0:
			p.global_position = room.to_global(room.shelves[leg[4] + 1]) + Vector2(0, -2)
			await tick(20)
	check(room.solved, "all the way down")

func t_snowman() -> void:
	await start("CampRim")
	var room = level.get_node("Down")
	p.global_position = Vector2(-100, 558)
	await tick(20)
	var n := await tries(func() -> bool:
		await walk(-100.0)
		if not await ring_to(room.spools[1]): return false
		return await swing_off(room.spools[1], 700.0, -10.0) and absf(p.global_position.y - 1150.0) < 10.0, 6)
	check(n > 0, "over to the snowman, try %d" % n)
	await walk(-230.0)
	check(level.get_node("NookSnowman").found, "found it")

func shout() -> void:
	await tap(KEY_F)
	await tick(30)

func climb_echo(room: Node, order: Array) -> bool:
	for i: int in order:
		var to: Vector2 = room.to_global(room.place(i))
		if not await fly(func() -> Vector2: return to, func() -> bool: return p.is_on_floor() and absf(p.global_position.y - to.y) < 14.0 and absf(p.global_position.x - to.x) < 70.0, 220, true):
			print("     missed ledge ", i, " by ", (p.global_position - to).round(), " jumps ", p.jumps)
			return false
		if room.ledges[i].z < 0.5: await still()
	return true

func t_echo() -> void:
	await start("CampHall")
	var room = level.get_node("Echo")
	await walk(room.global_position.x + 180.0)
	await shout()
	check(room.lit.any(func(l: float) -> bool: return l > 0.0), "a call shows ledges")
	check(room.shake > 0.5, "and shakes the ice")
	var n := await tries(func() -> bool:
		await walk(room.global_position.x + 180.0)
		if not await climb_echo(room, Array(room.way)): return false
		await fly(func() -> Vector2: return Vector2(3560, 1000), func() -> bool: return room.solved, 220, true)
		await tick(5)
		if not room.solved: print("     at ", room.to_local(p.global_position).round(), " floor ", p.is_on_floor(), " dead ", p.is_dead)
		return room.solved, 6)
	check(n > 0 and room.solved, "up through the fog, try %d, %d s" % [n, frames / 60])

func t_ear() -> void:
	await start("CampHall")
	var room = level.get_node("Echo")
	var n := await tries(func() -> bool:
		await walk(room.global_position.x + 180.0)
		if not await climb_echo(room, [0, 1, 2, 11]): return false
		return await fly(func() -> Vector2: return Vector2(1840, 1290), func() -> bool: return p.is_on_floor() and p.global_position.x < 1900.0, 220, true), 6)
	check(n > 0, "to the listening bowl, try %d" % n)
	await walk(1770.0)
	await tap(KEY_F)
	await tick(10)
	check(level.get_node("NookEar").found and root.get_node("Crew").archive.has("echo"), "and it goes into the archive")

func t_loud() -> void:
	await start("CampHall")
	var room = level.get_node("Echo")
	await walk(room.global_position.x + 880.0)
	var most := 0
	for k in 5:
		await shout()
		most = maxi(most, room.falling.size())
	check(most > 3, "five calls bring the ice down (%d)" % most)
	var hurt := false
	for i in 200:
		await tick()
		hurt = hurt or p.has_flashed_red or p.is_dead
	check(hurt, "and it hits whoever stands still")

## Onto slab i through its window, from whatever stands before it.
func slab_to(room: Node, i: int) -> bool:
	var r = room.rings[i] if i < 4 else level.get_node("Slabs/Ring9")
	if not await ring_to(r, 150): return false
	return await land(r.global_position.x, 200, false)

func t_slabs() -> void:
	await start("CampSlabs")
	var room = level.get_node("Slabs")
	var n := await tries(func() -> bool:
		await tick(90)
		if room.over: room.home()
		await walk(4270.0)
		if not await slab_to(room, 0): return false
		await walk(room.global_position.x + room.slabs[0] + 90.0, 14.0, 60)
		for i in 600:
			if room.down[0] >= 150.0 - 14.0: break
			await tick()
		if not await slab_to(room, 1):
			print("     not onto R: ", room.down)
			return false
		await walk(room.global_position.x + room.slabs[1] + 90.0, 14.0, 60)
		for i in 600:
			if room.down[1] >= 300.0 - 40.0: break
			await tick()
		if not await slab_to(room, 2):
			print("     not onto Q: ", room.down)
			return false
		if not await slab_to(room, 3):
			print("     not onto S: ", room.down)
			return false
		return await slab_to(room, 4) and p.global_position.x > 6480.0, 6)
	check(n > 0 and room.solved, "over the slabs, try %d, %d s" % [n, frames / 60])

func t_slabstraight() -> void:                                    # without waiting on any of them
	await start("CampSlabs")
	var room = level.get_node("Slabs")
	var best := 0
	for t in 4:
		await walk(4270.0)
		await tick(60)
		var k := 0
		while k < 5 and await slab_to(room, k): k += 1
		best = maxi(best, k)
		keys_off()
		await alive()
		await tick(80)
	check(best < 4, "straight on gets to slab %d only" % best)

func t_falls() -> void:
	await start("CampFalls")
	var f = level.get_node("Falls")
	await walk(f.global_position.x + 60.0)
	await tap(KEY_F)
	check(f.climbing, "on the ice")
	var n := 0
	while not f.solved and n < 20:
		var k: int = f.ahead()
		if k < 0: break
		var was: int = f.moves
		await tap([KEY_A, KEY_D, KEY_W, KEY_S][k])
		for i in 200:
			await tick()
			if f.moving.is_empty(): break
		if f.moves == was: print("     the hook went nowhere: ", k, " at ", f.at)
		n += 1
	await tick(20)
	check(f.solved and n == 14, "up the frozen falls in %d moves, %d s" % [n, frames / 60])
	check(p.can_move and p.is_on_floor() and absf(p.global_position.y - 724.0) < 6.0, "standing on the bank (%s)" % p.global_position.round())
	await walk(8700.0)
	check(p.global_position.x > 8600.0, "and out")

func t_stuck() -> void:                                           # a wrong way, and letting go
	await start("CampFalls")
	var f = level.get_node("Falls")
	await walk(f.global_position.x + 60.0)
	await tap(KEY_F)
	for k in [KEY_D, KEY_W, KEY_A, KEY_S, KEY_D, KEY_W]:
		await tap(k)
		for i in 200:
			await tick()
			if f.moving.is_empty(): break
	await tap(KEY_F)
	await tick(30)
	check(not f.climbing and f.landed.is_empty() and p.can_move and p.is_on_floor(), "F lets go, and the ice is as before")
	gs.grove.solved["Falls"] = true
	f.solved = true
	await walk(f.global_position.x + 60.0)
	await tap(KEY_F)
	await tick(220)
	check(p.is_on_floor() and p.global_position.x > 8390.0, "once solved a rope leads up")

func t_stakes() -> void:
	await start("CampGap")
	var q = root.get_node("Quests")
	await walk(9350.0)
	await tap(KEY_F)
	check(q.flags.has("gap_snow0"), "the stake on the bank")
	var n := await tries(func() -> bool:
		await walk(9080.0)
		if not await ring_to(level.get_node("StakePost/Ring1")): return false
		return await land(8850.0) and p.global_position.y < 310.0)
	await walk(8850.0)
	await tap(KEY_F)
	check(n > 0 and q.flags.has("gap_snow1"), "the stake up the wall, try %d" % n)
	await walk(9000.0)
	var w = level.get_node("PitWinch")
	n = await tries(func() -> bool:
		await walk(9670.0)
		if not await ring_to(w): return false
		return await swing_off(w, 480.0, 9690.0) and p.global_position.y > 1100.0, 6)
	await walk(9600.0)
	await tap(KEY_F)
	check(n > 0 and q.flags.has("gap_snow2") and q.flags.has("gap_snow"), "the stake down in the gap, try %d" % n)
	n = await tries(func() -> bool:
		await walk(9670.0)
		if not await ring_to(w): return false
		for i in 400:
			key(KEY_W, true)
			await tick()
			if w.out < 44.0: break
		key(KEY_W, false)
		await swing_off(w, 60.0, 9840.0)
		print("     out at ", p.global_position.round())
		return p.is_on_floor() and p.global_position.y < 740.0, 6)
	check(n > 0, "and out again, try %d" % n)

func t_astrid() -> void:
	var q = root.get_node("Quests")
	for f in ["climb_gap", "gap_called", "gap_charges", "gap_snow", "gap_astrid", "climb_gorge"]: q.flags.erase(f)
	await start("CampGap", ["Down", "Echo", "Slabs", "Falls"])
	var g = level.get_node("Gap")
	await walk(9300.0)
	await tick(20)
	check(q.flags.has("climb_gap"), "sees the gap")
	await tick(40)
	check(q.gap_talk(true) == "call" and q.gap_talk(false) == "", "something to tell Astrid")
	var panel = load("res://Crew/crew_panel.gd").new()
	level.add_child(panel)
	panel.radio = true
	panel.buoy = level.get_node("FieldRadio")
	for step: Array in [[true, "gap_called"], [false, "gap_charges"], [true, "gap_astrid"]]:
		if step[1] == "gap_astrid":
			check(q.gap_talk(true) == "", "not before the snow is measured")
			q.flags["gap_snow"] = true
		panel.radio = step[0]
		panel.open("astrid")
		await process_frame
		check(q.flags.has(step[1]), step[1])
		panel.close()
		await tick(5)
	await tick(240)
	check(g.here and g.arriving < 0.0 and p.can_move, "she comes")
	await walk(g.global_position.x + g.board.x)
	await tap(KEY_F)
	await tick(70)
	check(g.looking and not p.can_move, "at the board")
	for wrong in [true, false]:
		for i: int in ([4, 5, 0] if wrong else Array(g.way)):
			for t in 12:
				if g.cursor == i: break
				var d: Vector2 = g.spots[i] - g.spots[g.cursor]
				if t > 9: print("     from ", g.cursor, " to ", i, " d ", d, " was ", g.move_was, " keys ", [KEY_A, KEY_D, KEY_W, KEY_S].map(func(k: Key) -> bool: return Input.is_physical_key_pressed(k)))
				await tap([KEY_D if d.x > 0 else KEY_A, KEY_S if d.y > 0 else KEY_W][1 if absf(d.y) > absf(d.x) or t % 3 == 2 else 0])
			if g.cursor != i: print("     cursor ", g.cursor, " looking ", g.looking, " firing ", g.firing, " set ", g.set_, " move ", p.can_move, " paused ", paused)
			check(g.cursor == i, "field %d with the keys" % i)
			await tap(KEY_F)
		check(g.set_.size() == 3, "three charges set")
		await tap(KEY_SPACE)
		await tick(10)
		var most := 0
		for i in 2400:
			most = maxi(most, g.fallen)
			await tick()
			if not g.firing and (g.solved or g.now == g.snow): break
		check(g.solved != wrong, "%s: %d in the gap, %d s" % ["a wrong way" if wrong else "the right way", most, frames / 60])
	await tick(120)
	check(p.can_move, "free again")
	await walk(11560.0, 20.0, 900)
	check(p.global_position.x > 11500.0 and q.flags.has("climb_gorge"), "over the gap on the snow")
	var best := 0.0
	for i in 500:
		hold(1.0)
		key(KEY_SPACE, i % 30 < 8)
		await tick()
		best = maxf(best, p.global_position.x)
	check(best < 12480.0 and level.has_node("WayOn"), "the wall at the end, with the rope up to the ridges (%d)" % best)

func t_rules() -> void:                                           # of all the ways to set three charges only one is enough
	await start("CampGap")
	var g = level.get_node("Gap")
	var good := []
	for a in 6: for b in 6: for c in 6:
		if a == b or b == c or a == c: continue
		var s: PackedInt32Array = g.snow.duplicate()
		var h: PackedInt32Array = g.hollows.duplicate()
		var sum := 0
		for i in [a, b, c]:
			var r: Dictionary = g.slide(i, s, h, g.next)
			s = r.s
			h = r.h
			sum += r.gap
		if sum >= g.need: good.append([a, b, c])
	check(good.size() == 1 and good[0] == Array(g.way), "only one way fills the gap: %s" % [good])

func t_saves() -> void:
	await start("CampEnd", ["Down", "Echo", "Slabs", "Falls", "Gap"])
	gs.grove = JSON.parse_string(JSON.stringify(gs.grove))
	change_scene_to_file("res://gorge.tscn")
	await scene_changed
	await tick(30)
	level = current_scene
	p = get_first_node_in_group("player")
	check(["Down", "Echo", "Slabs", "Falls", "Gap"].all(func(n: String) -> bool: return level.get_node(n).solved), "solved stays solved")
	check(p.global_position.distance_to(level.get_node("CampEnd").global_position) < 40.0, "starts at the last camp")
	await walk(9500.0, 20.0, 1100)
	check(p.global_position.x < 9560.0 and absf(p.global_position.y - 724.0) < 6.0, "and the snow in the gap holds")

func t_door() -> void:
	gs.grove = {"hill_camp": "CampTop", "seen": {"hills": true, "gorge": true}, "solved": {}, "films": {}}
	change_scene_to_file("res://hills.tscn")
	await scene_changed
	await tick(40)
	level = current_scene
	p = get_first_node_in_group("player")
	await walk(level.get_node("WayDown").global_position.x, 20.0, 900)
	await tap(KEY_F)
	await scene_changed
	await tick(40)
	check(current_scene.scene_file_path == "res://gorge.tscn", "down into the gorge")
	level = current_scene
	p = get_first_node_in_group("player")
	check(p.is_on_floor() and p.can_move and root.get_node("Quests").flags.has("climb_gorge_in"), "standing on the rim")
	await walk(-790.0, 20.0)
	await tap(KEY_F)
	await scene_changed
	await tick(40)
	p = get_first_node_in_group("player")
	check(current_scene.scene_file_path == "res://hills.tscn" and p.global_position.x > 17000.0, "and up again, at the top of the hills (%s)" % p.global_position.round())

## [where to start (x, y, how far back at most), what counts as past it]
const PASSES := {
	"down": [Vector2(-5, -2), 160.0, Vector2(1020, 1200)],
	"slab1": [Vector2(4290, 998), 160.0, Vector2(4440, 1200)],
	"slab5": [Vector2(6330, 1298), 90.0, Vector2(6480, 1310)],
	"falls": [Vector2(7300, 1298), 140.0, Vector2(8400, 730)],
	"gap": [Vector2(9690, 722), 200.0, Vector2(11110, 740)]}

## Many tries at one gap, each with its own timing: jumps, dash, the suit's own power, and Mason's light wherever it helps most.
func skip(what: String) -> void:                                 # skip_<gap>:<level of Mason>
	var gap := what.get_slice(":", 0)
	await start("CampRim")
	for n: Node in level.get_children():                             # (nobody looks: no pictures)
		if n is CanvasItem and not n.is_in_group("player") and not n.has_method("read"):
			n.visible = false
			if n.name in ["View", "Growth", "Trees", "Life"]: n.process_mode = Node.PROCESS_MODE_DISABLED
	var field = root.get_node("Field")
	var up = root.get_node("Upgrades")
	var suits = root.get_node("Suits")
	var from: Vector2 = PASSES[gap][0]
	var goal: Vector2 = PASSES[gap][2]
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
				p.global_position = from - Vector2(randf() * PASSES[gap][1], 0)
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
					if i > 30 and p.is_on_floor() and p.global_position.y > from.y - 20.0 and gap != "down": break
					if p.global_position.y > from.y + 1300.0: break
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
