extends SceneTree
## Run with --headless --fixed-fps 60 --script res://Tests/quest_test.gd -- part   (part: saves, arcadia, tritus, people, terra1, terra2, terra3; none: all)
## Plays the side quests with real key presses, from the first talk to the reward, and checks that everything is kept.
var failures := 0
var p
var quests
var bank

func _initialize():
	create_timer(80, true).timeout.connect(func(): print("TIMEOUT"); quit(99))
	test.call_deferred()

func check(ok, message):
	print("PASS " if ok else "FAIL ", message)
	if not ok: failures += 1

func frames(n):
	for i in n: await process_frame

func key(code, down):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await frames(3)

func tap(code):
	await key(code, true)
	await key(code, false)

func go(path):
	root.get_node("Trader").landed = true      # (he comes down somewhere at random: not in the middle of a test)
	change_scene_to_file(path)
	await scene_changed
	await frames(12)
	var intro = current_scene.get_node_or_null("Gameplay/IntroCutscene")
	if intro == null: intro = current_scene.get_node_or_null("IntroCutscene")
	if intro: intro.finish(true)
	await frames(20)
	p = current_scene.get_node("Player")
	for k in 600:                          # (a train may still be pulling in)
		if p.can_move: break
		await process_frame

func stand(at):
	p.global_position = at
	p.velocity = Vector2.ZERO
	await frames(10)

func leave():               # out of a talk, page by page (one ESC more would open the menu)
	for k in 5:
		if not paused: break
		await tap(KEY_ESCAPE)

func press(text):          # an answer in a talk, or a button on the crew panel ("NEW QUEST: x", "DONE: x": a quest with that mark)
	var mark := "!" if text.begins_with("NEW QUEST: ") else ("?" if text.begins_with("DONE: ") else "")
	text = text.trim_prefix("NEW QUEST: ").trim_prefix("DONE: ")
	var panel = current_scene.get_node("CrewPanel")
	for b in panel.page.find_children("*", "Button", true, false):
		if mark != "" and panel.talk.icons[panel.talk.choices.find(b)] != mark: continue
		if text in b.text and not b.disabled:
			b.pressed.emit()
			await frames(3)
			return true
	return false

func talk(who):
	await stand(current_scene.get_node(who).global_position + Vector2(20, -2))
	await tap(KEY_F)

func take_on(who, ids):
	for id in ids:
		await talk(who)
		check(await press("NEW QUEST: " + quests.LIST[id].title), who + " offers " + id)
		check(await press("I'LL DO IT") and quests.active(id), "taken on: " + id)
		await leave()
		check(not paused, "and the panel closes")

func paid(id, coins, style):
	return quests.done(id) and bank.coins >= coins + quests.LIST[id].coins and bank.style_coins == style + quests.LIST[id].style

func test():
	quests = root.get_node("Quests")
	bank = root.get_node("GameState")
	var part = OS.get_cmdline_user_args()
	if part.is_empty() or "saves" in part: await saves()
	if part.is_empty() or "arcadia" in part: await arcadia()
	if part.is_empty() or "tritus" in part: await tritus()
	if part.is_empty() or "people" in part: await people()
	if part.is_empty() or "terra1" in part: await terra1()
	if part.is_empty() or "terra2" in part: await terra2()
	if part.is_empty() or "terra3" in part: await terra3()
	if part.is_empty() or "capsules" in part: await capsules()
	print("QUEST FAILURES: ", failures)
	quit(failures)

## Strikes while the needle is in the green; with care, only once it has cooled.
func drill(c, most, care):
	for k in most:
		if not c.busy: break
		if c.needle > c.zone + 8.0 and c.needle < c.zone + c.ZONES[c.hits] - 8.0 and c.flare <= 0.0 and (not care or c.heat < 0.5): await tap(KEY_F)
		else: await process_frame

