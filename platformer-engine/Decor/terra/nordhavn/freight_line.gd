class_name FreightLine extends Node2D
## The freight line of Nordhavn: a slim viaduct across the bay, in front of the ships, with a long, slow container train on it
## now and then. Two cranes stand over line and berth. When a container ship makes fast below them (HarbourTraffic), a train
## comes in and stops, and the cranes trade: a box off the ship onto an empty wagon, a box off the train onto the ship. Each
## box taken is really gone from the one and there on the other. Then both blow their horns and go. Along the bay everything is
## counted as the ships are (x there = x in the world, less what the bay moves along with the cadet).

const FAR := HarbourTraffic.FAR
const RAIL := 96.0                     # the rails, this far above the water
const FLOOR := 20.0                    # a wagon's floor above the rails
const LOCO := RollingStock.ENGINE * 2.0
const WAGON := 132.0
const WAGONS := 11
const FAST := 130.0
const TOP := 312.0                     # how high a crane carries a box (its upper edge, above the water)
const BEAM := 350.0
const BOX := Vector2(58, 22)
const SPAN := 392.0
const CRANES := [1144.0, 1552.0]       # their left legs
const STOPS := {1.0: 2124.0, -1.0: 956.0}      # the nose, when it stands under them
const SOME := Vector2(60, 130)         # seconds between trains that only pass

var traffic: HarbourTraffic
var clock := 0.0
var wait := randf_range(20.0, 45.0)
var train := {}                        # {x: its nose, way, v, cars, stop, stood, go}
var cranes := []
var last := -1                         # the engine that came before
var rumble: AudioStreamPlayer
var glow: Node2D
static var art := {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	for i in 2: cranes.append({"x": CRANES[i], "at": CRANES[i] + SPAN * (0.3 + 0.4 * i), "up": TOP, "hold": [], "todo": 0, "plan": [], "rest": 0.0, "speed": 0.0})
	rumble = AudioStreamPlayer.new()
	rumble.stream = clack()
	rumble.volume_db = -70.0
	rumble.bus = Sfx.nature_bus()
	add_child(rumble)
	glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)

static func dice(a: float, b := 0.0) -> float: return SideRoom.dice(a, b)

# ---------------------------------------------------------------- the train
func long() -> float: return LOCO + train.cars.size() * WAGON
## Left edge of wagon k, and of what stands on it (two places).
func car_x(k: int) -> float: return train.x - LOCO - (k + 1) * WAGON if train.way > 0.0 else train.x + LOCO + k * WAGON
func slot_x(k: int, i: int) -> float: return car_x(k) + 6.0 + i * 62.0

## One sets out. `stop`: it is to stand under the cranes, with room on it, and boxes for the ship.
func send(stop: bool, way := 0.0) -> void:
	if way == 0.0: way = 1.0 if randf() < 0.5 else -1.0
	var from := traffic.view.position.x * FAR
	var cars := []
	var others := ["tank", "wood", "van", "hopper"]
	others.shuffle()
	var paint := randi() % 3
	for k in WAGONS:                                          # wagons go in lots: some for boxes, some of one other kind, and another
		var kind := "flat"
		if not stop and k % 11 in [3, 4]: kind = others[0]
		elif not stop and k % 11 in [7, 8, 9]: kind = others[1]
		var load := [[], []]
		if kind == "flat":
			var line: Array = HarbourTraffic.LINES[randi() % HarbourTraffic.LINES.size()]
			for i in 2: if (stop and (k + i) % 2 == 0) or (not stop and randf() < 0.86): load[i] = [line[4][randi() % 4], randf() < 0.4]
		cars.append({"kind": kind, "load": load, "paint": (paint + (0 if kind == "flat" else others.find(kind) + 1)) % 3})
	var engine := randi() % 4
	if engine == last: engine = (engine + 1) % 4
	last = engine
	train = {"engine": engine, "way": way, "v": FAST, "cars": cars, "stop": stop, "stood": false, "go": false, "hoot": false,
		"x": minf(from - 60.0, STOPS[1.0] - 900.0) if way > 0.0 else maxf(from + traffic.view.size.x + 60.0, STOPS[-1.0] + 900.0)}

