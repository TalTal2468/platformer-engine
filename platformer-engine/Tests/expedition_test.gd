extends SceneTree
## Run with Godot 4.7 --headless --fixed-fps 60 --script res://Tests/expedition_test.gd
## Exercise live scenes with keyboard input. Warp between sections, seed expensive
## story prerequisites, and call the actual rig, bridge and weather handlers.

var fails := 0
var p

func _initialize():
	create_timer(60.0, true).timeout.connect(func(): quit(99))
	test.call_deferred()

func check(cond, msg):
	if not cond:
		fails += 1
		print("FAIL ", msg)
	else:
		print("PASS ", msg)

func frames(n):
	for i in n: await process_frame

func key(code, down):
	var press = InputEventKey.new()
	press.keycode = code
	press.physical_keycode = code
	press.pressed = down
	Input.parse_input_event(press)
	await frames(3)

func tap(code):
	await key(code, true)
	await key(code, false)

func move_to(x, y):
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await frames(8)

func test():
	var f = root.get_node("Field")
	var bank = root.get_node("GameState")
	var up = root.get_node("Upgrades")
	change_scene_to_file("res://planet_1.tscn")
	await scene_changed
	await frames(3)
	current_scene.get_node("Gameplay/IntroCutscene").finish(true)
	var trail = current_scene.get_node("Expedition")
	var kit = current_scene.get_node("FieldKit")
	check(not trail.get_node("Heal11664").visible, "sunken pillar hides supplies")
	p = current_scene.get_node("Player")
	await frames(12)
	await move_to(470, -68)
	check(f.xp > 0 and bank.coins > 0, "coin -> XP")
	await move_to(724, 0)
	await tap(KEY_F)
	check(kit.owns_pause and paused, "board")
	await tap(KEY_TAB)
	check(not current_scene.get_node("UpgradeShop").is_open, "modal isolation")
	await tap(KEY_ESCAPE)
	check(not paused, "resume")

	await move_to(1050, -65)
	await tap(KEY_F)
	await frames(133)
	check(f.pines == 1 and bank.wood_count > 0, "tree -> wood + XP")
	await tap(KEY_R)
	await frames(135)
	check(not p.is_dead and p.can_move and p.is_on_floor() and not p.has_flashed_red, "restart on first slope")

	await move_to(1570, -36)
	var cache_xp = f.xp
	var cache_coins = bank.coins
	await tap(KEY_D)
	await key(KEY_D, true)
	await frames(14)
	await key(KEY_D, false)
	check(f.xp == cache_xp + 10 and bank.coins == cache_coins + 2, "dash cache rewards")
	await tap(KEY_J)
	check(kit.owns_pause and kit.buttons.size() == 4 and not f.deploy("finch"), "locked drones")
	await tap(KEY_J)
	var builder = current_scene.get_node("BridgeBuilder")
	builder.can_place = true
	builder.placement_position = Vector2(350, -500)
	var wood = bank.wood_count
	builder.place_block()
	check(bank.wood_count == wood - 1, "bridge uses one wood")

	await move_to(1780, -20)
	await tap(KEY_F)
	check(f.tether, "found winch " + str(p.position))
	await move_to(2050, -72)
	await key(KEY_D, true)
	await key(KEY_Q, true)
	check(trail.rope != null, "grapple")
	var len0 = trail.length
	await key(KEY_SPACE, true)
	await frames(20)
	check(trail.length < len0 and p.position.y < -90, "pull " + str(p.position))
	await key(KEY_SPACE, false)
	await key(KEY_Q, false)
	await key(KEY_D, false)
	check(trail.rope == null, "release")
	await move_to(3710, -129)
	await tap(KEY_F)
	check(f.found.has(0), "chest discovery")
	await move_to(3710, -251)
	p.jumps = 0
	p.coyote_timer = 0
	p.velocity.y = 420
	await key(KEY_SPACE, true)
	check(trail.gliding and p.velocity.y == 120, "glide")
	await key(KEY_SPACE, false)

	await move_to(7010, -398)
	trail.remaining = 0.01
	await frames(4)
	check(not trail.gates[0].lit and not f.completed.has(f.TRIAL), "timeout resets gates")
	await move_to(7050, -384)
	await move_to(6990, -408)
	await key(KEY_D, true)
	await frames(155)
	await tap(KEY_F)
	await frames(140)
	await key(KEY_D, false)
	check(f.completed.has(f.TRIAL), "timed route " + str(p.position))
	var balance = bank.coins
	f.complete(f.TRIAL)
	check(bank.coins == balance, "no repeat reward")

	trail.hurt()
	trail.hurt()
	check(f.hearts == 2, "hit grace")
	await move_to(15240, -897)
	check(f.hearts == 3, "medkit")
	await move_to(15455, -920)
	await frames(10)
	bank.add_coins(19)
	balance = bank.coins
	trail.invulnerable = 0
	f.hearts = 1
	trail.hurt()
	await frames(140)
	check(f.hearts == 3 and not p.is_dead and bank.coins == balance, "respawn keeps every coin")

	await move_to(25520, 95)
	await tap(KEY_F)
	check(f.found.has(1), "wreck relic")
	await move_to(3600, -132)
	await frames(12)
	await move_to(3600, -512)
	await tap(KEY_D)
	await tap(KEY_D)
	await frames(14)
	check(not trail.echo_ready and p.can_dash_internal, "Echo coil grants another air dash")
	await tap(KEY_D)
	await tap(KEY_D)
	await frames(10)
	check(not p.can_dash_internal and not p.is_on_floor(), "Echo coil spent until landing")

	await move_to(25520, 95)

	var state = get_first_node_in_group("mining")
	state.briefed = true
	state.swings = 2
	var ore = current_scene.get_node("Gameplay/Ore")
	var xp = f.xp
	ore.strike()
	await frames(90)
	check(ore.mined and state.carried[ore.kind]==1 and f.xp >= xp + 10, "real deposit")
	var rig = current_scene.get_node("Gameplay/MiningRig")
	state.carried.iron = 2
	rig.open()
	check(f.completed.has(f.RIG_JOB), "real M-7 delivery")
	rig.close()
	var gem = Node2D.new()
	rig.add_child(gem)
	rig.collect(gem)
	check(f.found.size() == 3 and f.found.has(0) and f.found.has(1) and f.found.has(2), "all discoveries remain active")

	var peaks = current_scene.get_node("Gameplay/Peaks")
	p.position = Vector2(49910, -406)
	peaks.heat = 40
	peaks._process(0.1)
	check(peaks.heat > 40, "Ember core restores heat in lee")
	p.position = Vector2(49100, -550)
	peaks.gust = 1.0
	peaks._physics_process(0.05)
	var push = 49100-p.position.x
	check(push > 10, "gust moves player")
	check(absf(push - peaks.gust_push * 0.05) < 0.1, "full gust strength")
	check(up.requirement("reserve_cell")!="", "bounty lock")
	for i in 9: f.fell()
	check(up.requirement("reserve_cell")=="" and up.requirement("power_reel")=="", "bounty unlocks")

	change_scene_to_file("res://terra.tscn")
	await scene_changed
	await frames(8)
	p = current_scene.get_node("Player")
	var shop = current_scene.get_node("UpgradeShop")
	await tap(KEY_TAB)
	check(shop.is_open and not shop.can_shop and shop.rows["reserve_cell"].button.disabled, "Tab browse only")
	await tap(KEY_TAB)
	bank.add_coins(600)
	for v in current_scene.get_node("Vendors").get_children():
		await move_to(v.position.x, -2)
		await tap(KEY_F)
		check(shop.is_open and shop.can_shop and shop.filter_category == v.category, "station "+v.category)
		if v.category == "Drones":
			for id in f.DRONES:
				for rank in range(1,4):
					var cost = up.get_cost(id)
					var coins_before = bank.coins
					shop.rows[id].button.pressed.emit()
					check(f.active == id and up.get_level(id) == rank and bank.coins == coins_before - cost, id + " rank " + str(rank))
				check(not up.buy(id), id + " max rank")
		if v.category == "Utility":
			shop.rows["reserve_cell"].button.pressed.emit()
			check(f.max_hearts()==4 and f.hearts == 4, "permanent heart")
		await tap(KEY_ESCAPE)

	check(f.level >= 2 and up.requirement("dash_reach")=="", "tier two")
	while f.level < 4:
		var cap = f.level + 1
		while up.get_level("move_speed")<cap:
			if not up.buy("move_speed"):
				check(false, "buy below cap")
				break
		var before = bank.coins
		check(not up.buy("move_speed") and bank.coins == before, "cap at rank " + str(f.level))
		f.earn(f.RANKS[f.level] - f.xp)
		check(up.can_buy("move_speed"), "level raises cap")
	check(up.can_buy("phantom_dash"), "final tier")
	await tap(KEY_J)
	await tap(KEY_1)
	await tap(KEY_J)
	check(f.active == "finch", "switch companion from kit")
	change_scene_to_file("res://planet_1.tscn")
	await scene_changed
	await frames(3)
	current_scene.get_node("Gameplay/IntroCutscene").finish(true)
	p = current_scene.get_node("Player")
	var pet = p.get_node("PetDrone")
	await frames(16)
	check(pet.model == "finch" and is_instance_valid(pet.target_item) and pet.target_item.is_in_group("scout_coins"), "coin scout across scenes")
	f.deploy("mole")
	await move_to(1480, -120)
	await frames(16)
	check(pet.target_item == null, "skip already opened cache")
	await move_to(17400, -1010)
	await frames(16)
	check(pet.target_item == current_scene.get_node("Expedition/Cache17600"), "find intact seam")
	var deposit = current_scene.get_node("Gameplay/Ore")
	p.position = deposit.global_position
	check(pet.scan(100) == deposit, "live deposit")
	deposit.mined = true
	check(pet.scan(100) != deposit, "skip mined ore")
	p.position = Vector2(300, -4)
	f.deploy("patch")
	f.hearts = 2
	pet.update_drone(17.9)
	check(f.hearts == 2, "medic waits for recharge")
	pet.update_drone(0.2)
	check(f.hearts == 3, "medic restores one heart")
	f.deploy("")
	await frames(3)
	check(pet.texture != null and pet.model == "", "original pet selectable")
	change_scene_to_file("res://terra.tscn")
	await scene_changed
	await frames(10)
	print("FAILURES ", fails)
	quit(fails)
