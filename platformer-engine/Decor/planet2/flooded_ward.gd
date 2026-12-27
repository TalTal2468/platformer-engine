class_name FloodedWard extends Node2D
## The flooded ward: full to the roof, dark, and something got out of its tank in here. Three valves (F) let the water
## go; with it goes the thing, down the drain, and the far door comes unstuck. A vent in the middle has air.

signal drained

const FLOOR := 3320.0
const FULL := 2984.0
const LEFT := 17610.0
const RIGHT := 19100.0
const VALVES := [Vector2(17750, 3030), Vector2(18370, 3022), Vector2(18990, 3270)]
const DRAIN_X := 18600.0
## Walls to swim round, a shelf, and things to climb once it is dry.
const WALLS := [Rect2(17890, 2960, 24, 214), Rect2(18800, 3104, 24, 216), Rect2(18280, 3052, 180, 14), Rect2(18724, 3240, 76, 80), Rect2(18824, 3240, 60, 80)]

var top := FULL
var turned := [0.0, 0.0, 0.0]      # each valve: 0 shut .. 1 open
var on := [false, false, false]
var draining := false
var done := false
var clock := 0.0
var step := 0.0
var key_was_down := true
var pool: SwimWater
var hunter: Snapjaw
var vent: AirVent
var lab: SeaLab
var prompt: WallSign
var glow: Node2D
var water: Node2D
var hiss := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_physics_priority = -11
	pool = SwimWater.new()
	add_child(pool)
	for c in get_children():
		if c is Snapjaw: hunter = c
		if c is AirVent: vent = c
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow = Node2D.new()
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)
	water = Node2D.new()
	water.z_index = 5
	water.z_as_relative = false
	water.material = m
	water.draw.connect(draw_water)
	add_child(water)
	var body := StaticBody2D.new()
	body.collision_layer = 255
	for r: Rect2 in WALLS:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		body.add_child(c)
	add_child(body)
	prompt = MiningState.prompt(self, "F - TURN THE VALVE", NodePath(""), SeaLab.GLOW)
	prompt.material = m
	place_water()

func place_water() -> void:
	var y := top if top > FULL else FULL - 60.0          # full, there is no surface to breathe at: it is above the ceiling
	pool.global_position = Vector2(LEFT + 4.0, y)
	pool.size = Vector2(RIGHT - LEFT - 8.0, maxf(FLOOR - y, 0.0))
	if lab and lab.ocean and lab.ocean.player and pool.inside: lab.ocean.player.water_top = y

func _physics_process(delta: float) -> void:
	if draining and top < FLOOR + 6.0:
		top = minf(top + 74.0 * delta, FLOOR + 6.0)
		if hunter and top > 3190.0: leave()
		if top >= FLOOR + 6.0:
			done = true
			if vent:
				vent.set_physics_process(false)
				vent.bubbles.visible = false
			drained.emit()
			MiningState.say(self, "It went down the drain. Something that size... went down the drain.")
	place_water()

