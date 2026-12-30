extends "res://Tests/quest_test.gd"
## Run with --headless --fixed-fps 60 --script res://Tests/harbour_test.gd
## The ships of Nordhavn: they come, blow their horn close by, pass and leave, and the bay is empty most of the time.
func test():
	quests = root.get_node("Quests")
	bank = root.get_node("GameState")
	bank.set_meta("nordhavn", true)
	await go("res://nordhavn.tscn")
	await frames(60)
	var t = get_first_node_in_group("north_sky").traffic
	check(t != null and t.ships.is_empty(), "at first the bay is empty")
	for kind in ["cargo", "giant", "liner", "feeder", "ferry", "tug"]:
		for i in {"ferry": t.FERRIES, "liner": t.LINERS, "tug": t.TUGS}.get(kind, t.LINES).size(): check(t.picture(kind, i).get_width() > 90, "a picture of every ship")
	Engine.time_scale = 1.0
	var line = get_first_node_in_group("north_sky").line
	check(line != null, "there is a freight line")
	var kinds := {}
	var loose := 0
	var traded := 0
	var trains := 0
	var had := false
	var stays := 0.0
	var before := {}                                      # a ship that lies here: [boxes on it, boxes on the train, in all]
	var empty := 0.0
	var all := 0.0
	var most := 0
	var horns := 0
	for i in 36000:                                       # an hour or so of the harbour's own time
		t._process(0.1)
		line.step(0.1)
		if not line.train.is_empty() and not had: trains += 1
		had = not line.train.is_empty()
		var ship = t.moored()
		if not ship.is_empty() and ship.rest:
			stays = maxf(stays, ship.stay)
			if ship.served and had:
				var n = 0
				for q in ship.stack: n += q[1].size()
				for car in line.train.cars: for q in car.load: n += 0 if q.is_empty() else 1
				for c in line.cranes: n += 0 if c.hold.is_empty() else 1
				if not before.has("n"): before["n"] = n
				check(n == before.n, "no box is lost, none comes from nowhere: %d, %d" % [n, before.n]) if n != before.n else null
		elif before.has("n"):
			traded += 1
			before = {}
		all += 1.0
		most = maxi(most, t.ships.size())
		if t.ships.all(func(s): return s.x > t.view.position.x * t.FAR + t.view.size.x or s.x + s.long < t.view.position.x * t.FAR): empty += 1.0
		for s in t.ships:
			if t.seen(s) and not s.led and not kinds.has(s.kind): kinds[s.kind] = int(i / 10.0)
			if s.kind == "cargo" and not s.berth: loose += 1
		if i % 500 == 0: await process_frame
	check(loose == 0, "every middling container ship makes fast here")
	check(kinds.keys().filter(func(k): return k != "liner").size() == 5, "all five everyday kinds come: %s" % [kinds.keys()])
	var rare := 0
	for i in 1500: if t.next() == "liner": rare += 1
	check(rare > 85 and rare < 115, "a liner about once in fifteen: %d in 1500" % rare)
	check(empty / all > 0.65, "the bay is mostly empty: %d%%" % (100.0 * empty / all))
	check(most <= 3, "one at a time, and its tugs: %d" % most)
	check(traded >= 2, "ships and trains trade: %d times" % traded)
	check(trains > traded + 5, "and trains pass: %d" % trains)
	check(stays < t.STAYS, "nobody has to give up waiting: %d s" % stays)
	for kind in ["giant", "liner", "feeder", "ferry", "tug"]:        # each comes all the way past, and is gone
		t.ships.clear()
		var s = t.send(kind)
		var was = false
		for i in 4000:
			t._process(0.1)
			was = was or t.seen(s)
			if not s in t.ships: break
		check(was and not s in t.ships, "%s passes" % kind)
	print("HARBOUR first seen after (s) ", kinds)
	print("HARBOUR trades ", traded, " trains ", trains, " longest stay ", int(stays))
	print("HARBOUR empty ", snappedf(empty / all, 0.01), " most ", most)
	print("QUEST FAILURES: ", failures)
	quit(failures)
