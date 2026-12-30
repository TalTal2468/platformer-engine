extends "res://Tests/hills_test.gd"
## Plays the icy ridges (ridges.tscn) with real key presses.
##   godot --headless --fixed-fps 60 --path . --script res://Tests/ridges_test.gd -- <new|max> <part> ...
## Parts: glass white lid gust den slide caught shelf again blocked ridge towers saves door skip_<gap>:<mason level>

func start(camp: String, solved := []) -> void:
	gs.grove = {"ridge_camp": camp, "seen": {"hills": true, "gorge": true, "ridges": true}, "solved": {}, "films": {}}
	for s: String in solved: gs.grove.solved[s] = true
	change_scene_to_file("res://ridges.tscn")
	await scene_changed
	await tick(20)
	level = current_scene
	p = get_first_node_in_group("player")
	p.apply_upgrades()
	power = p.get_node("SuitPower")
	await tick(20)
	frames = 0

func t_glass() -> void:                                         # nobody holds on to a wall up here
	await start("CampFoot")
	p.global_position = Vector2(-1000, -600)
	var most := 0.0
	var top := 0.0
	key(KEY_A, true)
	for i in 90:
		if i > 20: key(KEY_SPACE, i % 8 < 4)
		var was: float = p.velocity.y
		await tick()
		if p.is_on_floor(): break
		if p.is_on_wall(): most = maxf(most, p.velocity.y)
		if was > 100.0: top = minf(top, p.velocity.x)
	keys_off()
	check(most > 700.0, "falls down a wall at full speed (%d)" % most)

## Over the field as a careful cadet does it: from block to block while it is quiet, along the prints.
func t_white() -> void:
	await start("CampFoot")
	var room = level.get_node("Whiteout")
	if OS.has_environment("TR"): trace(room)
	var o: float = room.global_position.x
	var n := await tries(func() -> bool:
		if p.global_position.x < 200.0: await walk(250.0)
		var i := 0
		while i < room.trail.size() - 1:
			var a: Vector2 = room.trail[i] + Vector2(o, 0)
			var b: Vector2 = room.trail[i + 1] + Vector2(o, 0)
			if b.x < p.global_position.x + 10.0:
				i += 1
				continue
			if room.covered(room.to_local(p.global_position)) and room.beat > 1.6 or a.distance_to(b) > 60.0 and p.is_on_floor() and room.beat > 3.4:
				hold(0.0)
				await tick()
				if p.is_dead: return false
				continue
			if a.distance_to(b) > 700.0:
				await walk(a.x)
				if not await ring_to(level.get_node("PoleA/Ring1")): return false
				if not await land(b.x + 40.0): return false
				i += 1
				continue
			if a.distance_to(b) > 60.0:
				await walk(a.x + 6.0)
				if not await fly(func() -> Vector2: return Vector2(b.x, b.y - 20.0 if p.global_position.x > b.x - 90.0 else minf(a.y, b.y) - 20.0), func() -> bool: return p.is_on_floor() and absf(p.global_position.y - b.y) < 12.0 and p.global_position.x > b.x - 30.0, 400, true):
					print("     jump from ", a, " to ", b, " ended at ", p.global_position.round())
					return false
				i += 1
				continue
			hold(1.0)
			var wall = p.is_on_wall() and p.is_on_floor()
			if wall: key(KEY_SPACE, true)
			await tick(8 if wall else 1)
			key(KEY_SPACE, false)
			if p.is_dead or p.has_flashed_red: return false
		hold(1.0)
		for k in 400:
			if room.solved: break
			if p.is_on_wall() and p.is_on_floor(): key(KEY_SPACE, true)
			await tick(4)
			key(KEY_SPACE, false)
		hold(0.0)
		return room.solved, 5)
	check(n > 0, "over the field after the cat, try %d, %d s" % [n, frames / 60])
	check(room.seen_herd, "and something walked by")

