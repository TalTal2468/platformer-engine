class_name Mooring extends WorksRoom
@warning_ignore_start("shadowed_variable_base_class")
## The room past the listening room: the builders' boat hangs over its berth, taken to pieces. The pool in the floor
## leads down to the drowned works, where the pieces are. Fit all four, lower her in, climb aboard (DeepRoad has the
## boat itself, and the way out under the berth).

const ROOM := Rect2(24490, 2960, 1370, 360)
const FLOOR := 3320.0
const BERTH := Rect2(25420, FLOOR, 400, 1240)
const HATCH_Y := 3640.0
const WINDOWS := [[24550, 24730], [24990, 25390], [25450, 25800]]
const QUAY := Vector2(25372, 3290)
const HANGS := 3236.0
const FLOATS := 3384.0
const TONE := 0.72
const ORDER := ["screw", "core", "voice", "lens"]

var road: DeepRoad
var low := 0.0                     # 0 hanging .. 1 in the water
var busy := false
var hatch := 0.0                   # the gate under the berth: 1 open
var hatch_body: StaticBody2D
var told := {}
var chains: Node2D
var lights: Array[PointLight2D] = []

func _ready() -> void:
	super()
	works = get_node("../DrownedWorks") as DrownedWorks
	var pane := LabWindow.new()
	pane.area = Rect2(ROOM.position, Vector2(ROOM.size.x, 330))
	pane.ground = 420.0
	pane.towers = false
	for w: Array in WINDOWS: pane.holes.append(Rect2(w[0], 2998, w[1] - w[0], 208))
	add_child(pane)
	LabArt.piece(self, draw_room)
	LabArt.decks(self, solids(), TONE)
	LabArt.solid(self, [Rect2(24440, 2940, 1520, 44), Rect2(25860, 2960, 100, 360)] + solids())
	LabArt.piece(self, func(on: Node2D) -> void: LabArt.bulkhead(on, Rect2(25860, 2940, 60, 380), TONE))
	hatch_body = LabArt.solid(self, [Rect2(BERTH.position.x, HATCH_Y, BERTH.size.x, 30)])
	var sea := SwimWater.new()
	sea.size = Vector2(BERTH.size.x, HATCH_Y - DrownedWorks.WATER)
	add_child(sea)
	sea.global_position = Vector2(BERTH.position.x, DrownedWorks.WATER)
	for q: Array in [[24620.0, 0.34], [25180.0, 0.4], [25620.0, 0.62]]:
		var l := TimeOfDay.glow_light(Color(0.6, 0.88, 0.92), 380.0)
		l.position = Vector2(q[0], ROOM.position.y + 84.0)
		l.energy = q[1]
		add_child(l)
		lights.append(l)
	chains = Node2D.new()
	chains.z_index = 2
	chains.z_as_relative = false
	chains.draw.connect(draw_chains)
	add_child(chains)

static func solids() -> Array[Rect2]:
	return [Rect2(24540, FLOOR, 220, 210), Rect2(24960, FLOOR, 460, 210), Rect2(25330, 3530, 90, 1030), Rect2(25820, FLOOR, 80, 1240)]

func once(key: String, line: String) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line)

func _process(delta: float) -> void:
	if road == null: road = get_node("../DeepRoad") as DeepRoad
	if not begin(delta): return
	var sub := road.sub
	if hatch > 0.0 and hatch < 1.0:
		hatch = minf(hatch + delta * 0.6, 1.0)
		if hatch >= 1.0 and hatch_body:
			hatch_body.queue_free()
			hatch_body = null
	if me.y < 3400.0 and me.x > 24500.0 and not sub.piloted:
		once("in", "A boat. It's one of theirs. ...And somebody's taken it to pieces.")
		if me.x > 25200.0 and not sub.whole(): once("bare", "No screw, no core, no voice, no lens. They can't be far. That pool goes down to somewhere.")
	if not busy and not sub.piloted:
		var next := ""
		for what: String in ORDER: if next == "" and works.parts[what] == 1: next = what
		if next != "" and ask("F - FIT " + DrownedWorks.NAMES[next], QUAY, 96.0): fit(next)
		elif next == "" and sub.whole() and low <= 0.0 and ask("F - LOWER HER IN", QUAY, 96.0): lower()
		elif low >= 1.0 and ask("F - CLIMB ABOARD", QUAY, 96.0): aboard()
	if not sub.piloted and road.stage < 0: sub.global_position = Vector2(BERTH.get_center().x, lerpf(HANGS, FLOATS, smoothstep(0.0, 1.0, low)))
	end(delta)
	if step == 0.0: chains.queue_redraw()

func fit(what: String) -> void:
	busy = true
	works.parts[what] = 2
	var sub := road.sub
	Sfx.play(self, TritusSfx.sound("crank"), -9.0)
	var t := create_tween()
	t.tween_method(func(v: float) -> void: sub.fitted[what] = v, 0.05, 1.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Sfx.play(self, Sfx.knock(), -6.0)
		Puff.burst(self, sub.mount(what), Vector2(6, 6), 16, LabArt.GLOW, 0.7, Vector2(40, 180), 180.0, 200.0, Vector2(2, 5), 0.9)
		busy = false
		if sub.whole():
			Sfx.play(self, Sfx.alien(), -7.0)
			MiningState.say(self, "She's awake. After all this time. Now, into the water with her.", true))

