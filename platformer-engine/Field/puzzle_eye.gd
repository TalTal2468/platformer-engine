class_name PuzzleEye extends RefCounted
@warning_ignore_start("integer_division")
## What Ojos knows: how each puzzle works, read live from the puzzle itself. It only ever looks, it changes nothing.
## Every kind of puzzle has one reader below. It gives back nothing once the puzzle is solved, else a Dictionary:
##   title, goal     what this is, and what it wants
##   pieces          [where, name] for everything that matters
##   steps           [where, what to do, (to where)] for what is left to do, the next one first
##   done, of        how far along it is
##   spots           (if not the pieces) where the cadet has to be near for this one to be meant
## A new puzzle is one more line in READERS and one more function.

const READERS := {
	"TotemPuzzle": "stones", "TimePuzzle": "hours", "StormCanyon": "canyon", "MiningRig": "rig", "ChimeGate": "crystals", "SnowField": "pad",
	"TideChamber": "tides", "SignalLock": "signals", "LanternRoom": "lanterns", "FloodedWard": "ward", "PumpHall": "pipes", "FloatYard": "floats",
	"RingVault": "rings", "CoreValves": "gauges", "JetRun": "jets", "MarkSafe": "dials", "Mooring": "boat", "Cradle": "carvings", "TideLocks": "locks",
	"EventButton": "button", "DiveTank": "tank", "SunClimb": "climb", "HarbourLight": "harbour", "SunRun": "falcon",
	"SunMirrors": "mirrors", "RailPuzzle": "console", "FuelPuzzle": "console", "IcePuzzle": "console", "NumberLock": "console", "Saltplate": "console", "SaltSpring": "console", "SaltGate": "console", "FrozenMachine": "console", "CrewLocker": "console", "StarBowl": "console", "CartTable": "console", "SongBird": "console",
	"WorksEngine": "works",
	"EmberLamps": "lamps", "CinderCisterns": "cisterns", "BellFoundry": "bells", "KilnMirrors": "kilns", "VentValves": "vents", "FlueRun": "flue",
}
const FEET := Vector2(0, -25)
const SYMBOLS := ["MOON", "SUN", "BLOOD"]
const HOURS := ["DAWN", "DAY", "DUSK", "NIGHT"]

var puzzles := []                  # [node, reader]
var others := {}                   # class name -> what there is of it here (ore, crates, the dial ...)
var planks: Node2D                 # the place where one builds with planks
var tree: SceneTree
var me := Vector2.ZERO
var vault_at := []                 # the rings' last sum, and its answer
var vault_pulls := [0, 0, 0]

static func name_of(n: Node) -> String:
	var s := n.get_script() as Script
	while s != null and s.get_global_name() == &"": s = s.get_base_script()
	return String(s.get_global_name()) if s != null else ""

func survey(from: Node) -> void:
	tree = from.get_tree()
	puzzles.clear()
	others.clear()
	var todo: Array[Node] = [from]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if not n is Node2D: continue
		var kind := name_of(n)
		if READERS.has(kind): puzzles.append([n, READERS[kind]])
		if kind in ["OreDeposit", "PickaxePickup", "LoreTerminal", "Sundial", "TimeOfDay", "MarkedTree", "StormTotem", "Pushable"]: others[kind] = others.get(kind, []) + [n]
		if n.get("hint_position") is Vector2 and n.get("block_scene") != null and n.get("hint_position") != Vector2.ZERO: puzzles.append([n, "gap"])
	if from.has_node("Gameplay/TimeOfDay"): others["TimeOfDay"] = [from.get_node("Gameplay/TimeOfDay")]

func read(e: Array) -> Dictionary:
	if not is_instance_valid(e[0]) or not (e[0] as Node).is_inside_tree(): return {}
	return call(e[1], e[0])

## The unsolved puzzle nearest to `at`: [entry, what it says], or empty.
func nearest(at: Vector2, reach: float) -> Array:
	me = at
	var best := []
	var least := reach
	for e: Array in puzzles:
		var r := read(e)
		if r.is_empty(): continue
		var d := INF
		for q: Array in r.get("spots", r.pieces): d = minf(d, ((q[0] as Vector2) - at).length() + absf(q[0].y - at.y) * 0.5)
		if d < least:
			least = d
			best = [e, r]
	return best

func live(kind: String) -> Array:
	return others.get(kind, []).filter(func(n: Variant) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())

func closest(list: Array) -> Node2D:
	var best: Node2D = null
	for n: Node2D in list:
		if best == null or n.global_position.distance_squared_to(me) < best.global_position.distance_squared_to(me): best = n
	return best

func times(n: int) -> String: return "" if n == 1 else "  X%d" % n

# ================================================================ ARCADIA
func gap(b: Variant) -> Dictionary:
	var sign_at: Vector2 = b.hint_position
	var edge := sign_at + Vector2(120, 100)
	if me.x > sign_at.x + 750.0: return {}                        # across
	var trees := tree.get_nodes_in_group("tree_collectable").filter(func(t: Node) -> bool: return not t.is_falling and not t.is_felled)
	var steps := []
	var pieces := [[edge, "THE GAP"]]
	for t: Node2D in trees: if t.global_position.distance_to(edge) < 900.0: pieces.append([t.global_position + Vector2(0, -60), "TREE"])
	if GameState.wood_count < 4 and pieces.size() > 1: steps.append([closest(trees).global_position + Vector2(0, -60), "FELL THIS TREE"])
	steps.append([edge, "PRESS B, CLICK TO LAY PLANKS, JUMP BETWEEN THEM"])
	return {"title": "THE GAP", "goal": "Too wide to jump. Trees give wood, and wood makes planks.", "pieces": pieces, "steps": steps, "done": 0, "of": 0}

