extends "res://Tests/ridges_test.gd"
## Plays ABOVE THE CLOUDS (summit.tscn) with real key presses.
##   godot --headless --fixed-fps 60 --path . --script res://Tests/summit_test.gd -- <new|max> <part> ...
## Parts: rime cellar angels board illari shade notes notesrule cat fidget sky inside saves up mash_<room>

func start(camp: String, solved := []) -> void:
	gs.grove = {"summit_camp": camp, "seen": {"hills": true, "gorge": true, "ridges": true, "summit": true}, "solved": {}, "films": {}}
	for s: String in solved: gs.grove.solved[s] = true
	change_scene_to_file("res://summit.tscn")
	await scene_changed
	await tick(20)
	level = current_scene
	p = get_first_node_in_group("player")
	p.apply_upgrades()
	power = p.get_node("SuitPower")
	await tick(20)
	frames = 0

func quests() -> Node: return root.get_node("Quests")

# ---------------------------------------------------------------- the rime, and the door
func to_stone(r: Node) -> void:
	await walk(r.global_position.x + r.board.x)
	await tap(KEY_F)
	await tick(30)
	check(r.working and not p.can_move, "at the stone")

func cloud_to(r: Node, l: int) -> void:
	for i in 40:
		if r.level == l: break
		await tap(KEY_W if r.level < l else KEY_S)
		await tick(24)
	await tick(30)

func rests(r: Node, list: Array) -> void:
	for l: int in list:
		await cloud_to(r, l)
		await tap(KEY_SPACE)
		await tick(36)

func up_the_ledges(r: Node) -> bool:
	for p_ in r.poles.size():                                            # one ledge up from pole to pole
		var at: Vector2 = Vector2(r.mid(p_), r.at_level(p_ + 2)) + r.global_position
		if not r.hung.has(Vector2i(p_, p_ + 2)): at.y = r.at_level(p_ + 1) + r.global_position.y
		if not await hop_to(at):
			print("     no: pole ", p_, " at ", r.to_local(p.global_position).round(), " wanted ", at - r.global_position)
			return false
	return await hop_to(r.global_position + Vector2(r.far() + 40.0, r.at_level(r.goal_level)))

func t_rime() -> void:
	await start("CampStart")
	var r = level.get_node("Rime")
	await to_stone(r)
	await rests(r, [6])
	check(r.hung.size() == 3, "resting at 6 makes three ledges (%d)" % r.hung.size())
	await tap(KEY_T)
	check(r.hung.is_empty() and r.level == 0, "start again")
	await cloud_to(r, 0)
	await rests(r, Array(r.way))
	print("     ledges ", r.hung.keys())
	await tap(KEY_E)
	await tick(60)
	check(p.can_move and not r.working, "done at the stone")
	await walk(r.global_position.x - 30.0)
	var n := await tries(func() -> bool:
		await walk(r.global_position.x - 40.0)
		return await up_the_ledges(r))
	await tick(20)
	check(n > 0 and r.solved, "over the ledges, try %d, %d s" % [n, frames / 60])
	check(quests().flags.has("climb_rime"), "the quest knows")

func t_cellar() -> void:
	await start("CampStart")
	var r = level.get_node("Rime")
	await walk(r.global_position.x - 40.0)
	hold(1.0)
	await tick(70)
	keys_off()
	await tick(80)
	check(p.global_position.y < 20.0 and p.can_move, "off the edge, and back at the stone %s" % p.global_position.round())
	await to_stone(r)
	await cloud_to(r, -3)
	await tap(KEY_E)
	await tick(60)
	await walk(r.global_position.x - 40.0)
	hold(1.0)
	for i in 200:
		await tick()
		if p.global_position.x > r.global_position.x + 40.0: hold(-0.0)
		if p.global_position.x > r.global_position.x + 90.0: hold(-1.0)
		if p.is_on_floor() and p.global_position.y > 300.0: break
	keys_off()
	check(p.is_on_floor() and absf(p.global_position.y - 450.0) < 8.0, "down on the ledge %s" % p.global_position.round())
	await walk(1250.0)
	await tap(KEY_F)
	await tick(10)
	check(root.get_node("Crew").archive.has("cloud"), "the rings are in the archive")
	await walk(1560.0)
	await tap(KEY_F)
	await tick(30)
	check(p.is_on_floor() and absf(p.global_position.y) < 8.0, "up the rope %s" % p.global_position.round())

