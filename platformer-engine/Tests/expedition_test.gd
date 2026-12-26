extends SceneTree
## Run with Godot 4.7 --headless --fixed-fps 60 --script res://Tests/expedition_test.gd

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
	p = current_scene.get_node("Player")
	await frames(12)
	await move_to(470, -68)
	check(bank.coins > 0, "original coin pickup")
	await tap(KEY_J)
	check(kit.owns_pause and paused and not f.deploy("mole"),"companion menu")
	await tap(KEY_TAB)
	check(not current_scene.get_node("UpgradeShop").is_open, "modal isolation")
	await tap(KEY_ESCAPE)
	check(not paused, "resume")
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
	check(is_equal_approx(trail.reel_speed(),200.0),"standard reel")
	change_scene_to_file("res://terra.tscn")
	await scene_changed
	await frames(8)
	p = current_scene.get_node("Player")
	var shop = current_scene.get_node("UpgradeShop")
	await tap(KEY_TAB)
	check(shop.is_open and not shop.can_shop and shop.rows["finch"].button.disabled, "Tab browse only")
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
		await tap(KEY_ESCAPE)

	check(up.can_buy("phantom_dash"), "original shop has no level locks")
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
	await frames(2)
	var deposit = current_scene.get_node("Gameplay/Ore")
	p.position = deposit.global_position
	check(pet.scan(100) == deposit, "live deposit")
	deposit.mined = true
	check(pet.scan(100) != deposit, "skip mined ore")
	p.position = Vector2(300, -4)
	f.deploy("patch")
	check(is_equal_approx(current_scene.get_node("Expedition").reel_speed(),290.0),"Mk III reel")
	f.deploy("")
	await frames(3)
	check(pet.texture != null and pet.model == "", "original pet selectable")
	change_scene_to_file("res://terra.tscn")
	await scene_changed
	await frames(10)
	print("FAILURES ", fails)
	quit(fails)
