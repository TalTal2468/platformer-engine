extends "res://Tests/quest_test.gd"
## Run with --headless --fixed-fps 60 --script res://Tests/sea_test.gd -- part   (part: songs, rays, shoals, giant, eggs, night, others, talks, every1, every2, arcadia; none: all)
## TRITUS's quests: the animals, the places they lead to, the radio buoy, and the talks and the log.

func test():
	quests = root.get_node("Quests")
	bank = root.get_node("GameState")
	var part = OS.get_cmdline_user_args()
	for n in ["songs", "rays", "shoals", "giant", "eggs", "night", "others", "crabs", "talks", "every1", "every2", "every3", "arcadia"]: if part.is_empty() or n in part: await call(n)
	print("SEA FAILURES: ", failures)
	quit(failures)

func sea(done := []):
	fresh()
	for id in done: quests.state[id] = "done"
	await go("res://tritus.tscn")

func air(): node("Map/Ocean").air = 70.0

## Swims to a place at the cadet's own speed; calls each frame.
func swim(to, fast := 330.0, each := Callable()):
	for k in 700:
		if not p.can_move: break
		var off: Vector2 = to - p.global_position
		if off.length() < 8.0: break
		p.velocity = Vector2.ZERO
		p.global_position += off.limit_length(fast / 60.0)
		air()
		if each.is_valid(): each.call()
		await process_frame

func radio(who):
	await stand(post().global_position + (Vector2(-40, 30) if node("Gameplay/RadioBuoy") else Vector2(-40, -4)))
	await tap(KEY_F)
	check(paused and node("CrewPanel").mode == "radio", "the buoy answers")
	check(await press(load("res://Crew/people.gd").name_of(who) + ","), "calling " + who)

func radio_take(who, ids):
	for id in ids:
		await radio(who)
		check(await press("NEW QUEST: " + quests.LIST[id].title), who + " offers " + id + " over the radio")
		check(await press("I'LL DO IT") and quests.active(id), "taken on: " + id)
		await leave()
		check(not paused, "and hangs up")

func radio_hand(who, id):
	var c: int = bank.coins
	var s: int = bank.style_coins
	check(quests.ready_to_hand_in(id), id + " is ready to hand in")
	await radio(who)
	check(await press("DONE: " + quests.LIST[id].title), "handing it in")
	if quests.LIST[id].has("ask"):
		check(await press(quests.LIST[id].answers[0]) and not quests.done(id), "a wrong answer costs nothing")
		check(await press(quests.LIST[id].answers[quests.LIST[id].right]), "the right answer")
	check(paid(id, c, s), "paid: " + id)
	await leave()

## A door that has come up, and the room behind it.
func into(door, room, off := Vector2(0, -46)):
	var d = node("Gameplay/" + door)
	await frames(200)
	check(d.risen, door + " is up")
	await stand(d.global_position + off)
	await tap(KEY_F)
	await frames(90)
	check(node("Gameplay/" + room).inside and p.can_move, "through it into " + room)
	var ocean = node("Map/Ocean")
	ocean.air = 30.0
	await frames(60)
	check(ocean.air > 30.0 and ocean.room != null, "there is air in there")

func out_of(room, door):
	await stand(node("Gameplay/%s/Out" % room).global_position + Vector2(0, -4))
	await tap(KEY_F)
	await frames(90)
	check(not node("Gameplay/" + room).inside and p.can_move and p.global_position.distance_to(node("Gameplay/" + door).global_position) < 80.0 and node("Map/Ocean").room == null, "and back out in the sea")

func open_water(at_, what):
	var probe := PhysicsPointQueryParameters2D.new()
	probe.position = at_
	probe.exclude = [p.get_rid()]
	check(root.world_2d.direct_space_state.intersect_point(probe).is_empty(), "%s is in open water, %s" % [what, at_])

const WASD := [KEY_W, KEY_A, KEY_S, KEY_D]

