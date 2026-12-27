class_name DeepLab extends Node2D
@warning_ignore_start("standalone_ternary")
## The dark half of the laboratory, far under the lower door: the shaft down (flooded), the lower ward, the lantern room
## (LanternRoom, a child of this node), the flooded ward (FloodedWard, also a child) and the last window. Almost no
## light, a low hum, and things that happen on their own. The names, the camera and the light of each room are in
## SeaLab.AREAS. Child of SeaLab; draws itself, in world px.

const ROOF := 2960.0
const FLOOR := 3320.0
const DEEP := 3530.0
const UNDER := 2984.0                                  # the underside of the ceiling
const DOOR_H := 132.0
const WATER_TOP := 2404.0
const FILM_X := 15045.0
const WARD := Rect2(15070, ROOF, 1220, 360)
const LANTERN := Rect2(16340, ROOF, 1220, 360)
const FLOODED := Rect2(17610, ROOF, 1490, 360)
const LAST := Rect2(19150, ROOF, 940, 360)
const WINDOWS := [
	[[15180, 15420], [15500, 15800], [15880, 16200], 3020, 3172],
	[[16400, 16690], [16790, 17020], [17120, 17260], [17360, 17510], 3006, 3112],
	[[17960, 18240], [18500, 18690], 3084, 3190],
	[[19236, 20010], 3000, 3278]]
const DOORS := [16315.0, 17585.0, 19125.0, 20120.0]
## The lamps: where, and how strong.
const LAMPS := [[15210.0, 0.5], [15520.0, 0.42], [15850.0, 0.46], [16180.0, 0.4], [16600.0, 0.26], [17440.0, 0.26], [18100.0, 0.2], [19230.0, 0.34]]
const SLEEPER_X := 15990.0
const TONE := 0.7
## What looks in at the last window: pairs of lights. Where (across, down in the window), how far apart.
const STARES := [[540.0, 120.0, 10.0], [250.0, 80.0, 6.0], [660.0, 190.0, 12.0], [410.0, 210.0, 8.0], [130.0, 160.0, 14.0], [600.0, 60.0, 6.0], [330.0, 130.0, 18.0], [720.0, 110.0, 8.0], [470.0, 150.0, 34.0]]