func stones(p: Variant) -> Dictionary:
	if p.solved: return {}
	var plates: Array = p.plates.map(func(q: NodePath) -> Node: return p.get_node_or_null(q)).filter(func(n: Node) -> bool: return n != null)
	var boxes: Array = p.boxes.map(func(q: NodePath) -> Node: return p.get_node_or_null(q)).filter(func(n: Node) -> bool: return n != null)
	var pieces := []
	var steps := []
	var done := 0
	for pl: Variant in plates:
		pieces.append([pl.global_position + Vector2(0, -8), SYMBOLS[pl.index] + " PLATE"])
		if pl.satisfied:
			done += 1
			continue
		for b: Variant in boxes: if b.symbol == pl.index:
			var between := 0                                     # another stone in the way goes first
			for o: Variant in boxes: if o != b and (o.global_position.x - b.global_position.x) * (o.global_position.x - pl.global_position.x) < 0.0: between += 1
			steps.append([b.global_position, "PUSH THE %s STONE HERE" % SYMBOLS[b.symbol], pl.global_position + Vector2(0, -20), between * 10000.0 + absf(b.global_position.x - pl.global_position.x)])
	for b: Variant in boxes: pieces.append([b.global_position, SYMBOLS[b.symbol] + " STONE"])
	steps.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	return {"title": "THE THREE TOTEMS", "goal": "Each stone belongs on the plate with its own sign. F by a totem brings them back.", "pieces": pieces, "steps": steps, "done": done, "of": plates.size()}

func hours(p: Variant) -> Dictionary:
	if p.solved: return {}
	var pieces := []
	var by := {}
	for t: Variant in p.totems():
		by[t.index] = t
		pieces.append([t.global_position + Vector2(0, -60), SYMBOLS[t.index]])
	var steps := []
	var tod: Variant = tree.get_first_node_in_group("time_of_day")
	var dial := closest(live("Sundial"))
	var now: int = tod.phase if tod != null else -1
	if dial: pieces.append([dial.global_position + Vector2(0, -30), "SUNDIAL"])
	for k in range(p.count, p.order.size()):
		var t: Variant = by.get(p.order[k])
		if t == null: continue
		var wants: int = t.WAKES_AT[t.index]
		if dial and wants != now: steps.append([dial.global_position + Vector2(0, -30), "TURN THE DIAL TO " + HOURS[wants]])
		steps.append([t.global_position + Vector2(0, -60), "LIGHT THE %s TOTEM" % SYMBOLS[t.index]])
		now = wants
	return {"title": "THE HOURS", "goal": "Each totem wakes at its own hour. The slab shows the order to light them in.", "pieces": pieces, "steps": steps, "done": p.count, "of": p.order.size()}

func canyon(c: Variant) -> Dictionary:
	var end: Variant = closest(live("StormTotem"))
	if c.calmed or (end != null and end.done): return {}
	var area: Rect2 = c.area
	var lip := area.position + Vector2(40, -10)
	if c.raging or c.rising:
		var goal: Vector2 = end.global_position + Vector2(0, -60) if end != null else area.position + Vector2(area.size.x, 0)
		var here := []
		if area.grow(500.0).has_point(me): here.append([me, ""])
		return {"title": "THE STORM CANYON", "goal": "Cross on what floats, and keep moving: it sinks under you. Jump the breakers.", "pieces": [[goal, "WHAT DRIVES THE STORM"]], "spots": here + [[goal, ""]], "steps": [[goal, "SHUT IT DOWN"]], "done": 1, "of": 2}
	var pieces := [[lip, "THE CANYON"]]
	var steps := []
	var tokens := tree.get_nodes_in_group("alien_token").filter(func(t: Variant) -> bool: return t.state != "gone")
	if not tokens.is_empty():
		var t: Variant = tokens[0]
		pieces.append([t.global_position, "TOKEN"])
		if t.state != "carried": steps.append([t.global_position, "PICK THE TOKEN UP"])
	else:
		var marked := closest(live("MarkedTree"))
		if marked != null:
			pieces.append([marked.global_position + Vector2(0, -150), "MARKED TREE"])
			steps.append([marked.global_position + Vector2(0, -150), "WAIT BY THIS TREE FOR THE STORM"])
	steps.append([lip, "THROW THE TOKEN IN"])
	return {"title": "THE STORM CANYON", "goal": "Too wide to jump. It is waiting for something that glows.", "pieces": pieces, "steps": steps, "done": 0, "of": 2}

func rig(r: Variant) -> Dictionary:
	if r.online: return {}
	var st: Variant = tree.get_first_node_in_group("mining")
	if st == null: return {}
	var panel: Vector2 = r.panel_point()
	var pieces := [[panel, "RIG M-7"]]
	var steps := []
	var done := 0
	var names := {"crystal": "CRYSTALS", "copper": "COPPER", "iron": "IRON"}
	var hands := false
	var short := {}
	for kind: String in r.needs:
		var left: int = r.needs[kind] - r.stored[kind]
		if left <= 0: done += 1
		if left > 0 and st.carried[kind] > 0: hands = true
		if left - st.carried[kind] > 0: short[kind] = left - st.carried[kind]
	if not st.briefed: steps.append([panel, "SEE WHAT THE RIG NEEDS"])
	else:
		var ores := live("OreDeposit").filter(func(o: Variant) -> bool: return not o.mined)
		if not short.is_empty() and st.swings <= 0:
			var pick := closest(live("PickaxePickup"))
			if pick: steps.append([pick.global_position, "TAKE THIS PICKAXE"])
		var kinds := []
		for kind: String in short:
			var lump := closest(ores.filter(func(o: Variant) -> bool: return o.kind == kind))
			if lump: kinds.append([lump.global_position, "MINE %s%s" % [names[kind], times(short[kind])]])
		kinds.sort_custom(func(a: Array, b: Array) -> bool: return me.distance_to(a[0]) < me.distance_to(b[0]))
		steps.append_array(kinds)
		if hands or not short.is_empty(): steps.append([panel, "BRING THE ORE TO THE RIG"])
		for o: Variant in ores: if short.has(o.kind) and me.distance_to(o.global_position) < 1400.0: pieces.append([o.global_position, names[o.kind]])
	for l: Variant in live("LoreTerminal"): if "override" in l.text.to_lower() or "RIG CODE" in l.text: pieces.append([l.global_position, "PART OF THE CODE"])
	steps.append([panel, "KEY IN THE CODE  %s" % r.code])
	return {"title": "RIG M-7", "goal": "Feed it crystals, copper and iron. Four notes in the caves each hold one number of its code.", "pieces": pieces, "steps": steps, "done": done, "of": r.needs.size()}