func drive(delta: float) -> void:
	var t := train
	var to_go: float = (STOPS[t.way] - t.x) * t.way
	if t.stop and not t.go:
		if to_go <= 0.6:
			if not t.stood: Sfx.play_part(self, "train_screech", -38.0, 0.6, 1.6, 0.7, Sfx.nature_bus())
			t.stood = true
			t.v = 0.0
		else: t.v = minf(t.v, maxf(sqrt(2.0 * 13.0 * to_go), 3.0))
	elif t.v < FAST: t.v = minf(t.v + 11.0 * delta, FAST)
	t.x += t.way * minf(t.v * delta, to_go if t.stop and not t.go else INF)
	var from := traffic.view.position.x * FAR
	var mid := from + traffic.view.size.x / 2.0
	if not t.hoot and (mid - t.x) * t.way < traffic.view.size.x * 0.65:                 # it says so when it comes
		t.hoot = true
		traffic.horn("diesel_horn", -25.0, RollingStock.ENGINES[train.engine].horn)
		for s: Dictionary in traffic.ships:                                             # and who is out there answers
			if traffic.seen(s) and not s.led:
				get_tree().create_timer(1.9, false).timeout.connect(traffic.horn.bind("diesel_horn" if s.kind == "tug" else "ship_horn", -24.0 if s.kind == "tug" else -19.0, 1.1 if s.kind == "tug" else 0.9))
				break
	if (t.way > 0.0 and t.x - long() > from + traffic.view.size.x + 80.0) or (t.way < 0.0 and t.x + long() < from - 80.0):
		if not t.stop or t.go: train = {}

func _process(delta: float) -> void:
	if traffic == null or traffic.view.size.x < 1.0 or Letterbox.cutscene(self):
		if rumble.playing: rumble.stop()
		return
	clock += delta
	step(delta)
	hear(delta)

## (Apart, so that a test can let an hour go by.)
func step(delta: float) -> void:
	var ship := traffic.moored()
	if train.is_empty():
		wait -= delta
		if not ship.is_empty() and not ship.leave and (ship.stop - ship.x) * ship.way < 420.0 and not ship.served: send(true, -ship.way)
		elif ship.is_empty() and wait <= 0.0:
			wait = randf_range(SOME.x, SOME.y)
			send(false)
	else: drive(delta)
	for c: Dictionary in cranes: work(c, ship, delta)
	if train.is_empty() or not train.stop or train.go or not train.stood: return
	if ship.is_empty() or ship.leave: leave()                                          # (nobody to trade with)
	elif ship.rest and not ship.served:
		ship.served = true
		for c: Dictionary in cranes:
			c.todo = 6
			c.rest = 0.6 if c == cranes[0] else 2.6
	elif ship.served and cranes.all(func(c: Dictionary) -> bool: return c.todo == 0 and c.plan.is_empty()):
		leave()
		traffic.cast_off(ship)

func leave() -> void:
	train.go = true
	wait = randf_range(SOME.x, SOME.y)
	traffic.horn("diesel_horn", -25.0, RollingStock.ENGINES[train.engine].horn)