func saves():
	var keep = root.get_node("Progress")
	var up = root.get_node("Upgrades")
	var field = root.get_node("Field")
	var crew = root.get_node("Crew")
	check(not bank.saving, "a test never touches the real save")
	bank.add_coins(200)
	bank.add_style(9)
	bank.taken["res://x.tscn:Coin"] = true
	check(up.buy("ojos") and up.buy("finch") and up.buy("move_speed"), "bought something")
	field.equip("finch", 0)
	crew.record("arrival", "words")
	crew.visit(2)
	crew.toggle_fitting("nook")
	bank.planets_reached["arcadia"] = true
	quests.accept("spare")
	quests.collect("spare", "EmberCrystal1")
	quests.saw("CRACKED HELMET")
	var before = JSON.stringify(keep.pack())
	var coins = bank.coins
	bank.saving = true
	bank.save_path = "user://test_planets.json"
	keep.path = "user://test_progress.json"
	keep.touch()
	await create_timer(1.3).timeout
	check(FileAccess.file_exists(keep.path), "saved by itself a second later")
	keep.unpack({})
	check(bank.coins == 0 and up.levels.is_empty() and quests.state.is_empty() and field.active == "", "forgotten")
	keep.load_all()
	check(JSON.stringify(keep.pack()) == before, "everything comes back the same")
	check(bank.coins == coins and up.get_level("ojos") == 1 and field.active == "finch" and field.support == "ojos", "coins, upgrades and drones")
	check(quests.active("spare") and quests.step("spare", 0) == [1, 3] and crew.cities.has(2) and crew.installed.get("nook") == true, "quests and the crew deck")
	var f = FileAccess.open(keep.path, FileAccess.WRITE)
	f.store_string("{ half a fi")
	f.close()
	keep.load_all()
	check(bank.coins == coins and FileAccess.file_exists(keep.path + ".broken"), "a broken file does no harm and is put aside")
	f = FileAccess.open(keep.path, FileAccess.WRITE)
	f.store_string('{"coins": -5, "upgrades": {"ojos": 99, "nothing": 3}, "main": "mason", "quests": {"state": {"gone": "active"}, "tracked": "gone"}}')
	f.close()
	keep.load_all()
	check(bank.coins == 0 and up.get_level("ojos") == 3 and not up.levels.has("nothing") and field.active == "" and quests.state.is_empty(), "odd values are put right")
	keep.start_over()
	check(bank.planets_reached.is_empty() and quests.xp == 0 and up.levels.is_empty(), "a new game forgets it all")
	for n in [keep.path, keep.path + ".broken", bank.save_path]: DirAccess.remove_absolute(n)
	bank.saving = false