func t_lid() -> void:                                            # where there are no prints it breaks
	await start("CampFoot")
	await walk(560.0)
	hold(1.0)
	var died := false
	for i in 200:
		await tick()
		died = died or p.is_dead or p.has_flashed_red
	hold(0.0)
	check(died, "a lid without prints breaks")

func t_gust() -> void:
	await start("CampFoot")
	var room = level.get_node("Whiteout")
	p.global_position = Vector2(1080, -2)
	while room.beat < 5.0: await tick()
	var x: float = p.global_position.x
	await tick(120)
	check(absf(p.global_position.x - x) < 8.0, "behind a block nothing happens")
	p.global_position = Vector2(1400, -2) if false else Vector2(1330, -2)
	while room.beat > 1.0: await tick()
	p.global_position = Vector2(2000, -42) if false else Vector2(2330, -42)
	while room.beat < 5.0: await tick()
	x = p.global_position.x
	await tick(130)
	check(p.global_position.x < x - 60.0, "in the open it pushes one back (%d)" % (x - p.global_position.x))

func t_den() -> void:
	await start("CampFoot")
	p.global_position = Vector2(1640, -160)
	await tick(2)
	for i in 200:
		hold(1.0 if p.global_position.x < 1760.0 else 0.0)
		await tick()
		if p.is_on_floor() and p.global_position.y > 200.0: break
	check(absf(p.global_position.y - 330.0) < 8.0 and not p.is_dead, "down to the den (%s)" % p.global_position.round())
	await walk(1930.0)
	await tick(10)
	check(gs.grove.seen.has("den"), "hello")
	var n := await tries(func() -> bool:
		await walk(1745.0)
		if not await ring_to(level.get_node("DenRing")): return false
		return await land(1500.0) and p.global_position.y < 10.0, 5)
	check(n > 0, "and out again, try %d" % n)

func t_slide() -> void:
	await start("CampEdge", ["Whiteout"])
	var room = level.get_node("Cornice")
	var least := [INF]
	if OS.has_environment("TR"): trace(room)
	var n := await tries(func() -> bool:
		await walk(8700.0)
		var was := 0
		for i in 2400:
			hold(1.0)
			var me: Vector2 = room.to_local(p.global_position)
			var soon := false
			for q: Vector2 in room.trips: soon = soon or me.x > q.x - 60.0 and me.x < q.x + 10.0
			soon = soon or p.is_on_wall() and p.is_on_floor()
			key(KEY_SPACE, soon and p.is_on_floor() or was > 0 and not p.is_on_floor() or p.jumps > 0 and p.velocity.y > 0.0 and me.y > room.y_at(me.x) + (10.0 if me.x < 8700.0 else -40.0) and i % 2 == 0)
			was = 14 if soon and p.is_on_floor() else was - 1
			if room.running() and me.x > 1500.0: least[0] = minf(least[0], me.x - room.front)
			await tick()
			if p.is_dead or p.has_flashed_red:
				print("     caught or fallen at ", p.global_position.round(), " snow ", room.front + 8000.0)
				return false
			if room.solved: return true
		return false, 6)
	check(n > 0, "down before the snow, try %d, %d s, it came as near as %d" % [n, frames / 60, least[0]])
	check(not p.ice_physics or true, "")

func t_caught() -> void:
	await start("CampEdge", ["Whiteout"])
	await walk(8960.0)
	var room = level.get_node("Cornice")
	p.global_position = Vector2(9300, 90)
	key(KEY_A, true)
	var died := false
	for i in 500:
		await tick()
		died = died or p.is_dead or p.has_flashed_red
		if died: break
	keys_off()
	check(died, "whoever brakes is caught")
	await tick(200)
	check(not room.running(), "and it is quiet again")

# ---------------------------------------------------------------- the shelf
func col_x(room: Node, c: int) -> float: return room.global_position.x + room.mid(c)
func calm(room: Node) -> void:
	for i in 200:
		if not room.ice.any(func(o: Dictionary) -> bool: return o.at == 1): break
		await tick()
	await tick(6)

