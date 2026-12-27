class_name DeepRoad extends Node2D
@warning_ignore_start("shadowed_variable")
## The way out under the mooring, driven in the builders' boat (SeaSub) with their keeper (Warden) loose in it. Stages,
## each a place the boat comes back to when it is lost:
##   0 the black gate: burn its eye open.
##   1 the hollow, 400 m high: three eyes to light, each kept in a different way -
##       the QUIET eye, low in the west, among things that scream when anything goes by fast (creep);
##       the SINGING eye, in a vault in the roof whose door opens to a song (a buoy by the stone ear);
##       the DARK eye, in the east wall behind a curtain of ink weed (burn it).
##     Lit, they hum, and the keeper comes to smother them. Each one lit also changes how it hunts (Warden's forms).
##   2 the slab: too thick for the boat. The keeper can break it, led to throw itself at it three times: a buoy on it,
##     or in the horn over it.
##   3 the throat: straight up, with the keeper behind; gates to burn open, that shut again below.
## HORNS in the walls sound for a long time when a buoy sings by them, and the keeper goes to them over anything else.
## Then up through open water to the surface, and TritusExit. Child of SeaLab; draws itself in world px.

const CHIMNEY := Rect2(38900, 1215, 1400, 5300)
const STARTS := [Vector2(25620, 4760), Vector2(27850, 4850), Vector2(34000, 6700), Vector2(38640, 5820)]
const FROM_X := [25300.0, 27720.0, 33800.0, 38560.0]
const HOLLOW := Rect2(28300, 3900, 4500, 2900)          # where the keeper may be, in each of the two halls
const SLAB_HALL := Rect2(34950, 5150, 2950, 1600)
const SLAB := Rect2(38300, 5550, 130, 540)
const NICHES := [Rect2(27300, 4690, 340, 320), Rect2(29880, 3000, 1470, 690), Rect2(33420, 4320, 760, 750), Rect2(33420, 6490, 860, 400)]
const LAMP_FOR := 150.0            # seconds an eye in the hollow stays lit, left alone
const SONG_DOOR := Rect2(30410, 3700, 380, 60)
const EAR := Vector2(30180, 3860)
const WEED := Rect2(33410, 4690, 120, 380)
const SHRIEKERS := [[28330.0, 7150.0, 1], [28720.0, 7182.0, 1], [29030.0, 7164.0, 1], [29380.0, 6152.0, 1], [27850.0, 6990.0, 1], [32640.0, 7170.0, 1], [33060.0, 7106.0, 1], [35200.0, 7200.0, 1], [36560.0, 7256.0, 1], [28650.0, 4206.0, -1]]
const HORNS := [[29650.0, 3560.0, 1], [30830.0, 6500.0, -1], [38262.0, 5400.0, 1]]           # where, and which way its mouth looks (1: west)
const HEAR := 300.0                # how near a buoy has to sing for a horn or the ear
const BONES := [[30950.0, 7232.0, 4.0, 1.0], [35920.0, 7226.0, 3.0, -1.0], [28760.0, 7186.0, 2.0, 1.0]]
const PROPS := preload("res://Assets/Planet2/deep_props.png")
const SKELETON := preload("res://Assets/Planet2/deep_bones.png")
const CITY := preload("res://Assets/Planet2/deep_city.png")
const COLUMNS := preload("res://Assets/Planet2/deep_columns.png")
const SHAFT := preload("res://Assets/Planet2/deep_shaft.png")
const FAN := preload("res://Assets/Planet2/coral_fan.png")
const STAG := preload("res://Assets/Planet2/coral_stag.png")
const STALK := preload("res://Assets/Planet2/bulb_stalk.png")
const BULBS := preload("res://Assets/Planet2/bulb_glow.png")
enum { SMOKER, WORMS, SPONGE, SHUT, SHOUTING, STONE_EAR, HORN, INK, LILY, BULB, CORAL_A, CORAL_B }

## Something that calls: a horn a buoy sings into, or one of the pink things, woken.
class Caller:
	var at := Vector2.ZERO
	var way := 1.0
	var left := 0.0
	var rest := 0.0

## A gate that a burning lamp opens by its eye. (An eye alone, in the hollow: no gate to it.)
class Eye:
	var at := Vector2.ZERO
	var need := 1.2
	var got := 0.0                  # 0..1
	var lit := false
	var left := 0.0
	func _init(p: Vector2, n := 1.2) -> void:
		at = p
		need = n

class Gate:
	var r := Rect2()
	var across := false             # its halves slide up and down (a gate across a tunnel)
	var eye: Eye
	var open := false
	var broken := false
	var gap := 0.0
	var hits := 0.0
	var body: StaticBody2D