func songs():
	fresh()
	await go("res://cape.tscn")
	await take_on("Nila", ["soft"])
	await go("res://tritus.tscn")
	for i in [1, 2, 3]:
		var j = node("Gameplay/Jelly%d" % i)
		open_water(j.global_position, j.name)
		open_water(j.global_position + Vector2(-236, 45), "where the cadet waits")
		await stand(j.global_position + Vector2(-90, 40))
		air()
		await tap(KEY_F)
		check(j.busy, "jelly %d sings" % i)
		if i == 1:
			for k in 300: if j.phase != 2: await process_frame
			await tap(KEY_S)
			check(j.phase == 3 and j.long == 2, "a wrong note, and it begins again")
			for k in 200: if j.phase != 1: await process_frame
		for round_ in [2, 3, 4]:
			for k in 400: if j.phase != 2 or j.long != round_: await process_frame
			for n in round_: await tap(WASD[j.SONGS[j.which][n]])
		for k in 120: if j.busy: await process_frame
		check(quests.has("soft", j.name) and p.can_move, "its song is learned")
	check(load("res://Quests/wildlife.gd").friend("jelly"), "the jellies trust the cadet")
	var ocean = node("Map/Ocean")
	var wild = node("Map/Life/Jelly1")
	await stand(wild.global_position + Vector2(0, 50))
	ocean.air = 60.0
	for k in 60:
		p.velocity = Vector2.ZERO
		p.global_position = wild.global_position + Vector2(0, 50)
		await process_frame
	check(ocean.air > 55.0, "and don't sting any more")
	await radio_hand("nila", "soft")
	await radio_take("ivo", ["organ"])
	var d = node("Gameplay/OrganDoor")
	check(d.up == 0.0, "no door yet")
	await stand(d.global_position + Vector2(-60, -200))
	await into("OrganDoor", "OrganRoom")
	check(quests.step("organ", 0) == [1, 1], "the first step is done")
	var o = node("Gameplay/OrganRoom/TideOrgan")
	await at(o)
	await tap(KEY_F)
	for n in [0, 1, 0]: await tap(WASD[n])
	await tap(KEY_S)
	check(o.at == 0, "a wrong note takes the verse back")
	for n in o.whole(): await tap(WASD[n])
	check(o.won, "twelve notes")
	await tap(KEY_F)
	check(quests.ready_to_hand_in("organ") and p.can_move, "played")
	await out_of("OrganRoom", "OrganDoor")
	await radio_hand("ivo", "organ")

func rays():
	await sea()
	await radio_take("nila", ["splinter"])
	var r = node("Gameplay/HurtRay")
	open_water(r.global_position, "the ray")
	open_water(r.global_position + Vector2(-132, -69), "the cadet at the cable")
	await stand(r.global_position + Vector2(-110, 0))
	await tap(KEY_F)
	check(r.phase == 1 and not p.can_move, "pulling")
	await frames(20)
	await key(KEY_F, true)
	var before := 0.0
	for k in 300:
		if r.flinch <= 0.0:
			before = r.out
			await process_frame
	check(r.out < before, "holding on when it tenses costs some of it")
	await key(KEY_F, false)
	for k in 2400:
		if r.phase != 1: break
		var want: bool = r.tense <= 0.0
		if Input.is_action_pressed("interact") != want: await key(KEY_F, want)
		else: await process_frame
	await key(KEY_F, false)
	check(r.phase == 2 and p.can_move and quests.has("splinter", "HurtRay"), "it is free")
	var from: Vector2 = r.global_position
	await frames(60)
	check(r.global_position.distance_to(from) > 200.0 and not r.near() and r.prompt.modulate.a < 0.5, "and gone: nothing to hold on to")
	air()
	var hits := 0
	var took := 0
	var lost := 0.0
	var probe := PhysicsPointQueryParameters2D.new()
	probe.exclude = [p.get_rid()]
	var ocean = node("Map/Ocean")
	p.can_move = true
	for k in 4000:                                            # after it, at the speed a cadet swims, from the air they have
		if r.phase != 2: break
		took += 1
		var off: Vector2 = r.global_position - p.global_position
		lost = maxf(lost, off.length())
		p.velocity = Vector2.ZERO
		p.global_position += off.limit_length(280.0 / 60.0)
		probe.position = r.global_position
		if not root.world_2d.direct_space_state.intersect_point(probe).is_empty(): hits += 1
		await process_frame
	check(r.phase == 3 and hits == 0 and lost < 700.0 and ocean.air > 12.0 and not p.is_dead, "followed for %.1f s, never more than %d px behind, through rock %d times, air left %d" % [took / 60.0, lost, hits, ocean.air])
	await frames(240)
	check(r.lies >= 1.0, "it goes under the sand: %s" % r.global_position)
	var lay: Vector2 = r.global_position
	for k in 150:
		p.velocity = Vector2.ZERO
		if k < 20: p.global_position = lay + Vector2(80, -60)
		await process_frame
	check(r.global_position.distance_to(lay) > 120.0, "too close, and it moves on")
	air()
	await into("NurseryDoor", "NurseryRoom")
	check(p.in_water and quests.ready_to_hand_in("splinter"), "the nursery")
	await out_of("NurseryRoom", "NurseryDoor")
	var ray = node("Map/Life/Stingray2")
	for far in [true, false]:                                 # it only stings who stays
		air()
		ray.t = 9.0
		var states := {}
		var stung := false
		var away := 0.0
		for k in 420:
			p.velocity = Vector2.ZERO
			if ray.state in [0, 1] and states.size() < 3 or not far and not stung: p.global_position = ray.global_position + Vector2(40, -60)
			elif far: p.global_position += Vector2(5, -2) if away < 400.0 else Vector2.ZERO
			away = p.global_position.distance_to(ray.global_position)
			states[ray.state] = true
			stung = stung or ocean.leaking > 0.0
			if stung: break
			await process_frame
		check(states.has(2) and stung != far, "a wild ray warns, and " + ("lets go who leaves" if far else "stings who stays"))
		if far: check(ray.state == 0 and absf(ray.position.x - ray.home_x) < 220.0, "and hides again: state %d" % ray.state)
		await frames(200)
	await radio_hand("nila", "splinter")