func crystals(g: Variant) -> Dictionary:
	if g.solved: return {}
	var pieces := [[g.stones_at, "THE ORDER"]]
	for q: Vector2 in g.pillars: pieces.append([q + Vector2(0, -50), "CRYSTAL"])
	var steps := []
	for k in range(g.step, g.order.size()): steps.append([g.pillars[g.order[k]] + Vector2(0, -50), "STRIKE THIS ONE"])
	return {"title": "THE CRYSTAL GATE", "goal": "Strike the crystals in the order of the coloured stones on the gate.", "pieces": pieces, "steps": steps, "done": g.step, "of": g.order.size()}

func pad(f: Variant) -> Dictionary:
	if f.called: return {}
	var at := func(col: float) -> Vector2: return f.to_global(Vector2(col * f.CELL, (f.rows - 0.5) * f.CELL))
	var lever: Vector2 = at.call(f.lever_col + 1.0)
	var console: Vector2 = at.call(f.console_col + 1.0)
	var steps := []
	if not f.shields_up: steps.append([lever, "DIG DOWN HERE, PULL THE LEVER"])
	if not f.heaters: steps.append([console, "DIG DOWN HERE, WAKE THE CONSOLE"])
	var left: int = f.deck_blocks()
	if left > 0:
		var best := Vector2.INF
		for c in range(f.deck.x, f.deck.y + 1): for r: int in f.rows: if f.cell(c, r) > 0:
			var q: Vector2 = f.to_global(Vector2(c + 0.5, r + 0.5) * f.CELL)
			if best == Vector2.INF or q.distance_to(me) < best.distance_to(me): best = q
		steps.append([best, "CLEAR THE DECK, %d LEFT" % left])
	steps.append([console, "CALL THE SHIP"])
	return {"title": "THE BURIED PAD", "goal": "The wind brings the snow back until the shields are up. Heat melts the ice.", "pieces": [[lever, "LEVER"], [console, "CONSOLE"]], "steps": steps,
		"done": int(f.shields_up) + int(f.heaters) + int(left == 0), "of": 3}

# ================================================================ TRITUS
func tides(c: Variant) -> Dictionary:
	if c.solved: return {}
	var names := ["SHELL", "JELLY", "FISH"]
	var pod := {}
	var pieces := []
	for p: Variant in c.pods: pod[p.symbol] = p
	for i in 3:
		pieces.append([c.SOCKETS[i] + FEET, names[i] + " SOCKET"])
		if pod.has(i): pieces.append([pod[i].global_position, names[i] + " POD"])
	if pod.size() < 3: return {}
	var by: float = c.consoles[0]
	for x: float in c.consoles: if absf(x - me.x) < absf(by - me.x): by = x
	var pump := Vector2(by, c.WALK - 40.0)
	pieces.append([pump, "PUMP"])
	var steps := []
	var tide: int = c.level
	var home := func(i: int) -> bool: return absf(pod[i].global_position.x - c.SOCKETS[i].x) < 20.0
	var shell: Vector2 = pod[0].global_position                   # it has to come down past the wall in the middle, not on it
	var over := shell.x < 13656.0
	var on_wall := not over and shell.x < 13728.0 and shell.y < 2432.0
	if on_wall: steps.append([shell, "PUSH THE SHELL POD OFF THE WALL", Vector2(13620, 2495)])
	if not home.call(2) or not (over or on_wall):
		if tide != 2: steps.append([pump, "PUMP THE TIDE UP TO HIGH"])
		tide = 2
		if not home.call(2): steps.append([pod[2].global_position, "FLOAT THE FISH POD UP HERE", c.SOCKETS[2] + FEET])
		if not over and not on_wall: steps.append([shell, "FLOAT THE SHELL POD OVER THE WALL", Vector2(13620, 2400)])
	if not home.call(1):
		if tide == 0: steps.append([pump, "PUMP THE TIDE UP TO MID"])
		tide = maxi(tide, 1)
		steps.append([pod[1].global_position, "FLOAT THE JELLY POD UP HERE", c.SOCKETS[1] + FEET])
	if tide != 0: steps.append([pump, "PUMP THE TIDE DOWN TO LOW"])
	if absf(shell.x - c.SOCKETS[0].x) > 12.0 or not over: steps.append([shell, "PUSH THE SHELL POD HERE", c.SOCKETS[0] + FEET])
	return {"title": "THE TIDE CHAMBER", "goal": "Every pod to the socket with its sign. They float, so let the water lift them, then set them down.", "pieces": pieces, "steps": steps, "done": c.filled.count(true), "of": 3}

func signals(s: Variant) -> Dictionary:
	if s.state == s.OPEN or s.lab == null or s.lab.shutter < 1.0: return {}
	var pieces := []
	for x: float in s.CHIMES: pieces.append([Vector2(x, s.FLOOR - 62.0), "CHIME"])
	var steps := []
	for k in range(s.answered, s.song.size()): steps.append([Vector2(s.CHIMES[s.song[k]], s.FLOOR - 62.0), "RING THIS ONE"])
	return {"title": "THE SIGNAL TOWERS", "goal": "Three towers blink outside. Ring the chimes in the order they light up.", "pieces": pieces, "steps": steps, "done": s.phase_round, "of": s.LENGTHS.size()}

func lanterns(l: Variant) -> Dictionary:
	if l.solved: return {}
	var pieces := []
	var steps := []
	for q: Vector2 in l.EYES: pieces.append([q, "EYE"])
	for i in 2:
		var crank := Vector2(l.CRANKS[i], l.FLOOR - 40.0)
		pieces.append([l.MIRRORS[i], "MIRROR"])
		pieces.append([crank, "CRANK"])
	var pods: Array = l.pods.duplicate()
	pods.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	for i in pods.size():
		pieces.append([pods[i].global_position, "LENS"])
		if i < 2 and absf(pods[i].global_position.x - l.COLUMNS[i]) > 6.0: steps.append([pods[i].global_position, "PUSH THE LENS UNDER THE " + ("EYE" if i == 0 else "MIRROR"), Vector2(l.COLUMNS[i], l.FLOOR - 25.0)])
	for i in 2: if l.lean[i] != (i == 1): steps.append([Vector2(l.CRANKS[i], l.FLOOR - 40.0), "TURN THIS CRANK"])
	return {"title": "THE LANTERN ROOM", "goal": "All three eyes have to see the light at once. A lens sends it up, and lets it through too.", "pieces": pieces, "steps": steps, "done": l.seen.count(true), "of": 3}