var stage := -1
var lab: SeaLab
var ocean: Ocean
var works: DrownedWorks
var moor: Mooring
var sub: SeaSub
var warden: Warden
var exit: TritusExit
var first: Gate                    # the black gate
var second: Gate                   # out of the hollow
var climbs: Array[Gate] = []       # up the throat
var eyes: Array[Eye] = []
var slab := 0
var slab_body: StaticBody2D
var slab_shake := 0.0
var counted := false
var free := false                  # out of the top
var done := false
var lost := false
var clock := 0.0
var step := 0.0
var told := {}
var glow: Node2D
var plain: Node2D
var far: Node2D
var cover: ColorRect
var blooms: Array[PointLight2D] = []
var horns: Array[Caller] = []
var screamers: Array[Caller] = []
var song_door: Gate                # over the singing eye
var song_left := 0.0
var weed := 0.0                    # how much of the ink weed is burnt away
var weed_body: StaticBody2D
var woke := 0                      # the most eyes that have been lit at once
var grown: Array = []              # what grows here: [kind, where, size, 1 up from a floor or -1 down from a roof]
var smoke: Array[CPUParticles2D] = []
var home_zoom := 0.0
var back_mat: CanvasItemMaterial

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lab = LabArt.lab_of(self)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	far = Node2D.new()
	far.z_index = -3
	far.z_as_relative = false
	far.draw.connect(draw_far)
	add_child(far)
	far.material = m
	rock([Vector2(26400,1195), Vector2(30000,1240), Vector2(34000,1180), Vector2(38900,1215), Vector2(38900,2300), Vector2(39180,2350), Vector2(39200,2410), Vector2(38900,2500), Vector2(38900,3700), Vector2(39170,3750), Vector2(39190,3800), Vector2(38900,3880), Vector2(38900,5560),
		Vector2(38300,5560), Vector2(38300,5200), Vector2(38100,4900), Vector2(37600,4700), Vector2(37250,4680), Vector2(37200,5080), Vector2(37080,5090), Vector2(37000,4640), Vector2(36400,4560), Vector2(35900,4600), Vector2(35800,4900), Vector2(35690,4900), Vector2(35600,4560), Vector2(35000,4700), Vector2(34500,5000), Vector2(34300,5600), Vector2(34300,6500),
		Vector2(33400,6500), Vector2(33400,5060), Vector2(34100,5060), Vector2(34150,4700), Vector2(34000,4380), Vector2(33640,4340), Vector2(33530,4700), Vector2(33400,4700), Vector2(33350,4000), Vector2(33100,3500), Vector2(32500,3200), Vector2(32000,3150), Vector2(31850,4150), Vector2(31740,4160), Vector2(31600,3140), Vector2(31500,3800),
		Vector2(30780,3800), Vector2(30780,3680), Vector2(31300,3640), Vector2(31340,3200), Vector2(30900,3020), Vector2(30200,3010), Vector2(29880,3220), Vector2(29900,3640), Vector2(30420,3680), Vector2(30420,3800), Vector2(29700,3800), Vector2(29600,3100), Vector2(29000,3080), Vector2(28700,4200), Vector2(28590,4210), Vector2(28450,3200), Vector2(28000,3400), Vector2(27750,4000), Vector2(27600,4480),
		Vector2(27600,4700), Vector2(27300,4700), Vector2(27000,4600), Vector2(26400,4560)])
	rock([Vector2(25400,5100), Vector2(26200,5130), Vector2(26900,5060), Vector2(27300,5000), Vector2(27600,5000), Vector2(27700,5500), Vector2(27640,6200), Vector2(27700,6900), Vector2(28050,7120), Vector2(28700,7180), Vector2(29150,7150), Vector2(29330,6150), Vector2(29430,6150), Vector2(29600,7160), Vector2(30100,7200), Vector2(30300,7200), Vector2(30340,5600), Vector2(30430,5560), Vector2(30440,5240), Vector2(30720,5240), Vector2(30760,5560), Vector2(30840,7200),
		Vector2(31500,7240), Vector2(32000,7160), Vector2(32180,6050), Vector2(32290,6050), Vector2(32420,7180), Vector2(33000,7150), Vector2(33200,6900), Vector2(33400,6880), Vector2(34300,6880), Vector2(34500,7050), Vector2(35100,7200), Vector2(35400,7180), Vector2(35560,6350), Vector2(35670,6350), Vector2(35800,7200), Vector2(36700,7260), Vector2(36900,6700), Vector2(37020,6690), Vector2(37200,7230), Vector2(37900,7100), Vector2(38200,6700), Vector2(38300,6080), Vector2(38900,6080), Vector2(38900,8200), Vector2(25400,8200)])
	rock([Vector2(40300,1215), Vector2(41500,1400), Vector2(43500,1900), Vector2(43500,8200), Vector2(38900,8200), Vector2(38900,6500), Vector2(39500,6620), Vector2(40300,6450), Vector2(40300,4300), Vector2(40030,4260), Vector2(40010,4210), Vector2(40300,4120), Vector2(40300,3060), Vector2(40020,3010), Vector2(40000,2960), Vector2(40300,2880)])
	first = gate(Rect2(27430, 4690, 50, 320), true, Vector2(27396, 4780), 1.3)
	second = gate(Rect2(33500, 6490, 60, 400), true, Vector2.ZERO, 0.0)
	song_door = gate(SONG_DOOR, false, Vector2.ZERO, 0.0)
	weed_body = LabArt.solid(self, [WEED])
	for q: Array in [[4700.0, 0], [3380.0, 1], [1800.0, 0]]:
		var g := gate(Rect2(39340, q[0], 520, 56), false, Vector2(39110 if q[1] == 0 else 40090, float(q[0]) + 118.0), 1.0)
		climbs.append(g)
		var frames: Array[Rect2] = [Rect2(38890, q[0] - 14.0, 450, 84), Rect2(39860, q[0] - 14.0, 450, 84)]
		LabArt.decks(self, frames, 0.6)
		LabArt.solid(self, frames)
	eyes = [Eye.new(Vector2(27960, 7000), 1.4), Eye.new(Vector2(30600, 3070), 1.4), Eye.new(Vector2(34070, 4600), 1.4)]
	slab_body = LabArt.solid(self, [SLAB])
	for q: Array in HORNS:
		var c := Caller.new()
		c.at = Vector2(q[0], q[1])
		c.way = q[2]
		horns.append(c)
	for q: Array in SHRIEKERS:
		var c := Caller.new()
		c.at = Vector2(q[0], q[1] - 78.0 * q[2])
		c.way = q[2]
		screamers.append(c)
	plant()
	plain = Node2D.new()

	plain.z_index = 2
	plain.z_as_relative = false
	plain.draw.connect(draw_plain)
	add_child(plain)
	glow = Node2D.new()
	glow.z_index = 4
	glow.z_as_relative = false
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	warden = Warden.new()
	add_child(warden)
	sub = SeaSub.new()
	sub.position = Vector2(Mooring.BERTH.get_center().x, Mooring.HANGS)
	add_child(sub)
	sub.add_to_group("sea_sub")
	warden.sub = sub
	sub.warden = warden
	warden.road = self
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	cover = ColorRect.new()
	cover.color = Color(0, 0.01, 0.02, 0)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)

## What grows on the floors and hangs from the roofs of the two halls.
func plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var lit := -9999.0
	for r in get_children(): if r is SeaRock:
		var o: PackedVector2Array = (r as SeaRock).outline
		var turn := -1.0 if Geometry2D.is_polygon_clockwise(o) else 1.0
		for i in o.size():
			var a := o[i]
			var b := o[(i + 1) % o.size()]
			var out := (b - a).normalized().orthogonal() * turn
			if absf(out.y) < 0.8 or minf(a.y, b.y) < 2900.0 or maxf(a.y, b.y) > 7400.0: continue
			var up := 1 if out.y < 0.0 else -1
			var s := rng.randf_range(20.0, 90.0)
			while s < a.distance_to(b) - 16.0:
				var p := a.lerp(b, s / a.distance_to(b))
				s += rng.randf_range(80.0, 230.0) if up > 0 else rng.randf_range(130.0, 420.0)
				if p.x < 25950.0 or eyes.any(func(e: Eye) -> bool: return e.at.distance_to(p) < 110.0) or screamers.any(func(c: Caller) -> bool: return c.at.distance_to(p) < 130.0): continue
				var u := rng.randf()
				var kind := BULB
				if up > 0: kind = SMOKER if u < 0.08 else (WORMS if u < 0.27 else (SPONGE if u < 0.42 else (LILY if u < 0.57 else (CORAL_A if u < 0.68 else (CORAL_B if u < 0.78 else BULB)))))
				grown.append([kind, p + Vector2(0, 4.0 * up), rng.randf_range(1.4, 2.8), up])
				if kind == SMOKER and smoke.size() < 9: smoke.append(smoking(p - Vector2(0, 160)))
				if kind == BULB and absf(p.x - lit) > 420.0 and blooms.size() < 26:
					lit = p.x
					var l := TimeOfDay.glow_light(Color(0.4, 0.9, 0.95), 460.0)
					l.position = p - Vector2(0, 90.0 * up)
					add_child(l)
					blooms.append(l)
	for q: Array in [[Vector2(39020, 3700), 1], [Vector2(39060, 2310), 1], [Vector2(40160, 4140), 1], [Vector2(40160, 2900), 1], [Vector2(39300, 6570), 1], [Vector2(39900, 6540), 1]]:
		grown.append([BULB, q[0] + Vector2(0, 20), 2.4, 1])
		var l := TimeOfDay.glow_light(Color(0.4, 0.9, 0.95), 460.0)
		l.position = q[0] - Vector2(0, 90)
		add_child(l)
		blooms.append(l)

