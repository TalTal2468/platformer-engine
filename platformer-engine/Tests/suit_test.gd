extends SceneTree
## Run with --headless --fixed-fps 60 --script res://Tests/suit_test.gd -- part   (part: path, powers, wardrobe, water; none: all)
## The path from rank to suit, what every suit changes, each power with real key presses, and the wardrobe.
var failures := 0
var p
var quests
var suits
var bank
var field

func _initialize():
	create_timer(85, true).timeout.connect(func(): print("TIMEOUT"); quit(99))
	test.call_deferred()

func check(ok, message):
	print("PASS " if ok else "FAIL ", message)
	if not ok: failures += 1

func frames(n):
	for i in n: await physics_frame

func key(code, down):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await frames(2)

func tap(code):
	await key(code, true)
	await key(code, false)

func go(path):
	change_scene_to_file(path)
	await scene_changed
	await frames(12)
	var intro = current_scene.get_node_or_null("IntroCutscene")
	if intro == null: intro = current_scene.find_child("IntroCutscene", true, false)
	if intro: intro.finish(true)
	await frames(20)
	p = get_first_node_in_group("player")
	for k in 600:
		if p.can_move: break
		await process_frame

func wall(at, size):            # something solid to hook on to, high above the city
	var b = StaticBody2D.new()
	var s = CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = size
	b.add_child(s)
	b.position = at
	current_scene.add_child(b)
	return b

func stand(at):
	p.global_position = at
	p.velocity = Vector2.ZERO
	for i in 60:
		await physics_frame
		if p.is_on_floor(): break
	await frames(20)

func test():
	await process_frame
	quests = root.get_node("Quests")
	suits = root.get_node("Suits")
	bank = root.get_node("GameState")
	field = root.get_node("Field")
	var args = OS.get_cmdline_user_args()
	for part in ["path", "powers", "wardrobe", "water"]:
		if args.is_empty() or part in args:
			print("-- ", part)
			await call(part)
	print("FAILURES ", failures)
	quit(failures)

func path():
	check(suits.LIST.size() == quests.RANKS.size(), "one suit for every rank")
	check(suits.open("field") and not suits.open("sprint"), "a new cadet has the first suit only")
	check(not suits.wear("hook") and suits.worn == "field", "a locked suit can't be worn")
	var said = []
	quests.toast.connect(func(title, _l, _t): said.append(title))
	quests.earn("test", 310, "")
	check("NEW SUIT: SPRINT SUIT" in said and "NEW SUIT: HOOK SUIT" in said, "two ranks at once tell of both suits")
	check(suits.open("hook") and not suits.open("deep") and suits.next() == "deep", "the third rank opens the third suit")
	check(suits.wear("hook") and suits.pack_suit("sprint"), "wear one, pack one")
	check(suits.change() and suits.worn == "sprint" and suits.packed == "hook", "changing swaps the two")
	bank.style_coins = 7
	check(not suits.style("paint", "gold") and suits.look.paint == "" and bank.style_coins == 7, "too dear: nothing is bought")
	check(suits.style("paint", "moss") and bank.style_coins == 3 and suits.style("eyes", "cyan") and bank.style_coins == 0, "paint and eyes cost style coins")
	check(suits.style("paint", "") and suits.style("paint", "moss") and bank.style_coins == 0, "what was bought stays yours")
	var progress = root.get_node("Progress")
	var kept = JSON.parse_string(JSON.stringify(progress.pack()))
	progress.unpack({})
	check(suits.worn == "field" and suits.packed == "" and suits.owned.is_empty(), "a new game starts in the first suit")
	progress.unpack(kept)
	check(suits.worn == "sprint" and suits.packed == "hook" and suits.look.paint == "moss" and suits.look.eyes == "cyan", "the suits are kept with the game")
	kept["suits"] = {"worn": "field", "packed": "", "paint": "moss", "eyes": "", "owned": ["paint:moss"]}
	kept["quests"]["xp"] = 880
	progress.unpack(kept)
	check(quests.rank() == 4 and suits.open("glider") and not suits.open("echo") and suits.look.paint == "moss", "a game from before the ladder got steeper keeps its suits and paint")
	said.clear()
	quests.earn("test2", 440, "")
	check("NEW RANK: LIEUTENANT" in said and not "NEW SUIT: GLIDER SUIT" in said, "a suit that was open isn't announced again")
	bank.style_coins = 99
	check(not suits.style("hat", "captain") and not suits.style("hat", "shrimp") and suits.style("hat", "crown") and suits.look.hat == "crown" and bank.style_coins == 79, "some hats have to be earned first")
	check(suits.style("face", "smitten") and suits.style("trim", "neon"), "faces and trims are bought too")
	progress.unpack(JSON.parse_string(JSON.stringify(progress.pack())))
	check(suits.look.hat == "crown" and suits.look.face == "smitten" and suits.look.trim == "neon", "and kept")
	kept["quests"]["xp"] = 310
	kept.erase("suits")
	progress.unpack(kept)
	check(suits.worn == "field" and suits.open("hook"), "an older saved game opens what its rank has earned")
	kept["suits"] = {"worn": "pioneer", "packed": "nonsense", "paint": "gold", "eyes": 4, "owned": 3}
	progress.unpack(kept)
	check(suits.worn == "field" and suits.packed == "" and suits.look.paint == "" and suits.look.eyes == "", "a broken entry falls back to the first suit")
	quests.xp = 2400
	check(suits.open("pioneer") and suits.next() == "" and suits.next_line() == "", "a captain has them all")
	quests.xp = 0