func ward(w: Variant) -> Dictionary:
	if w.draining or w.done: return {}
	var pieces := []
	var steps := []
	for i in 3:
		pieces.append([w.VALVES[i], "VALVE"])
		if not w.on[i]: steps.append([w.VALVES[i], "OPEN THIS VALVE"])
	if w.vent != null: pieces.append([w.vent.global_position, "AIR"])
	steps.sort_custom(func(a: Array, b: Array) -> bool: return me.distance_to(a[0]) < me.distance_to(b[0]))
	return {"title": "THE FLOODED WARD", "goal": "Three valves let the water out. The vent in the middle has air. Something hears every valve.", "pieces": pieces, "steps": steps, "done": w.on.count(true), "of": 3}

func pipes(h: Variant) -> Dictionary:
	if h.solved: return {}
	var todo := [Vector2i(0, h.PUMP_ROW)]                        # the joints the water has to run through, in its order
	var path := []
	while not todo.is_empty():
		var q: Vector2i = todo.pop_front()
		if q in path: continue
		path.append(q)
		for d: int in [h.N, h.E, h.SO, h.W]:
			if not (int(h.ANSWER[q.y][q.x]) & d): continue
			var to: Vector2i = q + h.side(d)
			if to.x >= 0 and to.y >= 0 and to.x < h.COLS and to.y < h.ROWS and int(h.ANSWER[to.y][to.x]) & h.across(d): todo.append(to)
	var steps := []
	var good := 0
	for q: Vector2i in path:
		var m: int = h.open[q.y][q.x]
		var n := 0
		while m != int(h.ANSWER[q.y][q.x]) and n < 4:
			m = h.turned(m)
			n += 1
		if n > 0 and n < 4: steps.append([h.centre(q), "TURN IT" + times(n)])
		else: good += 1
	return {"title": "THE PUMP HALL", "goal": "Lead the water from the pump to both pipes on the right. No open ends.", "steps": steps, "done": good, "of": path.size(),
		"pieces": [[Vector2(h.X0 - 40.0, h.centre(Vector2i(0, h.PUMP_ROW)).y), "PUMP"], [h.centre(Vector2i(h.COLS - 1, 0)) + Vector2(h.S * 0.8, 0), "PRESS"], [h.centre(Vector2i(h.COLS - 1, 2)) + Vector2(h.S * 0.8, 0), "DOCK"]]}

func floats(y: Variant) -> Dictionary:
	if y.done or not y.full or y.cell == null: return {}
	var cell: Vector2 = y.cell.global_position
	var socket := Vector2(y.SOCKET_X, y.Q3 - 25.0)
	var a: float = y.DOCKS[0][0]
	var b: float = y.DOCKS[1][0]
	var steps := []
	var done := 0
	var recall := Vector2(y.CONSOLES[1][0], y.Q2 - 40.0)
	var wheel := Vector2(y.CONSOLES[2][0], y.Q2 - 40.0)
	if cell.x < y.EDGES[1][0]:
		var two := 0
		var one := 0
		for r: Variant in y.rafts: if r.dock == 0: for n: int in r.rows:
			one += int(n >= 1)
			two += int(n >= 2)
		var mid := Vector2(a + 120.0, y.WATER)
		var lacking: int = 10 - one - two
		if lacking > y.stock: steps.append([Vector2(y.CONSOLES[0][0], y.Q1 - 40.0), "CALL IT ALL BACK"])
		if one < 5: steps.append([mid, "PRESS B, LAY 5 FLOATS IN A ROW"])
		if two < 5: steps.append([mid, "THEN 5 MORE ON TOP"])
		steps.append([cell, "PUSH THE CELL ACROSS", Vector2(y.EDGES[1][0] + 60.0, y.Q2 - 25.0)])
	elif cell.x < b:
		done = 1
		var wide := 0
		for r: Variant in y.rafts: if r.dock == 1: wide = maxi(wide, r.rows.size())
		if wide < 8 and y.stock < 8 - wide: steps.append([recall, "CALL THE FLOATS BACK"])
		if wide < 8: steps.append([Vector2(b + 190.0, y.WATER), "LAY 8 FLOATS IN A ROW"])
		steps.append([cell, "PUSH THE CELL ONTO ITS MIDDLE", Vector2(b + 190.0, y.WATER - 40.0)])
		steps.append([wheel, "TURN THE CURRENT, THEN HOP ON"])
	else:
		done = 2
		if cell.x < y.EDGES[3][0] - 60.0 and y.flow < 0.0 and y.turn_in <= 0.0: steps.append([wheel, "TURN THE CURRENT, THEN HOP ON"])
		steps.append([cell, "PUSH THE CELL HOME", socket])
	return {"title": "THE FLOATING YARD", "goal": "The cell is heavy. A deep raft rides high, a wide one hardly sinks.", "steps": steps, "done": done, "of": 3,
		"pieces": [[cell, "POWER CELL"], [socket, "SOCKET"], [recall, "FLOATS BACK"], [wheel, "CURRENT"]]}

func rings(v: Variant) -> Dictionary:
	if v.taken: return {}
	if v.open: return {"title": "THE RING VAULT", "goal": "It is open.", "pieces": [[v.C, "LENS"]], "steps": [[v.C, "TAKE THE LENS"]], "done": 3, "of": 3}
	var pieces := [[v.C, "THREE RINGS"]]
	for q: Vector2 in v.LEVERS: pieces.append([q, "LEVER"])
	if vault_at != v.at:                                          # the fewest pulls that line up all three gaps
		vault_at = v.at.duplicate()
		var least := 99
		for x in 8: for y in 8: for z in 8:
			if x + y + z >= least: continue
			var good := true
			for i in 3: good = good and posmod(int(v.at[i]) + x * int(v.TURNS[0][i]) + y * int(v.TURNS[1][i]) + z * int(v.TURNS[2][i]), 8) == 0
			if good:
				least = x + y + z
				vault_pulls = [x, y, z]
	var steps := []
	for i in 3: if vault_pulls[i] > 0: steps.append([v.LEVERS[i], "PULL THIS" + times(vault_pulls[i])])
	return {"title": "THE RING VAULT", "goal": "Turn all three gaps towards the levers. A lever's colours are the rings it moves.", "pieces": pieces, "steps": steps,
		"done": v.at.filter(func(k: int) -> bool: return posmod(k, 8) == 0).size(), "of": 3}

