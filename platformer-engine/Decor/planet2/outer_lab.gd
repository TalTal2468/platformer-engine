class_name OuterLab extends Node2D
## What was behind the door that was shut from the other side: the pump hall (PumpHall, a child of this node), the
## floating yard (FloatYard, another) and the listening room, where the builders kept an ear on what is outside.
## The names, the camera and the light of each room are in SeaLab.AREAS. Child of SeaLab; draws itself, in world px.

const ROOF := 2960.0
const FLOOR := 3320.0
const DEEP := 3530.0
const DOOR_H := 132.0
const PUMPS := Rect2(20200, ROOF, 1180, 360)
const YARD := Rect2(21430, ROOF, 1960, 360)
const LISTEN := Rect2(23440, ROOF, 1000, 360)
const WINDOWS := [
	[[21090, 21340], 3140, 3206],
	[[21490, 21900], [21960, 22420], [22480, 22940], [23000, 23330], 3000, 3226],
	[[23500, 24190], 2998, 3276]]
const DOORS := [21405.0, 23415.0, 24465.0]
const LAMPS := [[20290.0, 0.42], [21000.0, 0.34], [21600.0, 0.4], [22080.0, 0.3], [22700.0, 0.3], [23200.0, 0.36], [23560.0, 0.24], [24320.0, 0.3]]
const HORN_X := 23990.0
const LIFT_X := 24350.0
const TONE := 0.72
## Where the old lift comes out: beside the first stone over the drop.
const LIFT_TO := Vector2(8130, 2170)

var clock := 0.0
var step := 0.0
var lights: Array[PointLight2D] = []
var doors: Array[LabDoor] = []
var lab: SeaLab
var pumps: PumpHall
var yard: FloatYard
var pane: LabWindow
var glow: Node2D
var prompt: WallSign
var key_was_down := true
var told := {}
var call_t := -1.0                 # seconds since the horn was blown; -1 not yet
var leaving := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lab = LabArt.lab_of(self)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	pane = LabWindow.new()
	pane.area = Rect2(PUMPS.position, Vector2(LISTEN.end.x - PUMPS.position.x, 330))
	pane.ground = 420.0
	pane.towers = false
	for w: Array in WINDOWS: for k in w.size() - 2: pane.holes.append(Rect2(w[k][0], w[w.size() - 2], w[k][1] - w[k][0], w[w.size() - 1] - w[w.size() - 2]))
	add_child(pane)
	for i in 3: LabArt.piece(self, draw_room.bind(i))
	LabArt.piece(self, draw_walls)
	LabArt.decks(self, solids(), TONE)
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	var over := FLOOR - DOOR_H - ROOF
	LabArt.solid(self, [Rect2(20150, ROOF - 20.0, 4400, 44), Rect2(21380, ROOF, 50, over), Rect2(23390, ROOF, 50, over), Rect2(24440, ROOF, 50, over)] + solids())
	for q: Array in LAMPS:
		var l := TimeOfDay.glow_light(Color(0.6, 0.85, 0.92), 330.0)
		l.position = Vector2(q[0], ROOF + 84.0)
		add_child(l)
		lights.append(l)
	for x: float in DOORS:
		var d := LabDoor.new()
		d.position = Vector2(x, FLOOR)
		add_child(d)
		doors.append(d)
	for c in get_children():
		if c is PumpHall: pumps = c
		if c is FloatYard: yard = c
	if pumps: pumps.running.connect(func() -> void:
		after(1.8, doors[0].open)
		if yard: after(2.6, yard.fill))
	if yard: yard.powered.connect(func() -> void: after(2.0, doors[1].open))
	prompt = MiningState.prompt(self, "F - LET IT SING", NodePath(""), SeaLab.GLOW)
	prompt.material = m

## Floors, quays and the docks' beds: solid, drawn as hull. (The hollow under the middle quay is a secret.)
static func solids() -> Array[Rect2]:
	return [Rect2(20150, FLOOR, 1540, DEEP - FLOOR), Rect2(21690, 3490, 240, 40), Rect2(21930, FloatYard.Q2, 260, 59), Rect2(21930, 3400, 30, 130), Rect2(21960, 3490, 230, 40),
		Rect2(22190, 3490, 816, 40), Rect2(23006, FloatYard.Q3, 234, DEEP - FloatYard.Q3), Rect2(23240, FLOOR, 1300, DEEP - FLOOR)]