func shoals():
	await sea()
	await radio_take("marisol", ["herd"])
	for i in [1, 2, 3]:
		var h = node("Gameplay/Shoal%d" % i)
		await stand(h.global_position + Vector2(-120, 25))
		if i == 1:
			for k in 5:
				p.velocity = Vector2(500, 0)
				p.global_position = h.global_position + Vector2(-100, 25)
				await process_frame
			check(h.fright > 0.5, "rushed, it scatters")
			p.velocity = Vector2.ZERO
		await stand(h.global_position + (h.global_position - h.ring).normalized() * 200.0 + Vector2(0, 25))
		var frames_ := 0
		while not h.gone() and frames_ < 2400:
			frames_ += 1
			var behind: Vector2 = h.global_position + (h.global_position - h.ring).normalized() * 150.0 + Vector2(0, 25)
			p.velocity = Vector2.ZERO
			p.global_position += (behind - p.global_position).limit_length(240.0 / 60.0)
			p.global_position.y = clampf(p.global_position.y, 40.0, node("Map/SeaFloor").height_at(p.global_position.x) - 4.0)
			if OS.has_environment("TRACE") and frames_ % 120 == 0: print("   ", h.global_position, " ring ", h.ring, " cadet ", p.global_position, " dead ", p.is_dead)
			air()
			await process_frame
		check(h.gone(), "shoal %d is home in %.1f s" % [i, frames_ / 60.0])
	check(not quests.offered("giant"), "the hill waits for the ray")
	await radio_hand("marisol", "herd")
	quests.state["splinter"] = "done"
	check(quests.offered("giant"), "and then it is next")

func giant():
	await sea(["splinter", "herd"])
	await radio_take("nila", ["giant"])
	var h = node("Gameplay/Hillback")
	open_water(h.global_position + Vector2(0, -230), "over the hill")
	for i in 3:
		var by: Vector2 = h.CRUSTS[i] + [Vector2(-62, -44), Vector2(0, -20), Vector2(62, -44)][i]
		await stand(h.global_position + by)
		await key(KEY_F, true)
		for k in 700:
			if h.left[i] <= 0.0: break
			p.global_position += ((h.global_position + by) - p.global_position).limit_length(5.0)
			air()
			await process_frame
		await key(KEY_F, false)
		check(h.left[i] <= 0.0, "growth %d is off" % i)
	check(h.phase == 1 and not p.can_move, "it wakes")
	for k in 1100: if h.phase != 2: await process_frame
	check(h.phase == 2 and p.can_move and quests.step("giant", 0) == [1, 1], "it is up")
	await into("HillHatch", "HatchRoom")
	var s = node("Gameplay/HatchRoom/PlateStone")
	await at(s)
	await tap(KEY_F)
	var reach := {2: true}
	for k in 6: for from in reach.keys(): for w in WASD:
		s.here = from
		s.key(w)
		reach[s.here] = true
	check(reach.size() == 11, "every plate can be reached: %d" % reach.size())
	s.begin()
	for i in [0, 2, 3, 5, 8]: s.flip(i)
	check(not s.won and s.wait > 0.0, "a wrong five go out again")
	await frames(80)
	check(s.on.is_empty(), "all dark")
	for i in h.PATTERN: await plate(s, i)
	check(s.won, "the five that glow")
	await tap(KEY_F)
	check(quests.ready_to_hand_in("giant"), "done")
	await out_of("HatchRoom", "HillHatch")
	await radio_hand("nila", "giant")
	await go("res://tritus.tscn")
	await frames(20)
	check(node("Gameplay/Hillback").phase == 2 and node("Gameplay/HillHatch").risen, "it still swims there the next time")