func gauges(c: Variant) -> Dictionary:
	if c.taken: return {}
	if c.solved: return {"title": "THE REACTOR", "goal": "It has let go of the core.", "pieces": [[c.CORE, "CORE"]], "steps": [[c.CORE + Vector2(0, -56), "TAKE THE CORE"]], "done": 3, "of": 3}
	var pieces := [[c.CORE, "CORE"]]
	var list := []
	var good := 0
	for i in 3:
		pieces.append([c.VALVES[i], "VALVE"])
		var l: float = c.level[i]
		if l >= c.GREEN.x and l <= c.GREEN.y: good += 1
		list.append([c.VALVES[i], "LET MORE IN" if l < 0.6 else "THIS ONE IS FINE", null, l])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	for q: Array in list: q[2] = null
	return {"title": "THE REACTOR", "goal": "All three gauges in the green at once. They sink, so fill the far ones a little higher.", "pieces": pieces,
		"steps": list.filter(func(q: Array) -> bool: return q[3] < 0.6).map(func(q: Array) -> Array: return [q[0], q[1]]), "done": good, "of": 3}

func jets(j: Variant) -> Dictionary:
	if j.taken: return {}
	var pieces := [[j.SCREW, "THE SCREW"]]
	var steps := []
	for i: int in j.JETS.size():
		var at := Vector2(j.JETS[i], (j.TOP + j.LOW) / 2.0)
		pieces.append([at, "JET"])
		if at.x > me.x - 20.0: steps.append([at, "WAIT" if j.on(i, j.clock) or j.warns(i, j.clock) else "GO NOW"])
	steps.append([j.SCREW, "TAKE THE SCREW"])
	return {"title": "THE OUTFLOW", "goal": "The jets come on one after the other. Between two of them the water is still.", "pieces": pieces, "steps": steps, "done": 0, "of": 0}

func dials(m: Variant) -> Dictionary:
	if m.taken: return {}
	if m.open: return {"title": "THE SAFE", "goal": "It is open.", "pieces": [[m.VOICE, "VOICE"]], "steps": [[m.VOICE, "TAKE THE VOICE"]], "done": 3, "of": 3}
	var pieces := []
	var steps := []
	for i in 3:
		pieces.append([m.DIALS[i], m.NAMES[i]])
		var want: int = m.works.MARKS[m.NAMES[i]]
		if m.set_to[i] != want: steps.append([m.DIALS[i], "SET THE %s TO %d" % [m.NAMES[i], want]])
	var spots := pieces.duplicate()
	pieces.append_array([[Vector2(23790, 3690), "SHELL MARK"], [Vector2(23660, 4100), "RAY MARK"], [Vector2(25040, 4256), "EYE MARK"]])
	return {"title": "THE SAFE", "goal": "The same marks are painted in the other rooms, with strokes beside them. Count the strokes.", "pieces": pieces, "spots": spots, "steps": steps, "done": 3 - steps.size(), "of": 3}

func boat(b: Variant) -> Dictionary:
	if b.works == null: return {}
	var where := {"screw": Vector2(25196, 4386), "core": Vector2(23830, 4200), "voice": Vector2(25150, 4070), "lens": Vector2(23610, 3770)}
	var pieces := [[b.QUAY, "BOAT"]]
	var fit := []
	var find := []
	var done := 0
	for what: String in b.ORDER:
		match int(b.works.parts[what]):
			0:
				pieces.append([where[what], what.to_upper()])
				find.append([where[what], "THE %s IS THIS WAY" % what.to_upper()])
			1: fit.append([b.QUAY, "FIT THE " + what.to_upper()])
			2: done += 1
	if done == 4: return {}
	find.sort_custom(func(x: Array, y: Array) -> bool: return me.distance_to(x[0]) < me.distance_to(y[0]))
	return {"title": "THE BOAT IN PIECES", "goal": "Screw, core, voice and lens. The pool in the floor leads down to all four.", "pieces": pieces, "spots": [[b.QUAY, ""]], "steps": fit + find, "done": done, "of": 4}

func carvings(c: Variant) -> Dictionary:
	var pieces := []
	var steps := []
	if c.solved:
		if c.home < 1.0 or c.sent >= 0.0: return {}
		var nest := Vector2(c.NEST_X, c.NEST.end.y - 40.0)
		return {"title": "THE CRADLE", "goal": "The egg is home. She should know.", "pieces": [[nest, "NEST"]], "steps": [[nest, "LET HER HEAR IT"]], "done": 0, "of": 0}
	for i in 4:
		var at := Vector2(c.CARVINGS[i][0], c.SHORE.end.y - 40.0)
		pieces.append([at, "STONE"])
		var n := posmod(int(c.CARVINGS[i][1]) - int(c.set_to[i]), 4)
		if n > 0: steps.append([at, "SET THIS STONE TO %d" % int(c.CARVINGS[i][1])])
	return {"title": "THE FIRST SHORE", "goal": "Four carvings tell one story. Each stone says when its picture comes, 1 to 4.", "pieces": pieces, "steps": steps, "done": 4 - steps.size(), "of": 4}

func locks(l: Variant) -> Dictionary:
	if l.done or l.emptying: return {}
	var at := {}
	for h: Array in l.HANDLES: at[h[1]] = Vector2(h[0], l.FLOOR - 60.0)
	var egg: int = l.egg
	var pool := Vector2(l.pool_x(egg), l.FOOT - l.level[egg] * l.UNIT)
	var steps := []
	var level: float = egg + 1.0 + l.AFLOAT                      # what the egg still needs, all the way up
	var need: float = maxf(level - l.level[egg], 0.0) + maxf(level - l.level[egg + 1], 0.0) + (1.0 + l.AFLOAT) * (2 - egg)
	for k in range(egg + 2, 4): need -= maxf(l.level[k] - k, 0.0)
	if l.left < need: steps.append([at.back, "DRAIN IT AND START AGAIN"])
	if egg > 0 and l.gates[egg - 1]: steps.append([at["gate%d" % (egg - 1)], "SHUT THE GATE BEHIND THE EGG"])
	for i in range(egg, 3): if not l.gates[i]: steps.append([at["gate%d" % i], "OPEN THIS GATE"])
	if not l.feeding and l.left > 0.0: steps.append([at.feed, "LET THE WATER IN"])
	return {"title": "THE LOCKS", "goal": "Float the egg up to the highest pool. Shut every gate behind it, the water won't last for all four.", "steps": steps, "done": egg, "of": 3,
		"pieces": [[pool, "EGG"], [at.feed, "WATER"], [at.back, "DRAIN"], [at.gate0, "GATE"], [at.gate1, "GATE"], [at.gate2, "GATE"]]}