func arcadia():
	quests.unpack({})
	bank.planets_reached.clear()
	await go("res://Ship/crew_deck.tscn")
	check(quests.badge("mira") == "" and quests.badge("ivo") == "", "nothing on offer before ARCADIA")
	bank.planets_reached["arcadia"] = true
	check(quests.badge("mira") == "!" and quests.badge("ivo") == "!", "both have something new")
	await take_on("Mira", ["spare"])
	await take_on("Ivo", ["signals"])
	check(not quests.offered("number07"), "number 07 waits for a rank")
	await go("res://planet_1.tscn")
	check(quests.watched.size() >= 5, "puzzles being watched: %d" % quests.watched.size())
	await tap(KEY_L)
	var book = quests.get_child(0)
	check(paused and book.owns_pause and book.shown == ["arcadia", "spare", "signals"], "the log lists the story and both quests")
	await tap(KEY_S)
	await tap(KEY_J)
	check(book.picked != "" and not current_scene.get_node("FieldKit").owns_pause, "no other screen opens over it")
	await tap(KEY_L)
	check(not paused, "and closes")
	for i in [1, 2, 3]:
		var c = current_scene.get_node("Gameplay/EmberCrystal%d" % i)
		await stand(c.global_position + Vector2(-20, -4))
		await frames(30)
		check(p.is_on_floor() and absf(p.global_position.y - c.global_position.y) < 5.0, "crystal %d stands on the ground: %d" % [i, p.global_position.y - c.global_position.y])
		await tap(KEY_F)
		check(c.busy and not p.can_move, "drilling")
		if i == 1:
			while c.needle > c.zone - 12.0 and c.needle < c.zone + 56.0: await process_frame
			await tap(KEY_F)
			check(c.hits == 0 and c.busy, "a miss doesn't count")
			await tap(KEY_ESCAPE)
			check(not c.busy and p.can_move and not quests.has("spare", c.name), "ESC puts the drill away")
			await tap(KEY_F)
		if i == 2:
			await drill(c, 200, false)
			check(c.flare > 0.0 or c.heat > 0.5, "in a hurry it gets hot: %d%%" % (c.heat * 100.0))
		if i == 3:
			await drill(c, 900, false)
			await frames(100)
			check(c.broken > 0.0 and not quests.has("spare", c.name) and p.can_move, "with nothing under it, it breaks")
			await frames(200)
			await stand(c.global_position + Vector2(c.cart - 60.0, -4))
			await frames(20)
			await key(KEY_D, true)
			for k in 600: if c.cart < 112.0: await process_frame
			await key(KEY_D, false)
			await frames(20)
			check(absf(c.cart - 118.0) < 24.0, "the cart rolls to where the stones land: %d" % c.cart)
			await stand(c.global_position + Vector2(-20, -4))
			await frames(20)
			await tap(KEY_F)
		await drill(c, 1500, true)
		for k in 120: if not quests.has("spare", c.name): await process_frame
		check(quests.has("spare", c.name) and p.can_move, "crystal %d is out" % i)
		await frames(6)
		await tap(KEY_F)
		check(not c.busy, "only once")
	check(quests.ready_to_hand_in("spare"), "three crystals")
	for i in [1, 2, 3]:
		var b = current_scene.get_node("Gameplay/AstraBeacon%d" % i)
		await stand(b.global_position + Vector2(-24, -14))
		await frames(30)
		check(p.is_on_floor() and absf(p.global_position.y - b.global_position.y) < 5.0, "beacon %d stands on the ground: %d" % [i, p.global_position.y - b.global_position.y])
		await tap(KEY_F)
		check(b.busy and b.match_now() < 0.5, "beacon %d is noise at first" % i)
		for k in 1500:
			if b.told: break
			for c in [[KEY_D, b.mine.x < b.crests - 0.08], [KEY_A, b.mine.x > b.crests + 0.08], [KEY_W, b.mine.y < b.height - 0.02], [KEY_S, b.mine.y > b.height + 0.02]]:
				if Input.is_physical_key_pressed(c[0]) != c[1]:
					var e := InputEventKey.new()
					e.physical_keycode = c[0]
					e.keycode = c[0]
					e.pressed = c[1]
					Input.parse_input_event(e)
			await process_frame
		for c in [KEY_A, KEY_D, KEY_W, KEY_S]: await key(c, false)
		check(b.told and b.words_now() == b.message, "tuned in with the keys")
		await tap(KEY_F)
		check(not b.busy and p.can_move and quests.has("signals", b.name), "heard and closed")
	var before: int = quests.xp
	for w in quests.watched: if w[2] == "THE CHIME GATE": w[0].solved = true
	await frames(40)
	check(quests.xp == before + 25 and quests.rank() == (1 if quests.xp >= 120 else 0), "a solved puzzle gives 25 XP")
	if quests.xp < 80: quests.earn("test", 80, "")
	await go("res://Ship/crew_deck.tscn")
	check(quests.badge("mira") == "?" and quests.badge("ivo") == "?", "both wait for what was found")
	for e in [["Mira", "spare"], ["Ivo", "signals"]]:
		var c: int = bank.coins
		var s: int = bank.style_coins
		await talk(e[0])
		check(await press("DONE: " + quests.LIST[e[1]].title) and paid(e[1], c, s), "handed in and paid: " + e[1])
		await leave()
	await take_on("Mira", ["number07"])
	await go("res://planet_1.tscn")
	for n in current_scene.get_node("Gameplay").get_children():
		if n.get("archive_id") != null and n.title in ["ARRO // DROP POD 07 // FLIGHT RECORDER", "CRACKED HELMET", "ASTRA-4 // FIELD TABLET // MINER OKONJO"]:
			n.open()
			n.close()
	check(quests.ready_to_hand_in("number07") and quests.read.size() >= 3, "both pieces of number 07")