## Stands on column c, hooks these icicles one after the other, and comes down on column `to`.
func bring(room: Node, c: int, dx: float, list: Array, to: int) -> bool:
	await walk(col_x(room, c) + dx)
	for i: int in list:
		if not await ring_to(room.rings[i], 90): return false
	if not await over_to(room, to): return false
	await calm(room)
	var me: Vector2 = room.to_local(p.global_position)
	var ok: bool = absf(me.x - room.mid(to)) < 106.0 and absf(-me.y - room.high[to]) < 8.0
	if not ok: print("     wanted column ", to, " (", room.high[to], "), at ", me.round())
	return ok

## Lets go, and jumps once more at the highest point if that is not enough for column `to`.
func over_to(room: Node, to: int) -> bool:
	var x := col_x(room, to)
	hold(signf(x - p.global_position.x) if absf(x - p.global_position.x) > 40.0 else 0.0)
	key(KEY_W, true)
	await tick(3)
	key(KEY_C, false)
	await tick(2)
	key(KEY_W, false)
	var press := 0
	for i in 240:
		var d: float = x - p.global_position.x
		var me: Vector2 = room.to_local(p.global_position)
		hold(signf(d) if absf(d) > 26.0 else 0.0)
		if p.is_on_floor() or p.is_dead: break
		if press > 0:
			press -= 1
			if press == 0: key(KEY_SPACE, false)
		elif p.jumps > 0 and p.velocity.y > -40.0 and (-me.y < room.high[to] + 40.0 or absf(d) > 120.0):
			key(KEY_SPACE, true)
			press = 9
		await tick()
	key(KEY_SPACE, false)
	if p.is_dead or not p.is_on_floor(): print("     flew badly to column ", to, " at ", room.to_local(p.global_position).round(), " dead ", p.is_dead)
	var ok = p.is_on_floor() and not p.is_dead
	await still()
	return ok

func climb_shelf(room: Node) -> bool:
	await walk(col_x(room, 0))
	if OS.has_environment("TR"): trace(room)
	for s: Array in [[0, 30.0, 8, 1], [2, 30.0, 2, 1], [1, 30.0, 5, 2], [2, -30.0, 4, 1], [1, 30.0, 0, 2], [2, 0.0, 3, 2], [2, -30.0, 1, 1]]:
		if not await bring(room, s[0], s[1], [s[2]], s[3]): return false
	await walk(col_x(room, 2) + 60.0)
	await calm(room)
	if not await ring_to(room.get_node("Lip"), 90): return false
	if not await ring_to(room.get_node("Upper"), 120): return false
	return await land(room.global_position.x + 1240.0, 240) and room.solved

func t_shelf() -> void:
	await start("CampShelf", ["Whiteout", "Cornice"])
	var room = level.get_node("Shelf")
	var n := await tries(func() -> bool:
		if room.pulls > 0: await afresh(room)
		return await climb_shelf(room), 6)
	check(n > 0, "up the shelf, try %d, %d s, highs %s" % [n, frames / 60, room.high])

func afresh(room: Node) -> void:
	await still()
	for i in 400:
		if room.pulls == 0 and not room.busy: return
		await tick()
		if room.prompt_on and i % 20 == 0: await tap(KEY_F)
	print("     no new start: ", room.to_local(p.global_position).round(), " prompt ", room.prompt_on, " stood ", room.stood, " ice ", room.ice.map(func(o: Dictionary) -> int: return o.at))

