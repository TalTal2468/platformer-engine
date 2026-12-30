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
	var kit = current_scene.get_node("FieldKit")
	p = current_scene.get_node("Player")
	await frames(12)
	await move_to(470, -68)
	check(bank.coins > 0, "original coin pickup")
	await tap(KEY_J)
	check(kit.owns_pause and paused and not f.deploy("iris"),"companion menu")
	await tap(KEY_TAB)
	check(not current_scene.get_node("UpgradeShop").is_open, "modal isolation")
	await tap(KEY_ESCAPE)
	check(not paused, "resume")
	change_scene_to_file("res://terra.tscn")
	await scene_changed
	await frames(8)
	current_scene.get_node("IntroCutscene").finish(true)
	p = current_scene.get_node("Player")
	var shop = current_scene.get_node("UpgradeShop")
	await tap(KEY_TAB)
	check(shop.is_open and not shop.can_shop and not shop.screen.buying and shop.screen.talk == null, "Tab browse only")
	await tap(KEY_TAB)
	bank.add_coins(900)
	for v in current_scene.get_node("Vendors").get_children():
		await move_to(v.position.x, -2)
		await tap(KEY_F)
		check(shop.is_open and shop.can_shop and shop.filter_category == v.category, "station "+v.category)
		check(shop.screen.talk != null, "they say hello")
		await tap(KEY_ESCAPE)
		check(shop.is_open and shop.screen.talk == null, "to the counter")
		if v.category == "Drones":
			check(f.active == "" and f.support == "", "nothing equipped yet")
			for id in f.DRONES:
				for rank in range(1,4):
					var cost = up.get_cost(id)
					var coins_before = bank.coins
					shop.screen.choose(shop.screen.ids.find(id))
					shop.screen.buy_btn.pressed.emit()
					check(up.get_level(id) == rank and bank.coins == coins_before - cost, id + " rank " + str(rank))
				check(not up.buy(id), id + " max rank")
			check(f.DRONES[0] == "ojos" and f.active == "ojos" and f.support == "finch", "Ojos comes first, and the first two go along")
		await tap(KEY_ESCAPE)

	check(up.can_buy("phantom_dash"), "original shop has no level locks")
	await tap(KEY_J)
	await tap(KEY_3)
	check(f.active == "iris" and f.support == "finch", "the third one")
	kit = current_scene.get_node("FieldKit")
	kit.act(2, 1)
	await tap(KEY_4)
	check(f.active == "mason" and f.support == "iris" and f.push() > 1.0, "equip from the kit")
	kit = current_scene.get_node("FieldKit")
	kit.act(5, 1)
	check(f.active == "mason" and f.support == "patch" and f.drain() < 1.0, "support from the kit")
	kit.take_off(0)
	check(f.active == "patch" and f.support == "", "taking the main one off")
	await tap(KEY_2)
	kit.act(2, 1)
	await tap(KEY_J)
	check(f.active == "finch" and f.support == "iris", "two equipped")
	change_scene_to_file("res://planet_1.tscn")
	await scene_changed
	await frames(3)
	current_scene.get_node("Gameplay/IntroCutscene").finish(true)
	p = current_scene.get_node("Player")
	var pet = p.get_node("PetDrone")
	await frames(16)
	check(pet.model == "finch" and is_instance_valid(pet.target_item) and pet.target_item.is_in_group("scout_coins"), "coin scout across scenes")
	var second = p.get_node("SupportDrone")
	check(second.visible and second.model == "iris" and not second.guide.is_empty(), "the support drone flies along")
	await tap(KEY_V)
	await frames(3)
	check(f.active == "iris" and f.support == "finch" and pet.model == "iris" and second.model == "finch", "V swaps them")
	f.deploy("finch")
	await frames(2)
	var deposit = current_scene.get_node("Gameplay/Ore")
	p.position = deposit.global_position
	check(pet.finds(100).has(deposit), "live deposit")
	deposit.mined = true
	check(not pet.finds(100).has(deposit), "skip mined ore")
	f.deploy("iris")
	await frames(16)
	check(not pet.guide.is_empty() and pet.target_item == null, "Iris knows this place")
	f.power = 0.0
	check(not pet.use_power(), "no power, no ability")
	f.power = 100.0
	check(pet.use_power() and f.power < 100.0 and not pet.view.marks.is_empty(), "Iris names what is near")
	f.deploy("ojos")                                     # Ojos: a hint costs less with every mark, and only by a puzzle
	var cost = []
	for rank in range(1, 4): up.levels["ojos"] = rank; cost.append(f.cost("ojos"))
	check(cost[0] > cost[1] and cost[1] > cost[2] and cost[2] > 0, "a better Ojos asks for less " + str(cost))
	await move_to(47000, -400)
	f.power = 100.0
	var totems = current_scene.get_node("Gameplay/TotemPuzzle")
	p.global_position = Vector2(9060, -140)
	await frames(20)
	check(not pet.puzzle.is_empty() and pet.puzzle[0][0] == totems, "Ojos sees the totems")
	check(pet.use_power() and f.power < 65.0 and pet.hinted[0][0] == totems and pet.pointed.is_empty(), "he says what they want, and points at nothing yet")
	f.power = 100.0
	pet.use_power()
	check(pet.pointed.is_empty() and pet.thinks() > 50.0, "asking twice in a row doesn't help")
	pet.out_for += 61.0
	f.power = 100.0
	pet.use_power()
	check(pet.pointed.size() == 4 and pet.pointed[1] == "LOOK HERE", "after a minute he points to one place, without saying what to do")
	pet.pointed[2] = "something else"
	await frames(4)
	check(pet.pointed.is_empty() and not pet.hinted.is_empty(), "one move, then he is quiet again")
	up.levels["ojos"] = 2
	pet.out_for += 200.0
	f.power = 100.0
	pet.use_power()
	check(pet.pointed.is_empty(), "MK 2 never points")
	up.levels["ojos"] = 3
	totems.solved = true
	await frames(30)
	check(pet.hinted.is_empty() or pet.hinted[0][0] != totems, "solved: nothing more to say")
	totems.solved = false
	f.equip("", 1)
	f.deploy("")
	await frames(3)
	check(pet.texture != null and pet.model == "", "original pet selectable")
	check(not second.visible, "nobody in support")
	change_scene_to_file("res://terra.tscn")
	await scene_changed
	await frames(10)
	print("FAILURES ", fails)
	quit(fails)
