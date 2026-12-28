extends "res://Tests/quest_test.gd"
## Run with --headless --fixed-fps 60 --script res://Tests/arcadia_quests_test.gd -- part   (birds, film, yard, blink, lastday, gears)
## ARCADIA's own six quests, played with real key presses. Each takes the quest from its giver over the field radio's rules,
## does it wrong once, does it right, and checks what is kept.

func test():
	quests = root.get_node("Quests")
	bank = root.get_node("GameState")
	bank.planets_reached["arcadia"] = true
	quests.xp = 5000
	await go("res://planet_1.tscn")
	for part in OS.get_cmdline_user_args(): await call(part)
	print("QUEST FAILURES: ", failures)
	quit(failures)

func ready(id):
	check(quests.offered(id), id + " is offered")
	quests.accept(id)
	check(quests.active(id), id + " is taken on")

func near_to(path, off := Vector2(0, -24)):
	await stand(node(path).global_position + off)
	await frames(30)
	return node(path)

func until(what: Callable, n := 900):
	for i in n:
		if what.call(): return true
		await process_frame
	return false

func handed(id):
	check(quests.ready_to_hand_in(id), id + " can be handed in")
	var e = quests.LIST[id]
	if e.has("ask"): check(e.answers.size() == 3 and e.right < 3, "and there is a question")
	quests.finish(id)
	check(quests.done(id), id + " is done")

func birds():
	ready("birds")
	var b = await near_to("Gameplay/Bird0")
	check(await until(func(): return quests.flags.has("birds_film"), 200), "the film starts")
	await frames(60)
	check(not p.can_move, "nobody walks in a film")
	await tap(KEY_ESCAPE)
	await frames(10)
	check(p.can_move and p.camera.is_current(), "it can be skipped")
	for k in 3:
		b = await near_to("Gameplay/Bird%d" % k)
		await tap(KEY_F)
		check(b.busy and await until(func(): return b.phase == b.ASKS), "bird %d sings its half" % k)
		if k == 0:
			for i in 3: await tap(KEY_F)
			check(b.phase == b.WRONG and not quests.has("birds", b.name), "a wrong end: only leaves")
			await until(func(): return b.phase == b.ASKS)
		await whistle(b)
		check(quests.has("birds", b.name), "the right end: bird %d comes out" % k)
		check(await until(func(): return not b.busy) and p.can_move, "and the cadet can walk on")
	var old = await near_to("Gameplay/Bird3")
	check(old.wanted(), "now the old one is listening")
	await tap(KEY_F)
	await until(func(): return old.phase == old.ASKS)
	await whistle(old)
	check(quests.flags.has("oldbird"), "the old one answers")
	await until(func(): return not old.busy)
	handed("birds")

func whistle(b):
	var end = b.song().slice(b.given())
	for i in end.size():
		for k in absi(end[i] - 2): await tap(KEY_W if end[i] > 2 else KEY_S)
		await tap(KEY_F)

func film():
	ready("film")
	for k in [1, 2, 3]:
		var f = await near_to("Gameplay/Film%d" % k)
		await tap(KEY_F)
		check(f.phase == f.UP and f.ghosts.size() == 3, "film %d is up" % k)
		await stand(f.shot_at + Vector2(-260, -90 if k < 3 else -200))
		await frames(80)
		check(f.phase == f.UP and not f.fits[2], "it doesn't fit just anywhere")
		await stand(f.shot_at + Vector2(0, -44))
		if f.wrong_way:
			await frames(100)
			check(f.phase == f.UP, "nor the wrong way round")
			await tap(KEY_T)
		check(await until(func(): return f.phase == f.SHADOW, 260), "the hills lie on their lines: the shadow")
		await stand(f.tin + Vector2(0, -20))
		await frames(170)
		await tap(KEY_F)
		check(f.phase == f.SHOWN, "the tin is dug out")
		await frames(60)
		await tap(KEY_F)
		check(quests.has("film", f.name) and p.can_move, "film %d is kept" % k)
	for n in ["MountainsFar", "MountainsMid", "ForestNear"]: check(node("Backdrop/" + n).get_child_count() == 2, "nothing is left hanging in " + n)
	handed("film")

func yard():
	ready("yard")
	await near_to("Gameplay/YardIn")
	await tap(KEY_F)
	check(await until(func(): return quests.flags.has("yard")), "into the yard")
	await until(func(): return p.can_move)
	var c = await near_to("Gameplay/CartTable")
	for s in 2:
		# exactly one timetable works
		var works = 0
		await tap(KEY_F) if not c.busy else null
		check(c.phase == c.PLANS and c.rows().size() == 3 + s, "shift %d" % (s + 1))
		var mine = c.starts.duplicate()
		var room = c.rows().map(func(r): return c.CLOSING[s] - r.length() + 1)
		var all = room.reduce(func(a, b): return a * b, 1)
		for i in all:
			var left = i
			for k in room.size():
				c.starts[k] = left % room[k]
				left /= room[k]
			if c.trouble().is_empty(): works += 1
		check(works == 1, "one timetable of %d works (%d)" % [all, works])
		c.starts.assign(mine)
		await tap(KEY_F)
		check(await until(func(): return c.phase == c.CRASH), "as they stand, they crash")
		check(await until(func(): return c.phase == c.PLANS), "and go back")
		for i in c.rows().size():
			for k in absi(c.answer()[i] - c.starts[i]): await tap(KEY_D if c.answer()[i] > c.starts[i] else KEY_A)
			await tap(KEY_S)
		await tap(KEY_F)
		check(await until(func(): return quests.has("yard", "Shift%d" % (s + 1)), 1200), "all in: shift %d" % (s + 1))
	check(p.can_move and not c.busy, "done with the board")
	await near_to("Gameplay/YardOut")
	await tap(KEY_F)
	check(await until(func(): return p.global_position.y < 1000.0), "and out again")
	handed("yard")