# ================================================================ anywhere
func button(b: Variant) -> Dictionary:
	if b.pressed or b.unique_events.keys().any(func(v: Variant) -> bool: return is_instance_valid(v) and "kill" in name_of(v).to_lower() + String(v.name).to_lower()): return {}      # (nobody wants that one)
	var here: Vector2 = b.global_position + Vector2(0, -20)
	var pieces := [[here, "BUTTON"]]
	var crate := closest(live("Pushable").filter(func(n: Node2D) -> bool: return n.global_position.distance_to(here) < 900.0))
	var steps := [[here, "STAND ON THE BUTTON"]]
	if crate:
		pieces.append([crate.global_position, "CRATE"])
		steps = [[crate.global_position, "PUSH THIS CRATE ONTO IT", here]]
	return {"title": "A BUTTON", "goal": "It works while something is on it. A crate stays there for you.", "pieces": pieces, "spots": [[here, ""]], "steps": steps, "done": 0, "of": 0}

# ================================================================ TERRA
func tank(t: Variant) -> Dictionary:
	var pieces := [[t.global_position + t.board + Vector2(0, -50), "START"]]
	if t.next < 0: return {"title": "THE DIVE TANK", "goal": "Eight rings against the clock. A fast first dive pays extra.", "pieces": pieces, "steps": [[pieces[0][0], "START HERE"]], "done": 0, "of": 0}
	var steps := []
	for i in range(t.next, t.RINGS.size()): steps.append([t.global_position + t.RINGS[i], "THROUGH HERE"])
	return {"title": "THE DIVE TANK", "goal": "Eight rings against the clock. Take the turns wide and dash the long ways.", "pieces": pieces, "spots": [[steps[0][0], ""]], "steps": steps, "done": t.next, "of": t.RINGS.size()}

func course(title: String, goal: String, from: Vector2, to: Vector2, running: bool, last: String) -> Dictionary:
	return {"title": title, "goal": goal, "pieces": [[from, "START"], [to, "FINISH"]], "spots": [[me if running else from, ""]], "steps": [[to, last]] if running else [[from, "START HERE"], [to, last]], "done": 0, "of": 0}

func climb(s: Variant) -> Dictionary: return course("THE SUN CLIMB", "From the sun stone up to the bell. The wind and the baskets lift you.", s.global_position + Vector2(0, -60), s.global_position + s.bell(), s.running, "RING THE BELL")
func harbour(s: Variant) -> Dictionary: return course("THE HARBOUR RUN", "Pallets only hold while the beam has touched them. Go with the light.", s.global_position + s.post + Vector2(0, -60), s.global_position + s.LAMP, s.running, "LIGHT THE LAMP")
func falcon(s: Variant) -> Dictionary: return course("THE FALCON RACE", "Be on the deck of the sun tower before the falcon.", s.perch + Vector2(0, -60), s.global_position + s.CROWN, s.running, "STAND ON THE DECK")

func mirrors(m: Variant) -> Dictionary:
	if m.solved or not Quests.active(m.quest): return {}
	var steps := []
	for i: int in m.to_pull(): steps.append([m.global_position + Vector2(m.LEVERS[i][0], -60.0), "PULL THIS ONE"])
	return {"title": "THE ROOM OF MIRRORS", "goal": "Lead the sunlight to the lens on the right. Some levers turn two mirrors at once.", "steps": steps, "done": 5 - steps.size(), "of": 5,
		"pieces": [[m.global_position + m.LENS, "LENS"], [m.global_position + Vector2(m.MIRRORS[0].x, m.roof + 30.0), "SUNLIGHT"]] + range(5).map(func(i: int) -> Array: return [m.global_position + Vector2(m.LEVERS[i][0], -60.0), "LEVER"])}

## The quests' machines with a puzzle on their screen: each says itself what it would do next.
func console(c: Variant) -> Dictionary:
	if not c.wanted(): return {}
	var at: Vector2 = c.global_position + Vector2(0, -70)
	return {"title": String(c.title).replace("  /  ", ", "), "goal": c.hint, "steps": [[at, c.advice()]], "done": 0, "of": 1, "pieces": [[at, "HERE"]]}
# ================================================================ VULCAN
## The five engines of the glass city, read from the machine itself: what it wants, what it has,
## and the one move that is next. The rule is also carved beside every one of them.
func works(m: Variant) -> Dictionary:
	if m.solved: return {}
	var at: Vector2 = m.position
	if m.guiding(): return works_route(m, at)
	match m.kind:
		0: return works_spring(m, at)
		1: return works_foundry(m, at)
		2: return works_choir(m, at)
	return works_optics(m, at)

func works_spring(m: Variant, at: Vector2) -> Dictionary:
	var hatch := at + Vector2(m.HATCH[m.phase], -9)
	var seed: Vector2 = at + m.MOTES[1 - m.phase]
	var cabin: Vector2 = at + m.MOLDS[m.phase]
	var pieces := [[hatch, "TREADLE"], [seed, "COLD SEED"], [cabin, "CABIN"]]
	var steps := []
	if m.cargo < 0:
		if m.aperture() < 0: steps.append([hatch, "STAND ON THIS TREADLE"])
		steps.append([seed, "FLY THROUGH THE OPEN FLUE AND TAKE THE FAR SEED"])
	else: steps.append([cabin, "CARRY THE SEED DOWN TO THIS CABIN"])
	return {"title": m.TITLES[0], "goal": "Your weight on a brass treadle lifts the shutter above it. Fly the drone through the open flue, take the cold seed above the roof and bring it down to the cabin. The seeds are crossed: the far seed thaws the near row.", "pieces": pieces, "steps": steps, "done": m.phase, "of": 2}