## Goes to a plate with the keys, and lights it.
func plate(s, to):
	var seen := {s.here: []}
	var line := [s.here]
	var start: int = s.here
	while not line.is_empty() and not seen.has(to):
		var from = line.pop_front()
		for w in WASD:
			s.here = from
			s.key(w)
			if not seen.has(s.here):
				seen[s.here] = seen[from] + [w]
				line.append(s.here)
	s.here = start
	for w in seen[to]: await tap(w)
	check(s.here == to, "at plate %d" % to)
	await tap(KEY_F)

func eggs():
	quests.flags["hillback"] = true
	quests.flags["door:HillHatch"] = true
	fresh()
	for id in ["splinter", "herd", "giant"]: quests.state[id] = "done"
	quests.flags["hillback"] = true
	await go("res://tritus.tscn")
	await radio_take("nila", ["eggs"])
	var e = node("Gameplay/WarmEgg1")
	await stand(e.global_position + Vector2(-20, -34))
	await tap(KEY_F)
	check(e.phase == 1, "picked up")
	for k in 700:
		if e.phase != 1: break
		air()
		await process_frame
	check(e.phase == 2, "it cools and sleeps")
	await frames(120)
	check(e.phase == 0 and e.global_position.distance_to(e.home) < 5.0, "and is back where it lay")
	var by := [[Vector2(3545, 800), Vector2(3545, 560), Vector2(4090, 640), Vector2(4120, 940), Vector2(4500, 880), Vector2(5080, 860), Vector2(5300, 850), Vector2(5760, 1400), Vector2(6440, 1400)], [Vector2(4880, 860), Vector2(5300, 850), Vector2(5760, 1400), Vector2(6440, 1400)], [Vector2(6420, 1760), Vector2(6480, 1840)]]
	var last := [Vector2(6480, 1840), Vector2(6880, 1500), Vector2(7840, 2060), Vector2(8700, 1380), Vector2(9180, 1240), Vector2(9500, 1180)]
	for i in 3:
		var egg = node("Gameplay/WarmEgg%d" % (i + 1))
		await stand(egg.global_position + Vector2(-20, -34))
		await tap(KEY_F)
		check(egg.phase == 1, "egg %d picked up" % (i + 1))
		var least := [1.0]
		var watch := func(): least[0] = minf(least[0], egg.warm)
		for to in by[i] + last:
			await swim(to, 330.0, watch)
			if OS.has_environment("TRACE"): print("   to ", to, " at ", p.global_position, " warm ", egg.warm, " phase ", egg.phase, " dead ", p.is_dead)
			for v in get_nodes_in_group("air_vents"): if v.global_position.distance_to(p.global_position) < 160.0:
				for k in 80: if egg.warm < 0.98 and egg.phase == 1:
					air()
					await process_frame
		check(quests.has("eggs", egg.name), "egg %d is in the nest, coldest %d%%" % [i + 1, least[0] * 100])
	await radio_hand("nila", "eggs")