var clock := 0.0
var step := 0.0
var alive: Array[bool] = []                            # each lamp: still burning
var lights: Array[PointLight2D] = []
var doors: Array[LabDoor] = []
var lab: SeaLab
var lantern: LanternRoom
var ward: FloodedWard
var panes: Array[LabWindow] = []
var glow: Node2D
var ward_art: Node2D
var veil: Node2D                                       # the shaft's water, over the cadet
var stares: Node2D
var gone := false                                      # the sleeper has left its tank
var told := {}
var groan_in := 9.0
var stare := -1.0                                      # seconds since the first lights opened; -1 not yet
var stared := false
var lone := 0.0
var lone_at := 0
var film := 1.0                                        # what holds the flooded ward's water in its doorway
var drone: AudioStreamPlayer
var baking: Thread                                     # the sounds being made

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lab = get_parent() as SeaLab
	baking = TritusSfx.warm()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for a: Array in [[Rect2(14900, SeaLab.FLOOR, 120, FLOOR - SeaLab.FLOOR), 3000.0], [Rect2(WARD.position, Vector2(FLOODED.end.x - WARD.position.x, 330)), 250.0], [Rect2(LAST.position, Vector2(LAST.size.x, 330)), 900.0]]:
		var w := LabWindow.new()
		w.area = a[0]
		w.ground = a[1]
		w.towers = false
		add_child(w)
		panes.append(w)
	for i in 4: for k in (WINDOWS[i] as Array).size() - 2:
		var w: Array = WINDOWS[i]
		panes[2 if i == 3 else 1].holes.append(Rect2(w[k][0], w[w.size() - 2], w[k][1] - w[k][0], w[w.size() - 1] - w[w.size() - 2]))
	panes[1].passers = [[1500.0, 5.0, 150.0, "jelly", 0.5]]
	for how: Callable in [draw_shaft, draw_ward, draw_room.bind(1), draw_room.bind(2), draw_last, draw_walls]:
		var n := LabArt.piece(self, how)
		if how == draw_ward: ward_art = n
	stares = Node2D.new()
	stares.material = m
	stares.position = -LAST.position
	stares.draw.connect(draw_stares)
	panes[2].add_child(stares)
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	LabArt.decks(self, solids(), TONE)
	veil = Node2D.new()
	veil.z_index = 5
	veil.z_as_relative = false
	veil.material = m
	veil.draw.connect(draw_veil)
	add_child(veil)
	var body := StaticBody2D.new()
	body.collision_layer = 255
	var over := FLOOR - DOOR_H - ROOF
	var walls: Array[Rect2] = [Rect2(15020, ROOF - 20.0, 5140, 44)]
	for x: float in [16290.0, 17560.0, 19100.0, 20090.0]: walls.append(Rect2(x, ROOF, 50.0 if x < 20000.0 else 60.0, over))
	for r: Rect2 in walls + solids():
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		body.add_child(c)
	add_child(body)
	var pool := SwimWater.new()
	pool.size = Vector2(FILM_X - 14900.0, FLOOR - WATER_TOP)
	add_child(pool)
	pool.global_position = Vector2(14900, WATER_TOP)
	for q: Array in LAMPS:
		var l := TimeOfDay.glow_light(Color(0.6, 0.85, 0.92), 330.0)
		l.position = Vector2(q[0], UNDER + 60.0)
		add_child(l)
		lights.append(l)
		alive.append(true)
	for x: float in DOORS:
		var d := LabDoor.new()
		d.position = Vector2(x, FLOOR)
		d.width = 48.0 if x < 20000.0 else 54.0
		add_child(d)
		doors.append(d)
	for c in get_children():
		if c is LanternRoom: lantern = c
		if c is FloodedWard: ward = c
	if lantern:
		lantern.solved_now.connect(func() -> void:
			after(1.6, doors[1].open)
			gone = true
			ward_art.queue_redraw())
	if ward: ward.drained.connect(func() -> void: after(1.5, doors[2].open))
	drone = AudioStreamPlayer.new()
	drone.volume_db = -60.0
	add_child(drone)

## The shaft's walls and the floor: solid, drawn as hull.
static func solids() -> Array[Rect2]:
	return [Rect2(14838, 2560, 62, 970), Rect2(15020, 2560, 56, FLOOR - DOOR_H - 2560.0), Rect2(14900, FLOOR, 720, DEEP - FLOOR), Rect2(15620, FLOOR, 260, 24), Rect2(15620, FLOOR + 118.0, 324, DEEP - FLOOR - 118.0), Rect2(15944, FLOOR, 4216, DEEP - FLOOR)]

func after(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(what)

## Says a line, once.
func once(key: String, line: String) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line)

func _exit_tree() -> void:
	if baking: TritusSfx.warmed(baking)
	baking = null

func _process(delta: float) -> void:
	if baking and not baking.is_alive():
		TritusSfx.warmed(baking)
		baking = null
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	var pl := lab.ocean.player
	var me := pl.global_position + Vector2(0, -25)
	var room := lab.at_room
	var here := room >= 3
	visible = here or (me.x > 14000.0 and me.y > SeaLab.ROOF)
	# the hum of the place, coming up on the way down
	var want := -60.0
	if room == 3: want = lerpf(-34.0, -21.0, clampf((me.y - WATER_TOP) / 800.0, 0.0, 1.0))
	elif here: want = -20.0
	if here and drone.stream == null and TritusSfx.made.has("drone"): drone.stream = TritusSfx.sound("drone")
	if here and drone.stream and not drone.playing: drone.play()
	drone.volume_db = move_toward(drone.volume_db, want, delta * (14.0 if want > -60.0 else 9.0))
	if drone.playing and drone.volume_db <= -59.0: drone.stop()
	if not visible: return
	clock += delta
	if here: happenings(delta, room, me, pl)
	for i in lights.size():
		var k: float = LAMPS[i][1] if alive[i] else 0.0
		if i % 2 == 1 or i > 3:                             # most of them flutter
			var n := sin(clock * 1.3 + i * 2.0) + sin(clock * 2.9 + i)
			if n > 1.1: k *= 0.35 + 0.65 * float(sin(clock * 47.0 + i) > 0.2)
		lights[i].energy = k * (1.0 - 0.85 * lab.dread)
		lights[i].enabled = k > 0.01 and absf(lights[i].position.x - me.x) < 950.0 and me.y > ROOF - 200.0
	if ward and ward.done: film = move_toward(film, 0.0, delta)
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()
		veil.queue_redraw()
		if room == 7: stares.queue_redraw()

