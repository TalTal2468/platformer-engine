extends SceneTree
## Run with --headless --fixed-fps 60 --script res://Tests/crew_test.gd
var failures := 0
var p

func _initialize():
	create_timer(90,true).timeout.connect(func(): quit(99))
	test.call_deferred()

func check(ok, message):
	print("PASS " if ok else "FAIL ",message)
	if not ok: failures += 1

func frames(n):
	for i in n: await process_frame

func key(code, down):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await frames(4)

func tap(code):
	await key(code,true)
	await key(code,false)

func move_to(x,y):
	p.global_position = Vector2(x,y)
	p.velocity = Vector2.ZERO
	await frames(10)

func test():
	var crew = root.get_node("Crew")
	var bank = root.get_node("GameState")
	var up = root.get_node("Upgrades")
	bank.add_coins(100)
	bank.add_style(40)
	change_scene_to_file("res://terra.tscn")
	await scene_changed
	await frames(10)
	current_scene.get_node("IntroCutscene").finish(true)
	await frames(10)
	p = current_scene.get_node("Player")
	await move_to(2470,-2)
	await tap(KEY_F)
	var panel = current_scene.get_node("CrewPanel")
	check(panel.owns_pause and crew.met.has("mira"),"Terra engineer conversation")
	await tap(KEY_TAB)
	check(not current_scene.get_node("UpgradeShop").is_open,"NPC modal isolates shop")
	await tap(KEY_ESCAPE)
	await move_to(2660,-2)
	await tap(KEY_F)
	check(panel.owns_pause and crew.met.has("ivo"),"Terra analyst conversation")
	await tap(KEY_ESCAPE)
	change_scene_to_file("res://Ship/ship.tscn")
	await scene_changed
	await frames(10)
	await tap(KEY_ESCAPE)
	await tap(KEY_C)
	await frames(15)
	check(current_scene.scene_file_path.ends_with("crew_deck.tscn"),"map opens physical deck")
	p = current_scene.get_node("Player")
	panel = current_scene.get_node("CrewPanel")
	var start: float = p.position.x
	await key(KEY_D,true)
	await frames(90)
	await key(KEY_D,false)
	check(p.position.x>start+100 and p.is_on_floor(),"walk using existing platformer controller")
	await move_to(960,-2)
	await tap(KEY_F)
	check(panel.owns_pause and panel.mode=="mira","recurring engineer aboard")
	await tap(KEY_ESCAPE)
	await move_to(2228,-2)
	await tap(KEY_F)
	check(panel.owns_pause and panel.mode=="outfit","physical outfitter")
	var cash: int = bank.style_coins
	panel.fit("garden")
	check(crew.installed.get("garden",false) and bank.style_coins==cash-8,"purchase fitting")
	panel.fit("garden")
	panel.fit("garden")
	check(crew.installed.get("garden",false) and bank.style_coins==cash-8,"store and reinstall free")
	check(not crew.toggle_fitting("tank"),"the fish tank waits for TRITUS")
	bank.planets_reached["tritus"] = true
	check(crew.toggle_fitting("tank"),"and can be bought after it")
	crew.cycle_trim()
	check(crew.trim==1,"free trim customization")
	await tap(KEY_ESCAPE)
	await move_to(1796,-2)
	await tap(KEY_F)
	check(current_scene.get_node("FieldKit").owns_pause,"drone station opens existing selection")
	await tap(KEY_ESCAPE)
	await move_to(1288,-2)
	await tap(KEY_F)
	check(panel.owns_pause and panel.mode=="archive","ship archive reachable")
	await tap(KEY_ESCAPE)
	await move_to(352,-2)
	await tap(KEY_F)
	await frames(90)
	check(current_scene.scene_file_path.ends_with("ship.tscn") and current_scene.phase==current_scene.MAP,"return directly to map")
	change_scene_to_file("res://planet_1.tscn")
	await scene_changed
	await frames(5)
	current_scene.get_node("Gameplay/IntroCutscene").finish(true)
	p = current_scene.get_node("Player")
	await frames(16)
	for name in ["SanctumTablet0","SanctumTablet1","SanctumTablet2","LoreTerminal","SummitPod","VaultTablet"]:
		var terminal = current_scene.get_node("Gameplay/"+name)
		await move_to(terminal.global_position.x,terminal.global_position.y-2)
		terminal.open()
		check(crew.archive.has(terminal.archive_id),"record real "+name)
		terminal.close()
		var count: int = crew.archive.size()
		terminal.open()
		terminal.close()
		check(crew.archive.size()==count,"no duplicate records")
	check(crew.found("arcadia")==6 and crew.theory().contains("stayed behind"),"complete optional interpretation")
	check(crew.cities.has(0),"Retrania leaves its lantern on the shelf")
	await move_to(47600,-2)
	await frames(30)
	await key(KEY_D,true)
	await frames(80)
	await key(KEY_D,false)
	var footprints = current_scene.get_node("Footprints")
	check(footprints.marks.size()>0,"footprints on summit snow")
	await frames(380)
	check(footprints.marks.is_empty(),"footprints age out")
	await move_to(47600,-2)
	await frames(300)
	check(p.get_node("PlayerVisuals/IdleDetail").idle>4,"idle check eligible on actual ground")
	change_scene_to_file("res://Ship/crew_deck.tscn")
	await scene_changed
	await frames(10)
	check(crew.archive.size()==6 and crew.installed.get("garden",false) and crew.trim==1,"archive and furnishings survive scene changes")
	await frames(120)
	OS.delay_msec(400) # Let the dummy audio backend release the old planet streams.
	await frames(10)
	print("CREW FAILURES: ",failures)
	quit(failures)