func night():
	await sea()
	await radio_take("illari", ["night"])
	var ocean = node("Map/Ocean")
	var road = node("Gameplay/NightRoad")
	ocean.hour = 40.0
	await frames(30)
	check(road.glow <= 0.0, "nothing to see by day")
	await stand(node("Gameplay/RadioBuoy").global_position + Vector2(-40, 30))
	await tap(KEY_F)
	check(await press("REST HERE UNTIL NIGHT"), "sleeping on the buoy")
	await frames(170)
	check(road.dark() and p.can_move, "it is night")
	for i in road.spots.size(): open_water(road.place(i), "light %d" % i)
	for i in road.spots.size():
		var high := {5: 500.0, 10: 1380.0}.get(i, minf(road.place(i).y, p.global_position.y) - 60.0) as float      # over the rocks
		if i in [5, 10]: await swim(Vector2(p.global_position.x, high))
		await swim(Vector2(road.place(i).x, high))
		await swim(road.place(i) + Vector2(0, 10))
		check(road.at > i or quests.has("night", "NightRoad"), "light %d" % i)
	check(road.dark(), "%d s of the night left" % (206.0 - ocean.hour))
	await into("BonesDoor", "BonesRoom")
	check(quests.ready_to_hand_in("night") and p.in_water, "among the bones")
	await out_of("BonesRoom", "BonesDoor")
	await radio_hand("illari", "night")
	await radio_take("ivo", ["bones"])
	await into("BonesDoor", "BonesRoom")
	for n in ["Sand", "Lamps", "Ribs", "Teeth"]:
		var l = node("Gameplay/BonesRoom/" + n)
		await stand(l.global_position + Vector2(-20, 0))
		await tap(KEY_F)
		check(quests.has("bones", n), "looked at: " + n)
	await out_of("BonesRoom", "BonesDoor")
	await radio_hand("ivo", "bones")

func others():
	await sea()
	await radio_take("nila", ["guide"])
	var w = node("Gameplay/WildWatch")
	var life = "Map/Life/"
	for e in [["ray", life + "Stingray1", Vector2(90, -120)], ["snapjaw", life + "Snapjaw1", Vector2(-190, 0)], ["jelly", life + "Jelly1", Vector2(-200, 40)], ["shoal", "Gameplay/Shoal2", Vector2(-330, 60)]]:
		var a = node(e[1])
		var got := false
		for k in 3000:
			if a.global_position.distance_to(p.global_position) > 330.0 or k % 400 == 0: p.global_position = a.global_position + e[2]
			p.velocity = Vector2.ZERO
			air()
			if not w.on.is_empty() and w.on[1] == e[0] and w.ready_now:
				await tap(KEY_F)
				await frames(4)
				if quests.has("guide", e[0]):
					got = true
					break
			await process_frame
		check(got, "photographed: " + e[0])
		await frames(80)
	var deep = get_first_node_in_group("deep_one")
	await stand(Vector2(9250, 2560))
	for k in 900:
		p.velocity = Vector2.ZERO
		p.global_position = Vector2(9250, 2560)
		air()
		if not w.on.is_empty() and w.on[1] == "deep":
			await tap(KEY_F)
			break
		await process_frame
	await frames(6)
	check(quests.has("guide", "deep"), "photographed: the one in the drop, %d away" % deep.spine[0].distance_to(p.global_position))
	await radio_hand("nila", "guide")
	await radio_take("nila", ["fieldguide"])
	var wild = load("res://Quests/wildlife.gd")
	check(wild.knows("seen", "minnow") and wild.count() == quests.step("fieldguide", 0)[0] and not quests.ready_to_hand_in("fieldguide"), "the guide so far: %s" % [quests.step("fieldguide", 0)])
	for id in wild.LIST: wild.meet(id)
	await radio_hand("nila", "fieldguide")
	await radio_take("marisol", ["hollows"])
	for id in ["hollows", "walls"]: for s in quests.LIST[id].steps: check(current_scene.has_node("Map/" + s.secret), "there is a " + s.secret)
	for s in quests.LIST["hollows"].steps:
		var n = node("Map/" + s.secret)
		bank.take(n)
		quests.secret(n)
	await radio_hand("marisol", "hollows")
	check(quests.offered("walls"), "and then the walls")

func crabs():
	fresh()
	quests.state["crab"] = "active"
	for e in [["terra", "CrabRetrania"], ["nordhavn", "CrabNordhavn"], ["solhara", "CrabSolhara"]]:
		await go("res://%s.tscn" % e[0])
		var c = node(e[1])
		await at(c, 60.0)
		await stowed(c)
		check(c.gone(), "it climbs in, " + e[0])
	await hand("Wen", "crab")