# ---------------------------------------------------------------- the cranes
## What is to be done next, step by step: ["x", where] ["up", how high] ["take"/"put", "ship"/"train", which ..]
func plan(c: Dictionary, ship: Dictionary) -> void:
	var stacks := []                                       # [its middle, which stack]
	for i in ship.stack.size():
		var at := traffic.stack_x(ship, i) + BOX.x / 2.0
		if ship.stack[i][2] and at > c.x + 50.0 and at < c.x + SPAN - 50.0: stacks.append([at, i])
	var places := []                                       # [its middle, wagon, place, what is on it]
	for k in train.cars.size(): for i in 2:
		var at := slot_x(k, i) + BOX.x / 2.0
		if at > c.x + 50.0 and at < c.x + SPAN - 50.0: places.append([at, k, i, train.cars[k].load[i]])
	var off: bool = c.todo % 2 == 0                        # off the ship first, then something onto it
	c.todo -= 1
	stacks = stacks.filter(func(q: Array) -> bool: return ship.stack[q[1]][1].size() > 2 if off else ship.stack[q[1]][1].size() < 8)
	places = places.filter(func(q: Array) -> bool: return q[3].is_empty() if off else q[3].size() == 2)      # (what came off the ship stays: it has a third thing to it)
	if stacks.is_empty() or places.is_empty(): return
	stacks.sort_custom(func(a: Array, b: Array) -> bool: return (ship.stack[a[1]][1].size() > ship.stack[b[1]][1].size()) == off if ship.stack[a[1]][1].size() != ship.stack[b[1]][1].size() else a[0] < b[0])
	var s: Array = stacks[0]
	places.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[0] - s[0]) < absf(b[0] - s[0]))
	var p: Array = places[0]
	var high: float = 88.0 + ship.stack[s[1]][1].size() * BOX.y + (0.0 if off else BOX.y)
	var low := RAIL + FLOOR + BOX.y
	var there := [["x", s[0]], ["up", high], ["take" if off else "put", "ship", s[1]], ["up", TOP]]
	var here := [["x", p[0]], ["up", low], ["put" if off else "take", "train", p[1], p[2]], ["up", TOP]]
	c.plan = there + here if off else here + there

func work(c: Dictionary, ship: Dictionary, delta: float) -> void:
	if c.rest > 0.0:
		c.rest -= delta
		return
	if c.plan.is_empty():
		if c.todo > 0 and not ship.is_empty() and not train.is_empty(): plan(c, ship)
		c.speed = 0.0
		return
	var now: Array = c.plan[0]
	match now[0]:
		"x":                                               # it gets going gently, and slows down before it is there
			var d: float = now[1] - c.at
			c.speed = move_toward(c.speed, signf(d) * minf(150.0, sqrt(2.0 * 90.0 * absf(d)) + 4.0), 220.0 * delta)
			if absf(d) <= maxf(absf(c.speed) * delta, 0.6):
				c.at = now[1]
				c.speed = 0.0
				c.plan.pop_front()
			else: c.at += c.speed * delta
		"up":
			var d: float = now[1] - c.up
			c.up += signf(d) * minf(absf(d), clampf(absf(d) * 2.2, 24.0, 150.0) * delta)
			if absf(now[1] - c.up) < 0.1: c.plan.pop_front()
		_:
			if now[1] == "ship":
				if now[0] == "take": c.hold = traffic.take(ship, now[2])
				else: traffic.put(ship, now[2], c.hold)
			else:
				var load: Array = train.cars[now[2]].load
				if now[0] == "take": c.hold = load[now[3]]
				else: load[now[3]] = [c.hold[0], c.hold[1], true]
				if now[0] == "take": load[now[3]] = []
			if now[0] == "put": c.hold = []
			c.rest = 0.45
			c.plan.pop_front()
			if is_inside_tree() and absf(c.at - traffic.view.position.x * FAR - traffic.view.size.x / 2.0) < 700.0: Sfx.play_part(self, "dock_clamp", -33.0, 0.0, 0.0, 0.8, Sfx.nature_bus())

