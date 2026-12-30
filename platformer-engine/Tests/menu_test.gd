extends SceneTree
## Run with --headless --fixed-fps 60 --script res://Tests/menu_test.gd -- part   (part: title, pause, screens; none: all)
## The title screen and the pause menu, with real key presses.
var failures := 0
var menu
var keep
var bank

func _initialize():
	create_timer(80, true).timeout.connect(func(): print("TIMEOUT"); quit(99))
	test.call_deferred()

func check(ok, message):
	print("PASS " if ok else "FAIL ", message)
	if not ok: failures += 1

func frames(n):
	for i in n: await process_frame

func tap(code):
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await frames(3)

func go(path, through := true):
	change_scene_to_file(path)
	await scene_changed
	await frames(12)
	if not through: return
	for at in ["Gameplay/IntroCutscene", "IntroCutscene"]:
		if current_scene.has_node(at): current_scene.get_node(at).finish(true)
	var p = get_first_node_in_group("player")
	for k in 700:
		if p == null or (p.can_move and menu.can_open()): break
		await process_frame

func pick(id):          # with the keys, down the list
	for i in 12:
		if menu.pages.rows[menu.pages.at][0] == id: break
		await tap(KEY_S)
	await tap(KEY_ENTER)

func test():
	menu = root.get_node("Menu")
	keep = root.get_node("Progress")
	bank = root.get_node("GameState")
	var part = OS.get_cmdline_user_args()
	if part.is_empty() or "title" in part: await title()
	if part.is_empty() or "pause" in part: await pause()
	if part.is_empty() or "screens" in part: await screens()
	print("MENU FAILURES: ", failures)
	quit(failures)

func title():
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://Title/title.tscn", "the game starts at the title screen")
	await go("res://Title/title.tscn", false)
	var t = current_scene
	check(t.pages.rows[0][0] == "new", "nothing saved: no CONTINUE")
	await tap(KEY_ESCAPE)
	check(not paused and not menu.visible, "ESC does nothing here")
	await tap(KEY_ENTER)
	for k in 200:
		if current_scene != t: break
		await process_frame
	await frames(10)
	check(current_scene.scene_file_path == "res://level_1.tscn" and keep.begun, "a new game begins with the tutorial")
	check(keep.has_game() and keep.where_to() == "res://level_1.tscn", "who stops there goes on there")
	bank.ship_seen = true
	check(keep.where_to() == "res://Ship/ship.tscn", "and from the ship on, aboard the ship")
	bank.add_coins(50)
	var purse: int = bank.coins
	bank.planets_reached["arcadia"] = true
	await go("res://Title/title.tscn", false)
	t = current_scene
	check(t.pages.rows[0][0] == "continue", "now there is a CONTINUE")
	await tap(KEY_S)
	await tap(KEY_ENTER)
	check(t.pages.page == "ask" and bank.coins == purse, "a new game asks first")
	await tap(KEY_ENTER)
	check(t.pages.page == "first" and bank.coins == purse, "NO is picked first, and nothing is lost")
	t.pages.press("new")
	await tap(KEY_S)
	await tap(KEY_ENTER)
	check(bank.coins == 0 and bank.planets_reached.is_empty() and t.leaving == "res://level_1.tscn", "YES starts over")
	bank.planets_reached["arcadia"] = true
	await go("res://Title/title.tscn", false)
	await tap(KEY_ENTER)
	for k in 200:
		if current_scene is Node and current_scene.scene_file_path.contains("Ship"): break
		await process_frame
	check(current_scene.scene_file_path == "res://Ship/ship.tscn", "CONTINUE goes aboard the ship")
	# what is written on disk
	bank.saving = true
	bank.save_path = "user://test_planets.json"
	keep.path = "user://test_progress.json"
	menu.path = "user://test_settings.json"
	keep.begun = true
	bank.add_coins(7)
	bank.save_planets()
	keep.save_all()
	menu.change("voice", 4)
	keep.start_over()
	check(FileAccess.get_file_as_string(keep.path + ".old").contains('"coins":7'), "the old game is put aside")
	check(menu.settings.voice == 4 and not keep.has_game(), "settings outlive a new game")
	menu.change("gloves", false)
	menu.settings.voice = 10
	menu.settings.gloves = true
	menu.load_settings()
	check(menu.settings.voice == 4, "and come back from their file")
	check(not menu.settings.gloves, "so do the gloves")
	menu.change("gloves", true)
	for f in [keep.path, bank.save_path, keep.path + ".old", bank.save_path + ".old", menu.path]: DirAccess.remove_absolute(f)
	bank.saving = false
	menu.change("voice", 10)