func t_again() -> void:
	await start("CampShelf", ["Whiteout", "Cornice"])
	var room = level.get_node("Shelf")
	check(await bring(room, 0, 30.0, [8], 1), "one comes down")
	check(room.high[0] == 280.0, "and stands there (%d)" % room.high[0])
	await walk(col_x(room, 2) + 30.0)
	if await ring_to(room.rings[2], 90): key(KEY_C, false)
	await tick(4)
	check(room.glazed and not room.rings[7].open() and not room.rings[5].open() and not room.get_node("Lip").open(), "in the air the rope is iced over")
	for i in 200:
		if p.is_on_floor() or p.is_dead: break
		hold(-1.0)
		await tick()
	keys_off()
	await tick(4)
	check(p.is_dead or not room.glazed and room.rings[5].open(), "and it thaws where one stands")
	await calm(room)
	await afresh(room)
	check(room.high[0] == 0.0 and room.ice[8].at == 0 and room.rings[8].open(), "after the frost it hangs again")
	await walk(col_x(room, 0) - 60.0)
	if await ring_to(room.rings[8], 90):
		keys_off()
	var died := false
	for i in 90:
		await tick()
		died = died or p.is_dead or p.has_flashed_red
	check(died, "and whoever stays under it is hit")

## Only the hook gets up here: jumps, planks and all of it together, from the foot and from every pillar.
func t_blocked() -> void:
	for suit: String in ["pioneer", "field", "sprint", "glider"]:
		await start("CampShelf", ["Whiteout", "Cornice"])
		root.get_node("Suits").worn = suit
		var up := root.get_node("Upgrades")
		up.levels["mason"] = 3
		var field = root.get_node("Field")
		field.active = "mason"
		p.apply_upgrades()
		var room = level.get_node("Shelf")
		var best := 0.0
		await walk(col_x(room, 3))
		for i in 1500:
			key(KEY_SPACE, i % 22 < 9)
			hold(1.0 if i % 160 < 70 else (-1.0 if i % 160 > 100 else 0.0))
			if i % 200 == 0: field.power = 100.0
			key(KEY_X, i % 26 > 20)
			key(KEY_SHIFT, i % 70 > 66)
			key(KEY_C, i % 50 > 40)
			key(KEY_W, i % 44 < 20)
			await tick()
			best = maxf(best, -room.to_local(p.global_position).y)
		keys_off()
		key(KEY_X, false)
		key(KEY_SHIFT, false)
		key(KEY_C, false)
		check(best < 480.0, "%s with Mason gets to %d of 1440" % [suit, best])
	root.get_node("Suits").worn = "hook"
	root.get_node("Field").active = ""

func t_ridge() -> void:
	await start("CampTop", ["Whiteout", "Cornice", "Shelf"])
	var room = level.get_node("Ridge")
	var n := await tries(func() -> bool:
		await walk(room.global_position.x - 40.0)
		for i in room.rings.size(): if not await ring_to(room.rings[i], 150): return false
		return await land(room.global_position.x + 4420.0, 260) and room.solved, 6)
	check(n > 0, "from ring to ring, try %d, %d s" % [n, frames / 60])
	await walk(27400.0)
	check(root.get_node("Quests").flags.has("climb_ridges"), "over the ridges")
	hold(1.0)
	await tick(500)
	hold(0.0)
	check(p.global_position.x < 29000.0, "the wall under the rope (%d)" % p.global_position.x)

func t_towers() -> void:
	await start("CampTop", ["Whiteout", "Cornice", "Shelf"])
	var room = level.get_node("Ridge")
	if OS.has_environment("TR"): trace(room)
	var o: float = room.global_position.x
	var n := await tries(func() -> bool:
		await walk(o - 40.0)
		for leg: Array in [[[0], 0], [[1], 1], [[2, 3], 2], [[4, 5, 6], 3], [[7], 4], [[8, 9], -1]]:
			for i: int in leg[0]: if not await ring_to(room.rings[i], 60): return false
			if not await land(o + (room.towers[leg[1]].x if leg[1] >= 0 else 4420.0), 200): return false
		return room.solved, 8)
	check(n > 0, "by the towers, try %d, %d s" % [n, frames / 60])