func t_angels() -> void:
	await start("CampStart")
	var n := await tries(func() -> bool:
		await walk(-960.0)
		if not await ring_to(level.get_node("ShelfPost/Ring1")): return false
		return await land(-1300.0) and p.global_position.y < -400.0)
	check(n > 0, "up on the shelf, try %d %s" % [n, p.global_position.round()])
	await walk(-1350.0)
	await tap(KEY_F)
	await tick(5)
	check(level.get_node("Angels").found, "four angels")

func t_sky() -> void:
	await start("CampDoor")
	var r = level.get_node("SkyDoor")
	var d = level.get_node("MountainDoor")
	await to_stone(r)
	await rests(r, Array(r.way))
	await tap(KEY_SPACE)
	print("     ledges ", r.hung.keys())
	await tap(KEY_F)
	check(r.sailing, "at the sails")
	for wrong in [true, false]:
		if not wrong:
			await tap(KEY_T)
			await rests(r, Array(r.way))
			await tap(KEY_F)
		for i in r.sails.size():
			for t in 4: if r.pick != i: await tap(KEY_D)
			for t in 12:
				var to: int = 1 if wrong else r.sail_way[i]
				if r.highs[i] == to: break
				await tap(KEY_W if r.highs[i] < to else KEY_S)
		await tap(KEY_SPACE)
		await tick(300)
		check(r.day < 0.0 and r.hung.is_empty() == wrong, "the day %s (%d ledges left)" % ["takes all of it" if wrong else "leaves enough", r.hung.size()])
		if wrong: await tap(KEY_F)
	print("     ledges ", r.hung.keys())
	await tap(KEY_E)
	await tick(60)
	await walk(r.global_position.x - 40.0)
	var n := await tries(func() -> bool:
		await walk(r.global_position.x - 40.0)
		for q: Vector2i in [Vector2i(0, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5)]:
			if not r.hung.has(q): print("     missing ", q)
			if not await hop_to(r.global_position + Vector2(r.mid(q.x), r.at_level(q.y))): return false
		return await hop_to(r.global_position + Vector2(r.far() + 40.0, r.at_level(6))))
	await tick(260)
	check(n > 0 and r.solved and d.open == 1.0, "the door is open, try %d, %d s" % [n, frames / 60])
	await walk(d.global_position.x)
	await tap(KEY_F)
	check(d.said == 1 and quests().flags.has("climb_door"), "a look inside")

# ---------------------------------------------------------------- Illari
func t_board() -> void:                                          # the light board in Alto Cusco, and that there is only one answer
	for l: Dictionary in quests().LIST.climb.locks:
		if l.has("done"): quests().state[l.done] = "done"
		if l.has("flag"): quests().flags[l.flag] = true
	quests().flags.erase("shade_board")
	root.get_node("Trader").landed = true
	for f in ["climb_melts", "shade_called"]: quests().flags[f] = true
	change_scene_to_file("res://cusco.tscn")
	await scene_changed
	await tick(30)
	level = current_scene
	p = get_first_node_in_group("player")
	var b = level.get_node("LightBoard")
	var intro = level.get_node_or_null("IntroCutscene")
	if intro: intro.finish(true)
	for i in 900:
		if p.can_move: break
		await tick()
	print("     free after ", frames, " state ", quests().state.get("climb"), " active ", quests().active("climb"), " flags ", quests().flags.has("shade_called"), quests().flags.has("shade_board"))
	p.global_position = b.global_position + Vector2(0, -4)
	await tick(30)
	await tap(KEY_F)
	print("     paused ", paused, " near ", b.near(), " alpha ", b.prompt.modulate.a, " player ", b.player == p, " inside ", b.is_inside_tree(), " down ", b.key_was_down, " clock ", b.clock)
	check(b.busy, "at the board (%s, can move %s, wanted %s)" % [p.global_position.round(), p.can_move, b.wanted()])
	if not b.busy: return
	for i in 16:
		while b.at.x != i % 4: await tap(KEY_D)
		while b.at.y != i / 4: await tap(KEY_S)
		await tap(KEY_0 + b.ANSWER[i])
	check(b.shown, "every stone in its light")
	await tick(70)
	await tap(KEY_F)
	check(quests().flags.has("shade_board") and p.can_move, "Illari has got to see this")
	var perms := []
	for a in 256:
		var l := [a % 4 + 1, a / 4 % 4 + 1, a / 16 % 4 + 1, a / 64 + 1]
		if l.has(1) and l.has(2) and l.has(3) and l.has(4): perms.append(l)
	var ways := 0
	for q: Array in perms: for w: Array in perms:
		if range(4).any(func(i: int) -> bool: return q[i] == w[i]): continue
		for e: Array in perms:
			if range(4).any(func(i: int) -> bool: return q[i] == e[i] or w[i] == e[i]): continue
			for r: Array in perms: if b.right(q + w + e + r): ways += 1
	check(ways == 1, "there is one answer (%d)" % ways)