func happenings(delta: float, room: int, me: Vector2, pl: Player) -> void:
	groan_in -= delta
	if groan_in <= 0.0 and not Letterbox.busy(self):         # the hull, or something on it
		groan_in = randf_range(8.0, 17.0)
		match randi() % 4 if room <= 10 else 3:
			0, 1: Sfx.play(self, TritusSfx.sound("creak"), randf_range(-22.0, -15.0))
			2: Sfx.play(self, TritusSfx.sound("knock"), randf_range(-20.0, -14.0))
			3: Sfx.play(self, TritusSfx.groan(), -24.0)
	if room == 4:                                           # the lamps go out behind the cadet
		once("ward", "The glass is all on the outside. These tanks were broken from within.") if me.x > 15560.0 else null
		for i in 4: if alive[i] and me.x > LAMPS[i][0] + 110.0:
			alive[i] = false
			Sfx.play(self, TritusSfx.sound("tick"), -6.0)
			Puff.burst(self, Vector2(LAMPS[i][0], UNDER + 6.0), Vector2(20, 2), 9, Color(1.0, 0.85, 0.5), 0.5, Vector2(20, 110), 80.0, 300.0, Vector2(2, 3), 0.8, Vector2.DOWN)
		if me.x > 16090.0 and not told.has("door"):
			told["door"] = true
			Sfx.play(self, TritusSfx.sound("knock"), -7.0)
			after(2.4, doors[0].open)
			after(4.2, func() -> void: MiningState.say(self, "...I didn't touch that."))
		if gone and absf(me.x - SLEEPER_X) < 260.0: once("gone", "That tank. There was someone standing in it.")
	if room == 6: once("flood", "Flooded to the roof. No air in here at all, except from that cracked pipe on the floor.")
	if room == 7:
		if stare < 0.0 and me.x > 19480.0 and pl.can_move: stare = 0.0
		if stare >= 0.0 and not stared:
			stare += delta
			if stare > 8.6:
				stared = true
				alive[7] = false
				Sfx.play(self, TritusSfx.sound("knock"), -3.0)
				if pl.camera: shake(pl.camera)
				after(2.6, func() -> void: MiningState.say(self, "...Those weren't lamps."))
		if stared:
			lone += delta
			if lone > 11.0:
				lone = 0.0
				lone_at = randi() % STARES.size()
		if me.x > 20000.0 and not told.has("end"):
			once("end", "Shut, from the other side. Whatever is left of them is through there.")
			after(6.0, func() -> void: Sfx.play(self, TritusSfx.sound("knock"), -5.0))
			after(8.6, func() -> void:
				Sfx.play(self, TritusSfx.sound("creak"), -5.0)
				doors[3].open())
			after(11.0, func() -> void: MiningState.say(self, "...And something just opened it."))

func shake(cam: Camera2D) -> void:
	var was := cam.offset
	var t := cam.create_tween()
	for k in 7: t.tween_property(cam, "offset", was + Vector2(randf_range(-5, 5), randf_range(-4, 4)) * (1.0 - k / 7.0), 0.04)
	t.tween_property(cam, "offset", was, 0.04)

