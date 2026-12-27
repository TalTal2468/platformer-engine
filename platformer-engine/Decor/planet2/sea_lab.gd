class_name SeaLab extends Node2D
@warning_ignore_start("shadowed_variable", "shadowed_variable_base_class")
## The builders' laboratory, at the back of the deep cavern: a pale hull with long windows on the open sea, abandoned
## and still holding the water out. A film of light stands in the airlock; past it the rooms are dry (the Water node
## ends at the same x). The upper rooms:
##   the hall: tanks with what they grew, and a machine that shows what the place was for (F). It wakes the first door.
##   the tide chamber: the first puzzle (TideChamber, a child of this node). Solving it opens the second door.
##   the observatory: shutters open on the sea; the lower door is in its floor (SignalLock, its puzzle).
## Under the lower door is the dark half of the lab: DeepLab, also a child of this node.
## Draws itself, in world px; it sits in the hole left for it in the cavern's rock.

signal machine_woken

const LEFT := 11300.0
const ROOF := 1990.0
const FLOOR := 2352.0
const DEEP := 2560.0                                    # how far down the hull goes
const HALL := Rect2(11322, ROOF, 1608, 362)
const CHAMBER := Rect2(12980, ROOF, 1400, 530)
const GALLERY := Rect2(14428, ROOF, 690, 362)
const DOOR_H := 132.0
const EYE := 2250.0                                     # where the camera looks, indoors
const PALE := LabArt.PALE
const HULL := LabArt.HULL
const SHADE := LabArt.SHADE
const EDGE := LabArt.EDGE
const DARK := LabArt.DARK
const GLOW := LabArt.GLOW
const HALO := LabArt.HALO
const JELLY := preload("res://Assets/Planet2/jelly.png")
const TANK := LabArt.TANK
## Each tank in the hall: where, and what is in it.
const TANKS := [[11450.0, "jelly"], [11570.0, "broken"], [11860.0, "fish"], [11980.0, "empty"], [12310.0, "coral"], [12430.0, "broken"], [12590.0, "sleeper"]]
const DESKS := [12216.0, 12790.0]
## The windows of each room: from, to, top, bottom.
const WINDOWS := [
	[[11365, 11635], [11678, 11948], [11991, 12261], [12304, 12574], [12617, 12887], 2034, 2206],
	[[13010, 13330], [13370, 13690], [13730, 14050], [14090, 14350], 2034, 2286],
	[[14466, 15080], 2022, 2316]]
const LIGHT := Color(0.48, 0.56, 0.61)
const DIM := Color(0.27, 0.34, 0.41)
## Every place in the lab: its name, where it is, the height the camera keeps (0: it follows the cadet), how light it
## is, and where the cadet comes back to after dying there (0, 0: wherever it last was). DeepLab builds 3 and on.
const AREAS := [
	["THE LABORATORY", Rect2(LEFT, ROOF, 1655, 570), EYE, LIGHT, Vector2(LEFT + 90.0, FLOOR - 6.0)],
	["THE TIDE CHAMBER", Rect2(12955, ROOF, 1449, 570), EYE, LIGHT, Vector2(13060, FLOOR - 6.0)],
	["THE OBSERVATORY", Rect2(14404, ROOF, 714, 570), EYE, LIGHT, Vector2(14488, FLOOR - 6.0)],
	["THE SHAFT", Rect2(14880, 2372, 165, 956), 0.0, Color(0.2, 0.26, 0.33), Vector2.ZERO],
	["THE LOWER WARD", Rect2(15045, 2960, 1270, 570), 3218.0, DIM, Vector2(15140, 3314)],
	["THE LANTERN ROOM", Rect2(16315, 2960, 1270, 570), 3218.0, DIM, Vector2(16400, 3314)],
	["THE FLOODED WARD", Rect2(17585, 2960, 1540, 570), 3218.0, Color(0.24, 0.33, 0.39), Vector2(17500, 3314)],
	["THE LAST WINDOW", Rect2(19125, 2960, 965, 570), 3218.0, DIM, Vector2(19230, 3314)],
	["THE PUMP HALL", Rect2(20090, 2960, 1315, 570), 3218.0, Color(0.29, 0.36, 0.43), Vector2(20230, 3314)],
	["THE FLOATING YARD", Rect2(21405, 2960, 2010, 580), 3218.0, Color(0.29, 0.37, 0.44), Vector2(21450, 3314)],
	["THE LISTENING ROOM", Rect2(23415, 2960, 1050, 570), 3218.0, DIM, Vector2(23470, 3314)],
	["THE FIRST SHORE", Rect2(8560, 4395, 1420, 535), 4690.0, Color(0.62, 0.72, 0.78), Vector2(9240, 4854)],
	["THE LOCKS", Rect2(8560, 4930, 1420, 465), 5190.0, Color(0.62, 0.72, 0.78), Vector2(9900, 5324)],
	["THE CRADLE", Rect2(8560, 5395, 1420, 460), 5650.0, Color(0.54, 0.65, 0.73), Vector2(8680, 5834)],
	["THE MOORING", Rect2(24465, 2960, 1455, 400), 3218.0, Color(0.25, 0.32, 0.38), Vector2(24560, 3314)],
	["THE DROWNED WORKS", Rect2(22740, 3360, 2590, 1140), 0.0, Color(0.3, 0.39, 0.45), Vector2(24700, 3314)],
	["THE DEEP ROAD", Rect2(25330, 3360, 2270, 2900), 0.0, Color(0.22, 0.3, 0.38), Vector2.ZERO],
	["THE HOLLOW", Rect2(27600, 2900, 6700, 4600), 0.0, Color(0.3, 0.41, 0.52), Vector2.ZERO],
	["THE SLAB", Rect2(34300, 4400, 4400, 3000), 0.0, Color(0.3, 0.39, 0.5), Vector2.ZERO],
	["THE THROAT", Rect2(38700, 1150, 1700, 5600), 0.0, Color(0.36, 0.47, 0.56), Vector2.ZERO]]