func t_illari() -> void:
	var q := quests()
	for f in ["climb_melts", "shade_called", "shade_board", "shade_cord", "shade_illari", "climb_shade"]: q.flags.erase(f)
	await start("CampIce", ["Rime"])
	var s = level.get_node("Shade")
	await walk(4300.0)
	await tick(20)
	check(q.flags.has("climb_melts") and q.shade_talk(true) == "call", "something to tell Illari")
	var panel = load("res://Crew/crew_panel.gd").new()
	level.add_child(panel)
	panel.buoy = level.get_node("Radio")
	for step: Array in [[true, "shade_called"], [false, "shade_cord"], [true, "shade_illari"]]:
		if step[1] == "shade_cord":
			panel.radio = false
			panel.open("illari")
			await process_frame
			panel.close()
			check(not q.flags.has("shade_cord") and q.shade_talk(true) == "", "first the board")
			q.flags["shade_board"] = true
		panel.radio = step[0]
		panel.open("illari")
		await process_frame
		check(q.flags.has(step[1]), step[1])
		panel.close()
		await tick(5)
	await tick(240)
	check(s.here and s.arriving < 0.0 and p.can_move, "Illari comes")

func t_shade() -> void:
	for f in ["climb_melts", "shade_called", "shade_board", "shade_cord", "shade_illari"]: quests().flags[f] = true
	await start("CampIce", ["Rime"])
	var s = level.get_node("Shade")
	check(s.here, "Illari is there")
	await walk(s.global_position.x + s.board.x)
	await tap(KEY_F)
	await tick(60)
	for wrong in [true, false]:
		for i in s.sails.size():
			for t in 6: if s.pick != i: await tap(KEY_D)
			for t in 8:
				var to: int = s.way[i] % 5 + 1 if wrong else s.way[i]
				if s.highs[i] == to: break
				await tap(KEY_W if s.highs[i] < to else KEY_S)
		await tap(KEY_SPACE)
		await tick(320)
		check(s.solved != wrong, "a day over %s sails" % ["wrong" if wrong else "the right"])
	await tick(60)
	await walk(6300.0, 20.0, 900)
	check(p.global_position.x > 6200.0 and p.global_position.y < -890.0 and quests().flags.has("climb_shade"), "over the bridge")
	var ways := 0
	var kit = load("res://Decor/planet1/clouds/shade_kit.gd")
	for k in 3125:
		var hs := PackedInt32Array([k % 5 + 1, k / 5 % 5 + 1, k / 25 % 5 + 1, k / 125 % 5 + 1, k / 625 + 1])
		if range(9).all(func(i: int) -> bool: return kit.safe(s.sails, hs, i, 0, true) and kit.safe(s.sails, hs, i, 0, false)): ways += 1
	check(ways == 1, "one way to hoist them (%d)" % ways)

# ---------------------------------------------------------------- the notes
func over_cornice(r: Node, way: Array) -> bool:
	for i in 4:
		var l: Rect2 = r.ledge(i, way[i])
		hold(1.0)                                          # off the edge onto the lowest, and up from there
		for k in 90:
			await tick()
			if p.global_position.x > r.global_position.x + l.position.x + 50.0: hold(0.0)
			if k > 20 and p.is_on_floor(): break
		await still()
		for k in way[i]:
			key(KEY_SPACE, true)
			await tick(14)
			key(KEY_SPACE, false)
			await tick(60)
		if r.went[i] != way[i]:
			print("     no: gap ", i, " at ", r.to_local(p.global_position).round(), " went ", r.went)
			return false
		await walk(r.global_position.x + l.end.x - 30.0)
		if not await hop_to(r.global_position + Vector2(r.start_of(i) + r.GAP + 40.0, 0)): return p.global_position.x < r.global_position.x and i == 3
		await walk(r.global_position.x + r.start_of(i) + (r.GAP + r.ROCK - 40.0 if i < 3 else r.GAP + 60.0))
	return true