func tritus():
	quests.unpack({"xp": 100})
	bank.planets_done["arcadia"] = true
	bank.planets_reached["arcadia"] = true
	bank.planets_reached["tritus"] = true
	await go("res://Ship/crew_deck.tscn")
	await frames(40)
	check(quests.done("arcadia"), "a story finished before counts")
	await take_on("Ivo", ["shrimp", "day31"])
	await go("res://tritus.tscn")
	var space = root.world_2d.direct_space_state
	for i in [1, 2, 3]:
		var s = current_scene.get_node("Gameplay/RatliaShrimp%d" % i)
		for q in s.perches:
			var probe := PhysicsPointQueryParameters2D.new()
			probe.position = q
			check(space.intersect_point(probe).is_empty(), "open water at %s" % q)
		await stand(s.global_position + Vector2(-150, 25))
		var was: int = s.perch
		for k in 60:
			p.velocity.x = 320.0
			await process_frame
			if s.perch != was: break
		check(s.perch != was, "shrimp %d flees from a rush" % i)
		await frames(150)
		for k in 420:                                     # drift in
			if s.near(): break
			var to: Vector2 = s.global_position + Vector2(-30, 25) - p.global_position
			p.velocity = Vector2.ZERO
			p.global_position += to.limit_length(1.0)
			await process_frame
		check(s.near() and s.fear < 0.6, "it lets a calm cadet near")
		p.velocity = Vector2.ZERO
		await tap(KEY_F)
		check(quests.has("shrimp", s.name), "shrimp %d is in the jar" % i)
	quests.saw("ASTRA-4 // FIELD TABLET // MINER OKONJO")
	for n in current_scene.get_node("Gameplay").get_children():
		if n.get("archive_id") != null and n.title == "ASTRA-4 LOG":
			n.open()
			n.close()
	await go("res://Ship/crew_deck.tscn")
	await talk("Ivo")
	check(await press("DONE: DAY 31"), "ready to answer")
	check(await press("ONE OF THE DATES") and not quests.done("day31"), "a wrong answer costs nothing")
	check(await press("SPLIT UP") and quests.done("day31"), "the right one ends it")
	await tap(KEY_ESCAPE)
	check(await press("DONE: RATLIA") and quests.done("shrimp"), "shrimp handed in")
	await leave()
	check(not paused, "all closed")

# ---------------------------------------------------------------- the people of TERRA and their ten quests
const HOMES := {"Wen": "terra", "Illari": "cusco", "Marisol": "cape", "Astrid": "nordhavn", "Samir": "solhara", "Nila": "cape"}

func fresh(all := true):
	quests.unpack({"xp": 250 if all else 0})
	if all: for planet in ["arcadia", "tritus"]: bank.planets_reached[planet] = true

func node(path): return current_scene.get_node(path)

## Stand at something of a quest; it must be on real ground.
func at(n, off := -20.0):
	await stand(n.global_position + Vector2(off, -4))
	await frames(25)
	check(p.is_on_floor() and absf(p.global_position.y - n.global_position.y) < 6.0, "%s stands on the ground: %d" % [n.name, p.global_position.y - n.global_position.y])

func through(door, room):
	await at(door, -4.0)
	await tap(KEY_F)
	await frames(80)
	check(node(room).inside and p.can_move and p.is_on_floor(), "through the door into " + room)

func hand(who, id):
	if not current_scene.has_node(who): await go("res://%s.tscn" % HOMES[who])
	var c: int = bank.coins
	var s: int = bank.style_coins
	check(quests.ready_to_hand_in(id) and quests.badge(who.to_lower()) == "?", id + " is ready to hand in")
	await talk(who)
	check(await press("DONE: " + quests.LIST[id].title), "handing it in")
	if quests.LIST[id].has("dial"):
		check(await press("THE NUMBER IS 0") and not quests.done(id), "a wrong number costs nothing")
		for k in quests.LIST[id].dial: await press("ONE MORE")
		check(await press("THE NUMBER IS %d" % quests.LIST[id].dial), "the right number")
	elif quests.LIST[id].has("ask"):
		check(await press(quests.LIST[id].answers[0]) and not quests.done(id), "a wrong answer costs nothing")
		check(await press(quests.LIST[id].answers[quests.LIST[id].right]), "the right answer")
	check(paid(id, c, s), "paid: " + id)
	await leave()
	check(not paused and p.can_move, "back in the street")