@export var machine_x := 12126.0
@export var enter_line := "Dry. After all this time, that film is still holding back the whole sea."
@export var wake_line := "It's this planet. Dry. And then... They weren't studying the ocean. They MADE it."
@export var view_line := "...There's no end to it."

var ocean: Ocean
var clock := 0.0
var step_time := 0.0
var power := 0.0                   # 0 dead, a little once someone is inside, 1 with the machine on
var inside := false
var at_room := -1
var known := {}
var eye := EYE                     # the height the camera keeps in here
var on := false
var lift := 0.0                    # the camera easing to its place indoors
var show_t := 0.0                  # seconds the machine has been showing its picture
var shutter := 0.0                 # the observatory's: 0 shut .. 1 open
var shutter_on := false
var told_door := false
var key_was_down := true
var prompt: WallSign
var pane: LabWindow                # what is outside the windows
var blinds: Node2D
var glow: Node2D
var lights: Array[PointLight2D] = []
var doors: Array[LabDoor] = []
var chamber: TideChamber
var deep: DeepLab
var stalker: Stalker
var dread := 0.0                    # 0..1: the leviathan is at the glass

func _ready() -> void:
	add_to_group("sea_lab")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	global_position = Vector2.ZERO
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	pane = LabWindow.new()
	pane.area = Rect2(LEFT + 22.0, ROOF, GALLERY.end.x - LEFT - 22.0, 400)
	pane.passers = [[700.0, 24.0, 130.0, "fish", 0.6], [2300.0, -16.0, 170.0, "ray", 0.45], [3700.0, 4.0, 110.0, "jelly", 0.6]]
	add_child(pane)
	for i in 3: LabArt.piece(self, draw_room.bind(i))
	LabArt.piece(self, draw_walls)
	blinds = Node2D.new()
	blinds.z_index = 0
	blinds.z_as_relative = false
	blinds.draw.connect(draw_blinds)
	add_child(blinds)
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	LabArt.decks(self, solids())                     # floors and what is under them, over the seabed
	var body := StaticBody2D.new()
	body.collision_layer = 255
	var top := ROOF - 40.0
	var over_door := FLOOR - DOOR_H - top
	for r: Rect2 in [Rect2(LEFT - 30.0, top, 52, over_door), Rect2(HALL.end.x, top, 50, over_door), Rect2(CHAMBER.end.x, top, 48, over_door), Rect2(GALLERY.end.x, top, 60, DEEP - top), Rect2(LEFT - 30.0, top, 3900, 42)] + solids():
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		body.add_child(c)
	add_child(body)
	for x: float in [11480, 11800, 12126, 12440, 12760, 13170, 13500, 13840, 14180, 14620, 14930]:
		var l := TimeOfDay.glow_light(Color(0.66, 0.92, 0.95), 400.0)
		l.position = Vector2(x, ROOF + 120.0)
		add_child(l)
		lights.append(l)
	for x: float in [HALL.end.x + 25.0, CHAMBER.end.x + 24.0]:
		var d := LabDoor.new()
		d.position = Vector2(x, FLOOR)
		add_child(d)
		doors.append(d)
	for c in get_children():
		if c is TideChamber: chamber = c
		if c is DeepLab: deep = c
	if chamber: chamber.solved_now.connect(func() -> void: get_tree().create_timer(1.2, false).timeout.connect(doors[1].open))
	prompt = MiningState.prompt(self, "F - TOUCH THE MACHINE", NodePath(""), GLOW)
	prompt.material = m
	prompt.global_position = Vector2(machine_x - 110.0, FLOOR - 110.0)
	light_prompts.bind(m).call_deferred()