func pause():
	bank.planets_reached["arcadia"] = true
	bank.planets_reached["tritus"] = true
	for scene in ["planet_1", "tritus", "terra", "level_1", "Ship/crew_deck"]:
		await go("res://%s.tscn" % scene)
		await tap(KEY_ESCAPE)
		check(paused and menu.visible, "ESC stops " + scene + ": " + menu.place)
		var has: bool = menu.pages.rows.any(func(r): return r[0] == "ship")
		check(has == (scene in ["planet_1", "tritus", "terra"]), "the way to the ship is there where it should be")
		var p = get_first_node_in_group("player")
		var was: Vector2 = p.global_position
		await tap(KEY_L)
		await tap(KEY_J)
		await tap(KEY_TAB)
		check(paused and menu.visible and was == p.global_position, "nothing else opens over it")
		await tap(KEY_ESCAPE)
		check(not paused and not menu.visible, "ESC goes on")
	await go("res://cape.tscn")
	await tap(KEY_ESCAPE)
	await pick("settings")
	await tap(KEY_A)
	await tap(KEY_A)
	check(menu.settings.all == 8 and AudioServer.get_bus_volume_db(0) < -1.0, "quieter: %.1f dB" % AudioServer.get_bus_volume_db(0))
	for i in 9: await tap(KEY_A)
	check(menu.settings.all == 0 and AudioServer.is_bus_mute(0), "all the way down is silent")
	for i in 11: await tap(KEY_D)
	check(menu.settings.all == 10 and not AudioServer.is_bus_mute(0) and absf(AudioServer.get_bus_volume_db(0)) < 0.01, "and all the way up is as it was")
	var gloves = current_scene.find_child("MagnetGloves", true, false)
	var ups = root.get_node("Upgrades")
	ups.levels["magnet"] = 3
	ups.changed.emit()
	await pick("gloves")
	check(not menu.settings.gloves, "ENTER takes the magnet gloves off")
	gloves._process(0.1)
	check(not gloves.visible and gloves.player.magnet_radius >= 120.0, "they are gone, the coins still come: %s, %.0f" % [gloves.visible, gloves.player.magnet_radius])
	await tap(KEY_ENTER)
	gloves._process(0.1)
	check(menu.settings.gloves and gloves.visible, "and back on")
	ups.levels.erase("magnet")
	ups.changed.emit()
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("Nature")) == &"World" and current_scene.get_node("Narrator").bus == &"Voice", "wind and voices have their own")
	await tap(KEY_ESCAPE)
	await pick("controls")
	check(menu.pages.page == "controls", "the controls")
	await tap(KEY_ESCAPE)
	check(menu.pages.page == "first" and paused, "ESC goes back one page")
	await pick("ship")
	check(menu.pages.page == "ask", "leaving asks first")
	await pick("yes")
	await frames(20)
	check(not paused and current_scene.scene_file_path == "res://Ship/ship.tscn", "aboard the ship")
	for k in 60: if current_scene.phase != current_scene.MAP: await tap(KEY_ESCAPE)
	check(not menu.visible, "ESC skipped the film, and only that")
	await frames(30)
	current_scene.go_in = true
	await frames(3)
	await tap(KEY_ESCAPE)
	check(not menu.visible and not current_scene.go_in, "ESC first goes back out to the stars")
	await tap(KEY_ESCAPE)
	check(menu.visible and paused, "then it opens the menu")
	await pick("title")
	await frames(20)
	check(not paused and current_scene.scene_file_path == "res://Title/title.tscn", "back at the title")

## ESC on every other screen closes that screen, and does not open the menu as well.
func screens():
	var quests = root.get_node("Quests")
	bank.planets_reached["arcadia"] = true
	for id in quests.ids("side"): quests.state[id] = "active"
	await go("res://planet_1.tscn", false)
	await tap(KEY_ESCAPE)
	check(not menu.visible, "ESC skips the arrival film, no menu")
	await go("res://cape.tscn")
	var p = get_first_node_in_group("player")
	for e in [["FuelStand", KEY_F], ["Marisol", KEY_F], ["", KEY_L], ["", KEY_J]]:
		if e[0] != "": p.global_position = current_scene.get_node(e[0]).global_position + Vector2(10, -2)
		await frames(25)
		await tap(e[1])
		var opened: bool = paused or not p.can_move
		await tap(KEY_ESCAPE)
		await frames(5)
		check(opened and not menu.visible and not paused and p.can_move, "%s %s: ESC closes just that" % [e[0], OS.get_keycode_string(e[1])])
	await tap(KEY_ESCAPE)
	check(menu.visible, "and the next one is the menu")
	menu.close()
	p.can_move = false
	await frames(3)
	await tap(KEY_ESCAPE)
	check(not menu.visible, "not while something holds the cadet")
	p.can_move = true
	await go("res://tritus.tscn")
	var boat = get_first_node_in_group("sea_sub")
	boat.board(get_first_node_in_group("player"))
	await frames(3)
	check(menu.can_open(), "at the wheel of the boat it opens too")