func smoking(p: Vector2) -> CPUParticles2D:
	var c := CPUParticles2D.new()
	c.position = p
	c.z_index = 1
	c.z_as_relative = false
	c.amount = 26
	c.lifetime = 5.0
	c.preprocess = 5.0
	c.direction = Vector2(0, -1)
	c.spread = 9.0
	c.gravity = Vector2(6, -14)
	c.initial_velocity_min = 40.0
	c.initial_velocity_max = 80.0
	c.scale_amount_min = 12.0
	c.scale_amount_max = 34.0
	var g := Gradient.new()
	g.set_color(0, Color(0.5, 0.36, 0.3, 0.55))
	g.set_color(1, Color(0.1, 0.12, 0.16, 0.0))
	c.color_ramp = g
	c.emitting = false
	add_child(c)
	return c

func rock(pts: Array) -> void:
	var r := SeaRock.new()
	r.ground = true
	r.moss = Color8(34, 74, 74)
	r.z_index = 2
	r.z_as_relative = false
	r.outline = PackedVector2Array(pts)
	add_child(r)

func gate(r: Rect2, across: bool, eye: Vector2, need: float) -> Gate:
	var g := Gate.new()
	g.r = r
	g.across = across
	if need > 0.0: g.eye = Eye.new(eye, need)
	g.body = LabArt.solid(self, [r])
	return g

func set_open(g: Gate, on: bool) -> void:
	if g.open == on: return
	g.open = on
	(g.body.get_child(0) as CollisionShape2D).set_deferred("disabled", on)
	if on: Sfx.play_part(self, "activate", -11.0)
	else: Sfx.play(self, Sfx.knock(), -8.0)

func gates() -> Array[Gate]:
	var out: Array[Gate] = [first, second]
	return out + climbs

func once(key: String, line: String, cut := false) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line, cut)