## The floors and ledges: solid, and drawn as hull.
static func solids() -> Array[Rect2]:
	return [Rect2(LEFT - 30.0, FLOOR, 970, DEEP - FLOOR), Rect2(12240, FLOOR, 260, 24), Rect2(12240, FLOOR + 118.0, 324, DEEP - FLOOR - 118.0), Rect2(12564, FLOOR, 636, DEEP - FLOOR), Rect2(13200, 2520, 960, 40), Rect2(13200, 2457, 160, 63), Rect2(13200, 2402, 46, 55), Rect2(13680, 2430, 24, 90), Rect2(14030, 2410, 130, 110), Rect2(14160, FLOOR, 740, DEEP - FLOOR), Rect2(15020, FLOOR, 158, DEEP - FLOOR)]

func light_prompts(m: Material) -> void:              # the records' prompts, so the dark doesn't swallow them
	for n in get_tree().current_scene.find_children("Record*", "", true, false) if get_tree().current_scene else []:
		if n is LoreTerminal and n.prompt: n.prompt.material = m

func room_at(p: Vector2) -> int:
	if AREAS[3][1].has_point(p): return 3
	for i in AREAS.size(): if AREAS[i][1].has_point(p): return i
	return -1

func _process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean == null or ocean.player == null: return
	var pl := ocean.player
	var me := pl.global_position + Vector2(0, -25)
	var far := me.x < LEFT - 1300.0 or me.y < ROOF - 1200.0 or me.y > DEEP + 500.0
	if far and room_at(me) < 0 and not inside and lift <= 0.0: return
	clock += delta
	var r := room_at(me)
	if (r >= 0) != inside:
		inside = r >= 0
		if me.x < LEFT + 60.0:
			Sfx.play_part(self, "wave", -20.0, 0.0, 0.7, 1.5)
			Puff.burst(self, Vector2(LEFT, me.y), Vector2(4, 24), 14, GLOW, 0.6, Vector2(20, 90), 180.0, 60.0, Vector2(2, 5), 0.8)
	if r != at_room:
		at_room = r
		ocean.place = AREAS[r][0] if r >= 0 else ""
		if r >= 0: ocean.place_tint = AREAS[r][3]
		if r >= 0: enter(r)
	var holds: bool = r >= 0 and AREAS[r][2] > 0.0
	if holds: eye = AREAS[r][2]
	elif lift > 0.0 and absf(eye - pl.global_position.y) > 1000.0 and pl.camera:      # taken far from here at once (the old lift): no easing
		lift = 0.0
		pl.camera.position.y = 0.0
		pl.camera.reset_smoothing()
	if pl.camera and (holds or lift > 0.0):            # indoors the camera holds still up and down: the whole room in sight
		lift = move_toward(lift, 1.0 if holds else 0.0, delta * 0.8)
		pl.camera.position.y = (eye - pl.global_position.y) * smoothstep(0.0, 1.0, lift)
	power = move_toward(power, 1.0 if on else (0.4 if known.has(0) else 0.0), delta * 0.5)
	for i in lights.size():                           # they come on one after another; the second never quite does
		var k := clampf(power * 6.0 - (i % 5) * 0.5, 0.0, 1.0) * lerpf(0.28, 0.5, power)
		if i == 1 and fposmod(clock * 1.7, 3.0) < 0.5 + 0.3 * sin(clock * 31.0): k *= 0.25
		if i > 4 and not doors[0].opened: k = 0.0
		lights[i].energy = k
		lights[i].enabled = k > 0.01 and absf(lights[i].position.x - me.x) < 1000.0 and me.y < DEEP + 300.0
	if shutter_on: shutter = move_toward(shutter, 1.0, delta / 3.2)
	if on: show_t += delta
	if not on and not told_door and r == 0 and me.x > HALL.end.x - 70.0:
		told_door = true
		MiningState.say(self, "Shut, and no power to it. That machine back there might still wake something.")
	var near := inside and not on and absf(me.x - machine_x) < 80.0 and pl.can_move and not pl.is_dead
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	var down := Input.is_action_pressed("interact")
	if near and down and not key_was_down: wake()
	key_was_down = down
	step_time += delta
	if step_time > 1.0 / 30.0 and me.y < DEEP + 300.0:
		step_time = 0.0
		glow.queue_redraw()
		if shutter > 0.0 and shutter < 1.0 or clock < 1.0: blinds.queue_redraw()