func works_foundry(m: Variant, at: Vector2) -> Dictionary:
	var pieces := []
	for i in 3: pieces.append([at + m.VALVES[i], ["A TO B", "B TO C", "C TO A"][i] + " HOSE"])
	var steps := []
	if m.phase == 1 and m.inspected.has(false):
		for i in 3:
			if not m.inspected[i]: steps.append([at + m.VALVES[i] + Vector2(0, -61), "FLY CLOSE AND COUNT THE WINGS IN THIS NEST"])
	else:
		var route: Array = m.flow_path()
		if route.is_empty(): return {}
		var move: int = route[0]
		if m.dock != move >> 1: steps.append([at + m.VALVES[move >> 1], "PARK THE DRONE ON THIS HOSE"])
		steps.append([at + m.STATIONS[2 * m.phase + (move & 1)], "PUSH THE PLUNGER" if (move & 1) == 0 else "PULL THE PLUNGER"])
	return {"title": m.TITLES[1], "goal": "A stroke moves two cups along the hose the drone is clamped to. Raise tank B to its third mark, then set the three tanks to the wings you counted above them.", "pieces": pieces, "steps": steps, "done": m.phase, "of": 2}

func works_choir(m: Variant, at: Vector2) -> Dictionary:
	var pieces := []
	for i in 3: pieces.append([at + m.TONES[i], ["WEST", "MIDDLE", "EAST"][i] + " BELL"])
	for i in 6: pieces.append([at + m.INSTRUMENTS[i], "GLASS KEY"])
	var ring: int = m.chord
	var bell := -1
	var key := -1
	for t in [-1, 0, 1, 2]:
		for i in 6:
			if (i < 3) != (ring < 2): continue                          # the near bank answers the first two, the far bank the last two
			if t < 0 and not m.listen(): continue
			if t >= 0 and not m.listen() and t != ring: continue        # a bell only answers the step it is numbered for
			var mask: int = m.KEYS[i % 3] ^ (m.BELLS[t] if t >= 0 else 0)
			if ring >= 2: mask = 15 ^ mask
			if mask == m.CHORD[ring] and (bell < 0 or t < 0):
				bell = t
				key = i
	if key < 0: return {}
	var steps := []
	if m.tone != bell:
		if bell < 0: steps.append([at + m.TONES[maxi(m.tone, 0)], "MUTE THIS BELL"])
		else: steps.append([at + m.TONES[bell], "SAMPLE THIS BELL WITH THE DRONE"])
	steps.append([at + m.INSTRUMENTS[key], "STRIKE THIS GLASS KEY"])
	return {"title": m.TITLES[2], "goal": "A bell's light stays on the drone's wings; strike a glass key and the lights that meet cancel. The near bank holds the first two answers, the far bank the last two, and the last one has no bell at all. The wings you counted at the foundry are the ones that answer here.", "pieces": pieces, "steps": steps, "done": ring, "of": 4}

func works_optics(m: Variant, at: Vector2) -> Dictionary:
	var pieces := [[at + m.beam[0], "LAMP"]]
	for j in [0, 2]: pieces.append([at + Vector2(1877, m.cell(4 * j).y), "RECEIVER"])
	for i in 2:
		var gear: int = m.GEARS[m.kind - 3][i]
		if gear >= 0: pieces.append([at + m.cell(gear) + Vector2(0, -51), ["WEST", "MIDDLE"][i] + " MIRROR"])
	for i in m.LENSES[m.kind - 3].size(): pieces.append([at + m.cell(m.LENSES[m.kind - 3][i]), "LENS"])
	var best := []
	for a in 2:
		for b in 2:
			for socket in range(-1, 3):
				for turn in [1, 2]:
					if best.is_empty() and _works_exit(m, [a, b], socket, turn) == 2 * m.phase: best = [a, b, socket, turn]
	if best.is_empty(): return {}
	var steps := []
	if m.kind == 4 and m.cargo < 0:
		if m.aperture() < 0: steps.append([at + Vector2(m.IRIS[m.phase], -9), "STAND ON THE LIT TREADLE"])
		steps.append([at + m.MOTES[m.phase], "TAKE A COLD SEED THROUGH THE OPEN IRIS"])
	for i in 2:
		if m.hinges[i] != best[i]: steps.append([at + m.STATIONS[2 * i], "SHIFT THE SOURCE" if m.kind == 4 and i == 0 else "TURN THIS MIRROR"])
	if m.dock != best[2] or m.tilt != best[3]: steps.append([at + m.cell(m.LENSES[m.kind - 3][best[2]]), "SET THE LENS WITH THE DRONE"])
	steps.append([at + m.STATIONS[2 * m.phase + 1], "LOCK THE BEAM"])
	var goal := "The lamp throws a ray. A mirror turns it and a lens takes it: set them so the ray lands in the gold receiver."
	if m.kind == 4: goal = "The same glass turned to the sun. Charge the lens from a cold seed, set the source, the mirror and the lens, and land the ray in the lit receiver."
	return {"title": m.TITLES[m.kind], "goal": goal, "pieces": pieces, "steps": steps, "done": m.phase, "of": 2}

func works_route(m: Variant, at: Vector2) -> Dictionary:
	var pieces := []
	for i in 3: pieces.append([at + m.migration.ROOSTS[i], ["PAIR", "LONE", "THREE"][i] + " ROOST"])
	pieces.append([at + m.migration.ROUTE_END, "OPEN ARCH"])
	pieces.append([at + m.STATIONS[3], "LAMP LEVER"])
	var steps := []
	var group: int = m.migration.group
	if group < 3: steps.append([at + m.migration.ROOSTS[group], "PARK THE DRONE ON THIS ROOST"])
	elif group == 3: steps.append([at + m.migration.ROUTE_END, "PARK THE DRONE AT THE OPEN ARCH"])
	elif m.flying: steps.append([at + m.STATIONS[3], "PARK THE DRONE, THEN CUT THE LAMP"])
	else: steps.append([at + m.STATIONS[3], "CUT THE LAMP HERE"])
	return {"title": "THE LAST FLIGHT", "goal": "The brood copies the flight they see. Fly it once: park on the three roosts in the order of the nursery count, then at the open arch. Then put out the lamp and they follow it out.", "pieces": pieces, "steps": steps, "done": group, "of": 4}