func after(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(what)

# ---------------------------------------------------------------- what the warden asks
func hidden(p: Vector2) -> bool: return NICHES.any(func(r: Rect2) -> bool: return r.has_point(p))
func view_point() -> Vector2: return sub.global_position
func humming() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if stage == 1 and not second.open: for e in eyes: if e.lit: out.append(e.at)
	return out

## What is calling louder than anything: the horns, then whatever has been woken.
func calling() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for c in horns: if c.left > 0.0 and reach(c.at): out.append(c.at)
	for c in screamers: if c.left > 0.0 and reach(c.at): out.append(c.at)
	return out

func callers() -> Array[Caller]:
	var out := horns.duplicate()
	out.append_array(screamers)
	return out

func reach(p: Vector2) -> bool: return warden.bounds.grow(700.0).has_point(p)

func by_slab(p: Vector2) -> bool: return stage == 2 and slab < 3 and SLAB.grow(320.0).has_point(p)

## The keeper's skull has gone into stone there. A horn it hits is quiet again.
func rammed(p: Vector2) -> void: for c in horns: if c.at.distance_to(p) < 420.0: c.left = 0.0

## It has worn itself out raging.
func calmed() -> void: if stage == 2: warden.become([Warden.LISTENING, Warden.CALLING, Warden.WATCHING][mini(slab, 2)])

func sings(p: Vector2, far: float) -> bool: return get_tree().get_nodes_in_group("buoys").any(func(b: Node2D) -> bool: return b.global_position.distance_to(p) < far)

## The horns, the pink things, the stone ear and the ink weed: what each of the boat's voices does.
func callers_step(delta: float) -> void:
	for c in horns:
		c.rest -= delta
		if c.left > 0.0:
			c.left -= delta
			if c.rest <= 0.0:
				c.rest = 3.0
				Sfx.play(self, TritusSfx.sound("gong"), -7.0)
		elif c.rest < -3.0 and sings(c.at, HEAR):
			c.left = 13.0
			c.rest = 0.0
			once("horn", "That horn picks the song up! Everything down here must hear that. It will.")
	for c in screamers:
		c.left = maxf(c.left - delta, 0.0)
		c.rest -= delta
		if c.rest < 0.0 and sub.noise > 300.0 and sub.velocity.length() > 60.0 and sub.global_position.distance_to(c.at) < 430.0:
			c.left = 4.0
			c.rest = 7.0
			Sfx.play(self, TritusSfx.sound("squeal"), -11.0)
			once("squeal", "They scream when I go by fast! Creep past those.")
	song_left = maxf(song_left - delta, 0.0)
	if sings(EAR, HEAR):
		song_left = 15.0
		if not song_door.open:
			Sfx.play(self, Sfx.alien(), -9.0)
			once("ear", "The ear heard it. The roof's opening, for as long as it remembers the song.")
	if song_left > 0.0 or not SONG_DOOR.grow(110.0).has_point(sub.global_position): set_open(song_door, song_left > 0.0 or sub.global_position.y < SONG_DOOR.position.y and sub.global_position.x > 29800.0 and sub.global_position.x < 31400.0)
	if weed < 1.0:
		var mid := WEED.get_center()
		if sub.burns(Vector2(WEED.position.x - 4.0, clampf(sub.global_position.y, WEED.position.y + 40.0, WEED.end.y - 40.0)), 0.5, 800.0):
			weed = minf(weed + delta / 2.2, 1.0)
			if weed >= 1.0:
				(weed_body.get_child(0) as CollisionShape2D).set_deferred("disabled", true)
				Sfx.play_part(self, "sand", 2.0, 0.9, 2.0, 0.9)
				once("weed", "It can't take the heat. We're through.")
		elif sub.global_position.distance_to(mid) < 620.0: once("weedy", "Some kind of black weed, grown right across. The lamp might burn it off.")

## The nearest shut gate over y in the throat (its underside), or far up out of the way.
func ceiling_for(y: float) -> float:
	var top := -99999.0
	for g in climbs: if not g.open and not g.broken and g.r.end.y < y: top = maxf(top, g.r.end.y)
	return top

## The warden beating on that gate.
func pound(delta: float) -> void:
	for g in climbs: if not g.open and not g.broken and is_equal_approx(g.r.end.y, ceiling_for(warden.mouth().y)):
		var was := g.hits
		g.hits += delta
		if int(was / 0.3) != int(g.hits / 0.3):
			sub.shake = maxf(sub.shake, 0.4)
			Sfx.play(self, Sfx.knock(), -5.0)
		if g.hits > 0.75:
			g.broken = true
			warden.burst_out()
			(g.body.get_child(0) as CollisionShape2D).set_deferred("disabled", true)
			Sfx.play(self, Sfx.boom(), -12.0)
			Puff.burst(self, g.r.get_center(), g.r.size / 2.0, 40, Color8(120, 140, 146), 1.4, Vector2(60, 320), 180.0, 200.0, Vector2(4, 12), 0.9)

## The boat has been hit: is that the end of it?
func check() -> void:
	if sub.hull <= 0 and not lost: lose()

func lose() -> void:
	lost = true
	sub.held = true
	sub.velocity = Vector2.ZERO
	Sfx.play(self, Sfx.boom(), -8.0)
	var t := create_tween()
	t.tween_property(cover, "color:a", 1.0, 0.7)
	t.tween_interval(0.5)
	t.tween_callback(begin_stage.bind(stage))
	t.tween_property(cover, "color:a", 0.0, 0.8)
	MiningState.say(self, ["The hull's gone. Again, from the last gate.", "It hears everything. Slower. Quieter.", "Too close. Let the buoys do the shouting.", "Not again. Not this near the top."][stage], true)

# ---------------------------------------------------------------- the way through
## The cadet climbs in at the berth.
func launch() -> void:
	sub.board(ocean.player)
	stage = 0
	sub.mend()
	ocean.title("THE BUILDERS' BOAT")
	Sfx.play_part(self, "start_chime", -5.0)
	MiningState.say(self, "Lamp works. Hold it and it burns. Buoys sing when I let them go. And if I creep, she doesn't make a sound.", true)

## Puts the boat at the start of stage s, with that stage as it was.
func begin_stage(s: int) -> void:
	stage = s
	lost = false
	for b in get_tree().get_nodes_in_group("buoys"): b.queue_free()
	warden.sleep()
	sub.mend()
	sub.global_position = STARTS[s]
	sub.player.global_position = sub.global_position + Vector2(0, 25)
	if home_zoom == 0.0: home_zoom = sub.player.base_zoom
	sub.player.base_zoom = home_zoom * [1.0, 0.7, 0.7, 0.66][s]
	if s == 1: for e in eyes:                              # (those that are lit stay lit)
		e.left = LAMP_FOR
		if not e.lit: e.got = 0.0
	for c: Caller in callers(): c.left = 0.0
	if s >= 1: set_open(first, s == 1)
	if s == 3:
		for g in climbs:
			g.broken = false
			g.hits = 0.0
			g.eye.got = 0.0
			g.eye.lit = false
			set_open(g, false)
		if slab_body: break_slab(false)
	if sub.player.camera: sub.player.camera.reset_smoothing()

## Started from here (a playtest jump): everything fitted, at the start of whichever stage that is.
func jump_in() -> void:
	for k: String in works.parts:
		works.parts[k] = 2
		sub.fitted[k] = 1.0
	moor.low = 1.0
	moor.open_hatch()
	var s := 0
	for i in 4: if ocean.player.global_position.x >= FROM_X[i]: s = i
	sub.board(ocean.player)
	begin_stage(s)

func _physics_process(delta: float) -> void:
	if ocean == null:
		ocean = lab.ocean
		return
	if works == null:
		works = get_node("../DrownedWorks") as DrownedWorks
		moor = get_node("../Mooring") as Mooring
		exit = get_node("../TritusExit") as TritusExit
	var pl := ocean.player
	if pl == null or done: return
	if not sub.piloted:
		if stage >= 0:                                        # taken out of the boat by a playtest jump
			stage = -1
			warden.sleep()
			if pl.camera: pl.camera.offset = Vector2.ZERO
			if home_zoom > 0.0: pl.base_zoom = home_zoom
			home_zoom = 0.0
		if pl.can_move and pl.visible and pl.global_position.y > 3700.0 and pl.global_position.x > 25330.0 and pl.global_position.y < 7300.0: jump_in()
		return
	if lost: return
	clock += delta
	if home_zoom == 0.0: home_zoom = pl.base_zoom
	pl.base_zoom = move_toward(pl.base_zoom, home_zoom * (0.58 if free else [1.0, 0.7, 0.7, 0.66][maxi(stage, 0)]), delta * (0.5 if clock < 3.0 else 0.25))       # the bigger the place, the more of it in sight
	if stage in [1, 2]: callers_step(delta)
	var p := sub.global_position
	if p.x < 25830.0 and p.y < Mooring.FLOATS: sub.global_position.y = Mooring.FLOATS
	for g in gates():
		g.gap = move_toward(g.gap, 1.0 if g.open or g.broken else 0.0, delta * 1.8)
		if g.eye and not g.open and not g.broken and shine(g.eye, delta):
			set_open(g, true)
	match stage:
		0:
			if p.x > 26300.0: once("tut", "That gate's got an eye. The burning light, on that, and hold it there.")
			if p.x > 26900.0 and not told.has("omen"):
				told["omen"] = true
				Sfx.play(self, TritusSfx.sound("warden"), -10.0)
				sub.shake = 0.8
				after(3.2, func() -> void: MiningState.say(self, "...That wasn't her. That was something a lot bigger."))
			if p.x > FROM_X[1]:
				stage = 1
				set_open(first, false)
				warden.hunt(Vector2(30000, 5400), HOLLOW)
				sub.mend()
				after(1.5, func() -> void: MiningState.say(self, "This place is enormous. Three eyes to light. And something in here with me.", true))
		1: hollow_step(p, delta)
		2:
			if warden.state == Warden.ASLEEP and p.x > 34500.0:
				warden.hunt(Vector2(37200, 5700), SLAB_HALL, [Warden.LISTENING, Warden.CALLING, Warden.RAGING][mini(slab, 2)])
				after(1.0, func() -> void: MiningState.say(self, "No gate. Just that slab, and I'm not breaking it. ...But it could. There's a horn right over it.", true))
			slab_step(p)
		3: throat_step(p, delta)
	if stage == 3 and free: open_water(p)

## Light held on an eye. True when it has had enough.
func shine(e: Eye, delta: float) -> bool:
	if e.lit: return false
	var was := e.got
	e.got = minf(e.got + delta / e.need, 1.0) if sub.burns(e.at, 0.07, 950.0) else maxf(e.got - delta * 0.25, 0.0)
	if int(was * 5.0) < int(e.got * 5.0): Sfx.play(self, TritusSfx.sound("tick"), -8.0)
	if e.got < 1.0: return false
	e.lit = true
	e.left = LAMP_FOR
	return true

func hollow_step(p: Vector2, delta: float) -> void:
	if warden.state == Warden.ASLEEP and p.x > FROM_X[1]: warden.hunt(Vector2(30000, 5400), HOLLOW, mini(woke, 2))
	if not second.open:
		for i in eyes.size():
			var e := eyes[i]
			if shine(e, delta): Sfx.play(self, TritusSfx.sound("bell%d" % i), -4.0)
			if not e.lit: continue
			e.left -= delta
			if warden.mouth().distance_to(e.at) < 620.0 and warden.state in [Warden.SEEK, Warden.DRIFT]: e.left -= delta * 7.0     # it smothers it
			if e.left <= 0.0:
				e.lit = false
				e.got = 0.0
				Sfx.play(self, TritusSfx.sound("wrong"), -12.0)
				once("out", "They hum when they're lit, and it goes for the hum. I'll have to give it something louder.")
		var lit := eyes.filter(func(e: Eye) -> bool: return e.lit).size()
		if lit > woke and lit < 3 and warden.state in [Warden.DRIFT, Warden.SEEK, Warden.RECOVER]:      # every one lit wakes something else in it
			woke = lit
			warden.become(lit)
		if lit == 3:
			woke = 3
			set_open(second, true)
			Sfx.play(self, Sfx.alien(), -6.0)
			if warden.state == Warden.GRAB: sub.held = false
			warden.become(Warden.RAGING)
			MiningState.say(self, "All three! The gate's opening, down in the east! And it is NOT happy about it!", true)
	if p.x > FROM_X[2] and p.y > 6300.0:
		stage = 2
		set_open(second, false)
		warden.sleep()
		sub.mend()
		after(1.0, func() -> void: MiningState.say(self, "Shut behind me. It'll have its own way round.", true))

func slab_step(p: Vector2) -> void:
	slab_shake = maxf(slab_shake - get_physics_process_delta_time() * 1.4, 0.0)
	if warden.state != Warden.LUNGE: counted = false
	elif slab < 3 and not counted and SLAB.grow(320.0).has_point(warden.mouth()):
		counted = true
		slab += 1
		slab_shake = 1.0
		sub.shake = 0.9
		Sfx.play(self, Sfx.boom(), -10.0)
		for c in horns: if by_slab(c.at): c.left = 0.0
		var hit := slab
		after(2.6, func() -> void: if stage == 2 and slab == hit and slab < 3 and warden.state != Warden.ASLEEP: warden.become([Warden.LISTENING, Warden.CALLING, Warden.RAGING][slab]))
		Puff.burst(self, Vector2(SLAB.position.x, warden.mouth().y), Vector2(20, 90), 40, Color8(120, 128, 140), 1.6, Vector2(60, 300), 180.0, 220.0, Vector2(4, 12), 0.9)
		if slab == 1: once("crack", "It cracked it! Again. Get it to do that again.", true)
		if slab == 3: break_slab(true)
	if p.x > FROM_X[3]:
		stage = 3
		warden.sleep()
		sub.mend()
		after(1.0, func() -> void: MiningState.say(self, "Too small for it to follow. And that... that's a way up. A long one.", true))

func break_slab(loud: bool) -> void:
	slab = 3
	if slab_body: slab_body.queue_free()
	slab_body = null
	if not loud: return
	Sfx.play(self, Sfx.boom(), -4.0)
	Sfx.play_part(self, "sand", 4.0, 0.8, 0.0, 0.6)
	Puff.burst(self, SLAB.get_center(), SLAB.size / 2.0, 90, Color8(120, 128, 140), 2.0, Vector2(80, 460), 180.0, 240.0, Vector2(6, 18), 0.9)
	MiningState.say(self, "It's through! Now get it away from there, and go!", true)

func throat_step(p: Vector2, _delta: float) -> void:
	if free: return
	if warden.state == Warden.ASLEEP and p.x > 38900.0 and p.y < 5420.0:
		warden.climb(Vector2(CHIMNEY.get_center().x, p.y + 1150.0))
		warden.speed_up = 290.0
		sub.shake = 1.0
		MiningState.say(self, "It's under me! Up, up, UP!", true)
	for g in climbs: if g.open and not g.broken and p.y < g.r.position.y - 110.0:
		set_open(g, false)
		once("shut", "They shut behind me. That'll hold it. For a moment.")
	if p.y < CHIMNEY.position.y + 60.0:
		free = true
		warden.to(Warden.GONE)
		warden.cry("deep_roar", -4.0, 5, 0.6, 0.0, 0.8)
		after(5.0, warden.sleep)
		MiningState.say(self, "It's stopped. It's... it's going back down. It won't come up into the light.", true)

func open_water(p: Vector2) -> void:
	sub.global_position.x = clampf(p.x, 37600.0, 41800.0)
	if p.y < 700.0: once("sun", "Sunlight. I'd forgotten what colour water is.")
	if p.y < 26.0:
		sub.global_position.y = 26.0
		done = true
		sub.player.base_zoom = home_zoom
		exit.surfaced(sub)

func _process(delta: float) -> void:
	if ocean == null or ocean.player == null: return
	var p := ocean.player.global_position
	visible = p.x > 23800.0 and p.y > 2700.0 or p.x > 36500.0
	if not visible: return
	if not sub.piloted: clock += delta
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		for i in blooms.size():
			blooms[i].enabled = blooms[i].position.distance_to(p) < 1350.0
			blooms[i].energy = 0.62 + 0.14 * sin(clock * 0.9 + i * 1.7)
		for c in smoke: c.emitting = c.position.distance_to(p) < 1700.0
		if p.y > 700.0: for n: Node2D in [glow, plain]: n.queue_redraw()
	if p.y > 700.0: far.queue_redraw()

# ---------------------------------------------------------------- how it looks
## What of the world is in the picture.
func in_view() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	if cam == null: return Rect2(view_point() - Vector2(600, 400), Vector2(1200, 800))
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size / 2.0, size).grow(8.0)

