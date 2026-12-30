extends SceneTree
## How much a bought out cadet can do next to a new one, measured on a flat floor by key, and what it all costs next to what
## there is to earn. Run with --headless --fixed-fps 60 --script res://Tests/balance_test.gd
var fails := 0
func _init(): go()
func check(ok, what):
	print("PASS " if ok else "FAIL ", what)
	if not ok: fails += 1
func frames(n): for i in n: await physics_frame
func press(k, down):
	var e = InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func go():
	await process_frame
	AudioServer.set_bus_mute(0, true)
	create_timer(80, true).timeout.connect(func(): print("FAIL out of time"); quit(9))
	var g = root.get_node("GameState")
	var up = root.get_node("Upgrades")
	g.saving = false
	var world = Node2D.new()
	for q in [[Vector2(0, 50), Vector2(9000, 100)], [Vector2(-2000, -1500), Vector2(100, 3000)]]:
		var b = StaticBody2D.new()
		var s = CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		s.shape.size = q[1]
		b.position = q[0]
		b.add_child(s)
		world.add_child(b)
	root.add_child(world)
	current_scene = world
	var p = load("res://player.tscn").instantiate()
	p.position = Vector2(0, -4)
	world.add_child(p)
	await frames(30)
	p.can_die = false
	var new_one = await measure(p, "new")
	for id in up.get_ids(): if id not in ["phantom_dash", "wall_master"]: up.levels[id] = up.get_max_level(id)
	up.changed.emit()
	var strong = await measure(p, "upgraded")
	up.levels["phantom_dash"] = 1
	up.levels["wall_master"] = 1
	up.changed.emit()
	var all = await measure(p, "bought out")
	check(strong.jump / new_one.jump > 1.6 and strong.jump / new_one.jump < 2.6, "jumps %.1f times as high" % (strong.jump / new_one.jump))
	check(strong.run / new_one.run > 1.1 and strong.run / new_one.run < 1.3, "runs %.2f times as fast" % (strong.run / new_one.run))
	check(strong.dash / new_one.dash > 1.3 and strong.dash / new_one.dash < 2.0, "dashes %.1f times as far" % (strong.dash / new_one.dash))
	check(all.dash / new_one.dash < 5.5, "with Power Dash %.1f times" % (all.dash / new_one.dash))
	check(all.wall > strong.wall and all.wall < 5.0 * new_one.wall, "one wall: %d, then %d, then %d with Wall Demon" % [new_one.wall, strong.wall, all.wall])
	var crust = load("res://Decor/planet2/sea_crust.gd")
	check(crust.reach(p) >= crust.STRENGTH, "Power Dash breaks a crust")
	up.levels.clear()
	up.levels["phantom_dash"] = 1
	up.changed.emit()
	check(crust.reach(p) >= crust.STRENGTH, "with nothing else, too")
	up.levels.clear()
	up.changed.emit()
	check(crust.reach(p) < crust.STRENGTH, "a plain dash does not")
	for id in ["dash_speed", "dash_reach", "field_tools"]: up.levels[id] = up.get_max_level(id)
	up.changed.emit()
	check(crust.reach(p) >= crust.STRENGTH, "a dash made as strong as it gets does")
	# Greed and Lucky Coin
	up.levels = {"greed": 4, "crit_coins": 3}
	up.changed.emit()
	g.coins = 0
	for i in 2000: p.collect_coin(1)
	check(g.coins > 3500 and g.coins < 4500, "2000 coins pay %d" % g.coins)
	up.levels = {"greed": 4}
	up.changed.emit()
	g.coins = 0
	for i in 100: p.collect_coin(1)
	check(g.coins >= 159 and g.coins <= 160, "Greed alone, 100 coins: %d" % g.coins)
	# prices
	up.levels.clear()
	var total = 0
	for id in up.get_ids():
		for i in up.get_max_level(id): total += int(up.DEFS[id].base_cost) + int(up.DEFS[id].cost_step) * i
	var quests = 0
	for q in root.get_node("Quests").LIST.values(): quests += q.coins
	var lying = 0
	for s in ["level_1", "planet_1", "tritus", "vulcan", "cusco", "nordhavn", "solhara"]:
		var text = FileAccess.get_file_as_string("res://%s.tscn" % s)
		var id = RegEx.create_from_string("path=\"res://coin\\.tscn\" id=\"([^\"]*)\"").search(text)
		if id: lying += text.count("instance=ExtResource(\"%s\")" % id.get_string(1))
	print("     everything costs about %d; %d coins lie about, quests pay %d" % [total, lying, quests])
	check(total > (lying + quests) * 1.5, "one has to choose")
	for id in ["air_jumps", "fins", "phantom_dash", "wall_master", "second_wind", "shield"]: check(up.get_cost(id) >= 70, "%s costs %d" % [id, up.get_cost(id)])
	check(up.get_cost("ojos") <= 5, "Ojos is still the cheap one")
	print("FAILURES ", fails)
	quit(fails)

func settle(p, at):
	for k in [KEY_SPACE, KEY_D, KEY_A]: press(k, false)
	p.global_position = at
	p.velocity = Vector2.ZERO
	await frames(60)

func measure(p, what):
	var out = {}
	await settle(p, Vector2(0, -4))
	var top = 0.0                                  # every jump there is, each one at the top of the last
	for j in p.max_jumps:
		press(KEY_SPACE, true)
		await frames(3)
		while p.velocity.y < 0.0:
			await physics_frame
			top = minf(top, p.global_position.y)
		press(KEY_SPACE, false)
		await frames(1)
	out.jump = -top
	await settle(p, Vector2(0, -4))
	press(KEY_D, true)
	await frames(50)
	out.run = p.velocity.x
	await settle(p, Vector2(0, -4))
	var x = p.global_position.x
	p.start_dash(1.0)
	while p.is_dashing: await physics_frame
	out.dash = p.global_position.x - x
	await settle(p, Vector2(-1925, -4))           # up one wall, as far as it goes
	top = 0.0
	press(KEY_A, true)
	for j in 14:
		press(KEY_SPACE, true)
		for i in 34:
			await physics_frame
			top = minf(top, p.global_position.y)
		press(KEY_SPACE, false)
		await frames(2)
		if p.is_on_floor(): break
	out.wall = -top
	await settle(p, Vector2(0, -4))
	print("     %s: jump %d, run %d, dash %d, one wall %d" % [what, out.jump, out.run, out.dash, out.wall])
	return out