func t_notes() -> void:
	await start("CampShade", ["Rime", "Shade"])
	var r = level.get_node("Notes")
	for i in 4:
		await walk(level.get_node("Growth/Note%d" % i).global_position.x)
		await tap(KEY_F)
	check(range(4).all(func(i: int) -> bool: return gs.grove.seen.has("note%d" % i)), "four notes read")
	await walk(r.global_position.x - 40.0)
	await over_cornice(r, [2, 0, 1, 2])
	await tick(120)
	check(not r.solved and r.fails == 1 and p.can_move, "a wrong way comes down at the end %s" % p.global_position.round())
	var n := await tries(func() -> bool:
		await walk(r.global_position.x - 40.0)
		return await over_cornice(r, [2, 1, 0, 2]))
	await tick(20)
	check(n > 0 and r.solved, "high, middle, low, high, try %d, %d s" % [n, frames / 60])

func t_notesrule() -> void:                                        # exactly one note wrong: only one way over
	var ways := []
	for k in 81:
		var w := [k % 3, k / 3 % 3, k / 9 % 3, k / 27]
		var says := [w[0] == w[3], w[3] > w[0], w[1] < w[0], w[2] < w[1]]
		if says.count(false) == 1: ways.append(w)
	check(ways == [[2, 1, 0, 2]], "one way: %s" % str(ways))

# ---------------------------------------------------------------- the cat
func t_cat() -> void:
	await start("CampSnow", ["Rime", "Shade", "Notes"])
	var r = level.get_node("CatWait")
	await walk(r.global_position.x + r.SEAT.x)
	await tap(KEY_F)
	check(r.sat >= 0.0, "sits down")
	var near := INF
	for i in 2000:
		await tick()
		if r.sat < 0.0: break
		near = minf(near, (r.place(r.sat)[0] as Vector2).distance_to(r.SEAT))
	check(r.bare[3] > 0.0 and near > 100.0 and near < 200.0, "it came as near as %d and went home, %d s" % [near, frames / 60])
	var n := await tries(func() -> bool:
		await walk(r.global_position.x + 20.0 - 200.0)
		for q: Vector2 in r.LEDGES: if not await hop_to(r.global_position + q):
			print("     no: at ", r.to_local(p.global_position).round(), " wanted ", q)
			return false
		return await hop_to(r.global_position + Vector2(-96, -750)) or await hop_to(r.global_position + Vector2(50, -750)))
	await tick(20)
	check(n > 0 and r.solved, "up where the cat went, try %d" % n)

func t_fidget() -> void:
	await start("CampSnow", ["Rime", "Shade", "Notes"])
	var r = level.get_node("CatWait")
	await walk(r.global_position.x + r.SEAT.x)
	await tap(KEY_F)
	await tick(420)
	hold(1.0)
	await tick(20)
	keys_off()
	check(r.sat < 0.0 and r.fled >= 0.0 and r.bare[0] == 0.0, "whoever fidgets sees it run")
	await tick(400)
	await walk(r.global_position.x + r.SEAT.x)
	await tap(KEY_F)
	check(r.sat >= 0.0, "and it comes again")

func t_saves() -> void:
	await start("CampEnd", ["Rime", "Shade", "Notes", "CatWait", "SkyDoor"])
	check(p.global_position.distance_to(level.get_node("CampEnd").global_position) < 60.0, "at the last camp")
	check(level.get_node("MountainDoor").open == 1.0 and level.get_node("CatWait").bare[3] == 1.0 and not level.get_node("Shade").bridge.disabled, "all of it still open")
	check(level.get_node("Rime").hung.size() == 9 or level.get_node("Rime").hung.size() >= 5, "ledges still there (%d)" % level.get_node("Rime").hung.size())
	await walk(level.get_node("SkyDoor").global_position.x + level.get_node("SkyDoor").far() + 60.0)
	check(p.is_on_floor(), "stands")