## What stands far off behind it all: the water in bands, clouds of light in it, the builders' city, pillars of rock. In
## the throat, its own dressed wall.
func draw_far() -> void:
	var v := in_view()
	var c := v.get_center()
	if v.end.y < 1200.0 or c.x < 25900.0: return
	if v.end.x > CHIMNEY.position.x and v.position.x < CHIMNEY.end.x:
		var y := CHIMNEY.position.y
		while y < 6620.0:
			if y < v.end.y and y + 1280.0 > v.position.y: far.draw_texture_rect(SHAFT, Rect2(CHIMNEY.position.x, y, 1400, 1280), false, Color(0.62, 0.7, 0.78).lerp(Color(1.7, 1.75, 1.6), pow(clampf(1.0 - (y - 1215.0) / 4200.0, 0.0, 1.0), 2.0)))
			y += 1280.0
	var hall := v.intersection(Rect2(25900, 3560.0 if c.x < 27700.0 else 2950.0, 13000, 4500))
	if not hall.has_area(): return
	var deep := clampf((c.y - 3400.0) / 3600.0, 0.0, 1.0)
	for k in 16:
		var f := k / 15.0
		var y0 := snappedf(hall.position.y + hall.size.y * k / 16.0, 2.0)
		far.draw_rect(Rect2(hall.position.x, y0, hall.size.x, hall.size.y / 16.0 + 4.0), Color(0.03, 0.125, 0.19).lerp(Color(0.012, 0.05, 0.1), clampf(f * 0.7 + deep * 0.4, 0.0, 1.0)))
	for q: Array in [[28600.0, 6700.0, 1500.0, Color(0.5, 0.15, 0.5, 0.2)], [30700.0, 4300.0, 2100.0, Color(0.1, 0.55, 0.65, 0.26)], [32600.0, 6500.0, 1800.0, Color(0.12, 0.35, 0.75, 0.26)], [36400.0, 6300.0, 2000.0, Color(0.6, 0.2, 0.2, 0.2)], [35200.0, 5200.0, 1500.0, Color(0.1, 0.5, 0.6, 0.22)]]:
		var at := c + (Vector2(q[0], q[1]) - c) * 0.4
		var r := Rect2(at - Vector2(q[2], q[2] * 0.6) / 2.0, Vector2(q[2], q[2] * 0.6))
		if r.intersects(hall): far.draw_texture_rect(LabArt.HALO, r, false, q[3])
	layer_of(CITY, c, 0.3, 7250.0, 4.0, hall, false, Color(1.05, 1.05, 1.1))
	layer_of(COLUMNS, c, 0.55, 5200.0, 4.0, hall, true, Color(0.95, 1.0, 1.05))

