extends SceneTree
## The merchant: his bank, his prices, how he comes and goes, his landing, his goods in the wardrobe, and the dev panel.
## Run: godot --headless --fixed-fps 60 --path . --script res://Tests/trader_test.gd -- bank|landing|dev|walk
var bad := 0
var trader
var suits
var quests
var bank
var progress

func _initialize(): test()

func check(ok, message):
	if not ok: bad += 1
	print(("PASS " if ok else "FAIL ") + message)

func frames(n): for i in n: await process_frame

func tap(code, ctrl := false):
	for down in [true, false]:
		var e = InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		e.ctrl_pressed = ctrl
		Input.parse_input_event(e)
		await frames(2)

func test():
	await process_frame
	create_timer(160.0).timeout.connect(func(): print("TIMEOUT"); quit(9))
	AudioServer.set_bus_mute(0, true)
	trader = root.get_node("Trader")
	suits = root.get_node("Suits")
	quests = root.get_node("Quests")
	bank = root.get_node("GameState")
	progress = root.get_node("Progress")
	bank.ship_seen = true
	var part = OS.get_cmdline_user_args()
	await call({"bank": "bank_rules"}.get(part[0], part[0]) if part.size() > 0 else "bank_rules")
	print("TRADER FAILURES: %d" % bad)
	quit(bad)

func keys(kinds): return load("res://Suits/goods.gd").keys(kinds)