func blink():
	ready("blink")
	var b = await near_to("Gameplay/StarBowl")
	await tap(KEY_F)
	check(not b.busy, "by day it is only water")
	var sky = b.sky()
	for k in 2:
		sky.turn()
		await until(func(): return not sky.turning())
	check(b.dark_now() > 0.95, "night")
	await stand(b.global_position + Vector2(0, -20))
	await frames(30)
	await tap(KEY_F)
	check(b.phase == b.LOOKS, "the sky is in the bowl")
	await tap(KEY_F)
	check(b.found == 0, "the empty water is no star")
	for i in 11:
		check(await until(func(): return b.out(i), 500), "star %d goes out" % (i + 1)) if i in [0, 10] else null
		b.at = b.SIGN[i] + Vector2(0.02, 0.02)
		await tap(KEY_F)
	check(b.phase == b.SHOWN, "all eleven joined")
	await frames(110)
	await tap(KEY_F)
	check(quests.has("blink", "StarBowl") and p.can_move, "kept")
	handed("blink")

func lastday():
	ready("lastday")
	for n in ["NoteCamp", "NoteMori", "NoteRope", "NoteFlare"]:
		var t = await near_to("Gameplay/" + n)
		await tap(KEY_F)
		check(t.busy, n + " is read")
		await frames(50)
		await tap(KEY_F)
		check(quests.has("lastday", n) and p.can_move, "and kept")
	# what the notes say leaves one answer
	var orders = []
	for a in 4: for b in 4: for c in 4: for d in 4: if [a, b, c, d].reduce(func(m, v): return m | (1 << v), 0) == 15: orders.append([a, b, c, d])
	var fit = []
	for w in orders: for g in orders:                       # w: where Hale, Okonjo, Vex, Mori were; g: what they took
		if w[3] == 3 and g[3] == 3 and g[2] == 1 and w[2] != 1 and g[w.find(0)] == 0 and g[1] != 2 and g[w.find(1)] == 2: fit.append([w, g])
	check(fit == [[[1, 0, 2, 3], [2, 0, 1, 3]]], "the notes leave one answer: %s" % [fit])
	var l = await near_to("Gameplay/CrewLocker")
	await tap(KEY_F)
	await tap(KEY_F)
	check(l.phase == l.WRONG, "it stays shut")
	await until(func(): return l.phase == l.SETS)
	for i in 4:
		for k in 2:
			while l.wheels[i][k] != l.RIGHT[i][k]: await tap(KEY_E)
			await tap(KEY_S)
		await tap(KEY_D)
	await tap(KEY_F)
	check(await until(func(): return l.phase == l.TALKS), "it opens, and the recording runs")
	for k in 8: await tap(KEY_F)
	check(quests.flags.has("lastday") and p.can_move, "heard to the end")
	handed("lastday")

func gears():
	ready("gears")
	var m = node("Gameplay/HeatingWorks")
	await stand(Vector2(51200, -790))
	check(await until(func(): return quests.flags.has("gears_film"), 300), "the film starts")
	check(await until(func(): return p.can_move, 900), "and ends by itself")
	check(not m.home().calm, "the storm goes on")
	await stand(Vector2(51450, -880))
	await frames(40)
	await tap(KEY_F)
	check(m.phase == m.PICKS and m.home().calm, "by the firebox it is warm")
	for k in 8:                                            # from the top, always: the coal runs out
		m.pick = [0, 1, 2, 3, 4].filter(func(i): return m.ice[i] > 0)[0]
		await tap(KEY_F)
		await until(func(): return m.phase != m.FLOWS)
	check(m.phase == m.LOST, "from top to bottom doesn't work")
	await tap(KEY_F)
	check(m.phase == m.PICKS and m.coal == m.COAL, "once more")
	for k in m.ANSWER:
		var next = m.best()
		check(next >= 0, "Ojos knows the way: " + m.advice()) if k == 1 else null
		m.pick = k
		await tap(KEY_F)
		await until(func(): return m.phase != m.FLOWS)
	check(m.phase == m.WORKS and m.coal == 2, "free, with coal to spare")
	await tap(KEY_F)
	check(quests.has("gears", "HeatingWorks") and p.can_move, "it runs")
	var peaks = m.home()
	peaks.heat = 30.0
	await stand(Vector2(51450, -870))
	await frames(80)
	check(peaks.heat > 45.0 and not peaks.calm, "and warms the cadet: %d" % peaks.heat)
	handed("gears")