## A picture repeated across what is in view, sliding by `k` of the way we do; its foot at y (seen from y), or repeated up
## and down as well.
func layer_of(tex: Texture2D, c: Vector2, k: float, y: float, sc: float, clip: Rect2, both: bool, tint: Color) -> void:
	var s := tex.get_size() * sc
	var x := floorf((clip.position.x - c.x * (1.0 - k)) / s.x) * s.x + c.x * (1.0 - k)
	var foot := c.y + (y - c.y) * k
	var top := foot - s.y
	if both: top = floorf((clip.position.y - foot) / s.y) * s.y + foot
	while x < clip.end.x:
		var yy := top
		while yy < clip.end.y:
			var r := Rect2(x, yy, s.x, s.y).intersection(clip)
			if r.has_area(): far.draw_texture_rect_region(tex, r, Rect2((r.position - Vector2(x, yy)) / sc, r.size / sc), tint)
			if not both: break
			yy += s.y
		x += s.x

func prop(n: Node2D, kind: int, foot: Vector2, sc: float, up: int, tint := Color.WHITE, flip := 1.0) -> void:
	n.draw_set_transform(foot.snapped(Vector2(2, 2)), 0.0, Vector2(sc * flip, sc * up))
	n.draw_texture_rect_region(PROPS, Rect2(-32, -96, 64, 96), Rect2(kind * 64, 0, 64, 96), tint)
	n.draw_set_transform(Vector2.ZERO)

