extends SceneTree
## The cities go on behind a talk, a shop or the quest log, and nothing that matters does (Decor/alive.gd).
## Run with --headless --fixed-fps 60 --script res://Tests/alive_test.gd -- terra cape   (none: all)
var fails := 0
func _init(): go()
func check(ok, what):
	print("PASS " if ok else "FAIL ", what)
	if not ok: fails += 1
func frames(n): for i in n: await process_frame
func called(n): return String(n.get_script().get_global_name()) if n.get_script() else ""

func go():
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var g = root.get_node("GameState")
	var q = root.get_node("Quests")
	g.saving = false
	root.get_node("Trader").landed = true
	for a in ["arcadia", "tritus"]: g.planets_reached[a] = true
	root.get_node("Upgrades").levels["ojos"] = 1
	root.get_node("Field").active = "ojos"
	var alive = load("res://Decor/alive.gd")
	var some = OS.get_cmdline_user_args()
	for city in (some if not some.is_empty() else ["terra", "cape", "cusco", "nordhavn", "solhara", "Ship/crew_deck"]):
		change_scene_to_file("res://%s.tscn" % city)
		await scene_changed
		await frames(12)
		var c = current_scene.get_node_or_null("IntroCutscene")
		if c: c.finish(true)
		var p = get_first_node_in_group("player")
		for k in 900: if not p.can_move or not p.is_on_floor(): await process_frame
		await frames(30)
		var all = current_scene.find_children("*", "", true, false)
		var modes = all.map(func(n): return n.process_mode)
		var people = get_nodes_in_group("crew_station").filter(func(s): return load("res://Crew/people.gd").WHO.has(s.role))
		var person = people[0]
		p.global_position = person.global_position + Vector2(40, -2)
		await frames(40)
		person.activate()
		await frames(2)
		check(paused and not person.panel == null and person.panel.owns_pause, city + ": talking")
		var on = all.filter(func(n): return is_instance_valid(n) and n.can_process() and n.get_script() != null)
		var names = {}
		for n in on: names[called(n) if called(n) != "" else n.get_script().resource_path.get_file()] = true
		var clocks = on.filter(func(n): return n.get("clock") != null and n.is_processing())
		var was = clocks.map(func(n): return n.clock)
		var at = p.global_position
		var still = all.filter(func(n): return is_instance_valid(n) and not n.can_process() and n.get("clock") != null)
		var stood = still.map(func(n): return n.clock)
		await frames(90)
		var moved = 0
		for i in clocks.size(): if clocks[i].clock != was[i]: moved += 1
		var crept = []
		for i in still.size(): if still[i].clock != stood[i]: crept.append(still[i].name)
		print("     goes on: ", " ".join(names.keys()))
		check(moved > 2 and (not all.any(func(n): return is_instance_valid(n) and called(n) in ["BulletRail", "SkyRoad"]) or names.has("BulletRail") or names.has("SkyRoad")), "%s goes on: %d things of %d" % [city, moved, clocks.size()])
		check(p.global_position == at and not p.can_process() and crept.is_empty(), "the cadet and what matters stand still %s" % [crept])
		check(not names.keys().any(func(n): return n in ["SunRun", "SunClimb", "HarbourLight", "DiveTank", "TrainStation", "TraderStop", "Updraft", "ShadeSail"]), "no race runs on")
		person.panel.close()
		check(not paused and alive.kept.is_empty() and range(all.size()).all(func(i): return not is_instance_valid(all[i]) or all[i].process_mode == modes[i]), "and all is as it was")
		await frames(5)
		q.get_child(0).open()
		await frames(2)
		check(paused and all.any(func(n): return is_instance_valid(n) and n.can_process() and called(n) in ["SkyRoad", "BulletRail", "PetDrone"] or n.name == "CrewDeck"), "the quest log too")
		q.get_child(0).close()
		root.get_node("Menu").open()
		await frames(2)
		if paused: check(not all.any(func(n): return is_instance_valid(n) and called(n) in ["SkyRoad", "BulletRail", "BeachTrain"] and n.can_process()), "ESC stops everything")
		root.get_node("Menu").close()
	print("ALIVE FAILURES: ", fails)
	quit(fails)