## Its own trick in each city.
func stowed(c):
	match c.kind:
		0:
			check(c.lit.has(true) and not c.gone(), "lanterns are lit")
			for i in [0, 1, 2]:                                # (one cable: this is the only way to have them all out)
				await stand(Vector2(c.spot(i), c.home.y - 4))
				await frames(6)
				await tap(KEY_F)
			check(not c.lit.has(true), "all four are out: %s" % [c.lit])
			for k in 700: if not c.gone(): await process_frame
		1:
			await stand(Vector2(c.box_x(2), c.home.y - 4))
			for k in 2100: if not c.gone(): await process_frame
			check(not c.gone(), "waiting at one box doesn't do it")
			for k in 900:
				if c.gone(): break
				if c.leap >= 0.0 and c.leap < 0.1:
					for w in 60: await process_frame
					await stand(Vector2(c.box_x((c.at_box + 1) % 5), c.home.y - 4))
				await process_frame
		2:
			for i in [0, 1, 2, 3, 2, 3]:
				await stand(Vector2(c.spot(i), c.home.y - 4))
				await frames(6)
				await tap(KEY_F)
				await frames(150)
			check(c.turned == [0, 0, 1, 1] and (c.part_now == 4 or c.gone()), "from shade to shade: %d" % c.part_now)
			for k in 300: if not c.gone(): await process_frame

func talks():
	fresh()
	var people = load("res://Crew/people.gd")
	for who in people.WHO:                                     # everything everybody says fits its box
		var talk = load("res://Crew/talk_box.gd").new()
		root.add_child(talk)
		talk.who = who
		var texts: Array = [people.WHO[who].get("first", "")] + people.WHO[who].get("chat", []) + people.WHO[who].ask.map(func(t): return t[1])
		for id in quests.of_person(who):
			var q = quests.LIST[id]
			texts += [q.text, q.thanks, q.get("hint", ""), q.get("ask", ""), q.get("wrong", "")]
		var most := 0
		for t in texts:
			check(t.count("*") % 2 == 0, "stars in pairs: " + t.left(30)) if t.count("*") % 2 else null
			talk.say(t)
			for page_ in talk.pages:
				most = maxi(most, talk.lines_of(page_))
				if page_.count("*") % 2: check(false, "a gold word across two pages: " + page_)
		check(most <= 5, "%s: at most %d lines of five" % [who, most])
		talk.queue_free()
	await go("res://cape.tscn")
	await talk("Nila")
	var panel = node("CrewPanel")
	var t = panel.talk
	check(t.typing() and not t.choices[0].visible, "the words are typed out first")
	await tap(KEY_F)
	check(not t.typing(), "F shows them all")
	for k in 6: if not t.at_end(): await tap(KEY_F)
	await frames(30)
	check(t.choices[0].visible and t.picked == 0, "then the answers")
	await tap(KEY_S)
	check(t.picked == 1, "S goes down")
	await tap(KEY_W)
	await tap(KEY_F)
	check(panel.mode.begins_with("quest:") and panel.talk.quest != "", "F takes one: a quest with its card")
	await leave()
	check(not paused, "ESC leaves")
	await talk("Nila")
	check(await press("LET'S TALK") and panel.mode == "topics:nila", "things to ask")
	check(await press(people.WHO.nila.ask[0][0]) and panel.mode == "topic:nila:0", "an answer")
	await tap(KEY_ESCAPE)
	await leave()
	check(not paused, "and out")
	quests.accept("guide")
	await talk("Nila")
	check(await press("ABOUT LIFE ON TRITUS") and panel.mode == "again:guide", "asking about a quest one is on gives a hint")
	await leave()
	await tap(KEY_L)
	var book = quests.get_child(0)
	for i in 4:
		check(book.tab == i and book.shown.size() == book.on_tab(i).size(), "page %d of the log: %d" % [i, book.shown.size()])
		await tap(KEY_E)
	check(book.tab == 0, "and round again")
	await tap(KEY_Q)
	check(book.tab == 3 and book.shown.size() == load("res://Quests/wildlife.gd").LIST.size(), "Q goes back")
	await tap(KEY_L)
	check(not paused, "closed")

func every1(): await every(["tritus", "cape"])
func every2(): await every(["planet_1", "terra", "cusco"])
func every3(): await every(["nordhavn", "solhara"])