# ---------------------------------------------------------------- what it sounds like
## Wheels over the joints, two and two, and a low rumble; runs into itself without a seam.
static func clack() -> AudioStreamWAV:
	if art.has("clack"): return art.clack
	const RATE := 11025
	var n := int(RATE * 1.2)
	var out := PackedByteArray()
	out.resize(n * 2)
	var hum := []
	for i in 10: hum.append([roundf(30.0 + 9.0 * i + 5.0 * dice(i, 3.0)) * TAU / n, dice(i, 5.0) * TAU, 0.05 / (1.0 + i * 0.25)])
	var soft := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for h: Array in hum: v += sin(i * h[0] + h[1]) * h[2]
		var hit := 0.0
		for q: Array in [[0.06, 1.0], [0.2, 0.75], [0.66, 0.95], [0.8, 0.7]]:
			var u: float = t - q[0]
			if u > 0.0 and u < 0.13: hit += q[1] * exp(-u * 42.0) * (sin(u * TAU * 92.0) * 0.55 + (dice(i, 9.0) - 0.5) * 0.9)
		soft = lerpf(soft, hit, 0.35)
		out.encode_s16(i * 2, int(clampf(v + soft * 0.7, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = out
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	art["clack"] = w
	return w

func hear(delta: float) -> void:
	var loud := -70.0
	if not train.is_empty() and train.v > 2.0:
		var mid := traffic.view.position.x * FAR + traffic.view.size.x / 2.0
		var a: float = minf(train.x, train.x - train.way * long())
		var away := maxf(maxf(a - mid, mid - a - long()), 0.0)
		loud = -24.0 - away * 0.018 - 10.0 * (1.0 - minf(train.v / 70.0, 1.0)) - 0.012 * maxf(130.0 - traffic.view.get_center().y - 260.0, 0.0)
		rumble.pitch_scale = 0.45 + 0.5 * train.v / FAST
	rumble.volume_db = move_toward(rumble.volume_db, maxf(loud, -70.0), 40.0 * delta)
	if rumble.volume_db > -62.0 and not rumble.playing: rumble.play()
	elif rumble.volume_db <= -64.0 and rumble.playing: rumble.stop()

# ---------------------------------------------------------------- the pictures (art pixels, two of the world's)
static func f(im: Image, x: float, y: float, w: float, h: float, c: Color) -> void: im.fill_rect(Rect2i(int(x), int(y), int(w), int(h)), c)

static func made(n: String) -> ImageTexture:
	if not art.has(n): art[n] = ImageTexture.create_from_image({"deck": deck, "crane": crane}[n].call())
	return art[n]

static func box(q: Array) -> ImageTexture:
	var key := "%s %s" % [q[0].to_html(), q[1]]
	if not art.has(key):
		var im := Image.create(29, 11, false, Image.FORMAT_RGBA8)
		HarbourTraffic.crate(im, 0, 0, q[0], q[1])
		art[key] = ImageTexture.create_from_image(im)
	return art[key]

## One span of the viaduct, its rails at the top, a leg in the middle. (Snow on what lies flat.)
const BAY := 150
static func deck() -> Image:
	var im := Image.create(BAY, 64, false, Image.FORMAT_RGBA8)
	var c := Color8(112, 126, 160)
	f(im, 0, 0, BAY, 1, Color8(206, 218, 236)); f(im, 0, 1, BAY, 1, Color8(52, 62, 92)); for x in range(0, BAY, 5): f(im, x, 1, 3, 1, Color8(104, 88, 92))      # rail, sleepers
	f(im, 0, 2, BAY, 3, Color8(222, 234, 248)); for x in BAY: if dice(x, 4.0) > 0.7: f(im, x, 3 + x % 2, 1, 1, Color8(150, 164, 190))      # ballast in the snow
	f(im, 0, 5, BAY, 3, c.lightened(0.2)); f(im, 0, 5, BAY, 1, c.lightened(0.42)); f(im, 0, 8, BAY, 1, c.darkened(0.45))                       # the edge, and its shadow
	f(im, 0, 9, BAY, 7, c); f(im, 0, 15, BAY, 1, c.darkened(0.4))
	for x in BAY:                                             # the girder swells towards the leg
		var u := absf(x - BAY / 2.0) / (BAY / 2.0)
		var h := int(17.0 * pow(1.0 - u, 1.9))
		if h > 0: f(im, x, 15, 1, h, c.darkened(0.1)); f(im, x, 14 + h, 1, 2, c.darkened(0.42))
	for x in range(0, BAY, 25): f(im, x, 9, 1, 6, c.darkened(0.26)); f(im, x + 1, 9, 1, 6, c.lightened(0.12)); f(im, x + 11, 11, 4, 2, Color8(110, 236, 244)); f(im, x + 11, 13, 4, 1, c.darkened(0.3))
	for y in range(24, 64):                                   # a broad leg, on a broader foot
		var w := 14 + int((y - 24) / 12.0) + (4 if y > 53 else 0)
		f(im, BAY / 2 - w, y, w * 2, 1, c.darkened(0.08)); f(im, BAY / 2 - w, y, 5, 1, c.lightened(0.2)); f(im, BAY / 2 + w - 7, y, 7, 1, c.darkened(0.32))
		if (y - 24) % 8 == 0: f(im, BAY / 2 - w, y, w * 2, 1, c.darkened(0.3))
		elif y < 53: f(im, BAY / 2 - w + 8 + (6 if int((y - 24) / 8.0) % 2 else 0), y, 1, 1, c.darkened(0.26))
	f(im, BAY / 2 - 18, 53, 36, 1, Color8(222, 234, 248)); f(im, BAY / 2 - 4, 30, 8, 18, c.darkened(0.45)); f(im, BAY / 2 - 4, 47, 8, 1, Color8(214, 228, 246)); f(im, BAY / 2 - 3, 29, 6, 1, c.darkened(0.45))
	return im

## A crane: two pairs of legs with braces, the beam its cabin runs along, the ladder, the winch house.
const CW := 196
const CH := 212
static func crane() -> Image:
	var im := Image.create(CW + 24, CH, false, Image.FORMAT_RGBA8)
	var y := Color8(238, 178, 62)
	var d := Color8(150, 102, 48)
	var beam := 24                                            # (the beam's under side at 36: BEAM above the water)
	for side in 2:
		var x := 12 if side == 0 else 12 + CW - 9
		f(im, x, beam, 9, CH - beam - 8, y); f(im, x, beam, 2, CH - beam - 8, y.lightened(0.35)); f(im, x + 6, beam, 3, CH - beam - 8, d)
		for k in range(beam + 16, CH - 20, 24): f(im, x, k, 9, 1, d); f(im, x + 3, k + 3, 2, 2, d.darkened(0.3))
		var b := x + 9 if side == 0 else x - 15                 # a brace up to the beam
		for k in 15: f(im, b + (14 - k if side == 0 else k), beam + 12 + k, 3, 2, d if k % 5 == 0 else y.darkened(0.12))
		f(im, x - 3, CH - 12, 15, 12, Color8(84, 98, 132)); f(im, x - 3, CH - 12, 15, 2, Color8(226, 238, 250)); f(im, x - 3, CH - 10, 3, 10, Color8(128, 144, 178))
		for k in 5: f(im, x + k * 2, CH - 26 + k % 2, 1, 6, Color8(38, 44, 62))
	f(im, 2, beam, CW + 20, 12, y); f(im, 2, beam, CW + 20, 2, y.lightened(0.4)); f(im, 2, beam + 10, CW + 20, 2, d)
	f(im, 2, beam - 1, CW + 20, 1, Color8(232, 242, 252))
	for x in range(8, CW + 18, 12): f(im, x, beam + 3, 1, 6, d)
	for x in range(10, CW + 12, 10):                           # the rail on top, and a stay to either end
		f(im, x, beam - 7, 1, 6, Color8(120, 130, 156))
	f(im, 10, beam - 7, CW + 4, 1, Color8(150, 162, 188))
	f(im, 104, 2, 5, beam - 3, y); f(im, 104, 2, 1, beam - 3, y.lightened(0.35)); f(im, 103, 0, 7, 3, d)
	for k in 90: f(im, 104 - k, 4 + k * 0.2, 1, 1, Color8(96, 106, 134)); f(im, 109 + k, 4 + k * 0.2, 1, 1, Color8(96, 106, 134))
	f(im, 128, beam - 15, 30, 14, Color8(214, 224, 238)); f(im, 128, beam - 16, 30, 2, Color8(246, 250, 255)); f(im, 128, beam - 3, 30, 2, Color8(150, 166, 194))
	for k in 3: f(im, 132 + k * 9, beam - 11, 5, 4, Color8(255, 226, 140) if k != 1 else Color8(60, 80, 116))
	return im

# ---------------------------------------------------------------- all of it, on the water
func snap(x: float) -> float: return floorf(x / 2.0) * 2.0
func to_x(x: float) -> float: return snap(traffic.view.position.x * (1.0 - FAR) + x)

func _draw() -> void:
	if traffic == null or traffic.view.size.x < 1.0: return
	var now := traffic.view
	var water := snap(traffic.water)
	var rail := water - RAIL
	var wide := BAY * 2.0
	var n0 := floori((now.position.x * FAR - wide) / wide)
	var tex := made("deck")
	for n in range(n0, n0 + int(now.size.x / wide) + 3):
		var x := to_x(n * wide)
		for k in 6:                                            # its leg in the water, broken up
			draw_rect(Rect2(x + wide / 2.0 - 24.0 + snap(sin(clock * 1.7 + k * 1.4 + n) * 5.0) - 12.0, water + 28.0 + k * 6.0, 72.0 - k * 4.0, 4), Color8(24, 48, 84, 130 - k * 20))
		draw_texture_rect(tex, Rect2(x, rail, wide, 128), false)
		for k in 7:
			var lift := snap(sin(clock * 2.1 + n * 2.0 + k * 1.3) * 2.4)
			draw_rect(Rect2(x + wide / 2.0 - 42.0 + k * 12.0, rail + 124.0 - lift, 12, 4), Color(0.92, 0.99, 1.0, 0.85 if k % 4 else 0.55))
	wires(rail, n0, wide)
	if not train.is_empty(): draw_train(rail)
	for c: Dictionary in cranes: draw_crane(c, water)
	glow.queue_redraw()

func put_down(tex: Texture2D, x: float, y: float, flip := false) -> void:
	var s := tex.get_size() * 2.0
	draw_texture_rect(tex, Rect2(x, y, -s.x if flip else s.x, s.y), false)

## Masts and wires along the line, but not where the cranes work: there an engine lowers its collector and runs on its battery.
func wired(x: float) -> bool: return x < CRANES[0] - 40.0 or x > CRANES[1] + SPAN + 40.0

func wires(rail: float, n0: int, wide: float) -> void:
	for n in range(n0, n0 + int(traffic.view.size.x / wide) + 3):
		var at := n * wide + wide / 2.0
		var x := to_x(at)
		if wired(at):
			draw_rect(Rect2(x - 4.0, rail - 104.0, 6, 106), Color8(92, 106, 138)); draw_rect(Rect2(x - 4.0, rail - 104.0, 2, 106), Color8(150, 164, 192))
			draw_rect(Rect2(x - 2.0, rail - 98.0, 26, 2), Color8(92, 106, 138)); draw_rect(Rect2(x + 14.0, rail - 96.0, 4, 6), Color8(170, 106, 76)); draw_rect(Rect2(x + 18.0, rail - 90.0, 2, 14), Color8(92, 106, 138)); draw_rect(Rect2(x - 6.0, rail - 106.0, 10, 2), Color8(230, 240, 252))
		for k in 25:                                               # the wire that carries, and the one that is touched
			var a := at + 18.0 + k * wide / 25.0
			if not wired(a): continue
			var sag := snap(18.0 * sin(k / 24.0 * PI))
			draw_rect(Rect2(to_x(a), rail - 96.0 + sag, 12, 1), Color8(58, 68, 96)); draw_rect(Rect2(to_x(a), rail - 76.0, 12, 1), Color8(58, 68, 96))
			if k % 5 == 2: draw_rect(Rect2(to_x(a), rail - 96.0 + sag, 1, 20.0 - sag), Color8(58, 68, 96, 170))

## Wheels turn as far as the train goes.
func roll(at: float, rail: float, big: bool, k: int) -> void:
	var d := 9.0 if big else 7.0
	var tex := RollingStock.wheel(big, posmod(floori(train.x / (d * 2.0 * PI) * 8.0) + k * 3, 8))
	draw_texture_rect(tex, Rect2(at - snap(d) + 1.0 - 2.0 * float(big), rail - d * 2.0, d * 2.0, d * 2.0), false)

func draw_train(rail: float) -> void:
	var t := train
	var now := traffic.view
	var kind: Dictionary = RollingStock.ENGINES[t.engine]
	var end := to_x(t.x - (LOCO if t.way > 0.0 else 0.0))
	var shake := 2.0 if t.v > 40.0 and fposmod(t.x, 420.0) < 12.0 else 0.0
	draw_rect(Rect2(end + 14.0, rail - 14.0, LOCO - 28.0, 10), Color8(22, 28, 46))
	for k in kind.wheels.size(): roll(end + kind.wheels[k] * 2.0 + 1.0, rail, true, k)
	if kind.wire: collector(end + (LOCO - 54.0 if t.way < 0.0 else 54.0), rail - shake)
	put_down(RollingStock.engine(t.engine), end, rail - RollingStock.H * 2.0 - shake, t.way < 0.0)
	draw_string(PixelUI.font(), Vector2(end + roundf((LOCO - TalkBox.wide_of(kind.name, 20)) / 2.0), rail - 28.0 - shake), kind.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, kind.ink)
	if not kind.wire:                                          # the diesel smokes, most when it pulls away
		for i in 12:
			var u := fposmod(clock * 0.55 + i / 12.0, 1.0)
			var big := 4.0 + 2.0 * int(u * 7.0)
			draw_rect(Rect2(snap(end + LOCO * (0.44 if t.way > 0.0 else 0.56) - t.way * u * (20.0 + t.v * 0.6) + 5.0 * sin(u * 9.0 + i)), snap(rail - 66.0 - u * 46.0), big, big), Color(0.5, 0.54, 0.64, (0.5 if t.v < 90.0 else 0.3) * (1.0 - u)))
	for k in t.cars.size():
		var car: Dictionary = t.cars[k]
		var x := to_x(car_x(k))
		if x > now.end.x + 20.0 or x < now.position.x - WAGON - 20.0: continue
		var hop := 2.0 if t.v > 40.0 and fposmod(t.x + k * 61.0, 420.0) < 14.0 else 0.0      # over a joint
		draw_rect(Rect2(x + 8.0, rail - 12.0, WAGON - 16.0, 6), Color8(22, 28, 46, 150))
		for q in RollingStock.WHEELS.size(): roll(x + RollingStock.WHEELS[q] * 2.0 + 1.0, rail, false, k + q)
		put_down(RollingStock.wagon(car.kind, car.paint), x, rail - RollingStock.H * 2.0 - hop)
		for i in 2: if not car.load[i].is_empty():                # (a dark edge, or it is lost before the ship)
			draw_rect(Rect2(to_x(slot_x(k, i)) - 2.0, rail - FLOOR - BOX.y - hop - 2.0, BOX.x + 4.0, BOX.y + 2.0), Color8(26, 34, 58))
			put_down(box(car.load[i]), to_x(slot_x(k, i)), rail - FLOOR - BOX.y - hop)
	if t.v > 30.0:                                             # the snow it blows off the line
		for i in 26:
			var u := fposmod(clock * (0.8 + 0.5 * dice(i, 1.0)) + dice(i, 2.0), 1.0)
			var at := Vector2(t.x - t.way * (dice(i, 3.0) * long() + u * 60.0), rail - 2.0 - 16.0 * sin(u * PI) * dice(i, 4.0))
			draw_rect(Rect2(to_x(at.x), snap(at.y), 4 if i % 3 == 0 else 2, 2), Color(0.95, 0.98, 1.0, 0.8 * (1.0 - u) * minf(t.v / 90.0, 1.0)))

## The collector on the roof: up at the wire, folded under the cranes.
func collector(x: float, roof: float) -> void:
	var at := x - traffic.view.position.x * (1.0 - FAR)
	var gap: float = minf(maxf(CRANES[0] - 40.0 - at, at - CRANES[1] - SPAN - 40.0), 60.0)
	var up := snap(clampf(gap / 60.0, 0.0, 1.0) * 16.0)
	var iron := Color8(214, 92, 70)
	for k in 5:
		var h := up * k / 4.0
		draw_rect(Rect2(snap(x - 8.0 + absf(k - 2.0) * -4.0 + 8.0), snap(roof - 60.0 - h), 4, maxf(up / 4.0, 2.0)), iron)
	draw_rect(Rect2(x - 12.0, snap(roof - 60.0 - up), 24, 2), Color8(40, 46, 66))
	if up > 14.0 and train.v > 40.0 and fposmod(clock * 1.7, 1.0) < 0.05: draw_rect(Rect2(x - 2.0, roof - 80.0, 6, 6), Color8(196, 240, 255))

func draw_crane(c: Dictionary, water: float) -> void:
	var x := to_x(c.x)
	var beam := water - BEAM
	var at := to_x(c.at)
	var sway: float = snap(clampf(-c.speed * 0.035, -5.0, 5.0) + (sin(clock * 1.3 + c.x) * 0.8 if c.hold.is_empty() else 0.0))
	var head := snap(water - c.up)                             # the upper edge of what it carries
	var rope := head - 12.0
	for q: float in [-20.0, -6.0, 6.0, 20.0]:                  # the ropes, a step at a time as they lean
		var y := beam + 14.0
		while y < rope:
			var h := minf(24.0, rope - y)
			draw_rect(Rect2(at + q + snap(sway * (y - beam) / maxf(rope - beam, 1.0)), y, 2, h), Color8(46, 54, 78))
			y += h
	draw_rect(Rect2(at - 30.0 + sway, rope, 60, 8), Color8(214, 74, 58)); draw_rect(Rect2(at - 30.0 + sway, rope, 60, 2), Color8(250, 150, 120))
	for q: float in [-30.0, 24.0]: draw_rect(Rect2(at + q + sway, rope + 6.0, 6, 8), Color8(120, 38, 40))
	if not c.hold.is_empty(): put_down(box(c.hold), at - BOX.x / 2.0 + 1.0 + sway, head)
	put_down(made("crane"), x - 24.0, beam - 72.0)
	draw_rect(Rect2(at - 34.0, beam - 4.0, 68, 12), Color8(70, 84, 116)); draw_rect(Rect2(at - 34.0, beam - 4.0, 68, 2), Color8(170, 186, 212))      # what runs along it, with its cabin
	draw_rect(Rect2(at + 14.0, beam + 8.0, 24, 22), Color8(226, 234, 246)); draw_rect(Rect2(at + 14.0, beam + 8.0, 24, 2), Color8(150, 164, 190)); draw_rect(Rect2(at + 18.0, beam + 14.0, 16, 10), Color8(120, 236, 246))
	draw_string(PixelUI.font(), Vector2(x + 60.0, beam - 5.0), "ARRO  %d" % (1 if c == cranes[0] else 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(92, 60, 34))
	if fposmod(clock, 2.0) < 1.0: draw_rect(Rect2(x + 190.0, beam - 78.0, 6, 6), Color8(255, 96, 84))

func draw_glow() -> void:
	if traffic == null or traffic.view.size.x < 1.0: return
	var dark := CityDay.stars()
	var water := snap(traffic.water)
	for c: Dictionary in cranes:
		if fposmod(clock, 2.0) < 1.0: glow.draw_rect(Rect2(to_x(c.x) + 184.0, water - BEAM - 84.0, 18, 18), Color(1.0, 0.3, 0.25, 0.25))
		if dark > 0.05:                                            # a lamp under what runs along the beam
			for k in 5: glow.draw_rect(Rect2(to_x(c.at) - 18.0 - k * 9.0, water - BEAM + 14.0 + k * 34.0, 36.0 + k * 18.0, 34), Color(1.0, 0.9, 0.65, 0.07 * dark * (1.0 - k * 0.17)))
	if train.is_empty(): return
	var nose: float = to_x(train.x) - train.way * 10.0
	var y := water - RAIL - 28.0
	for k in 4:
		var far := 250.0 - k * 54.0
		glow.draw_colored_polygon(PackedVector2Array([Vector2(nose, y), Vector2(nose + train.way * far, y - far * 0.05), Vector2(nose + train.way * far, y + 32.0), Vector2(nose, y + 5.0)]), Color(1.0, 0.96, 0.82, 0.035 + 0.05 * dark))
	var tail: float = to_x(train.x - train.way * long())
	glow.draw_rect(Rect2(tail - 5.0, y + 8.0, 10, 10), Color(1.0, 0.2, 0.2, 0.5 if fposmod(clock, 1.2) < 0.6 else 0.15))
