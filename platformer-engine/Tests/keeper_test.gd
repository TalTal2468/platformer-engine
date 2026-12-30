extends SceneTree
## The shopkeepers of TERRA, by key: walk up, F, hear them out, ask everything, buy, be too poor, buy it all, leave.
## Run with --headless --fixed-fps 60 --script res://Tests/keeper_test.gd -- terra cape   (none: all)
var fails := 0
func _init(): go()
func check(ok, what):
	print("PASS " if ok else "FAIL ", what)
	if not ok: fails += 1
func frames(n): for i in n: await process_frame
func tap(k):
	for down in [true, false]:
		var e = InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)
func hear(s):                                    # press on until they are done talking
	for i in 14:
		if s.talk == null or (not s.talk.typing() and s.talk.at_page >= s.talk.pages.size() - 1): return
		await tap(KEY_ENTER)

func go():
	await process_frame
	AudioServer.set_bus_mute(0, true)
	create_timer(100, true).timeout.connect(func(): print("FAIL out of time"); quit(9))
	var g = root.get_node("GameState")
	var up = root.get_node("Upgrades")
	var crew = root.get_node("Crew")
	var q = root.get_node("Quests")
	g.saving = false
	root.get_node("Trader").landed = true
	for a in ["arcadia", "tritus"]: g.planets_reached[a] = true
	var keepers = load("res://Shops/keepers.gd")
	var art = load("res://Shops/shop_icons.gd").ART
	for id in up.get_ids():
		var cat = up.get_def(id).category
		check(keepers.SHOPS.has(cat) and keepers.SHOPS[cat].items.has(id), id + ": its shopkeeper has something to say")
		check(art.has(id) or id in root.get_node("Field").DRONES, id + ": it has a picture")
	var some = OS.get_cmdline_user_args()
	for city in (some if not some.is_empty() else ["terra", "cape", "cusco", "nordhavn", "solhara"]):
		change_scene_to_file("res://%s.tscn" % city)
		await scene_changed
		await frames(12)
		var c = current_scene.get_node_or_null("IntroCutscene")
		if c: c.finish(true)
		await frames(4)
		var p = get_first_node_in_group("player")
		p.can_move = true
		var shop = get_first_node_in_group("upgrade_shop")
		var s = shop.screen
		for v in get_nodes_in_group("vendor_station"):
			var card = keepers.SHOPS[v.category]
			g.coins = 0
			p.global_position = Vector2(v.global_position.x + 60, v.global_position.y - 2)
			p.velocity = Vector2.ZERO
			await frames(40)
			check(v.prompt.modulate.a > 0.9 and card.name in v.prompt.text, card.name + ": the prompt says who it is")
			await tap(KEY_F)
			check(shop.is_open and paused and s.talk != null, card.name + " says hello the first time")
			await hear(s)
			check(s.talk.choices.size() == 3, "three things to answer")
			await tap(KEY_ENTER)
			check(shop.is_open and s.talk == null and s.page.visible, "to the counter")
			check(s.ids.size() == up.get_ids().filter(func(i): return up.get_def(i).category == v.category).size(), "everything is there")
			await tap(KEY_ENTER)
			check(up.get_level(s.ids[s.at]) == 0 and s.said in card.poor.map(func(t): return t.to_upper()), "no coins, no deal")
			g.coins = 3000
			await tap(KEY_T)
			for i in card.ask.size():
				await hear(s)
				await tap(KEY_1 + i)
				await hear(s)
				check(s.talk != null and s.talk.choices.size() == 2, "asked about " + card.ask[i][0])
				await tap(KEY_1)
			await hear(s)
			await tap(KEY_1 + card.ask.size())
			check(s.talk == null and shop.is_open, "and back to the counter")
			for i in s.ids.size():
				await tap(KEY_1 + i)
				check(s.at == i, "picked " + s.ids[i])
				var price = up.get_cost(s.ids[i])
				var had = g.coins
				await tap(KEY_ENTER)
				check(up.get_level(s.ids[i]) == 1 and g.coins == had - price, "bought %s for %d" % [s.ids[i], price])
				for k in 6: if up.get_cost(s.ids[i]) >= 0: await tap(KEY_ENTER)
				check(up.is_maxed(s.ids[i]) and s.effect(s.ids[i], up.get_level(s.ids[i])) != "", "all of " + s.ids[i])
			check(s.said == card.full.to_upper() and s.buy_btn.disabled, "nothing left to sell")
			await tap(KEY_ESCAPE)
			check(not shop.is_open and not paused, "goodbye")
			await frames(20)
			check(not shop.is_open, "and it stays shut")
			await tap(KEY_F)
			check(shop.is_open and s.talk == null, "the second time straight to the counter")
			await tap(KEY_ESCAPE)
		await tap(KEY_TAB)
		check(shop.is_open and not s.buying, "the catalogue")
		for i in 8:
			await tap(KEY_E)
			await tap(KEY_ENTER)
			await tap(KEY_T)
		check(s.talk == null, "only to look at")
		await tap(KEY_TAB)
		check(not shop.is_open and not paused, "and shut again")
	q.air = "arcadia"
	check(q.on_the_air().all(func(w): return load("res://Crew/people.gd").WHO.has(w)), "they are not on the radio")
	print("FAILURES ", fails)
	quit(fails)