func lower() -> void:
	busy = true
	Sfx.play(self, TritusSfx.sound("crank"), -8.0)
	var t := create_tween()
	t.tween_property(self, "low", 1.0, 3.2)
	t.tween_callback(func() -> void:
		Sfx.play_part(self, "wave", -12.0, 0.0, 1.0, 1.0)
		Puff.burst(self, Vector2(BERTH.get_center().x, DrownedWorks.WATER), Vector2(130, 4), 40, Color(0.75, 0.95, 1.0), 0.9, Vector2(80, 260), 60.0, 500.0, Vector2(3, 7), 0.8)
		busy = false
		once("low", "It has to be the boat. Out there the water alone would crush me, pack or no pack."))

func aboard() -> void:
	road.launch()
	open_hatch()

func open_hatch() -> void:
	if hatch > 0.0: return
	hatch = 0.01
	Sfx.play_part(self, "activate", -9.0)

# ---------------------------------------------------------------- how it looks
func draw_room(on: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 140
	LabArt.wall(on, ROOM, WINDOWS, 2998, 3206, FLOOR, rng, TONE)
	LabArt.plates(on, Rect2(BERTH.position.x, FLOOR, BERTH.size.x, 620), rng, TONE * 0.6)
	LabArt.plates(on, Rect2(BERTH.position.x, FLOOR + 620.0, BERTH.size.x, 620), rng, TONE * 0.45)
	LabArt.desk(on, Vector2(25080, FLOOR), TONE)
	LabArt.tank(on, Vector2(24620, FLOOR), "broken", TONE)
	# the winch: a rail along the ceiling, and its post on the quay
	LabArt.box(on, Rect2(25280, 2986, 560, 16), LabArt.EDGE)
	LabArt.box(on, Rect2(25280, 2988, 560, 10), LabArt.shade_of(LabArt.HULL, TONE))
	LabArt.box(on, Rect2(25280, 2988, 560, 2), LabArt.shade_of(LabArt.PALE, TONE))
	LabArt.box(on, Rect2(25356, 3258, 32, 62), LabArt.EDGE)
	LabArt.box(on, Rect2(25360, 3262, 24, 58), LabArt.shade_of(LabArt.HULL, TONE))
	LabArt.box(on, Rect2(25360, 3262, 24, 4), LabArt.shade_of(LabArt.PALE, TONE))

func draw_chains() -> void:
	if road == null: return
	var sub := road.sub
	if road.stage >= 0: return
	for x: float in [-70.0, 58.0]:
		var top := 3002.0
		var end := sub.global_position.y - 38.0
		var y := top
		while y < end:
			chains.draw_rect(Rect2(BERTH.get_center().x + x - 3.0, y, 6, 8), Color8(30, 38, 50))
			chains.draw_rect(Rect2(BERTH.get_center().x + x - 1.0, y + 2.0, 2, 6), Color8(120, 136, 140))
			y += 10.0
		chains.draw_rect(Rect2(BERTH.get_center().x + x - 12.0, 2998, 24, 12), LabArt.EDGE)
		chains.draw_rect(Rect2(BERTH.get_center().x + x - 8.0, end, 16, 8), Color8(150, 116, 66))

func draw_glow() -> void:
	if road == null: return
	for l in lights: glow.draw_rect(Rect2(l.position.x - 34.0, ROOM.position.y + 16.0, 68, 6), Color(0.6, 0.82, 0.86, l.energy * 1.6))
	for k in 5: glow.draw_rect(Rect2(25364, 3270 + k * 8, 16, 4), LabArt.GLOW if works.parts.values().count(2) > k else Color(0.8, 0.5, 0.25, 0.7))
	var w := DrownedWorks.WATER                              # the berth's water
	glow.draw_rect(Rect2(BERTH.position.x, w, BERTH.size.x, HATCH_Y - w), Color(0.02, 0.15, 0.21, 0.36))
	for k in 50: glow.draw_rect(Rect2(BERTH.position.x + k * 8.0, w + roundf(sin(k * 0.6 + clock * 2.2)) * 2.0, 8, 2), Color(0.6, 0.88, 0.9, 0.85))
	var half := roundf(BERTH.size.x / 2.0 * (1.0 - hatch) / 2.0) * 2.0
	for r: Rect2 in [Rect2(BERTH.position.x, HATCH_Y, half, 30), Rect2(BERTH.end.x - half, HATCH_Y, half, 30)]:
		if r.size.x < 4.0: continue
		glow.draw_rect(r, Color(0.07, 0.1, 0.14))
		glow.draw_rect(r.grow(-3.0), Color(0.22, 0.29, 0.34))
		glow.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(maxf(r.size.x - 6.0, 0.0), 4)), Color(0.36, 0.46, 0.5))
	if hatch < 1.0: for k in 12: glow.draw_rect(Rect2(BERTH.get_center().x - 90.0 + k * 16.0, HATCH_Y + 12.0, 8, 4), Color(1.0, 0.68, 0.3, 0.5 + 0.4 * sin(clock * 3.0 - k)) if hatch <= 0.0 else Color(LabArt.GLOW, 0.8 * (1.0 - hatch)))