func t_up() -> void:                                               # from the ridges up here and back
	gs.grove = {"ridge_camp": "CampEnd", "seen": {"ridges": true}, "solved": {}, "films": {}}
	change_scene_to_file("res://ridges.tscn")
	await scene_changed
	await tick(40)
	level = current_scene
	p = get_first_node_in_group("player")
	await walk(level.get_node("WayUp").global_position.x, 20.0, 900)
	await tap(KEY_F)
	await scene_changed
	await tick(40)
	check(current_scene.scene_file_path == "res://summit.tscn", "up the rope into the clouds")
	p = get_first_node_in_group("player")
	check(p.is_on_floor() and quests().flags.has("climb_sky_in") and quests().air == "arcadia", "standing above them")
	await walk(-930.0, 20.0)
	await tap(KEY_F)
	await scene_changed
	await tick(40)
	check(current_scene.scene_file_path == "res://ridges.tscn", "and down again")

## A cadet with everything, who presses everything at once, must not get past a room that isn't solved.
const MASH := {"Rime": ["CampStart", 1460.0, 2790.0, -880.0], "Shade": ["CampIce", 4660.0, 6150.0, -880.0], "CatWait": ["CampSnow", 12440.0, 12520.0, -1640.0], "SkyDoor": ["CampDoor", 14360.0, 15690.0, -2380.0]}
func part(id: String) -> void:
	if not id.begins_with("mash_"):
		await super(id)
		return
	var room := id.trim_prefix("mash_")
	var m: Array = MASH[room]
	for suit: String in ["hook", "sprint", "pioneer"]:
		root.get_node("Suits").worn = suit
		await start(m[0], [])
		root.get_node("Upgrades").levels["mason"] = 3
		var field = root.get_node("Field")
		field.active = "mason"
		p.apply_upgrades()
		seed(hash(id + suit))
		var best := Vector2(-INF, INF)
		var past := false
		p.global_position = Vector2(m[1], level.get_node(room).global_position.y - 2)
		var way := 1.0
		for i in 2400:
			if i % 200 == 0: field.power = 100.0
			if i % 300 == 0 and p.can_move:
				p.global_position = Vector2(m[1] - randf() * 200.0, level.get_node(room).global_position.y - 2)
				p.velocity = Vector2.ZERO
			if randf() < 0.02: way = [1.0, -1.0, 1.0, 1.0][randi() % 4]
			hold(way)
			var pace := 18 + i / 300 * 3
			key(KEY_SPACE, i % pace < 9)
			key(KEY_X, i % (pace + 3) > pace - 2)
			key(KEY_SHIFT, i % 90 > 86)
			key(KEY_C, i % 60 > 18)
			key(KEY_W, i % 44 < 26)
			await tick()
			if p.is_dead or not level.get_node(room).inside(): continue
			if room == "CatWait" and p.global_position.y < -900.0 - 200.0: past = true                 # (nothing to stand on: nobody gets higher than a jump)
			best = Vector2(maxf(best.x, p.global_position.x), minf(best.y, p.global_position.y))
			if p.global_position.x > m[2] and p.global_position.y < m[3]: past = true
		for k in [KEY_X, KEY_SHIFT, KEY_C, KEY_W]: key(k, false)
		keys_off()
		check(not past and not level.get_node(room).solved, "%s with everything in %s: gets to %s, past it is %s" % [room, suit, best.round(), Vector2(m[2], m[3])])
	field_off()

func t_ojos() -> void:                                            # he has something to say about every room, and the dev warps stay where they go
	await start("CampStart")
	var eye = load("res://Field/puzzle_eye.gd").new()
	eye.survey(level)
	for n in ["Rime", "Shade", "Notes", "CatWait", "SkyDoor"]:
		var e: Array = eye.puzzles.filter(func(q: Array) -> bool: return q[0].name == n)
		var said: Dictionary = eye.read(e[0]) if not e.is_empty() else {}
		check(said.has("title") and not (said.get("steps", []) as Array).is_empty(), "%s: %s" % [n, said.get("steps", [["", "nothing"]])[0][1]])
	var warp = level.get_node("DevWarp")
	for i in warp.points.size():
		p.global_position = warp.points[i]
		p.velocity = Vector2.ZERO
		await tick(120)
		check(p.global_position.distance_to(warp.points[i]) < 60.0 and p.can_move, "warp to " + warp.names[i])

