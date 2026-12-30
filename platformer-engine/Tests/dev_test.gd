extends "res://Tests/quest_test.gd"
## Run with --headless --fixed-fps 60 --script res://Tests/dev_test.gd -- part   (part: tools, game, places, all:<scene>)
## The dev panel: its keyboard, its live tools, its saves, and in all:<scene> every single thing on every page of it there.
const AWAY := ["to:", "film:", "go:", "load:", "made:", "photo", "reload", "puzzle_new", "die", "wardrobe", "back", "close"]
var d
var t

func test():
	await process_frame
	d = root.get_node("Trader/DevPanel")
	t = d.tools
	quests = root.get_node("Quests")
	bank = root.get_node("GameState")
	bank.saving = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("all:"): await everything(a.substr(4))
		else: await call(a)
	print("FAILURES ", failures)
	quit(failures)

func to(scene):
	d.travel(scene, true)
	await scene_changed
	for i in 60: await process_frame
	p = get_first_node_in_group("player")

func combo(code, ctrl := true, alt := false, letter := 0):
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = letter
		e.ctrl_pressed = ctrl
		e.alt_pressed = alt
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)

func write(text):
	for c in text: await combo(OS.find_keycode_from_string(c.to_upper()), false, false, c.unicode_at(0))

func dialled(id, v):
	var it = d.find_item(id)
	it.put.call(v)

func tools():
	await to("res://nordhavn.tscn")
	await combo(KEY_M)
	check(d.owns_pause and paused, "CTRL+M opens")
	await combo(KEY_TAB, false)
	check(d.tab == "travel", "TAB turns the page")
	await write("fly")
	check(d.query == "fly", "typing searches")
	await combo(KEY_ENTER, false)
	check(t.fly and t.is_safe(), "ENTER takes the first: flying")
	await combo(KEY_ESCAPE, false)
	check(d.query == "" and d.owns_pause, "ESC clears the search first")
	await combo(KEY_ESCAPE, false)
	check(not paused and not d.owns_pause, "and then closes")
	var at = p.global_position
	Input.action_press("right")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.keycode = KEY_W
	e.pressed = true
	Input.parse_input_event(e)
	await frames(60)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	Input.action_release("right")
	check(p.global_position.y < at.y - 500.0, "W flies up")
	await combo(KEY_Y)
	await frames(150)
	check(not t.fly and p.is_on_floor(), "CTRL+Y: down on the ground again")
	var was = p.speed
	dialled("speed", 2.0)
	check(is_equal_approx(p.speed, was * 2.0), "twice as fast")
	root.get_node("Upgrades").changed.emit()
	check(is_equal_approx(p.speed, was * 2.0), "and still so after an upgrade")
	dialled("jump", 1.5)
	d.press("hops")
	await to("res://cusco.tscn")
	check(is_equal_approx(p.speed, was * 2.0) and t.hops, "in the next city too")
	d.press("usual")
	check(is_equal_approx(p.speed, was) and p.can_die, "all as usual")
	await combo(KEY_COMMA)
	check(paused and t.frozen, "CTRL+, freezes")
	var f = Engine.get_process_frames()
	await combo(KEY_PERIOD)
	check(paused, "one frame, and frozen still")
	d.open()
	d.close()
	check(paused, "the panel leaves it frozen")
	await combo(KEY_B)
	check(t.eye != null and root.get_camera_2d() == t.eye, "a free camera in the frozen world")
	await combo(KEY_B)
	await combo(KEY_COMMA)
	check(not paused and root.get_camera_2d() == p.camera, "and all goes on")
	d.press("numbers")
	d.press("outlines")
	d.press("names")
	d.press("no_hud")
	await frames(40)
	check(t.shapes.size() > 0 and t.fps.size() > 20 and root.canvas_cull_mask & 2 == 0, "numbers, outlines, no HUD")
	for id in ["numbers", "outlines", "names", "no_hud"]: d.press(id)
	await frames(3)
	check(root.canvas_cull_mask & 2 != 0, "the HUD is back")
	d.press("hour:night")
	check(absf(t.hour() - 165.0) < 2.0, "night")
	d.press("clock")
	await frames(120)
	check(is_equal_approx(t.hour(), t.held_hour), "and it stays night")
	d.press("clock")
	d.pins = []
	d.pin("coins")
	var had = bank.coins
	await combo(KEY_1, false, true)
	check(bank.coins == had + 1000, "ALT+1 uses the first pin")
	d.pin("coins")
	d.open()
	await write("/")
	d.query = "/player.set(\"max_jumps\", 4)"
	await combo(KEY_ENTER, false)
	check(p.max_jumps == 4 and not d.answers[0][2], "asking the game")
	d.query = "/nonsense("
	await combo(KEY_ENTER, false)
	check(d.answers[0][2], "and a mistake is only an answer")
	d.close()