func draw_plain() -> void:
	var v := view_point()
	var seen := in_view().grow(150.0)
	for q: Array in BONES:
		if not seen.grow(900.0).has_point(Vector2(q[0], q[1])): continue
		plain.draw_set_transform(Vector2(q[0] + (520.0 if q[3] < 0.0 else 0.0) * q[2] * 0.5, q[1] + 8.0), 0.0, Vector2(q[2] * q[3], q[2]))
		plain.draw_texture(SKELETON, Vector2(0, -110), Color(0.9, 0.95, 1.0))
	plain.draw_set_transform(Vector2.ZERO)
	for q: Array in grown:
		if q[0] == BULB or not seen.has_point(q[1]): continue
		if q[0] in [CORAL_A, CORAL_B]:
			var tex: Texture2D = FAN if q[0] == CORAL_A else STAG
			plain.draw_texture_rect(tex, Rect2((q[1] - Vector2(tex.get_width() * 0.5, tex.get_height()) * q[2]).snapped(Vector2(2, 2)), tex.get_size() * q[2]), false, Color(0.8, 0.85, 1.0))
		else: prop(plain, q[0], q[1], q[2], q[3])
	for c in screamers: if seen.has_point(c.at): prop(plain, SHOUTING if c.left > 0.0 else SHUT, c.at + Vector2(randf_range(-2, 2) if c.left > 0.0 else 0.0, 80.0 * c.way), 1.9, int(c.way))
	for c in horns: if seen.has_point(c.at): prop(plain, HORN, c.at + Vector2(0, 144), 3.0, 1, Color.WHITE, c.way)
	if seen.has_point(EAR): prop(plain, STONE_EAR, EAR + Vector2(0, 96), 2.0, 1)
	if weed < 1.0 and seen.has_point(WEED.get_center()): for k in 6:
		var x := WEED.position.x + 12.0 + (k % 3) * 40.0
		prop(plain, INK, Vector2(x + sin(clock * 0.9 + k) * 6.0, (WEED.end.y if k < 3 else WEED.position.y) + (6.0 if k < 3 else -6.0)), 2.3 * (1.0 - 0.8 * weed), 1 if k < 3 else -1, Color.WHITE.lerp(Color(1.0, 0.5, 0.2), minf(weed * 2.0, 1.0)))
	var cam_far := seen
	for g in gates():
		if g.broken or not cam_far.grow(300.0).has_point(g.r.get_center()): continue
		for near: bool in [true, false]:
			var h: Rect2
			if g.across:
				var l := roundf(g.r.size.y / 2.0 * (1.0 - g.gap * 0.94) / 2.0) * 2.0
				h = Rect2(g.r.position.x, g.r.position.y if near else g.r.end.y - l, g.r.size.x, l)
			else:
				var l := roundf(g.r.size.x / 2.0 * (1.0 - g.gap * 0.94) / 2.0) * 2.0
				h = Rect2(g.r.position.x if near else g.r.end.x - l, g.r.position.y, l, g.r.size.y)
			plain.draw_rect(h, LabArt.EDGE)
			if h.size.x < 8.0 or h.size.y < 8.0: continue
			plain.draw_rect(h.grow(-3.0), LabArt.shade_of(LabArt.HULL, 0.8))
			plain.draw_rect(Rect2(h.position + Vector2(3, 3), Vector2(h.size.x - 6.0, 4)), LabArt.PALE)
			var n := int((h.size.y if g.across else h.size.x) / 26.0)
			for k in n: plain.draw_rect(Rect2(h.position + (Vector2(8, 14 + k * 26) if g.across else Vector2(14 + k * 26, 8)), Vector2(h.size.x - 16.0, 4) if g.across else Vector2(4, h.size.y - 16.0)), LabArt.SHADE)
	var brackets: Array[Eye] = eyes.duplicate()
	for g in gates(): if g.eye: brackets.append(g.eye)
	for e in brackets:
		if e.at.distance_to(v) > 1500.0: continue
		plain.draw_rect(Rect2(e.at - Vector2(30, 30), Vector2(60, 60)), LabArt.EDGE)
		plain.draw_rect(Rect2(e.at - Vector2(26, 26), Vector2(52, 52)), LabArt.shade_of(LabArt.HULL, 0.8))
		plain.draw_rect(Rect2(e.at - Vector2(26, 26), Vector2(52, 4)), LabArt.PALE)
		plain.draw_rect(Rect2(e.at - Vector2(20, 20), Vector2(40, 40)), Color8(14, 20, 30))
	if slab < 3 and v.x > 36400.0 and v.x < 39600.0:                 # the slab: dressed stone, carved, and cracking
		var o := Vector2(roundf(sin(clock * 60.0) * slab_shake * 3.0) * 2.0, 0)
		var r := Rect2(SLAB.position + o, SLAB.size)
		plain.draw_rect(r, Color8(28, 28, 38))
		for k in 5:
			var b := Rect2(r.position + Vector2(4, 4 + k * 104), Vector2(122, 98))
			plain.draw_rect(b, Color8(112, 118, 130))
			plain.draw_rect(Rect2(b.position, Vector2(b.size.x, 6)), Color8(158, 164, 172))
			plain.draw_rect(Rect2(b.position + Vector2(0, b.size.y - 10.0), Vector2(b.size.x, 10)), Color8(78, 82, 98))
			for j in 5: plain.draw_rect(Rect2(b.position + Vector2(18 + j * 20, 34 + (j * k) % 3 * 8), Vector2(8, 26)), Color8(74, 78, 92))
		for k in slab * 7:
			var q := r.position + Vector2(fposmod(k * 47.0, 100.0), 140.0 + fposmod(k * 83.0, 240.0))
			for j in 7: plain.draw_rect(Rect2((q + Vector2(j * 8.0, sin(k * 2.0 + j * 1.3) * 14.0)).snapped(Vector2(4, 4)), Vector2(8, 6)), Color8(18, 18, 26))