func people():
	fresh(false)
	bank.planets_reached.clear()
	var names := 0
	for who in HOMES:
		await go("res://%s.tscn" % HOMES[who])
		await frames(30)
		var n = node(who)
		check(n.role == who.to_lower() and quests.badge(n.role) == ("!" if who not in ["Samir", "Illari", "Nila"] else ""), who + " is there, something new: '%s'" % quests.badge(n.role))
		await at(n, 24.0)
		await tap(KEY_F)
		check(paused and current_scene.has_node("CrewPanel"), "they talk")
		await tap(KEY_ESCAPE)
		check(not paused, "and stop")
		for v in node("Vendors").get_children(): check(absf(v.global_position.x - n.global_position.x) > 200.0 or absf(v.global_position.y - n.global_position.y) > 200.0, "clear of " + v.name)
		names += 1
	check(names == 6 and quests.ids("side").size() == 38, "six people, thirty-eight side quests")
	for id in quests.ids("side"):
		var from: String = quests.LIST[id].from
		check(FileAccess.file_exists("res://Quests/quests.gd") and quests.LIST[id].text.length() < 430, "%s (%s): %d letters" % [id, from, quests.LIST[id].text.length()])
	check(not quests.offered("oldline") and not quests.offered("signs") and not quests.offered("engine") and not quests.offered("capsules"), "some wait for a rank, a quest or a planet")
	# doors of quests not taken yet stay shut
	await go("res://nordhavn.tscn")
	await at(node("ColdIn"), 0.0)
	await tap(KEY_F)
	await frames(80)
	check(not node("ColdStore").inside, "the cold store is shut without the quest")
	# the log with everything in it
	for id in quests.ids("side"): quests.state[id] = "active"
	await tap(KEY_L)
	var book = quests.get_child(0)
	var seen := {}
	for i in book.shown.size():
		var r = book.rows[book.shown.find(book.picked)]
		seen[book.picked] = r.visible and r.position.y + r.size.y < 530.0 and book.foot < 494.0
		await tap(KEY_S)
	check(seen.size() == book.shown.size() and seen.values().all(func(v): return v), "every quest can be reached in the log: %d" % seen.size())
	await tap(KEY_L)

## Wen, and the parcels in all the cities; the old line.
func terra1():
	fresh()
	await go("res://terra.tscn")
	await take_on("Wen", ["line"])
	check(not quests.offered("oldline"), "the old line comes after the parcels")
	for e in [["cusco", "Parcel1"], ["cape", "Parcel2"], ["nordhavn", "Parcel3"], ["solhara", "Parcel4"]]:
		await go("res://%s.tscn" % e[0])
		await at(node(e[1]))
		await tap(KEY_F)
		check(node(e[1]).busy and not quests.has("line", e[1]), "looking inside")
		await frames(50)
		await tap(KEY_F)
		check(quests.has("line", e[1]) and p.can_move, "parcel in " + e[0])
		if e[0] == "cape": await offer(node("Artist/Owner"), "Parcel2", false)
		if e[0] == "cape": await offer(node("Artist/Owner"), "Parcel1", true)
	check(quests.step("line", 0) == [4, 4] and quests.step("line", 1) == [1, 4], "found and given are counted apart: %s %s" % [quests.step("line", 0), quests.step("line", 1)])
	await go("res://nordhavn.tscn")
	await offer(node("Hands/Counter/Owner"), "Parcel3", false)
	await offer(node("Hands/Painter/Owner"), "Parcel2", true, -12.0)
	await go("res://cusco.tscn")
	await offer(node("Weaver/Owner"), "Parcel3", true)
	await go("res://terra.tscn")
	var street = node("Passers")
	var kid = street.all.filter(func(o): return o.who == 7)[0]
	for k in 1200: if street.shown(kid) < 1.0: await process_frame
	await stand(Vector2(kid.x, -4))
	for k in 60:
		p.global_position.x = kid.x
		await process_frame
		if node("Passers/Owner").who == "child": break
	await offer(node("Passers/Owner"), "Parcel4", true, 0.0, false)
	check(street.held == null, "and the child walks on")
	check(quests.ready_to_hand_in("line"), "all four are where they belong")
	await hand("Wen", "line")
	await take_on("Wen", ["oldline"])
	await through(node("OldLineDown"), "OldLine")
	check(quests.step("oldline", 0) == [1, 1], "the first step is done by going in")
	var box = node("SwitchBox")
	await at(box)
	await tap(KEY_F)
	check(box.busy and not box.flow(), "no power at first")
	check(await rails(box), "the power gets through")
	await tap(KEY_F)
	check(not box.busy and p.can_move and quests.ready_to_hand_in("oldline"), "closed, done")
	await frames(120)
	check(node("OldLine").lit > 0.9, "the lamps are on")
	await through_back(node("OldLineUp"), "OldLine")
	await hand("Wen", "oldline")

## Shows somebody a parcel; theirs or not.
func offer(o, what, right, off := -20.0, walk := true):
	if walk: await stand(o.global_position + Vector2(off, -4))
	if walk: await frames(25)
	await tap(KEY_F)
	check(o.busy, "asks the " + o.who)
	for k in 4: if o.busy and o.bag()[o.pick] != what: await tap(KEY_D)
	await tap(KEY_F)
	check(o.won == right, "%s for the %s: %s" % [what, o.who, o.says.left(30)])
	await tap(KEY_F if right else KEY_ESCAPE)
	check(not o.busy and p.can_move and quests.has("line", "to_" + o.who) == right, "and goes on")