func bank_rules():
	check(trader.city == "", "nobody at the start")
	for i in 2: quests.earn("puzzle:p%d" % i, 25, "TEST")
	check(trader.city == "" and trader.to_go() == 1, "two puzzles are not enough")
	quests.earn("puzzle:p2", 25, "TEST")
	check(trader.city != "" and four(trader.stock) and not trader.landed, "the third brings him: %s" % trader.city)
	var was = trader.city
	for i in 3: quests.earn("puzzle:q%d" % i, 25, "TEST")
	check(trader.city != was, "three more and he is in another city")
	quests.xp = 2400
	suits.changed.emit()
	var last = {}
	var worst = 0
	var ok = true
	var deals = {}
	for visit in 60:
		var before = trader.city
		trader.fly_on()
		ok = ok and trader.city != before and four(trader.stock) and trader.deal in [0, 1, 2, 3]
		deals[trader.deal] = true
		var seen = {}
		for k in trader.stock:
			ok = ok and not seen.has(k)
			seen[k] = true
			worst = maxi(worst, visit - last.get(k, 0))
			last[k] = visit
	check(ok, "60 visits: always four different things, never the same city twice")
	check(last.size() == 50, "all 50 things turned up (%d)" % last.size())
	check(worst <= 22, "nothing stayed away longer than 22 visits (%d)" % worst)
	check(deals.size() == 4, "any of the four can be the cheaper one")
	trader.stock = ["skin:spartan", "hat:frost", "trim:astra", "paint:inti"]
	trader.deal = 0
	check(trader.price(0) == 48 and trader.price(1) == 10 and trader.price(3) == 12, "20% off one of them")
	bank.style_coins = 47
	check(not trader.buy(0) and bank.style_coins == 47, "too little is too little")
	bank.style_coins = 60
	check(trader.buy(0) and bank.style_coins == 12 and suits.skins == {"echo": "spartan"} and not trader.buy(0), "bought once, and on its suit")
	check(suits.shown("echo") == "spartan" and suits.shown("field") == "field", "only that suit looks different")
	check(trader.buy(1) and suits.look.hat == "frost", "a hat goes on at once")
	check(not suits.style("hat", "corsair") and suits.missing("hat", "corsair") != "", "a wardrobe doesn't sell his things")
	ok = true
	for visit in 40:
		trader.fly_on()
		ok = ok and not trader.stock.has("skin:spartan") and not trader.stock.has("hat:frost")
	check(ok, "what is bought never comes back")
	var kept = JSON.parse_string(JSON.stringify(progress.pack()))
	var stock = trader.stock.duplicate()
	var where = trader.city
	progress.unpack({})
	check(trader.city == "" and trader.stock.is_empty() and suits.skins.is_empty(), "a new game has none of it")
	progress.unpack(kept)
	check(trader.city == where and trader.stock == stock and suits.shown("echo") == "spartan" and suits.look.hat == "frost", "kept on disk")
	var broken = JSON.parse_string(JSON.stringify(kept))
	broken["trader"] = {"city": "atlantis", "stock": ["skin:none", 3, "hat:frost"], "deal": 99, "bank": 7}
	broken["suits"]["skins"] = ["dragon", 5]
	progress.unpack(broken)
	check(suits.shown("glider") == "glider" and trader.deal <= 3, "a damaged save does no harm")
	quests.xp = 0
	suits.earned = 0
	suits.owned.clear()
	ok = true
	for visit in 20:
		trader.fly_on()
		ok = ok and four(trader.stock) and not trader.stock.any(func(k): return k.begins_with("skin:") and k != "skin:astra")
	check(ok, "a cadet is only offered skins for suits they have")
	trader.stock = ["hat:everflame", "drone:koi@ojos"]
	trader.deal = -1
	bank.style_coins = 200
	check(trader.price(0) == 45 and trader.price(1) == 45 and trader.buy(1) and trader.buy(0) and suits.coats == {"ojos": "koi"} and suits.look.hat == "everflame" and bank.style_coins == 110, "a drone skin and a treasure, on at once")
	var skins = load("res://Field/drone_skins.gd")
	var ups = root.get_node("Upgrades")
	check(skins.worn("ojos") == ("koi" if ups.get_level("ojos") > 0 else ""), "only the cadet's own drones wear it")
	up_to(ups, {"finch": 1, "ojos": 1})
	check(skins.worn("ojos") == "koi" and skins.worn("finch") == "", "and only the one it was bought for")
	var whose := {}
	for visit in 40:
		trader.fly_on()
		var k = trader.stock[4]
		whose[k.get_slice("@", 1)] = true
		ok = ok and k != "drone:koi@ojos" and not trader.bank.drones.has(k)
	check(ok and whose.keys().size() == 2 and whose.has("finch") and whose.has("ojos"), "skins for the drones they have: %s" % [whose.keys()])
	ups.levels["mason"] = 1
	whose.clear()
	for visit in 12:
		trader.fly_on()
		whose[trader.stock[4].get_slice("@", 1)] = true
	check(whose.has("mason"), "a new drone soon has its turn")
	up_to(ups, {})
	trader.stock = ["hat:everflame", "drone:koi@ojos"]
	kept = JSON.parse_string(JSON.stringify(progress.pack()))
	suits.coats = {}
	progress.unpack(kept)
	check(suits.coats == {"ojos": "koi"} and suits.look.hat == "everflame", "kept on disk too")
	kept["suits"]["coats"] = {"ojos": "sunforged", "finch": 4, "nobody": "koi"}
	kept["trader"]["stock"] = ["hat:frost", "trim:astra"]
	progress.unpack(kept)
	check(suits.coats.is_empty() and trader.stock.size() == 3 and trader.stock[2].begins_with("drone:"), "one that was never bought isn't worn, and an older save gets its drone skin")
	kept["suits"]["owned"] = ["drone:koi"]
	kept["suits"].erase("coats")
	kept["suits"]["look"]["drone"] = "koi"
	progress.unpack(kept)
	check(suits.has_got("drone", "koi@finch") and suits.coats.size() == 7, "one bought before they were for one drone still fits them all")
	for d in skins.LOOKS: for drone in skins.EYES:                  # every picture of every skin can be made
		for rank in 3: for f in 4:
			var cell = Rect2(Vector2(root.get_node("Field").DRONES.find(drone) * 36, (rank * 4 + f) * 30), Vector2(36, 30))
			ok = ok and (skins.eyes_of(drone, cell).size() == skins.EYES[drone].size() or (drone == "ojos" and f == 3))
		ok = ok and skins.sheets(d, drone).size() == 2
	check(ok, "all skins on all drones, with all their eyes")
	for k in keys(load("res://Suits/goods.gd").ALL): suits.owned[k] = true
	trader.fly_on()
	check(trader.stock.is_empty(), "nothing left to sell: no crash")