func enter(r: int) -> void:
	if AREAS[r][4] != Vector2.ZERO: ocean.respawn_at(AREAS[r][4])
	if r == 2 and not shutter_on:
		shutter_on = true
		Sfx.play_part(self, "activate", -12.0)
		get_tree().create_timer(3.4, false).timeout.connect(func() -> void: MiningState.say(self, view_line))
	if known.has(r): return
	known[r] = true
	ocean.title(AREAS[r][0])
	if r == 0:
		Sfx.play(self, Sfx.alien(), -14.0)
		MiningState.say(self, enter_line)

func wake() -> void:
	on = true
	Sfx.play(self, Sfx.alien(), -6.0)
	get_tree().create_timer(5.0, false).timeout.connect(func() -> void: MiningState.say(self, wake_line))
	get_tree().create_timer(9.0, false).timeout.connect(doors[0].open)
	machine_woken.emit()

# ---------------------------------------------------------------- the hull: painted once
func draw_room(on: Node2D, i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12 + i
	var w: Array = WINDOWS[i]
	var r: Rect2 = [HALL, CHAMBER, GALLERY][i]
	LabArt.wall(on, r, w.slice(0, w.size() - 2), w[w.size() - 2], w[w.size() - 1], FLOOR, rng)
	if i == 0:
		for t: Array in TANKS: LabArt.tank(on, Vector2(t[0], FLOOR), t[1])
		for x: float in DESKS: LabArt.desk(on, Vector2(x, FLOOR))
		pedestal(on, Vector2(machine_x, FLOOR))
	# weed down out of the ceiling, here and there
	for n in int(r.size.x / 125.0):
		var x := rng.randf_range(r.position.x + 40.0, r.end.x - 40.0)
		for k in rng.randi_range(3, 15): LabArt.box(on, Rect2(Vector2(x + roundf(sin(k * 0.5 + n) * 2.0) * 2.0, ROOF + 30 + k * 4).snapped(Vector2(2, 2)), Vector2(2, 4)), [Color8(44, 98, 74), Color8(34, 78, 64)][n % 2])

func draw_walls(on: Node2D) -> void:
	for x: float in [LEFT - 26.0, HALL.end.x, CHAMBER.end.x]:           # the walls between, a doorway in each
		LabArt.bulkhead(on, Rect2(x, ROOF - 30.0, 48.0 if x < HALL.position.x else 50.0, FLOOR - DOOR_H - ROOF + 30.0))
	LabArt.bulkhead(on, Rect2(GALLERY.end.x, ROOF - 30.0, 60, FLOOR - ROOF + 30.0))

func pedestal(on: Node2D, at: Vector2) -> void:
	for k in 5: LabArt.box(on, Rect2(at.x - 42.0 + k * 6.0, at.y - 6.0 - k * 6.0, 84.0 - k * 12.0, 6), [EDGE, HULL, SHADE, HULL, SHADE][k])
	LabArt.box(on, Rect2(at + Vector2(-42, -6), Vector2(84, 2)), PALE)
	LabArt.box(on, Rect2(at + Vector2(-10, -104), Vector2(20, 76)), EDGE)
	LabArt.box(on, Rect2(at + Vector2(-8, -104), Vector2(14, 76)), HULL)
	LabArt.box(on, Rect2(at + Vector2(-8, -104), Vector2(4, 76)), PALE)
	LabArt.box(on, Rect2(at + Vector2(-30, -114), Vector2(60, 10)), EDGE)
	LabArt.box(on, Rect2(at + Vector2(-28, -112), Vector2(56, 6)), PALE)

# ---------------------------------------------------------------- the sea outside
func draw_blinds() -> void:
	if shutter >= 1.0: return
	var w: Array = WINDOWS[2]
	var top: float = w[1]
	var half: float = (w[2] - w[1]) / 2.0
	var show := roundf(half * (1.0 - smoothstep(0.0, 1.0, shutter)) / 2.0) * 2.0
	for upper: bool in [true, false]:
		var r := Rect2(w[0][0], top if upper else float(w[2]) - show, w[0][1] - w[0][0], show)
		blinds.draw_rect(r, SHADE)
		var k := 0.0
		while k < show:
			var y := r.end.y - k - 4.0 if upper else r.position.y + k
			blinds.draw_rect(Rect2(r.position.x, y, r.size.x, 2), EDGE)
			blinds.draw_rect(Rect2(r.position.x, y + 2.0, r.size.x, 2), HULL)
			k += 18.0

# ---------------------------------------------------------------- what still has light in it
func draw_glow() -> void:
	if ocean == null or ocean.player == null: return
	var me := ocean.player.global_position.x
	# the film in the airlock
	var h := DOOR_H - 4.0
	var top := FLOOR - h
	for i in int(h / 4.0):
		var x := LEFT + roundf(sin(clock * 2.4 + i * 0.5) * 1.4) * 2.0
		glow.draw_rect(Rect2(x - 4.0, top + i * 4.0, 8, 4), Color(GLOW, 0.2 + 0.1 * sin(clock * 3.0 - i * 0.9)))
		glow.draw_rect(Rect2(x, top + i * 4.0, 2, 4), Color(0.85, 1.0, 0.97, 0.75))
	glow.draw_texture_rect(HALO, Rect2(LEFT - 110.0, top - 50.0, 220, h + 100.0), false, Color(GLOW, 0.3))
	var lit := clampf(power * 1.5, 0.0, 1.0)
	# lamps in the ceiling
	for i in lights.size():
		var e := clampf(lights[i].energy * 1.9, 0.0, 1.0)
		var x := lights[i].position.x
		glow.draw_rect(Rect2(x - 52.0, ROOF + 16.0, 104, 6), Color(0.05, 0.08, 0.11).lerp(Color(0.68, 0.9, 0.9), e))
		if e > 0.05: glow.draw_texture_rect(HALO, Rect2(x - 130.0, ROOF - 40.0, 260, 130), false, Color(0.6, 0.95, 0.95, 0.13 * e))
	# a line of light along the foot of the walls; with the machine on it runs, toward the doors
	for r: Rect2 in [HALL, GALLERY]:
		var x := maxf(r.position.x + 26.0, snappedf(me - 640.0, 16.0))
		while x < minf(r.end.x - 26.0, me + 640.0):
			var run := 0.5 + 0.5 * sin(x * 0.012 - clock * 3.5) if on else 0.0
			glow.draw_rect(Rect2(x, FLOOR - 14.0, 12, 2), Color(GLOW, (0.16 + 0.7 * run) * lit))
			x += 16.0
	for t: Array in TANKS: if t[1] != "broken" and absf(t[0] - me) < 800.0: tank_glow(t, lit)
	for x: float in DESKS:                                  # one of the screens still tries
		if x == DESKS[0] and fposmod(clock, 5.0) < 3.2 + sin(clock * 23.0) * 0.4: for k in 5: glow.draw_rect(Rect2(x - 28.0, FLOOR - 66.0 + k * 4.0, 8.0 + 26.0 * fposmod(sin(k * 12.9 + floorf(clock * 1.5)) * 43.7, 1.0), 2), Color(GLOW, 0.7 * lit))
	# drips
	for k in 5:
		var u := fposmod(clock * 0.45 + k * 0.37, 1.0)
		glow.draw_rect(Rect2(Vector2(HALL.position.x + 118.0 + k * 311.0, ROOF + 30.0 + u * u * 326.0).snapped(Vector2(2, 2)), Vector2(2, 4)), Color(0.7, 0.95, 1.0, 0.5))
	draw_world(Vector2(machine_x, FLOOR - 172.0))

func tank_glow(t: Array, lit: float) -> void:
	var at := Vector2(t[0], FLOOR - 14.0)
	var g := Rect2(at - Vector2(TANK.x / 2.0, TANK.y), TANK)
	glow.draw_rect(g, Color(0.2, 0.75, 0.72, 0.08 + 0.18 * lit))
	glow.draw_rect(Rect2(g.position.x, g.end.y - 2.0, TANK.x, 2), Color(GLOW, 0.7 * lit))
	glow.draw_rect(Rect2(g.position.x, g.position.y, TANK.x, 2), Color(GLOW, 0.5 * lit))
	for q: float in [6.0, 12.0]: glow.draw_rect(Rect2(g.position + Vector2(q, 10), Vector2(2, TANK.y - (30.0 if q > 6.0 else 60.0))), Color(0.85, 1.0, 1.0, 0.18 + 0.2 * lit))
	glow.draw_rect(Rect2(g.position.x, g.position.y + 8.0 + roundf(sin(clock + t[0]) * 0.8) * 2.0, TANK.x, 2), Color(0.8, 1.0, 0.98, 0.3 + 0.3 * lit))
	for k in 4:
		var u := fposmod(clock * 0.22 + k * 0.27 + t[0] * 0.01, 1.0)
		glow.draw_rect(Rect2((at + Vector2(sin(k * 5.0 + t[0]) * 24.0, -u * (TANK.y - 14.0))).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.85, 1.0, 1.0, 0.6 * lit))
	if t[1] == "jelly":
		var y := -64.0 + sin(clock * 0.8) * 10.0
		glow.draw_texture_rect_region(JELLY, Rect2((at + Vector2(-28, y - 12.0)).snapped(Vector2(2, 2)), Vector2(56, 40)), Rect2(([0, 1, 2, 1][int(clock * 1.8) % 4] as int) * 28, 0, 28, 20), Color(0.8, 0.9, 1.0, 0.45 + 0.4 * lit))
		for a in 4: for k in 6: glow.draw_rect(Rect2((at + Vector2(-12 + a * 8 + sin(clock * 1.4 - k * 0.5 + a) * k * 0.7, y + 24 + k * 4)).snapped(Vector2(2, 2)), Vector2(2, 4)), Color(0.86, 0.7, 1.0, 0.5 - k * 0.06))
	if t[1] == "fish": for k in 3: glow.draw_rect(Rect2((at + Vector2(sin(clock * (0.5 + k * 0.13) + k * 2.0) * 26.0, -28.0 - k * 22.0 + sin(clock + k) * 6.0)).snapped(Vector2(2, 2)), Vector2(6, 2)), Color(0.75, 1.0, 0.95, 0.8))

## The machine's picture: this planet, turning, in points of light. Dry land all over it at first; then the sea comes up.
func draw_world(c: Vector2) -> void:
	var a := clampf(show_t / 1.5, 0.0, 1.0) if on else 0.1 * clampf(power * 3.0, 0.0, 1.0)
	if a <= 0.0: return
	glow.draw_texture_rect(HALO, Rect2(c - Vector2(120, 120), Vector2(240, 240)), false, Color(GLOW, 0.4 * a))
	for k in 3: glow.draw_rect(Rect2(c + Vector2(-2.0 - k * 8.0, 64.0 - k * 6.0), Vector2(4.0 + k * 16.0, 2)), Color(GLOW, 0.4 * a))
	var sea := clampf((show_t - 3.0) / 5.0, 0.0, 1.0) * 1.15
	var spin := clock * 0.5
	for row in 23:
		var v := (row - 11) / 11.5
		var wide := sqrt(1.0 - v * v)
		for col in 23:
			var u := (col - 11) / 11.5
			if absf(u) > wide: continue
			var lon := asin(clampf(u / maxf(wide, 0.01), -1.0, 1.0)) + spin
			var land := 0.5 + 0.28 * sin(lon * 2.0 + v * 3.0) + 0.22 * sin(lon * 5.0 - v * 7.0 + 1.0)
			glow.draw_rect(Rect2(c.snapped(Vector2(2, 2)) + Vector2(col - 11, row - 11) * 4.0, Vector2(4, 4)), Color(Color(0.2, 0.52, 0.9).lerp(Color(0.45, 0.8, 1.0), 0.5 + 0.5 * signf(land - 0.55)) if land < sea else Color(0.95, 0.78, 0.5), a * (0.55 + 0.45 * wide)))