func through_back(door, room):
	await at(door, 0.0)
	await tap(KEY_F)
	await frames(80)
	check(not node(room).inside and p.can_move and p.is_on_floor(), "and back out of " + room)

## Finds a way through the pieces, then turns them with the keys.
func rails(box):
	var ways := []
	var walk := func(me, q, from, path):
		if not ways.is_empty() or q.x < 0 or q.y < 0 or q.x >= box.COLS or q.y >= box.ROWS or path.any(func(e): return e[0] == q): return
		var k: String = box.PIECES[q.y][q.x]
		if k == ".": return
		for out in ([(from + 2) % 4] if k == "-" else [(from + 1) % 4, (from + 3) % 4]):
			if q == Vector2i(box.COLS - 1, 2) and out == 1:
				if ways.is_empty(): ways.append(path + [[q, from, out]])
				continue
			me.call(me, q + box.SIDES[out], (out + 2) % 4, path + [[q, from, out]])
	walk.call(walk, Vector2i(0, 1), 3, [])
	if ways.is_empty(): return false
	for e in ways[0]:
		while box.pick.x < e[0].x: await tap(KEY_D)
		while box.pick.x > e[0].x: await tap(KEY_A)
		while box.pick.y < e[0].y: await tap(KEY_S)
		while box.pick.y > e[0].y: await tap(KEY_W)
		for k in 4:
			if box.won: return true
			var two = box.ends(e[0])
			if e[1] in two and e[2] in two: break
			await tap(KEY_F)
	return box.won

## Illari and Samir: the signs, the mirrors, the engine, the feathers.
func terra2():
	fresh()
	await go("res://cusco.tscn")
	await take_on("Illari", ["signs", "sunroom"])
	for e in [["cusco", "Sign1"], ["nordhavn", "Sign2"], ["solhara", "Sign3"]]:
		if not current_scene.has_node(e[1]): await go("res://%s.tscn" % e[0])
		await at(node(e[1]))
		var stone = node(e[1])
		await tap(KEY_F)
		check(stone.busy and stone.PLACES[stone.kind].size() == Array(stone.marks).reduce(func(a, b): return a + b), "as many marks as it should have")
		if stone.kind == 0:
			var sides := {}
			var day = load("res://Decor/terra/city_day.gd")
			day.hour = 210.0
			await key(KEY_D, true)
			for k in 500:
				if stone.lowness() > 0.9: sides[stone.sun() < 0.5] = true
				await process_frame
			await key(KEY_D, false)
			check(sides.size() == 2, "the sun gets low on both sides while D is held: %s" % [sides.keys()])
		if stone.kind == 2:
			await tap(KEY_A)
			await tap(KEY_D)
			await frames(90)
			check(stone.wind == Vector2.ONE, "both shutters stand open")
		await tap(KEY_F)
		if stone.group > 0: await tap(KEY_F)
		check(not stone.won and stone.group == 0, "nothing counted, nothing won")
		for m in stone.marks:
			for k in m: await tap(KEY_W)
			await tap(KEY_F)
		check(stone.won, "counted in " + e[0])
		await tap(KEY_F)
	await hand("Illari", "signs")
	await go("res://solhara.tscn")
	await take_on("Samir", ["feathers", "engine"])
	await feather(node("Feather3"))
	await through(node("SandIn"), "EngineHall")
	var ask = node("Asker")
	await at(ask)
	await tap(KEY_F)
	for k in [KEY_3, KEY_1, KEY_0, KEY_8, KEY_1, KEY_1, KEY_F]: await tap(k)
	check(ask.busy and not ask.won and ask.told == 2, "a wrong number: %d of three turn" % ask.told)
	for k in 2: await tap(KEY_A)
	await tap(KEY_S)
	await tap(KEY_F)
	check(ask.won, "31, 07, 11")
	await tap(KEY_F)
	await through_back(node("SandOut"), "EngineHall")
	await hand("Samir", "engine")
	await go("res://cape.tscn")
	await feather(node("Feather2"))
	await go("res://planet_1.tscn")
	await feather(node("Gameplay/Feather1"))
	await through(node("Gameplay/MirrorIn"), "Gameplay/MirrorRoom")
	var m = node("Gameplay/SunMirrors")
	check(m.to_pull() == [1, 2, 3] and not m.trace(), "three levers to pull: %s" % [m.to_pull()])
	var wins := 0
	for n in 32:                          # only one way to set the levers brings the light home
		var keep = m.lean.duplicate()
		for i in 5: if n >> i & 1: m.turn(i)
		wins += int(m.trace())
		m.lean = keep
	m.trace()
	check(wins == 1, "ways to solve it: %d" % wins)
	for i in m.to_pull():
		await stand(m.global_position + Vector2(m.LEVERS[i][0], -2))
		await frames(20)
		await tap(KEY_F)
	check(m.solved and quests.has("sunroom", "lens"), "the light is on the lens")
	await through_back(node("Gameplay/MirrorOut"), "Gameplay/MirrorRoom")
	await hand("Samir", "feathers")
	await hand("Illari", "sunroom")