## The thing goes with the water.
func leave() -> void:
	var h := hunter
	hunter = null
	h.set_physics_process(false)
	var t := h.create_tween()
	t.tween_property(h, "global_position", Vector2(DRAIN_X, FLOOR - 26.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(h, "scale", Vector2(0.4, 0.2), 0.25)
	t.parallel().tween_property(h, "modulate:a", 0.0, 0.25)
	t.tween_callback(h.queue_free)

func _process(delta: float) -> void:
	if lab == null:
		var n := get_parent()
		while n and not n is SeaLab: n = n.get_parent()
		lab = n as SeaLab
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	var pl := lab.ocean.player
	visible = absf(pl.global_position.x - 18350.0) < 1600.0 and pl.global_position.y > 2900.0
	if not visible: return
	clock += delta
	var me := pl.global_position + Vector2(0, -25)
	var at := -1
	for i in 3: if not on[i] and pl.can_move and not pl.is_dead and me.distance_to(VALVES[i]) < 62.0: at = i
	if at >= 0: prompt.global_position = VALVES[at] + Vector2(-86, -66)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if at >= 0 else 0.0, delta * 7.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and at >= 0: open_valve(at)
	key_was_down = down
	hiss -= delta
	for i in 3:
		turned[i] = move_toward(turned[i], 1.0 if on[i] else 0.0, delta / 1.1)
		if on[i] and not done and hiss <= 0.0 and VALVES[i].y > top: Puff.burst(self, VALVES[i] + Vector2(0, -10), Vector2(8, 4), 5, Color8(200, 232, 255), 0.9, Vector2(30, 90), 40.0, -140.0, Vector2(2, 5), 0.6)
	if hiss <= 0.0: hiss = 0.35
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		glow.queue_redraw()
		water.queue_redraw()

func open_valve(i: int) -> void:
	on[i] = true
	Sfx.play(self, TritusSfx.sound("crank"), -6.0)
	Sfx.play_part(self, "wave", -14.0, 0.0, 1.6, 0.5)
	if hunter: hunter.sight += 70.0                      # it heard that
	if on[0] and on[1] and on[2]:
		draining = true
		Sfx.play_part(self, "wave", -8.0, 0.0, 5.0, 0.45)
		Sfx.play(self, TritusSfx.sound("creak"), -8.0)
	elif not (on[0] and on[1] and on[2]) and on.count(true) == 1: MiningState.say(self, "That's one. It's pulling at the water... and something in here heard it.")

func _draw() -> void:
	var tone := 0.6
	for r: Rect2 in WALLS:
		if r.size.x > 100.0:
			LabArt.plate(self, r, tone)
			for x: float in [r.position.x + 16.0, r.end.x - 22.0]: LabArt.box(self, Rect2(x, FULL - 24.0, 4, r.position.y - FULL + 24.0), SeaLab.DARK)
		elif r.size.y > 100.0:
			LabArt.bulkhead(self, r, tone)
		else:
			LabArt.deck(self, r, tone)
	LabArt.growth(self, 17914.0, 18720.0, FLOOR, 0.9)
	# the valves: a pipe up to the roof, a box, the wheel is drawn lit
	for p: Vector2 in VALVES:
		var up := 2984.0
		LabArt.box(self, Rect2(p.x - 6.0, up, 12, p.y - up), SeaLab.EDGE)
		LabArt.box(self, Rect2(p.x - 4.0, up, 6, p.y - up), LabArt.shade_of(SeaLab.SHADE, tone))
		LabArt.box(self, Rect2(p.x - 4.0, up, 2, p.y - up), LabArt.shade_of(SeaLab.PALE, tone))
		LabArt.box(self, Rect2(p - Vector2(18, 14), Vector2(36, 28)), SeaLab.EDGE)
		LabArt.box(self, Rect2(p - Vector2(16, 12), Vector2(32, 24)), LabArt.shade_of(SeaLab.HULL, tone))
	# the drain: bars, one of them bent
	LabArt.box(self, Rect2(DRAIN_X - 34.0, FLOOR - 26.0, 68, 26), SeaLab.EDGE)
	LabArt.box(self, Rect2(DRAIN_X - 30.0, FLOOR - 22.0, 60, 22), Color8(6, 9, 14))
	for k in 6: if k != 3: LabArt.box(self, Rect2(DRAIN_X - 26.0 + k * 10.0, FLOOR - 22.0, 2, 22 if k != 2 else 10), LabArt.shade_of(SeaLab.SHADE, tone))

func draw_glow() -> void:
	for i in 3:
		var p: Vector2 = VALVES[i]
		var c := Color(0.36, 0.95, 0.8) if on[i] else Color(0.95, 0.5, 0.25)
		var a: float = 0.9 if on[i] else 0.6 + 0.3 * sin(clock * 2.6 + i)
		for k in 10: glow.draw_rect(Rect2((p + Vector2.from_angle(TAU * k / 10.0 + turned[i] * TAU) * 14.0 - Vector2(2, 2)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(c.r * 0.7, c.g * 0.7, c.b * 0.7))
		for k in 3: for q in 5: glow.draw_rect(Rect2((p + Vector2.from_angle(TAU * k / 3.0 + turned[i] * TAU) * q * 3.0 - Vector2(1, 1)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(c.r * 0.5, c.g * 0.5, c.b * 0.5))
		glow.draw_rect(Rect2(p + Vector2(-2, -24), Vector2(4, 4)), Color(c, a))
		glow.draw_texture_rect(SeaLab.HALO, Rect2(p - Vector2(60, 60), Vector2(120, 120)), false, Color(c, 0.3 * a))

func draw_water() -> void:
	if top >= FLOOR: return
	var y := snappedf(top, 2.0)
	water.draw_rect(Rect2(LEFT + 4.0, y, RIGHT - LEFT - 8.0, FLOOR - y), Color(0.02, 0.12, 0.17, 0.42))
	if top > FULL + 2.0:                                   # its surface, going down
		var x := LEFT + 4.0
		while x < RIGHT - 4.0:
			water.draw_rect(Rect2(x, y + roundf(sin(x * 0.05 + clock * 5.0) * 1.5) * 2.0, 8, 2), Color(0.55, 0.8, 0.82, 0.9))
			x += 8.0