## The same trace the engine runs, on a copy of the grid: the reader never moves anything.
func _works_exit(m: Variant, hinges: Array, socket: int, turn: int) -> int:
	var grid: Array = m.GRIDS[m.kind - 3].duplicate()
	for i in 2:
		var index: int = m.GEARS[m.kind - 3][i]
		if index >= 0 and hinges[i] == 1: grid[index] = 3 - grid[index]
	if socket >= 0: grid[m.LENSES[m.kind - 3][socket]] = turn
	var row: int = 1 if m.kind == 3 else hinges[0] * 2
	var col := 0
	var dir := 0
	var seen := {}
	while col >= 0 and col < 4 and row >= 0 and row < 3:
		var index: int = row * 4 + col
		var key: int = index * 4 + dir
		if seen.has(key): return -1
		seen[key] = true
		if grid[index] == 1: dir = [3, 2, 1, 0][dir]
		elif grid[index] == 2: dir = [1, 0, 3, 2][dir]
		col += [1, 0, -1, 0][dir]
		row += [0, 1, 0, -1][dir]
	return row if col == 4 else -1

# ================================================================ VULCAN ROOMS
## The glass city's five rooms, read from the machine itself: what it wants, what it holds,
## and the one move that is next. Every rule is also cut beside the room.
func lamps(m: Variant) -> Dictionary:
	if m.solved: return {}
	var pieces := [[m.position + m.BRAZIER, "BRAZIER"]]
	for i in 3: pieces.append([m.position + m.LAMPS[i], "LAMP " + m.NAMES[i]])
	var steps := []
	if m.carrying: steps.append([m.position + m.LAMPS[m.ORDER[m.next]], "LIGHT THIS LAMP NEXT"])
	else: steps.append([m.position + m.BRAZIER, "TAKE AN EMBER FROM THE BRAZIER"])
	return {"title": m.TITLE, "goal": "Take an ember from the brazier and light the three lamps in the order cut into the wall. A lamp lit out of turn puts them all out.", "pieces": pieces, "steps": steps, "done": m.next, "of": 3}

func cisterns(m: Variant) -> Dictionary:
	if m.solved: return {}
	var pieces := []
	var done := 0
	for i in 3:
		pieces.append([m.position + m.TANKS[i], ["TANK A", "TANK B", "TANK C"][i]])
		if roundi(m.liquid[i]) == m.GOAL[i]: done += 1
	var steps := []
	for v in 2: steps.append([m.position + m.VALVES[v], "TURN THIS VALVE"])
	return {"title": m.TITLE, "goal": "A stroke of a valve moves two cups along its pipe, no more than the source holds or the target takes. Set the three tanks to two, one and three.", "pieces": pieces, "steps": steps, "done": done, "of": 3}

func bells(m: Variant) -> Dictionary:
	if m.solved: return {}
	var pieces := []
	for i in 3: pieces.append([m.position + m.BELLS[i], "BELL"])
	var steps := []
	var want := [true, false, true]                       # 1 ^ 8: the mark cut into the wall
	for i in 3:
		if m.on[i] != want[i]: steps.append([m.position + m.BELLS[i], "RING THIS BELL"])
	return {"title": m.TITLE, "goal": "Each bell carries a mark; ringed marks add and two that meet cancel. Ring the bells so the sum left is the mark in the wall.", "pieces": pieces, "steps": steps, "done": 3 - steps.size(), "of": 3}

func kilns(m: Variant) -> Dictionary:
	if m.solved: return {}
	var pieces := []
	for i in 3: pieces.append([m.position + m.cell(m.MIRRORS[i].x, m.MIRRORS[i].y), "MIRROR"])
	pieces.append([m.position + m.cell(3, 2) + Vector2(0, 80), "GOLD BOWL"])
	var steps := []
	var want := [0, 0, 1]
	for i in 3:
		if m.tilt[i] != want[i]: steps.append([m.position + m.spot(i), "TURN THE %s MIRROR" % ("UPPER" if m.MIRRORS[i].y == 0 else "LOWER")])
	return {"title": m.TITLE, "goal": "The lamp throws a ray along the kiln wall and each mirror turns it a quarter. Turn the three mirrors so the ray lands in the gold bowl.", "pieces": pieces, "steps": steps, "done": 3 - steps.size(), "of": 3}

func vents(m: Variant) -> Dictionary:
	if m.solved: return {}
	var pieces := []
	for i in 3: pieces.append([m.position + m.VENTS[i], "VENT"])
	var steps := []
	var need := []
	for mask in 8:
		var h: Array = m.hot.duplicate()
		var presses := []
		for v in 3:
			if mask & (1 << v):
				h[v] = not h[v]
				h[(v + 1) % 3] = not h[(v + 1) % 3]
				presses.append(v)
		if h[0] and h[1] and h[2] and (need.is_empty() or presses.size() < need.size()): need = presses
	for v in need: steps.append([m.position + m.VALVES[v], "TURN THIS VALVE"])
	return {"title": m.TITLE, "goal": "Turning a valve opens its own vent and the one beside it. Light all three vents.", "pieces": pieces, "steps": steps, "done": 3 - steps.size(), "of": 3}

func flue(m: Variant) -> Dictionary:
	if m.solved: return {}
	var pieces := [[m.position + m.DOCK, "DRONE DOCK"], [m.position + m.HOPPER, "EMBER HOPPER"]]
	for i in 3: pieces.append([m.position + m.MOUTHS[i], ["UPPER MOUTH", "MIDDLE MOUTH", "LOWER MOUTH"][i]])
	var steps := []
	var next_mouth := -1
	for i in 3:
		if not m.filled[i]: next_mouth = i; break
	if not m.flying: steps.append([m.position + m.DOCK, "PRESS Q TO LAUNCH THE DRONE"])
	elif not m.cargo: steps.append([m.position + m.HOPPER, "FLY TO THE HOPPER AND PRESS F FOR AN EMBER"])
	elif next_mouth >= 0: steps.append([m.position + m.MOUTHS[next_mouth], "CARRY THE EMBER THROUGH THE FLUE TO THIS MOUTH"])
	var done := 0
	for f in m.filled: if f: done += 1
	return {"title": m.TITLE, "goal": "Q launches the remote; steer it with the movement keys and F to take an ember or set it in a kiln mouth. Carry three embers through the flue, past the steam jets, to the three mouths.", "pieces": pieces, "steps": steps, "done": done, "of": 3}