## Runs a feather's trail: first too slow, then by hand of the test.
func feather(f):
	await at(f)
	await tap(KEY_F)
	check(f.on == 0, f.name + " starts a trail")
	f.left = 0.05
	await frames(10)
	check(f.on < 0 and not f.gone(), "it goes out when one is slow")
	await tap(KEY_F)
	var far := 0.0
	var from: Vector2 = Vector2.ZERO
	var space = root.world_2d.direct_space_state
	for t in f.trail:
		far += from.distance_to(t)
		from = t
		var q := PhysicsRayQueryParameters2D.create(f.global_position + t, f.global_position + t + Vector2(0, 400), p.collision_mask)
		q.exclude = [p.get_rid()]
		var hit = space.intersect_ray(q)
		check(not hit.is_empty() and hit.position.y - f.global_position.y - t.y < 215.0 and hit.position.y - f.global_position.y - t.y > 30.0, "a light %d over the ground" % (hit.position.y - f.global_position.y - t.y if not hit.is_empty() else -1))
		p.velocity = Vector2.ZERO
		p.global_position = f.global_position + t + Vector2(0, 25)
		await frames(3)
	check(f.gone(), "%s: caught, %.1f s of running, %.1f allowed" % [f.name, far / 400.0, f.limit])
	check(far / 400.0 < f.limit * 0.75, "and it can be done without upgrades")

## Marisol and Astrid: fuel, capsules, ice, postcards.
func terra3():
	fresh()
	await go("res://cape.tscn")
	await take_on("Marisol", ["fuel", "capsules"])
	var stand_ = node("FuelStand")
	await at(stand_)
	await tap(KEY_F)
	check(stand_.advice() == "NOW 1 INTO 2", "Ojos knows the first pour")
	for k in 12:
		if stand_.won: break
		var a: String = stand_.advice()
		await tap(KEY_1 + int(a[4]) - 1)
		await tap(KEY_1 + int(a[11]) - 1)
	check(stand_.won and stand_.pours == 6, "4 in %d pours" % stand_.pours)
	await tap(KEY_F)
	check(not get_first_node_in_group("rocket_launch").ready_to_go(), "and the rocket goes")
	await hand("Marisol", "fuel")
	await go("res://nordhavn.tscn")
	await take_on("Astrid", ["cold", "photos"])
	await photo(node("Camera1"))
	await through(node("ColdIn"), "ColdStore")
	for i in [1, 2, 3]:
		var d = node("CraneDesk%d" % i)
		await at(d)
		await tap(KEY_F)
		var way = d.way_out()
		for w in way:
			await tap({"LEFT": KEY_A, "RIGHT": KEY_D, "UP": KEY_W, "DOWN": KEY_S}[w])
			await frames(60)
		check(d.won, "desk %d: %d slides, %s" % [i, way.size(), ", ".join(way)])
		await tap(KEY_F)
	await through_back(node("ColdOut"), "ColdStore")
	await hand("Astrid", "cold")
	for i in [1, 2, 3]: quests.collect("capsules", "LostCapsule%d" % i)          # (see capsules())
	await go("res://cusco.tscn")
	await photo(node("Camera2"))
	await go("res://solhara.tscn")
	await photo(node("Camera3"))
	await hand("Marisol", "capsules")
	await hand("Astrid", "photos")