func draw_glow() -> void:
	var v := view_point()
	var seen := in_view().grow(200.0)
	for i in grown.size():
		var q: Array = grown[i]
		if not seen.has_point(q[1]): continue
		var foot: Vector2 = q[1]
		match int(q[0]):
			SMOKER: glow.draw_texture_rect(LabArt.HALO, Rect2(foot - Vector2(90, 96.0 * q[2] - 10.0) , Vector2(180, 150)), false, Color(1.0, 0.5, 0.2, 0.42 + 0.1 * sin(clock * 5.0 + i)))
			LILY: glow.draw_texture_rect(LabArt.HALO, Rect2(foot - Vector2(80, 150), Vector2(160, 150)), false, Color(1.0, 0.6, 0.35, 0.24))
			SPONGE: glow.draw_texture_rect(LabArt.HALO, Rect2(foot - Vector2(70, 150), Vector2(140, 160)), false, Color(0.4, 0.85, 1.0, 0.22 + 0.08 * sin(clock * 0.8 + i)))
		if q[0] != BULB: continue
		for k in 3:
			var size: Vector2 = BULBS.get_size() * q[2] * float([1.0, 0.75, 0.6][k])
			var at := Rect2(foot.x + [-26.0, 14.0, -58.0][k] , foot.y - (size.y if q[3] > 0 else 0.0), size.x, size.y * q[3])
			glow.draw_texture_rect(STALK, at, false, Color(0.5, 0.8, 0.9))
			glow.draw_texture_rect(BULBS, at, false, Color(1, 1, 1, 0.7 + 0.3 * sin(clock * 1.1 + i + k)))
	for c in screamers: if seen.has_point(c.at): glow.draw_texture_rect(LabArt.HALO, Rect2(c.at - Vector2(130, 110), Vector2(260, 220)), false, Color(1.0, 0.3, 0.65, 0.55 if c.left > 0.0 else 0.2 + 0.05 * sin(clock * 2.0 + c.at.x)))
	for c: Caller in callers(): if c.left > 0.0: for j in 2:           # its noise going out
		var u := fposmod(clock * 0.8 + j * 0.5, 1.0)
		for k in 36: glow.draw_rect(Rect2((c.at + Vector2.from_angle(TAU * k / 36.0) * (40.0 + 420.0 * u)).snapped(Vector2(4, 4)), Vector2(8, 8)), Color(Color(1.0, 0.8, 0.4) if c in horns else Color(1.0, 0.4, 0.7), 0.7 * (1.0 - u)))
	for c in horns: if seen.has_point(c.at): glow.draw_texture_rect(LabArt.HALO, Rect2(c.at - Vector2(130, 130), Vector2(260, 260)), false, Color(1.0, 0.75, 0.35, 0.6 if c.left > 0.0 else 0.22 + 0.06 * sin(clock * 1.6)))
	if seen.has_point(EAR):                                   # the ear, and its thread of light to the door it opens
		var on := song_left > 0.0
		glow.draw_texture_rect(LabArt.HALO, Rect2(EAR - Vector2(110, 110), Vector2(220, 220)), false, Color(1.0, 0.8, 0.45, 0.6 if on else 0.26 + 0.08 * sin(clock * 1.6)))
		for k in 14: glow.draw_rect(Rect2(EAR + Vector2(40.0 + k * 16.0, -76.0), Vector2(8, 4)), Color(1.0, 0.8, 0.45, 0.9 if on or int(clock * 8.0) % 14 == k else 0.25))
		if on: for k in 24: if k / 24.0 < song_left / 15.0: glow.draw_rect(Rect2((EAR + Vector2.from_angle(TAU * k / 24.0 - PI / 2.0) * 78.0).snapped(Vector2(2, 2)) - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.85, 0.5, 0.9))
	if weed > 0.0 and weed < 1.0: for k in 30: glow.draw_rect(Rect2((WEED.position + Vector2(fposmod(k * 47.0, WEED.size.x), fposmod(k * 71.0 - clock * 120.0, WEED.size.y))).snapped(Vector2(2, 2)), Vector2(6, 6)), Color(1.0, 0.6, 0.2, 0.8))
	life(seen)
	var all: Array[Eye] = eyes.duplicate()
	for g in climbs + [first]: all.append(g.eye)
	for e in all:
		if e.at.distance_to(v) > 1500.0: continue
		var c := LabArt.GLOW if e.lit else Color(1.0, 0.68, 0.3)
		var a := 1.0 if e.lit else 0.45 + 0.25 * sin(clock * 2.4) + 0.5 * e.got
		glow.draw_texture_rect(LabArt.HALO, Rect2(e.at - Vector2(110, 110), Vector2(220, 220)), false, Color(c, 0.5 * a))
		for y in range(-3, 4):                            # an eye, shut to a slit until it has had its light
			var w := roundf(sqrt(1.0 - pow(y / 3.6, 2.0)) * 4.0) * 4.0
			if absf(y) <= 1.0 + 3.0 * e.got or e.lit: glow.draw_rect(Rect2(e.at.x - w, e.at.y + y * 4.0 - 2.0, w * 2.0, 4), Color(c, a))
		glow.draw_rect(Rect2(e.at - Vector2(4, 8), Vector2(8, 16)), Color(0.04, 0.05, 0.08))
		if e.lit and e in eyes and not second.open:              # how long it has left, and its hum
			for k in 24: if k / 24.0 < e.left / LAMP_FOR: glow.draw_rect(Rect2((e.at + Vector2.from_angle(TAU * k / 24.0 - PI / 2.0) * 44.0).snapped(Vector2(2, 2)) - Vector2(3, 3), Vector2(6, 6)), Color(LabArt.GLOW, 0.9))
			var u := fposmod(clock * 0.6, 1.0)
			for k in 28: glow.draw_rect(Rect2((e.at + Vector2.from_angle(TAU * k / 28.0) * (50.0 + 160.0 * u)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(LabArt.GLOW, 0.4 * (1.0 - u)))
	if stage < 0: return
	if v.y > 1300.0: for k in 110:                          # what drifts down, always
		var q := Vector2(fposmod(k * 193.0 + sin(clock * 0.3 + k) * 18.0 - seen.position.x, seen.size.x), fposmod(k * 127.0 + clock * (9.0 + k % 7) - seen.position.y, seen.size.y)) + seen.position
		glow.draw_rect(Rect2(q.snapped(Vector2(2, 2)), Vector2(2, 2) * (1.0 + float(k % 5 == 0))), Color(0.65, 0.85, 0.9, 0.34))
	if stage == 3 and not free and v.y > 1500.0:                    # the light, a long way up
		glow.draw_texture_rect(LabArt.HALO, Rect2(CHIMNEY.get_center().x - 900.0, 500, 1800, 2300), false, Color(0.6, 0.9, 0.95, 0.5))
		for k in 4: Pix.poly(glow, PackedVector2Array([Vector2(39080.0 + k * 300.0, 1215), Vector2(39170.0 + k * 300.0, 1215), Vector2(39060.0 + k * 300.0 + 60.0 * sin(clock * 0.3 + k), 3600), Vector2(38940.0 + k * 300.0 + 60.0 * sin(clock * 0.3 + k), 3600)]), Color(0.6, 0.95, 1.0, 0.05 + 0.02 * sin(clock * 0.7 + k * 2.0)))

## The things that live down here and give their own light: long chains of bells going by, and shoals of small lamps that
## scatter from the boat. None of them does anything.
func life(seen: Rect2) -> void:
	var p := sub.global_position
	for i in 7:
		var home := Vector2([29200.0, 31200.0, 32700.0, 28300.0, 35300.0, 36900.0, 30000.0][i], [5200.0, 4600.0, 5500.0, 5900.0, 5900.0, 5600.0, 6500.0][i])
		var h := home + Vector2(sin(clock * 0.05 + i) * 420.0, sin(clock * 0.11 + i * 2.0) * 120.0)
		if not seen.grow(500.0).has_point(h): continue
		var c: Color = [Color(0.45, 0.9, 1.0), Color(0.9, 0.55, 1.0), Color(0.5, 1.0, 0.8)][i % 3]
		glow.draw_texture_rect(LabArt.HALO, Rect2(h - Vector2(70, 70), Vector2(140, 140)), false, Color(c, 0.35))
		var q := h
		var a := 2.6 + 0.4 * sin(clock * 0.2 + i)
		for k in 54:
			a += sin(clock * 0.5 + k * 0.17 + i) * 0.05
			q += Vector2.from_angle(a) * 11.0
			var on := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(clock * 2.0 - k * 0.35), 3.0)
			glow.draw_rect(Rect2(q.snapped(Vector2(2, 2)), Vector2(4, 4)), Color(c, on))
			if k % 3 == 0: for j in 4 + k % 5: glow.draw_rect(Rect2((q + Vector2(sin(clock + k + j * 0.6) * 3.0, 6.0 + j * 6.0)).snapped(Vector2(2, 2)), Vector2(2, 4)), Color(c, 0.4 * on))
	for i in 8:
		var home := Vector2([28600.0, 29900.0, 31500.0, 32800.0, 31000.0, 35000.0, 36300.0, 37500.0][i], [4700.0, 5000.0, 5300.0, 4500.0, 6300.0, 6100.0, 5300.0, 6300.0][i])
		if not seen.grow(400.0).has_point(home): continue
		for k in 18:
			var q := home + Vector2(sin(clock * 0.31 + k * 0.9 + i) * 210.0 + sin(k * 7.0) * 60.0, cos(clock * 0.43 + k * 1.3 + i) * 80.0 + cos(k * 5.0) * 40.0)
			var off := q - p
			q += off.normalized() * maxf(260.0 - off.length(), 0.0)
			var way := signf(cos(clock * 0.31 + k * 0.9 + i))
			glow.draw_rect(Rect2(q.snapped(Vector2(2, 2)), Vector2(10, 4)), Color(0.16, 0.34, 0.44))
			glow.draw_rect(Rect2((q + Vector2(8.0 if way > 0.0 else -2.0, 0)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.6, 1.0, 0.95, 0.6 + 0.4 * sin(clock * 3.0 + k)))