## F at everything of a quest, without the quests and with all of them: nothing may break (a script error stops the
## game in the editor), and the cadet always gets away again.
func every(levels):
	for on in [false, true]:
		for level in levels:
			fresh()
			if on: for id in quests.ids("side"): quests.state[id] = "active"
			await go("res://%s.tscn" % level)
			var names = get_nodes_in_group("quest_things").map(func(n): return current_scene.get_path_to(n))
			var stuck := []
			for path in names:
				var n = current_scene.get_node_or_null(path)
				if n == null: continue
				p.velocity = Vector2.ZERO
				p.global_position = n.global_position + Vector2(-20, -20)
				if has_node_("Map/Ocean"): air()
				await frames(6)
				await tap(KEY_F)
				await frames(12)
				await tap(KEY_ESCAPE)
				if paused: await tap(KEY_ESCAPE)
				var always_ = n.get("always")
				await frames(270 if always_ else 6)              # its prompt comes back after a while
				if always_: check(n.wanted(), "%s can be looked at again" % path)
				if not p.can_move:
					for k in 1200:
						if p.can_move or p.is_dead: break
						await process_frame
						if k % 60 == 0: await tap(KEY_ESCAPE)
				if paused or not (p.can_move or p.is_dead): stuck.append(str(path))
				if p.is_dead: for k in 200: if p.is_dead: await process_frame
			check(names.size() > 0 and stuck.is_empty(), "%s, quests %s: %d things, stuck at %s" % [level, "on" if on else "off", names.size(), stuck])

func has_node_(path): return current_scene.has_node(path)

## Where one calls from: the buoy, or ARCADIA's first field radio.
func post(): return node("Gameplay/RadioBuoy") if node("Gameplay/RadioBuoy") else node("Gameplay/FieldRadio1")

## ARCADIA's field radios: who answers, what they say, taking and handing in.
func arcadia():
	fresh()
	await go("res://planet_1.tscn")
	var crew = root.get_node("Crew")
	crew.met.clear()
	check(quests.air == "arcadia" and quests.on_the_air() == ["mira", "ivo", "illari", "samir", "nila", "wen", "astrid"], "at first those with work here answer: %s" % [quests.on_the_air()])
	var people = load("res://Crew/people.gd")
	for i in [1, 2, 3]:
		var f = node("Gameplay/FieldRadio%d" % i)
		var q = PhysicsRayQueryParameters2D.create(f.global_position + Vector2(0, -60), f.global_position + Vector2(0, 60))
		q.exclude = [p.get_rid()]
		var hit = root.world_2d.direct_space_state.intersect_ray(q)
		check(hit and absf(hit.position.y - f.global_position.y) < 14.0, "post %d stands on the ground" % i)
	await radio("illari")
	check("calling from ARCADIA" in panel_text(), "Illari has never been called before")
	await leave()
	await radio_take("samir", ["feathers"])
	check("FIELD RADIO" not in quests.next("feathers"), "not done yet")
	for s in quests.LIST["feathers"].steps.size(): for k in 9: quests.collect("feathers", "Feather%d" % k)
	check("CALL SAMIR FROM THE FIELD RADIO" in quests.next("feathers"), "the log says where to call: " + quests.next("feathers"))
	await radio_hand("samir", "feathers")
	fresh()
	quests.xp = 5000
	for id in ["soft", "night", "hollows"]: quests.state[id] = "done"
	await radio("ivo")
	check(await press("WHAT ELSE IS THERE TO DO?") and await press("NEW QUEST: " + quests.LIST["organ"].title), "more than four quests: the rest is a page further")
	await leave()
	for who in people.WHO: crew.met[who] = true
	check(quests.on_the_air().size() == people.WHO.size() and people.WHO.size() <= 8, "everybody they know answers, and the list fits")
	for who in people.WHO:
		var heard := {}
		for k in 2:
			await radio(who)
			heard[panel_text()] = true
			await leave()
		check(heard.size() == 2 and heard.keys().all(func(t): return t in people.WHO[who].arcadia), who + " has something to say about ARCADIA")
	await go("res://cape.tscn")
	check(quests.air == "" and quests.on_the_air().is_empty(), "no radio on Earth")

func panel_text():
	var panel = current_scene.get_node("CrewPanel")
	return panel.talk.text if panel.talk.get("text") != null else "".join(panel.talk.pages)
