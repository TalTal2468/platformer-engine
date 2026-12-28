extends "res://Tests/arcadia_quests_test.gd"
## Run with --headless --fixed-fps 60 --script res://Tests/salt_test.gd -- lake | springs | gate
## THE SALT IN ITS BONES, played with real key presses.
func test():
	quests = root.get_node("Quests")
	bank = root.get_node("GameState")
	for k in ["arcadia", "tritus"]: bank.planets_reached[k] = true
	for part in OS.get_cmdline_user_args(): await call(part)
	print("QUEST FAILURES: ", failures)
	quit(failures)

func keys(k, down):
	var e = InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func lake():
	bank.planets_reached.erase("tritus")
	check(not quests.offered("salt"), "not before TRITUS")
	bank.planets_reached["tritus"] = true
	var F = load("res://Quests/saltplate.gd")
	var works = []
	for a in 32: for b in 34: if F.trouble(0, 0, a).is_empty() and F.trouble(1, a, b).is_empty(): works.append([a, b])
	check(works == [[19, 33]], "the plates fit in one way only: %s" % [works])
	await go("res://planet_1.tscn")
	var f = node("Gameplay/Saltplate")
	await stand(Vector2(27100, 230))
	await frames(60)
	check(f.phase == f.SHADOW and f.shown == 0.0 and not quests.flags.has("salt_met"), "without the quest: a shadow")
	await go("res://planet_1.tscn")
	ready("salt")
	f = node("Gameplay/Saltplate")
	check(not quests.ready_to_hand_in("salt"), "nothing done yet")
	await stand(Vector2(26700, 220))
	keys(KEY_RIGHT, true)                                   # straight at it, as fast as it goes
	check(await until(func(): return f.phase == f.FLEES, 400), "rushed at, it swims off")
	keys(KEY_RIGHT, false)
	check(quests.flags.has("salt_met") and root.get_node("Quests").flags.has("seen:saltplate"), "but it was seen")
	check(await until(func(): return f.phase == f.FEEDS, 600), "and feeds somewhere else")
	await stand(Vector2(f.goal.x - 120, 250))
	check(await until(func(): return f.phase == f.TRUSTS, 500), "keep still, and it gets used to the cadet")
	check(await until(func(): return f.near(), 300), "and comes near")
	print("SALT trusts at ", f.global_position.round(), " cadet ", p.global_position.round())
	await tap(KEY_F)
	check(f.busy, "its plates")
	await tap(KEY_F)
	check(not f.won and not f.bad.is_empty(), "as they lie, they don't fit")
	for i in 8: await tap(KEY_A)
	await tap(KEY_F)
	check(f.fits[0] and not f.fits[1], "the second one does")
	await tap(KEY_S)
	for i in 24: await tap(KEY_D)
	await tap(KEY_F)
	check(f.won, "and the third")
	await frames(60)
	await tap(KEY_F)
	check(quests.flags.has("salt_read") and p.can_move and not f.busy, "read")
	await frames(300)
	check(f.global_position.y < 420.0 and f.global_position.y > 200.0, "it swims on in the lake")

func springs():
	await go("res://tritus.tscn")
	ready("salt")
	check(not node("Gameplay/SaltSpring1").wanted(), "nothing to do with them before the plates are read")
	quests.flag("salt_met")
	quests.flag("salt_read")
	for k in [1, 2, 3]:
		var s = node("Gameplay/SaltSpring%d" % k)
		var q = PhysicsRayQueryParameters2D.create(s.global_position + Vector2(0, -60), s.global_position + Vector2(0, 80))
		q.exclude = [p.get_rid()]
		var hit = root.world_2d.direct_space_state.intersect_ray(q)
		check(hit and absf(hit.position.y - s.global_position.y) < 16.0, "spring %d is on the bottom: %s" % [k, hit.position.y - s.global_position.y if hit else "?"])
		await stand(s.global_position + Vector2(0, -60))
		await frames(30)
		await tap(KEY_F)
		check(s.busy, "listening to spring %d" % k)
		if k == 1:
			await until(func(): return s.phase == s.KEEPS, 300)
			check(await until(func(): return s.phase == s.WAITS, 900), "without a beat of one's own it only starts again")
		var down = false
		for i in 1200:
			var b = s.phase == s.KEEPS and s.blowing() >= 0
			if b != down:
				for j in 8: await process_frame              # (nobody is quicker than that)
				keys(KEY_F, b)
				down = b
			await process_frame
			if s.phase == s.SHOWS: break
		check(s.phase == s.SHOWS and s.right == (k == 3), "spring %d: %s" % [k, "its spring" if k == 3 else "not the one"])
		await frames(20)
		await tap(KEY_F)
		check(p.can_move and quests.flags.has("salt_spring") == (k == 3), "and on")

func gate():
	await go("res://planet_1.tscn")
	ready("salt")
	for x in ["salt_met", "salt_read", "salt_spring"]: quests.flag(x)
	var g = node("Gameplay/SaltGate")
	var f = node("Gameplay/Saltplate")
	keys(KEY_RIGHT, true)
	await stand(Vector2(27900, 250))
	await frames(90)
	keys(KEY_RIGHT, false)
	print("SALT at the wall ", p.global_position.round(), " near ", g.near())
	check(g.near(), "the gate is in reach without Deep Fins")
	await tap(KEY_F)
	check(g.busy and f.phase == f.LISTENS, "it listens, and so does the fish")
	for i in 3:
		await beat(1)
		await beat(1)
		check(g.got.is_empty() and g.wrong > 0.0, "a wrong one: dark")
		await frames(70)
	await tap(KEY_ESCAPE)
	check(not g.busy and p.can_move, "one can leave")
	await tap(KEY_F)
	for b in f.PATTERN: await beat(b)
	check(await until(func(): return g.open > 0.5, 400), "it opens")
	check(await until(func(): return quests.flags.has("salt_gate") and p.can_move, 1200), "the fish swims through")
	print("SALT fish at ", f.global_position.round())
	check(f.global_position.x > 28200.0 and p.camera.is_current(), "and the camera comes back")
	handed("salt")
	check(await until(func(): return f.global_position.x < 27700.0, 3600), "later on it comes back by itself")
	check(load("res://Quests/wildlife.gd").guide().size() == 10, "ten animals in the guide to TRITUS")

func beat(long):
	await frames(8)
	keys(KEY_F, true)
	await frames(48 if long else 10)
	keys(KEY_F, false)
	await frames(6)