func after(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(what)

func once(key: String, line: String) -> void:
	if told.has(key): return
	told[key] = true
	MiningState.say(self, line)

func _process(delta: float) -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	var pl := lab.ocean.player
	var me := pl.global_position + Vector2(0, -25)
	var room := lab.at_room
	visible = me.x > 19000.0 and me.y > 2600.0
	if not visible: return
	clock += delta
	for i in lights.size():
		var n := sin(clock * 1.1 + i * 2.3) + sin(clock * 2.7 + i)
		var k: float = LAMPS[i][1] * (0.4 if n > 1.3 and sin(clock * 43.0 + i) < 0.2 else 1.0) * (1.0 - 0.8 * lab.dread)
		lights[i].energy = k
		lights[i].enabled = absf(lights[i].position.x - me.x) < 950.0
	if room == 8 and me.x > 20420.0: once("pumps", "Still running, after all this time, and going nowhere. Half these joints are turned the wrong way.")
	if room == 9 and yard and yard.full and me.x > 21470.0: once("yard", "Floats. They'd lash them together and walk the cells across. Deep where it has to stand high, wide where it has to carry.")
	if room == 9 and yard and not doors[0].opened:                 # (only a playtest jump gets here with the door shut)
		doors[0].open()
		yard.fill()
	if room == 10: listening(delta, me, pl)
	if room == 14 and not doors[2].opened: doors[2].open()          # (the same)
	prompt_step(delta, room, me, pl)
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()

func prompt_step(delta: float, room: int, me: Vector2, pl: Player) -> void:
	var at := 0
	if room == 10 and pl.can_move and not pl.is_dead and pl.is_on_floor():
		if absf(me.x - HORN_X) < 50.0 and (call_t < 0.0 or call_t > 26.0): at = 1
		elif absf(me.x - LIFT_X) < 46.0: at = 2
	if at > 0:
		var words := "F - LET IT SING" if at == 1 else "F - TAKE THE LIFT TO THE DROP"
		if prompt.text != words: prompt.text = words
		prompt.global_position = Vector2(HORN_X - 70.0 if at == 1 else LIFT_X - 130.0, FLOOR - 176.0)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at > 0 and not leaving else 0.0, delta * 7.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and not leaving:
		if at == 1:
			call_t = 0.0
			Sfx.play(self, TritusSfx.song(), -7.0)
		if at == 2: ride(pl)
	key_was_down = down

## The horn plays what the young one sang; and she answers, and comes to the glass.
func listening(delta: float, me: Vector2, _pl: Player) -> void:
	if me.x > 23560.0: once("listen", "A horn, pointed out to sea. They weren't talking to each other with this.")
	if call_t < 0.0: return
	var was := call_t
	call_t += delta
	if was < 5.0 and call_t >= 5.0: Sfx.play(self, TritusSfx.groan(), -8.0)
	if was < 8.0 and call_t >= 8.0 and lab.stalker: lab.stalker.come(Vector2(me.x, 3140.0))
	if was < 17.0 and call_t >= 17.0 and not doors[2].opened:
		doors[2].open()
		after(2.0, func() -> void: MiningState.say(self, "And that's a door I thought was a wall."))
	if was < 13.0 and call_t >= 13.0:
		lab.ocean.song = true
		once("sings", "She answered. ...She isn't hunting me. She's looking for something. And now she thinks I know where it is.")

## Down the old lift, out at the drop.
func ride(pl: Player) -> void:
	leaving = true
	pl.can_move = false
	var hood := CanvasLayer.new()
	hood.layer = 11
	var dark := ColorRect.new()
	dark.color = Color(0.0, 0.01, 0.02, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	hood.add_child(dark)
	add_child(hood)
	Sfx.play(self, TritusSfx.sound("creak"), -6.0)
	var t := create_tween()
	t.tween_property(dark, "color:a", 1.0, 0.8)
	t.tween_callback(func() -> void:
		pl.global_position = LIFT_TO
		pl.velocity = Vector2.ZERO
		lab.ocean.air = Ocean.AIR
		lab.ocean.respawn_at(LIFT_TO)
		if pl.camera: pl.camera.reset_smoothing())
	t.tween_interval(0.9)
	t.tween_callback(func() -> void:
		pl.can_move = true
		leaving = false)
	t.tween_property(dark, "color:a", 0.0, 0.9)
	t.tween_callback(hood.queue_free)

# ---------------------------------------------------------------- painted once
func draw_room(on: Node2D, i: int) -> void:
	var w: Array = WINDOWS[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + i
	LabArt.wall(on, [PUMPS, YARD, LISTEN][i], w.slice(0, w.size() - 2), w[w.size() - 2], w[w.size() - 1], FLOOR, rng, TONE)
	if i == 1: LabArt.box(on, Rect2(23006, FLOOR, 234, 40), LabArt.DARK)
	if i == 1: LabArt.box(on, Rect2(21930, FLOOR, 260, 24), LabArt.DARK)
	if i != 2: return
	LabArt.tank(on, Vector2(23560, FLOOR), "broken", TONE)
	LabArt.desk(on, Vector2(23720, FLOOR), TONE)
	LabArt.growth(on, 23440.0, 23640.0, FLOOR, 0.7)
	# the horn: a great spiral shell of metal on a stand, its mouth to the window
	var c := Vector2(HORN_X, FLOOR - 74.0)
	LabArt.box(on, Rect2(c.x - 30.0, FLOOR - 6.0, 60, 6), LabArt.EDGE)
	LabArt.box(on, Rect2(c.x - 6.0, FLOOR - 40.0, 12, 34), LabArt.EDGE)
	LabArt.box(on, Rect2(c.x - 4.0, FLOOR - 40.0, 8, 34), LabArt.shade_of(LabArt.HULL, TONE))
	for pass_n in 2: for k in 64:
		var u := k / 63.0
		var p := (c + Vector2.from_angle(-u * TAU * 1.6 + 0.6) * lerpf(46.0, 4.0, u)).snapped(Vector2(2, 2))
		var s := roundf(lerpf(15.0, 4.0, u) / 2.0) * 2.0 + (4.0 if pass_n == 0 else 0.0)
		LabArt.box(on, Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), LabArt.EDGE if pass_n == 0 else LabArt.shade_of(LabArt.PALE.lerp(Color8(170, 120, 90), u), TONE * (0.75 + 0.25 * float(k % 4 != 0))))
	# the lift: a ribbed capsule in its frame
	for q: Array in [[52.0, 138.0, LabArt.EDGE], [48.0, 134.0, LabArt.shade_of(LabArt.SHADE, TONE)], [36.0, 122.0, LabArt.EDGE], [32.0, 118.0, Color8(14, 24, 34)]]: LabArt.box(on, Rect2(LIFT_X - q[0], FLOOR - q[1], q[0] * 2.0, q[1]), q[2])
	for k in 5: LabArt.box(on, Rect2(LIFT_X - 32.0, FLOOR - 100.0 + k * 20.0, 64, 2), LabArt.shade_of(LabArt.SHADE, TONE))

func draw_walls(on: Node2D) -> void:
	for x: float in [21380.0, 23390.0, 24440.0]:
		var r := Rect2(x, ROOF - 20.0, 50, FLOOR - DOOR_H - ROOF + 20.0)
		LabArt.box(on, Rect2(x, r.end.y, 50, DOOR_H), LabArt.shade_of(LabArt.DARK, 0.8))
		LabArt.bulkhead(on, r, TONE)
	LabArt.box(on, Rect2(20150, ROOF, 50, 360), LabArt.shade_of(LabArt.DARK, 0.9))

func draw_glow() -> void:
	if lab.ocean == null or lab.ocean.player == null: return
	var me := lab.ocean.player.global_position
	for i in lights.size():
		var x := lights[i].position.x
		if absf(x - me.x) > 900.0: continue
		var e := clampf(lights[i].energy * 2.2, 0.0, 1.0)
		glow.draw_rect(Rect2(x - 34.0, ROOF + 16.0, 68, 6), Color(0.03, 0.05, 0.07).lerp(Color(0.6, 0.82, 0.86), e))
		if e > 0.05: glow.draw_texture_rect(LabArt.HALO, Rect2(x - 100.0, ROOF - 30.0, 200, 110), false, Color(0.5, 0.85, 0.9, 0.12 * e))
	if absf(me.x - HORN_X) < 1100.0:
		var c := Vector2(HORN_X, FLOOR - 74.0)
		var a := 1.0 - clampf(call_t / 6.0, 0.0, 1.0) if call_t >= 0.0 else 0.25 + 0.1 * sin(clock * 1.5)
		glow.draw_texture_rect(LabArt.HALO, Rect2(c - Vector2(60, 60), Vector2(120, 120)), false, Color(LabArt.GLOW, 0.35 * a))
		if call_t >= 0.0 and call_t < 6.0: for k in 4:             # the song, going out
			var r := fposmod(call_t * 70.0 + k * 60.0, 240.0)
			for j in 14: glow.draw_rect(Rect2((c + Vector2.from_angle(-PI * j / 13.0) * (30.0 + r)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(LabArt.GLOW, 0.5 * (1.0 - r / 240.0) * a))
		glow.draw_rect(Rect2(LIFT_X - 12.0, FLOOR - 130.0, 24, 4), Color(LabArt.GLOW, 0.7 + 0.2 * sin(clock * 2.0)))
		glow.draw_texture_rect(LabArt.HALO, Rect2(LIFT_X - 60.0, FLOOR - 170.0, 120, 100), false, Color(LabArt.GLOW, 0.2))