func game():
	bank.coins = 7
	quests.xp = 130
	await to("res://planet_1.tscn")
	d.open()
	d.press("q_take:spare")
	check(quests.active("spare") and quests.tracked == "spare", "a quest taken")
	d.press("q_ready:spare")
	check(quests.ready_to_hand_in("spare"), "ready")
	d.press("q_done:spare")
	check(quests.done("spare") and quests.xp > 130, "done, and paid")
	d.press("q_new:spare")
	check(not quests.state.has("spare") and not quests.paid.has("quest:spare"), "and new again")
	d.press("q_go:signals")
	check(not d.owns_pause and p.global_position.x > 200.0, "GO: to the first beacon")
	var one = p.global_position
	d.press("q_go:signals")
	check(p.global_position.distance_to(one) > 500.0, "and to the next")
	var here = p.global_position
	d.press("save:5")
	d.press("up_all")
	d.press("done:arcadia")
	check(bank.planets_done.has("arcadia") and root.get_node("Upgrades").get_level("jump_height") == 5, "upgrades, a planet finished")
	dialled("rank", 4)
	check(quests.rank() == 4 and root.get_node("Suits").open("loader"), "a rank and its suits")
	d.press("load:5")
	await scene_changed
	for i in 60: await process_frame
	p = get_first_node_in_group("player")
	check(p.global_position.distance_to(here) < 200.0 and root.get_node("Upgrades").get_level("jump_height") == 0 and quests.rank() < 4 and not bank.planets_done.has("arcadia"), "a save brings all of it back")
	d.press("erase:5")
	check(not d.slots.has(5), "and can go")
	d.press("made:all")
	await scene_changed
	await frames(5)
	check(quests.ids("side").all(quests.done) and root.get_node("Suits").open("pioneer") and current_scene.scene_file_path == "res://Ship/ship.tscn", "everything there is")
	d.press("made:arcadia")
	await scene_changed
	await frames(5)
	check(bank.planet_unlocked("tritus") and not bank.planets_done.has("tritus") and not quests.done("spare"), "ARCADIA finished, TRITUS open")
	d.press("back")
	check(bank.coins == 7 and quests.xp == 130 and bank.planets_done.is_empty(), "and the game as it was before all this")
	await to("res://nordhavn.tscn")
	d.press("ship:giant:1")
	var bay = get_first_node_in_group("harbour_traffic")
	await frames(30)
	check(bay.ships.any(func(s): return s.kind == "giant" and s.which == 1 and bay.seen(s)), "a giant, in the picture at once")
	d.press("engine:2")
	check(get_first_node_in_group("north_sky").line.train.engine == 2, "a freight train with that engine")

func places():
	for id in ["to:tutorial", "to:star map", "to:your ship", "to:tritus", "to:retrania", "to:cape", "to:solhara", "to:cusco", "to:nordhavn"]:
		var it = d.find_item(id)
		d.press(id)
		await scene_changed
		await frames(70)
		var on = current_scene.scene_file_path
		print("  ", id, " ", on, " ", d.place())
		check(not paused and (t.player == null or t.player.can_move or not id.contains("retrania")), id)
		d.open()
		check(d.owns_pause, "the panel opens there")
		for page in d.Pages.PAGES: d.show_tab(page[0])
		d.close()
	d.press("film:cape meridian")
	await scene_changed
	await frames(30)
	var film = current_scene.get_node("IntroCutscene")
	check(film.visible, "its film from the beginning")
	d.press("film_end")
	await frames(10)
	check(not film.visible, "and ended")

## A solved puzzle room can be played again, and only that one.
func rooms():
	bank.grove["solved"] = {"Whiteout": true, "Cornice": true, "Shelf": true, "Ridge": true}
	await to("res://ridges.tscn")
	p.global_position = current_scene.get_node("CampShelf").global_position
	await frames(5)
	check(current_scene.get_node("Shelf").solved, "the shelf is climbed")
	d.press("puzzle_new")
	await scene_changed
	await frames(60)
	check(not current_scene.get_node("Shelf").solved and current_scene.get_node("Shelf").rings[8].open(), "and then it is new")
	check(current_scene.get_node("Ridge").solved and current_scene.get_node("Whiteout").solved, "the others are not")

## Every single thing on every page.
func everything(scene):
	await to("res://%s.tscn" % scene)
	var ids = d.everything().map(func(e): return e[2].id)
	var n = 0
	for id in ids:
		if AWAY.any(func(a): return id.begins_with(a)): continue
		if not d.owns_pause: d.open()
		if not d.owns_pause:
			paused = false
			d.open()
		var it = d.find_item(id)
		if it.is_empty(): continue
		n += 1
		if it.kind in ["key", "flip"]:
			d.press(id)
			if it.kind == "flip": d.press(id)
		else:
			for v in ([it.low, it.high, it.get("norm", it.low)] if it.kind == "dial" else [it.list[-1][0], it.list[0][0]]): if not (it.has("off") and it.off.call()): it.put.call(v)
		if n % 12 == 0: await process_frame
	d.close()
	await frames(30)
	print("  ", scene, ": ", n, " things used of ", ids.size())
	check(n > 150, "all of it in " + scene)