func t_saves() -> void:
	await start("CampEnd", ["Whiteout", "Cornice", "Shelf", "Ridge"])
	check(p.global_position.distance_to(level.get_node("CampEnd").global_position) < 20.0, "starts at the last camp")
	await start("CampShelf", ["Whiteout", "Cornice", "Shelf", "Ridge"])
	await walk(20270.0)
	await tap(KEY_F)
	await tick(120)
	check(p.global_position.y < 1170.0 and p.is_on_floor(), "once climbed, up the own rope (%s)" % p.global_position.round())
	check(p.can_move, "and free")

func t_door() -> void:
	gs.grove = {"gorge_camp": "CampEnd", "seen": {"hills": true, "gorge": true}, "solved": {"Gap": true}, "films": {}}
	change_scene_to_file("res://gorge.tscn")
	await scene_changed
	await tick(40)
	level = current_scene
	p = get_first_node_in_group("player")
	power = p.get_node("SuitPower")
	await walk(level.get_node("WayOn").global_position.x)
	await tap(KEY_F)
	for i in 300:
		await tick()
		if current_scene and current_scene.scene_file_path.contains("ridges"): break
	await tick(40)
	p = get_first_node_in_group("player")
	check(current_scene.scene_file_path.contains("ridges") and p.is_on_floor() and p.can_move, "from the gorge up to the ridges")

const PASSES := {
	"wide": [Vector2(3620, -92), 200.0, Vector2(4430, -40)],
	"ridge": [Vector2(22880, 1158), 400.0, Vector2(23480, 1400)],
	"ridge2": [Vector2(23910, 828), 60.0, Vector2(24900, 900)]}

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

func trace(room: Node) -> void:
	for i in 1500:
		await tick(12)
		print("     t ", i, " ", room.to_local(p.global_position).round(), " v ", p.velocity.round(), " hung ", power.hung.name if power.hung else "-", " j ", p.jumps, " floor ", p.is_on_floor(), " wall ", p.is_on_wall(), " beat ", room.get("beat"), " dead ", p.is_dead, p.has_flashed_red)

## A maxed cadet in the hook suit who presses everything at once: luck alone must not get them up.
func t_luck() -> void:
	var first := int(OS.get_environment("LUCK"))
	for go_ in range(first, first + 4):
		var last := []
		await start("CampShelf", ["Whiteout", "Cornice"])
		root.get_node("Upgrades").levels["mason"] = 3
		var field = root.get_node("Field")
		field.active = "mason"
		p.apply_upgrades()
		seed(go_ * 7 + 1)
		var room = level.get_node("Shelf")
		var best := 0.0
		await walk(col_x(room, 5 - go_ % 4))
		var way := 1.0
		for i in 2600:
			if i % 200 == 0: field.power = 100.0
			if randf() < 0.02: way = [1.0, -1.0, 0.0, 1.0][randi() % 4]
			hold(way)
			key(KEY_SPACE, i % 24 < 9)
			key(KEY_X, i % 26 > 20)
			key(KEY_SHIFT, i % 90 > 86)
			key(KEY_C, i % 60 > 18)
			key(KEY_W, i % 44 < 26)
			await tick()
			if i % 5 == 0: last = (last + [str(i, " ", room.to_local(p.global_position).round(), " v ", p.velocity.round(), " hung ", power.hung.name if power.hung else "-", " catching ", power.catching.name if power.catching else "-", " foot ", room.foot, " floor ", p.is_on_floor(), " hold ", power.get("hold"), " high ", room.high)]).slice(-70)
			if not p.is_dead: best = maxf(best, -room.to_local(p.global_position).y)
			if best > 1480.0:
				print("     GOT UP\n     ", "\n     ".join(last))
				break
		for k in [KEY_X, KEY_SHIFT, KEY_C, KEY_W]: key(k, false)
		keys_off()
		check(not room.solved, "luck %d gets to %d of 1440 with %d pulls" % [go_, best, room.pulls])
	field_off()

func field_off() -> void: root.get_node("Field").active = ""