## As a player does it: F at the radio, wait for the words, down the list to Illari, F, and hang up again.
func call_illari() -> void:
	await walk(level.get_node("Radio").global_position.x - 20.0)
	await tick(20)
	await tap(KEY_F)
	var panel = level.get_node_or_null("CrewPanel")
	check(panel != null and panel.owns_pause, "the radio answers")
	if panel == null: return
	for page: String in ["ILLARI", "HANG UP"]:
		for i in 40:
			if panel.talk.at_end(): break
			await tap(KEY_F)
		var at := -1
		for i in panel.talk.choices.size(): if panel.talk.choices[i].text.to_upper().begins_with(page) or page == "HANG UP" and i == panel.talk.choices.size() - 1: at = i
		check(at >= 0, "%s is on the list: %s" % [page, panel.talk.choices.map(func(b: Button) -> String: return b.text)])
		if at < 0: return
		for i in 30: if panel.talk.picked != at: await tap(KEY_S)
		await tap(KEY_F)
		await tick(5)
		if not panel.owns_pause: break
	for i in 6:
		if not panel.owns_pause: break
		await tap(KEY_ESCAPE)
	await tick(20)
	check(not panel.owns_pause and p.can_move and not paused, "and hung up")

func t_radio() -> void:
	var q := quests()
	for f in ["climb_melts", "shade_called", "shade_board", "shade_cord", "shade_illari", "climb_shade"]: q.flags.erase(f)
	await start("CampIce", ["Rime"])
	await walk(4300.0)
	await tick(20)
	await call_illari()
	check(q.flags.has("shade_called"), "Illari knows about the ice")
	q.flags["shade_board"] = true
	q.flags["shade_cord"] = true
	await call_illari()
	check(q.flags.has("shade_illari"), "Illari is on the way")
	await tick(240)
	check(level.get_node("Shade").here and p.can_move, "Illari comes")

func t_cord() -> void:                                           # the step in between: F at Illari's in Alto Cusco, once the light board is read
	var q := quests()
	for f in ["shade_cord", "shade_illari"]: q.flags.erase(f)
	for f in ["climb_melts", "shade_called", "shade_board"]: q.flags[f] = true
	root.get_node("Trader").landed = true
	change_scene_to_file("res://cusco.tscn")
	await scene_changed
	await tick(30)
	level = current_scene
	p = get_first_node_in_group("player")
	var intro = level.get_node_or_null("IntroCutscene")
	if intro: intro.finish(true)
	for i in 900:
		if p.can_move: break
		await tick()
	for s in get_nodes_in_group("crew_station") + level.find_children("*", "Node2D", true, false):
		if "role" in s and s.role == "illari":
			p.global_position = s.global_position + Vector2(-10, -4)
			break
	await tick(40)
	await tap(KEY_F)
	await tick(5)
	check(q.flags.has("shade_cord"), "Illari hands over the shadow cord")

func t_again() -> void:                                          # start again from the sails, and after the shut door: there has to be ice every time
	await start("CampDoor")
	var r = level.get_node("SkyDoor")
	await to_stone(r)
	await rests(r, Array(r.way))
	await tap(KEY_F)
	await tap(KEY_W)
	await tap(KEY_T)
	check(not r.sailing and r.hung.is_empty(), "T: no ice, and back at the cloud")
	await rests(r, [5])
	check(r.hung.size() == 3, "ice after T at the sails (%d)" % r.hung.size())
	await tap(KEY_T)
	await tap(KEY_F)
	await tap(KEY_SPACE)
	await tick(300)
	check(not r.sailing, "a day over nothing: back at the cloud")
	await rests(r, Array(r.way))
	check(r.hung.size() > 5, "ice after a lost day (%d)" % r.hung.size())
	await tap(KEY_E)
	await tick(60)
	r.clock = 900.0                                             # a quarter of an hour up here already
	p.global_position = r.global_position + Vector2(r.far() + 60.0, r.at_level(6) - 2.0)
	await tick(30)
	check(not r.solved and r.shut_at > 900.0, "the door is shut, and says so")
	p.global_position = r.global_position + Vector2(-300, -2)
	await tick(30)
	await to_stone(r)
	await tap(KEY_T)
	await rests(r, Array(r.way))
	check(r.hung.size() > 5, "ice after the shut door (%d)" % r.hung.size())