func powers():
	quests.xp = 2400
	await go("res://cape.tscn")
	p.can_die = false
	var base = {"speed": p.speed, "push": p.push_power, "cool": p.dash_cooldown, "jump": p.jump_force, "drain": field.drain(), "lamp": field.lamp_reach()}
	check(p.anim.material == null, "the first suit is the cadet as painted")
	wall(Vector2(900, -2000), Vector2(1600, 40))          # floor up there: top at -2020
	wall(Vector2(1400, -2300), Vector2(40, 600))
	await stand(Vector2(900, -2030))
	check(p.is_on_floor(), "stands on the test floor")
	# sprint
	suits.wear("sprint")
	check(is_equal_approx(p.speed, base.speed * 1.12) and is_equal_approx(p.dash_cooldown, base.cool * 0.6) and field.drain() > base.drain, "sprint: faster, dash back sooner, colder")
	check(p.anim.material != null, "sprint: its own colours")
	await key(KEY_W, true)
	await frames(24)
	var y0 = p.global_position.y
	await key(KEY_C, true)
	await frames(12)
	check(p.global_position.y < y0 - 90, "sprint: C bursts straight up with W held (%d)" % (p.global_position.y - y0))
	await key(KEY_C, false)
	await key(KEY_W, false)
	p.get_node("SuitPower").wait = 0.0
	var x0 = p.global_position.x
	await tap(KEY_C)
	await frames(10)
	check(absf(p.global_position.x - x0) < 30, "sprint: once until landing")
	await stand(Vector2(900, -2030))
	await tap(KEY_C)
	await frames(12)
	check(p.global_position.x > 900 + 90, "sprint: on the ground again, it goes forward")
	# hook
	await stand(Vector2(1180, -2030))
	suits.wear("hook")
	await tap(KEY_D); await tap(KEY_D)
	await frames(2)
	check(not p.is_dashing, "hook: no dash")
	await key(KEY_D, false)
	await stand(Vector2(1180, -2030))
	var kit = p.get_node("SuitPower")
	await frames(3)
	check(kit.aim != Vector2.INF, "hook: shows where it would hold")
	await key(KEY_C, true)
	var top = p.global_position.y
	for i in 60:
		await physics_frame
		top = minf(top, p.global_position.y)
	check(top < -2030 - 140, "hook: pulls up the wall (%d)" % (top + 2030))
	await key(KEY_C, false)
	check(kit.pulling <= 0.0, "hook: lets go")
	# deep
	await stand(Vector2(900, -2030))
	suits.wear("deep")
	check(p.aquatic and field.lamp_reach() > base.lamp and is_equal_approx(field.drain(), base.drain * 0.6) and p.speed < base.speed, "deep: no depth limit, brighter, longer, slower")
	field.power = 20.0
	await tap(KEY_C)
	check(field.power >= 70.0, "deep: where nothing drains the suit, the cell charges the drone")
	field.power = 20.0
	await tap(KEY_C)
	check(field.power < 30.0, "deep: then the cell needs its time")
	# loader
	suits.wear("loader")
	check(not p.aquatic and is_equal_approx(p.push_power, base.push * 1.6) and field.has_shield(), "loader: strong, and takes a hit")
	var box = load("res://box.tscn").instantiate() if ResourceLoader.exists("res://box.tscn") else null
	check(box != null, "there is a crate to test with")
	if box:
		box.position = Vector2(1100, -2060)
		current_scene.add_child(box)
		await frames(40)
		var b0 = box.global_position.x
		await tap(KEY_C)
		await frames(50)
		check(box.global_position.x < b0 - 60, "loader: the crate comes (%d)" % (box.global_position.x - b0))
		box.queue_free()
	p.can_die = true
	field.shield_left = 0.0
	field.safe_left = 0.0
	p.die()
	check(not p.is_dead and not p.has_flashed_red and field.shield_left > 100.0, "loader: the hit is taken, and it needs time")
	p.can_die = false
	# glider
	var fell = []
	for id in ["field", "glider"]:
		suits.wear(id)
		await stand(Vector2(900, -2030))
		p.global_position.y = -3200
		p.velocity = Vector2.ZERO
		await key(KEY_C, true)
		await frames(60)
		fell.append(p.global_position.y + 3200)
		if id == "glider":
			check(p.jump_force > base.jump and p.push_power < base.push, "glider: jumps higher, pushes weaker")
			await frames(50)
			check(p.velocity.y > 300, "glider: the wings fold after a while")
		await key(KEY_C, false)
	check(fell[1] < fell[0] * 0.5, "glider: carries (%d, not %d)" % [fell[1], fell[0]])
	# echo
	suits.wear("echo")
	await stand(Vector2(900, -2030))
	var from = p.global_position
	await tap(KEY_C)
	await key(KEY_A, true)
	await frames(50)
	await key(KEY_A, false)
	check(p.global_position.distance_to(from) > 150, "echo: walked away")
	await tap(KEY_C)
	await frames(2)
	check(p.global_position.distance_to(from) < 12, "echo: and back")
	await stand(Vector2(900, -2030))
	kit.wait = 0.0
	await tap(KEY_C)
	p.global_position = Vector2(1000, -6)
	await frames(4)
	check(kit.ghost == Vector2.INF, "echo: too far, it is gone")
	# pioneer
	await stand(Vector2(900, -2030))
	suits.wear("pioneer")
	p.global_position.y = -3200
	p.velocity = Vector2.ZERO
	await key(KEY_C, true)
	await frames(60)
	check(kit.gliding and absf(p.global_position.x - 900) > 80, "pioneer: a burst, then the wings")
	await key(KEY_C, false)
	# changing on the way
	suits.packed = ""
	await stand(Vector2(900, -2030))
	await tap(KEY_Z)
	check(suits.worn == "pioneer", "nothing packed, nothing to change into")
	suits.packed = ""
	suits.pack_suit("hook")
	p.global_position.y = -2400
	await tap(KEY_Z)
	check(suits.worn == "pioneer", "not in the air")
	await stand(Vector2(900, -2030))
	await tap(KEY_Z)
	check(suits.worn == "hook" and suits.packed == "pioneer", "Z changes into the packed suit")
	suits.wear("sprint")
	p.can_move = false
	await tap(KEY_C)
	check(kit.bursting <= 0.0, "nothing happens in films and at puzzles")
	p.can_move = true
	suits.wear("field")
	check(is_equal_approx(p.speed, base.speed) and is_equal_approx(p.push_power, base.push) and is_equal_approx(p.dash_cooldown, base.cool) and is_equal_approx(p.jump_force, base.jump) and p.anim.material == null, "back in the first suit, all is as before")