# ---------------------------------------------------------------- painted once
func seeded(n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	return rng

func draw_shaft(on: Node2D) -> void:
	var rng := seeded(40)
	# the shaft: a tube of glass between rings
	LabArt.box(on, Rect2(14900, SeaLab.FLOOR, 120, 72), LabArt.DARK)
	LabArt.plates(on, Rect2(14900, SeaLab.FLOOR + 20.0, 120, 52), rng, TONE)
	var y := SeaLab.FLOOR + 72.0
	while y < 3140.0:
		for q: Rect2 in [Rect2(14900, y, 16, 142), Rect2(15004, y, 16, 142)]: LabArt.box(on, q, LabArt.shade_of(LabArt.SHADE, TONE))
		LabArt.box(on, Rect2(14900, y, 120, 12), LabArt.EDGE)
		LabArt.box(on, Rect2(14900, y + 2.0, 120, 6), LabArt.shade_of(LabArt.HULL, TONE))
		LabArt.box(on, Rect2(14900, y + 2.0, 120, 2), LabArt.shade_of(LabArt.PALE, TONE))
		LabArt.window(on, Rect2(14922, y + 20.0, 76, 114), TONE)
		LabArt.box(on, Rect2(14900, y + 140.0, 120, 4), LabArt.EDGE)
		y += 144.0
	LabArt.plates(on, Rect2(14900, y, 120, (FLOOR - y) / 2.0), rng, TONE * 0.9)
	LabArt.plates(on, Rect2(14900, y + (FLOOR - y) / 2.0, 120, (FLOOR - y) / 2.0), rng, TONE * 0.8)
	LabArt.box(on, Rect2(15020, FLOOR - DOOR_H, 50, DOOR_H), LabArt.shade_of(LabArt.DARK, 0.8))

func draw_room(on: Node2D, i: int) -> void:
	var w: Array = WINDOWS[i]
	var rng := seeded(41 + i)
	LabArt.wall(on, [WARD, LANTERN, FLOODED, LAST][i], w.slice(0, w.size() - 2), w[w.size() - 2], w[w.size() - 1], FLOOR, rng, TONE)
	if i == 1: LabArt.growth(on, 16640.0, 16700.0, FLOOR, 0.5)
	if i == 2: scratches(on, Vector2(18640, 3216), 5)
	if i == 1: scratches(on, Vector2(17480, 3140), 4)
	if i != 1: cables(on, [WARD, LANTERN, FLOODED, LAST][i], rng)

func draw_walls(on: Node2D) -> void:
	for x: float in [16290.0, 17560.0, 19100.0, 20090.0]:
		var r := Rect2(x, ROOF - 20.0, 50.0 if x < 20000.0 else 60.0, FLOOR - DOOR_H - ROOF + 20.0)
		LabArt.box(on, Rect2(x, r.end.y, r.size.x, DOOR_H), LabArt.shade_of(LabArt.DARK, 0.8))
		LabArt.bulkhead(on, r, TONE)

func draw_ward(on: Node2D) -> void:
	draw_room(on, 0)
	# the lower ward: tank after tank, burst; one still whole
	for x: float in [15330.0, 15470.0, 15650.0]: LabArt.tank(on, Vector2(x, FLOOR), "broken", TONE)
	LabArt.tank(on, Vector2(SLEEPER_X, FLOOR), "broken" if gone else "sleeper", TONE, 118.0)
	LabArt.desk(on, Vector2(15800, FLOOR), TONE)
	scratches(on, Vector2(15560, 3206), 4)
	scratches(on, Vector2(16120, 3216), 5)
	tally(on, Vector2(15870, 3206))
	if gone: for k in 16: LabArt.box(on, Rect2(Vector2(SLEEPER_X + 40.0 + k * 17.0, FLOOR - 4.0 + (k % 2) * 2.0), Vector2(8, 2)), Color(0.02, 0.05, 0.07, 0.9))      # wet, and going to the door
	for q: Array in [[15076.0, 15300.0, 0.8], [15690.0, 15960.0, 0.6]]: LabArt.growth(on, q[0], q[1], FLOOR, q[2])

func draw_last(on: Node2D) -> void:
	draw_room(on, 3)
	# the last window: one tank as tall as the room, and nothing in it
	LabArt.tank(on, Vector2(19330, FLOOR), "broken", TONE, 232.0)
	for k in 14: LabArt.box(on, Rect2(Vector2(19260 + k * 13 + (k * 37) % 9, FLOOR - 4 - (k * 23) % 5), Vector2(4 + k % 3 * 2, 2)), Color(0.5, 0.66, 0.68, 0.7))
	for q: Array in [[19400.0, 19700.0, 0.7], [19960.0, 20090.0, 1.0]]: LabArt.growth(on, q[0], q[1], FLOOR, q[2])

## Cables pulled out of the ceiling.
func cables(on: Node2D, r: Rect2, rng: RandomNumberGenerator) -> void:
	for i in int(r.size.x / 170.0):
		var x := rng.randf_range(r.position.x + 40.0, r.end.x - 40.0)
		var long := rng.randi_range(5, 22)
		for k in long: LabArt.box(on, Rect2(Vector2(x + roundf(sin(k * 0.22 + i) * 3.0) * 2.0, UNDER + k * 4).snapped(Vector2(2, 2)), Vector2(2, 4)), LabArt.DARK if i % 3 else Color8(30, 60, 54))
		if i % 3: LabArt.box(on, Rect2(Vector2(x + roundf(sin((long - 1) * 0.22 + i) * 3.0) * 2.0 - 2.0, UNDER + long * 4).snapped(Vector2(2, 2)), Vector2(6, 4)), LabArt.EDGE)

## Marks dragged down a wall by something with that many claws.
func scratches(on: Node2D, at: Vector2, claws: int) -> void:
	for c in claws: for k in 13 + (c * 5) % 7:
		var p := at + Vector2(c * 10 + k * 2, k * 4 + absf(c - claws / 2.0) * 6.0)
		LabArt.box(on, Rect2(p, Vector2(2, 4)), LabArt.DARK)
		LabArt.box(on, Rect2(p + Vector2(2, 0), Vector2(2, 4)), Color(0.75, 0.88, 0.9, 0.22))

## Someone was counting.
func tally(on: Node2D, at: Vector2) -> void:
	for g in 5:
		for k in 4: LabArt.box(on, Rect2(at + Vector2(g * 22 + k * 4 - 60, (g * 7) % 4), Vector2(2, 12)), Color(0.72, 0.84, 0.86, 0.45))
		for k in 5: if g < 4: LabArt.box(on, Rect2(at + Vector2(g * 22 + k * 4 - 62, 8 - k * 2 + (g * 7) % 4), Vector2(4, 2)), Color(0.72, 0.84, 0.86, 0.45))

# ---------------------------------------------------------------- what still has light in it
func film_at(x: float, top: float, low: float, a: float) -> void:
	for i in int((low - top) / 4.0):
		var fx := x + roundf(sin(clock * 2.4 + i * 0.5) * 1.4) * 2.0
		glow.draw_rect(Rect2(fx - 4.0, top + i * 4.0, 8, 4), Color(LabArt.GLOW, (0.14 + 0.07 * sin(clock * 3.0 - i * 0.9)) * a))
		glow.draw_rect(Rect2(fx, top + i * 4.0, 2, 4), Color(0.7, 0.95, 0.92, 0.55 * a))
	glow.draw_texture_rect(LabArt.HALO, Rect2(x - 90.0, top - 40.0, 180, low - top + 80.0), false, Color(LabArt.GLOW, 0.18 * a))

func draw_glow() -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	var me := lab.ocean.player.global_position
	film_at(FILM_X, FLOOR - DOOR_H + 2.0, FLOOR, 1.0)
	if film > 0.0 and doors[1].gap > 0.0: film_at(17614.0, FLOOR - DOOR_H + 2.0, FLOOR, film)
	for i in lights.size():
		var x := lights[i].position.x
		if absf(x - me.x) > 900.0: continue
		var e := clampf(lights[i].energy * 2.2, 0.0, 1.0)
		glow.draw_rect(Rect2(x - 34.0, ROOF + 16.0, 68, 6), Color(0.03, 0.05, 0.07).lerp(Color(0.6, 0.82, 0.86), e))
		if e > 0.05: glow.draw_texture_rect(LabArt.HALO, Rect2(x - 100.0, ROOF - 30.0, 200, 110), false, Color(0.5, 0.85, 0.9, 0.12 * e))
	# a red lamp that still turns over, in the ward and at the end
	for x: float in [16244.0, 19186.0]:
		if absf(x - me.x) > 900.0: continue
		var a := pow(maxf(sin(clock * 1.5), 0.0), 6.0)
		glow.draw_rect(Rect2(x - 4.0, UNDER + 8.0, 8, 6), Color(0.25 + 0.7 * a, 0.06, 0.05))
		glow.draw_texture_rect(LabArt.HALO, Rect2(x - 80.0, UNDER - 70.0, 160, 160), false, Color(1.0, 0.16, 0.1, 0.3 * a))
	if not gone and absf(me.x - SLEEPER_X) < 900.0:            # the one tank with power
		var g := Rect2(SLEEPER_X - 38.0, FLOOR - 132.0, 76, 118)
		var a := 0.7 + 0.3 * sin(clock * 0.9)
		glow.draw_rect(g, Color(0.12, 0.5, 0.46, 0.2 * a))
		glow.draw_rect(Rect2(g.position.x, g.end.y - 2.0, 76, 2), Color(LabArt.GLOW, 0.5 * a))
		for k in 3:
			var u := fposmod(clock * 0.12 + k * 0.33, 1.0)
			glow.draw_rect(Rect2(Vector2(SLEEPER_X - 24.0 + k * 22.0, g.end.y - 6.0 - u * 104.0).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.8, 1.0, 1.0, 0.5 * a))
	for k in 6:                                                 # drips
		var x := 15140.0 + k * 233.0 if k < 5 else 19800.0
		var u := fposmod(clock * 0.33 + k * 0.37, 1.0)
		glow.draw_rect(Rect2(Vector2(x, UNDER + 4.0 + u * u * 330.0).snapped(Vector2(2, 2)), Vector2(2, 4)), Color(0.55, 0.8, 0.85, 0.45))

func draw_veil() -> void:                 # the shaft's water
	veil.draw_rect(Rect2(14900, WATER_TOP, 120, FLOOR - WATER_TOP), Color(0.02, 0.14, 0.2, 0.36))
	veil.draw_rect(Rect2(15020, FLOOR - DOOR_H, FILM_X - 15020.0, DOOR_H), Color(0.02, 0.14, 0.2, 0.36))
	for k in 15: veil.draw_rect(Rect2(14900.0 + k * 8.0, WATER_TOP + roundf(sin(k * 0.6 + clock * 2.6) * 1.0) * 2.0, 8, 2), Color(0.6, 0.86, 0.88, 0.85))

## The pairs of lights out in the black, opening one after another, each time a little nearer.
func draw_stares() -> void:
	if stare < 0.0: return
	var w: Array = WINDOWS[3]
	for i in STARES.size():
		var q: Array = STARES[i]
		var since := stare - (7.2 * (1.0 - pow(1.0 - i / float(STARES.size()), 1.5)))
		var o := clampf(since / 0.35, 0.0, 1.0)
		if stared: o = clampf(minf(lone - 8.0, 11.0 - lone) / 0.3, 0.0, 1.0) if i == lone_at and lone > 8.0 else 0.0
		elif fposmod(clock + i * 1.7, 4.3) < 0.12: o = 0.0          # they blink
		if o <= 0.0: continue
		var gap: float = q[2]
		var c := Vector2(w[0][0] + q[0], w[1] + q[1]) + Vector2(roundf(sin(clock * 0.3 + i) * 2.0) * 2.0, 0)
		var big := 2.0 if gap < 9.0 else (4.0 if gap < 20.0 else 10.0)
		for s: float in [-1.0, 1.0]:
			var p := (c + Vector2(s * gap, 0)).snapped(Vector2(2, 2))
			var h := maxf(roundf(big * o / 2.0) * 2.0, 2.0)
			stares.draw_rect(Rect2(p.x - big, p.y - h / 2.0, big * 2.0, h), Color(0.72, 0.9, 0.82, 0.55 + 0.03 * gap / 10.0))
			if big > 4.0:
				stares.draw_rect(Rect2(p.x - big + 4.0, p.y - h / 2.0 - 2.0, big * 2.0 - 8.0, h + 4.0), Color(0.72, 0.9, 0.82, 0.7))
				stares.draw_rect(Rect2(p.x - 1.0, p.y - h / 2.0, 2, h), Color(0.02, 0.05, 0.07))
			stares.draw_texture_rect(LabArt.HALO, Rect2(p - Vector2(big, big) * 5.0, Vector2(big, big) * 10.0), false, Color(0.5, 0.9, 0.8, 0.22 * o))