func bank_node(n):
	var x = Node2D.new()
	x.name = n
	root.add_child(x)
	return x

func enter(path):
	change_scene_to_file(path)
	await scene_changed
	await frames(3)

func settled(stop):
	var n = 0
	while (stop.busy or not stop.here) and n < 1400:
		await process_frame
		n += 1
	return stop.here

func landing():
	quests.xp = 2400
	bank.style_coins = 100
	for city in ["cape", "nordhavn"]:
		trader.fly_on(city)
		load("res://Decor/terra/terra_line.gd").arriving = city
		await enter("res://%s.tscn" % city)
		var c = current_scene.get_node_or_null("IntroCutscene")
		var stop = get_first_node_in_group("trader_stop")
		check(not stop.visible and not stop.here, city + ": nobody there yet")
		await frames(30)
		if c and not c.done: c.finish(true)
		var n = 0
		while not stop.busy and n < 900:
			await process_frame
			n += 1
		check(stop.busy, city + ": off the train, and he comes down")
		var p = get_first_node_in_group("player")
		check(not p.can_move and stop.filming, "it is a film")
		if city == "nordhavn":
			await frames(60)
			await tap(KEY_ESCAPE)
			check(not stop.busy and stop.here and not root.get_node("Menu").visible, "ESC skips it, without the pause menu")
		check(await settled(stop) and p.can_move and trader.landed, "he has set up shop")
		await frames(90)
		check(p.camera.offset.length() < 1.0, "the camera is back")
		p.global_position = stop.global_position + Vector2(40, -2)
		await frames(20)
		check(stop.prompt.visible, "the counter answers")
		var other = current_scene.find_children("*", "", true, false).filter(func(x): return x.get_script() != null and x.get_script().resource_path.ends_with("harbour_light.gd"))
		if not other.is_empty(): check(load("res://Trader/trader_stop.gd").at_counter, "and the race next to it doesn't")
		stop.open_shop()
		check(paused and stop.shop.screen.visible, "his shop")
		await tap(KEY_1)
		var coins = bank.style_coins
		var cost = trader.price(0)
		await tap(KEY_ENTER)
		check(trader.sold(0) and bank.style_coins == coins - cost, "ENTER buys")
		await tap(KEY_ESCAPE)
		check(not paused, "goodbye")
		for i in 3: quests.solved(bank_node("l%s%d" % [city, i]), "TEST")
		check(trader.city == city, "he doesn't leave while you are there")
		await enter("res://cusco.tscn")
		await frames(5)
		check(trader.city != city, "but he does once you have gone")
	bank.style_coins = 0