func wardrobe():
	quests.xp = 310
	bank.style_coins = 4
	for place in [["res://cape.tscn", 230.0], ["res://Ship/crew_deck.tscn", 1957.0]]:
		suits.unpack({})
		await go(place[0])
		await stand(Vector2(place[1], -4))
		await tap(KEY_F)
		var w = current_scene.get_node_or_null("Wardrobe")
		check(w != null and w.owns_pause and paused, place[0] + ": F opens it")
		if w == null: continue
		await tap(KEY_D); await tap(KEY_D)
		check(w.picked == "hook", "D goes along the path")
		await tap(KEY_ENTER)
		check(suits.worn == "hook", "ENTER puts it on")
		await tap(KEY_A)
		await tap(KEY_Z)
		check(suits.packed == "sprint", "Z packs one")
		await tap(KEY_D); await tap(KEY_D)
		await tap(KEY_ENTER)
		check(w.picked == "deep" and suits.worn == "hook" and w.wear_btn.disabled, "a locked one stays locked")
		await tap(KEY_TAB)
		check(w.shop and w.buy_btn.visible and not w.wear_btn.visible, "TAB shows the style shop")
		w.goods.paint["moss"].pressed.emit()
		check(suits.look.paint == "" and bank.style_coins == 4, "a click only tries it on")
		w.buy_btn.pressed.emit()
		check(suits.look.paint == "moss" and bank.style_coins == 0, "paint is bought with a click")
		w.goods.paint["gold"].pressed.emit()
		await tap(KEY_ENTER)
		check(suits.look.paint == "moss" and "COSTS" in w.said, "and refused without the coins")
		await tap(KEY_ESCAPE)
		check(not paused and not w.owns_pause and not root.get_node("Menu").screen.visible if "screen" in root.get_node("Menu") else not paused, "ESC closes it, and no menu opens")
		bank.style_coins = 4
		suits.owned.clear()
		if "deck" in place[0]:
			var x = p.global_position
			await tap(KEY_C)
			await frames(10)
			check(p.global_position.distance_to(x) < 6 and p.get_node("SuitPower").pulling <= 0.0, "no hook aboard the ship")

func water():
	quests.xp = 2400
	suits.wear("sprint")
	await go("res://tritus.tscn")
	p.can_die = false
	for k in 40:                                   # down until it is wet
		if p.in_water: break
		p.global_position.y += 40
		await frames(2)
	check(p.in_water, "in the sea")
	await frames(20)
	var kit = p.get_node("SuitPower")
	kit.wait = 0.0
	await key(KEY_S, true)
	var y0 = p.global_position.y
	await tap(KEY_C)
	await frames(10)
	var deep = p.global_position.y - y0
	check(deep > 40 and deep < 130, "a burst in water is a weaker one (%d)" % deep)
	check(kit.wait > 2.0, "and takes three seconds to come back")
	await key(KEY_S, false)
	suits.wear("deep")
	kit.cell = 0.0
	await frames(30)
	await tap(KEY_C)
	check(kit.cell > 50.0, "the spare cell gives air")
	suits.packed = ""
	suits.pack_suit("hook")
	kit.swap_wait = 0.0
	await tap(KEY_Z)
	check(suits.worn == "hook", "suits change under water too")