## Three capsules, three ways up.
func capsules():
	fresh()
	quests.state["capsules"] = "active"
	await go("res://tritus.tscn")
	for i in [1, 2, 3]:
		var c = node("Gameplay/LostCapsule%d" % i)
		await stand(c.global_position + Vector2(-500, -200))
		c.ping = 0.0
		await frames(4)
		check(c.ring >= 0.0, "the sonar hears capsule %d" % i)
		var space = root.world_2d.direct_space_state
		var probe := PhysicsPointQueryParameters2D.new()
		probe.position = c.global_position + Vector2(-20, -50)
		check(space.intersect_point(probe).is_empty(), "it lies in the open")
		if i < 3:
			await stand(c.global_position + Vector2(-20, -30))
			await tap(KEY_F)
			check(c.busy, "opened")
		if i == 1: await lift_bag(c)
		if i == 2: await old_fins(c)
		if i == 3: await lure_away(c)
		check(quests.has("capsules", c.name) and p.can_move and c.rise >= 0.0, "capsule %d is on its way up" % i)
	check(quests.ready_to_hand_in("capsules"), "all three are up")

## Full of air it bursts; let out in time, it gets there.
func lift_bag(c):
	await key(KEY_W, true)
	for k in 900: if c.burst <= 0.0: await process_frame
	await key(KEY_W, false)
	check(c.burst > 0.0 and not c.won, "nothing but air in: it bursts at %d m" % c.depth)
	var held := 0
	for k in 4000:
		if c.won: break
		var want := KEY_W if c.speed < 1.8 and c.swell() < 1.25 and c.burst <= 0.0 else (KEY_S if c.speed > 2.6 else 0)
		if want != held:
			if held: await key(held, false)
			if want: await key(want, true)
			held = want
		await process_frame
	if held: await key(held, false)
	check(c.won, "with care it reaches the top: %d m left" % c.depth)
	await tap(KEY_F)

func old_fins(c):
	await tap(KEY_F)
	for k in 600: if c.drift >= 0.0: await process_frame
	check(not c.won and c.said != "", "as they stand, it gets stuck")
	var turned := 0
	for n in 8:
		var i: int = c.wrong_fin()
		if i < 0: break
		while c.chosen != i: await tap(KEY_D)
		await tap(KEY_W if c.tilts[i] == 1 else KEY_S)
		turned += 1
	check(turned >= 3, "fins to turn over: %d" % turned)
	await tap(KEY_F)
	for k in 700: if not c.won: await process_frame
	check(c.won, "it drifts to the float")
	await tap(KEY_F)

func lure_away(c):
	await frames(30)
	check(is_instance_valid(c.guard), "something lives there")
	await stand(c.global_position + Vector2(-20, -30))
	await key(KEY_F, true)
	await frames(60)
	await key(KEY_F, false)
	check(c.dug == 0.0, "no digging while it is about")
	await stand(c.global_position + Vector2(480, -260))
	await frames(4)
	await tap(KEY_F)
	check(c.bait != Vector2.INF, "the sonar stays behind")
	await stand(c.global_position + Vector2(-20, -30))
	await key(KEY_F, true)
	var n := 0
	for k in 900:
		if quests.has("capsules", c.name): break
		p.global_position = c.global_position + Vector2(-20, -30)
		n += 1
		await process_frame
	await key(KEY_F, false)
	check(quests.has("capsules", c.name) and n > 190, "dug out while it looks the other way, %d frames" % n)

func photo(c):
	await at(c)
	await tap(KEY_F)
	check(c.busy, "waiting for the hour")
	for k in 700:
		if c.phase == 2: break
		await process_frame
	check(c.phase == 2 and load("res://Decor/terra/city_day.gd").amount(c.hour) > 0.9, "it is the right hour")
	await tap(KEY_F)
	check(c.phase == 2, "nothing to see yet")
	for k in 900:
		if c.on_it(): break
		var to: Vector2 = c.target() + c.sway() - c.at
		for e in [[KEY_D, to.x > 10.0], [KEY_A, to.x < -10.0], [KEY_S, to.y > 10.0], [KEY_W, to.y < -10.0]]:
			if Input.is_physical_key_pressed(e[0]) != e[1]:
				var ev := InputEventKey.new()
				ev.physical_keycode = e[0]
				ev.keycode = e[0]
				ev.pressed = e[1]
				Input.parse_input_event(ev)
		await process_frame
	await tap(KEY_F)
	for k in [KEY_A, KEY_D, KEY_W, KEY_S]: await key(k, false)
	await frames(190)
	check(quests.has("photos", c.name) and p.can_move, "picture taken in " + current_scene.name)