func dev():
	bank.style_coins = 3
	quests.xp = 130
	var panel = trader.get_node("DevPanel")
	await enter("res://cusco.tscn")
	var c = current_scene.get_node_or_null("IntroCutscene")
	if c: c.finish(true)
	await frames(120)
	await tap(KEY_M, true)
	check(panel.owns_pause and paused, "CTRL+M opens the panel")
	await tap(KEY_M, true)
	check(not paused, "and closes it")
	panel.open()
	for b in ["style", "xp", "suits", "stock", "on", "all"]: panel.press(b)
	check(bank.style_coins >= 53 and quests.xp == 330 and suits.open("pioneer") and suits.has_got("skin", "spartan"), "coins, XP, suits and sets")
	panel.press("none")
	check(not suits.has_got("skin", "spartan") and trader.stock.size() <= 5, "and forgotten")
	panel.press("bring")
	var stop = get_first_node_in_group("trader_stop")
	await frames(60)
	check(not paused and stop.busy, "he lands where you are")
	check(await settled(stop), "and sets up shop")
	panel.open()
	panel.press("bring")
	await frames(60)
	check(stop.busy and stop.filming, "again, as often as you like")
	await settled(stop)
	panel.open()
	panel.press("on")
	panel.close()
	await frames(300)
	check(not stop.visible and trader.city != "cusco", "sent on, he flies off")
	panel.open()
	panel.press("back")
	check(bank.style_coins == 3 and quests.xp == 130 and not suits.open("pioneer") and trader.city == "", "the game is as it was before")
	panel.press("go:solhara")
	await scene_changed
	await frames(5)
	check(current_scene.scene_file_path == "res://solhara.tscn" and trader.city == "solhara" and not paused, "straight to a city")
	c = current_scene.get_node_or_null("IntroCutscene")
	if c and not c.done: c.finish(true)
	check(await settled(get_first_node_in_group("trader_stop")), "and he comes down there")
	panel.open()
	panel.press("wardrobe")
	var w = current_scene.get_node("Wardrobe")
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	check(w.view == 2 and w.rare.skin.spartan.visible and w.buy_btn.disabled, "the SETS page: his things aren't for sale here")
	suits.owned["hat:astra"] = true
	w.rare.hat.astra.pressed.emit()
	await tap(KEY_ENTER)
	check(suits.look.hat == "astra", "what is yours goes on")
	await tap(KEY_ENTER)
	check(suits.look.hat == "", "and off")
	await tap(KEY_TAB)
	check(w.view == 3 and w.gems.drone["koi@" + w.pet].visible and w.buy_btn.disabled, "the TREASURES page: only the merchant sells these")
	suits.owned["drone:starfall@finch"] = true
	while w.pet != "finch": await tap(KEY_E)
	check(w.gems.drone["starfall@finch"].visible and not w.gems.drone["starfall@ojos"].visible, "E: the skins of another drone")
	w.gems.drone["starfall@finch"].pressed.emit()
	await tap(KEY_ENTER)
	check(suits.coats.get("finch") == "starfall" and suits.coats.size() == 1, "a drone skin goes on that drone")
	await tap(KEY_S)
	check(w.at == ["hat", "everflame"], "S goes to the hats")
	await tap(KEY_TAB)
	check(w.view == 0, "TAB goes round")

## In every city: on foot from the train to his counter, and from its other side; nothing solid stands around him.
func walk():
	for a in ["arcadia", "tritus"]: bank.planets_reached[a] = true
	for c in [["terra", "retrania"], ["cusco", "cusco"], ["cape", "cape"], ["nordhavn", "nordhavn"], ["solhara", "solhara"]]:
		trader.city = c[1]
		trader.landed = true
		if trader.stock.is_empty(): trader.restock()
		change_scene_to_file("res://%s.tscn" % c[0])
		await scene_changed
		await frames(5)
		var film = current_scene.get_node_or_null("IntroCutscene")
		if film: film.finish(true)
		var p = get_first_node_in_group("player")
		for k in 400: if not p.can_move: await process_frame
		var stop = current_scene.get_node("TraderStop")
		var goal = stop.global_position + stop.COUNTER
		var solid = 0
		for x in range(-150, 151, 10): for y in [-10, -40, -70]:
			var q = PhysicsPointQueryParameters2D.new()
			q.position = stop.global_position + Vector2(x, y)
			q.exclude = [p.get_rid()]
			q.collision_mask = p.collision_mask
			solid += current_scene.get_world_2d().direct_space_state.intersect_point(q).size()
		check(solid == 0, "%s: nothing solid around him (%d)" % [c[1], solid])
		for side in ["the train", "the other side"]:
			if side != "the train":
				p.global_position = goal + Vector2(115, -6)
				await frames(20)
			var way = KEY_D if goal.x > p.global_position.x else KEY_A
			await hold(way, true)
			for k in 1200: if absf(p.global_position.x - goal.x) > 24.0: await process_frame
			await hold(way, false)
			await frames(30)
			check(stop.prompt.visible, "%s: at the counter from %s, %d away" % [c[1], side, p.global_position.x - goal.x])
		await tap(KEY_F)
		await frames(10)
		check(paused, c[1] + ": his shop opens")
		await tap(KEY_ESCAPE)
		await frames(20)
		check(not paused, c[1] + ": and closes")

func hold(code, down):
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame

## Four things and, last, one drone skin, which is never the cheaper one.
func four(stock): return stock.size() == 5 and stock[4].begins_with("drone:") and stock.slice(0, 4).all(func(k): return not k.begins_with("drone:")) and trader.deal < 4

func up_to(ups, have): for d in root.get_node("Field").DRONES: ups.levels[d] = have.get(d, 0)
