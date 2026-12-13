class_name DeepWorks extends Node2D
## Far under the miners' caves, through a glyph in a tunnel wall: the builders' own mine, ages older than Astra-4's.
## The walls are cut dead straight, a rail is worn into the floor, an ore cart lies tipped over spilling crystal, a
## frieze shows where it all went, and at the end the great stone cutting wheel that dug it stands sunk in the rock where
## it stopped. Draws itself and makes its own walls; `room` is world pixels. The glowing bits go on `glow_layer` (over
## the caves' dark); real lights light the rest for the headlamp to find.

@export var room := Rect2()
@export var glow_layer: NodePath
## Where you come down (px from the room's left): the shaft in the roof.
@export var arrival := 90.0
## How high the rock goes above the room (world y): up to the bottom of the caves' rock, so nothing shows between.
@export var rock_top := 0.0
## The painted room (works_back.png) and the rock round it (works_front.png, MARGIN world px bigger each side).
@export var back_texture: Texture2D
@export var front_texture: Texture2D
## A seamless tile (art px) for the rock past the painted surround, so it never ends in a flat colour.
@export var fill_texture: Texture2D

const ROCK := Color8(26, 19, 27)
const ROCK2 := Color8(38, 28, 38)
const CUT := Color8(64, 52, 66)
const CUT2 := Color8(78, 64, 80)
const JOINT := Color8(40, 31, 42)
const FLOOR := Color8(96, 80, 92)
const FLOOR2 := Color8(116, 100, 110)
const RAIL := Color8(150, 136, 138)
const METAL := Color8(60, 54, 62)
const AMBER := Color(1.0, 0.72, 0.32)
const TEAL := Color(0.45, 0.95, 0.85)
const PILLARS := [330.0, 760.0]
const FRIEZE := Rect2(150, -230, 200, 120)       # (from the room's left / floor)
const CART := 470.0
const LIFT := 120.0
const MARGIN := 80.0
const VEINS := [Vector2(110, 28), Vector2(215, 44), Vector2(282, 22), Vector2(300, 100), Vector2(440, 36), Vector2(470, 104)]   # (art px, as painted)

var front: Node2D
var glow: Node2D
var clock := 0.0
var player: Player
var lift := 0.0           # how far the view is raised (so the room shows, not the rock under its floor)
var crystals: Array[Vector3] = []   # world x, y, size
var wheel_at := Vector2.ZERO
var wheel_r := 230.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var body := StaticBody2D.new()
	add_child(body)
	for w: Rect2 in [Rect2(room.position.x - 400, room.end.y, room.size.x + 800, 400), Rect2(room.position.x - 400, room.position.y - 400, room.size.x + 800, 400),
			Rect2(room.position.x - 400, room.position.y, 400, room.size.y), Rect2(room.end.x, room.position.y, 400, room.size.y)]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = w.size
		shape.shape = rect
		shape.position = w.get_center() - global_position
		body.add_child(shape)
	process_priority = 101        # after the region (which steadies the camera), so the lift holds
	player = get_tree().get_first_node_in_group("player") as Player
	var r := RandomNumberGenerator.new()
	r.seed = 4401
	wheel_at = Vector2(room.end.x - 150.0, room.end.y - 196.0)
	# crystal: veins in the walls, and a spill out of the cart
	for v: Vector2 in VEINS:
		for k in 3: crystals.append(Vector3(room.position.x + (v.x + [-6, 2, 7][k]) * 2.0, room.position.y + (v.y + [2, -3, 3][k]) * 2.0, [3.0, 5.0, 3.0][k]))
	for i in 7: crystals.append(Vector3(room.position.x + CART + 100.0 + r.randf_range(0, 110), room.end.y - r.randf_range(4, 12), r.randf_range(2, 3)))
	# real light, for the headlamp's dark: the spill, the frieze, two veins, the wheel's teeth
	for l in [[Vector2(CART + 90.0, -30.0), AMBER, 200.0, 1.0], [Vector2(FRIEZE.get_center().x, FRIEZE.get_center().y), TEAL, 170.0, 0.6],
			[Vector2(room.size.x * 0.3, -280.0), AMBER, 150.0, 0.55], [Vector2(room.size.x * 0.55, -300.0), AMBER, 150.0, 0.55],
			[Vector2(room.size.x - 260.0, -190.0), AMBER, 260.0, 0.9], [Vector2(arrival, -340.0), TEAL, 120.0, 0.4],
			[Vector2(200.0, -200.0), AMBER, 260.0, 0.3], [Vector2(560.0, -220.0), AMBER, 260.0, 0.3], [Vector2(900.0, -200.0), AMBER, 260.0, 0.3]]:
		var light := TimeOfDay.glow_light(l[1], l[2])
		light.energy = l[3]
		light.position = Vector2(room.position.x, room.end.y) + (l[0] as Vector2) - global_position
		add_child(light)
	front = Node2D.new()
	front.z_index = 3
	front.z_as_relative = false
	front.draw.connect(draw_front)
	add_child(front)
	glow = Node2D.new()
	glow.draw.connect(draw_glow)
	var holder := get_node_or_null(glow_layer)
	if holder: holder.add_child.call_deferred(glow)
	else: add_child(glow)

func _process(delta: float) -> void:
	clock += delta
	if player:
		var in_room := room.grow(20.0).has_point(player.global_position)
		var want := LIFT if in_room else 0.0
		if in_room or lift > 0.0:
			lift = move_toward(lift, want, delta * 260.0)
			if player.camera: player.camera.offset.y = -lift
	if get_viewport().get_camera_2d() and get_viewport().get_camera_2d().get_screen_center_position().distance_to(room.get_center()) < 2400.0:
		queue_redraw()
		glow.queue_redraw()

func at(x: float, y: float) -> Vector2:
	return Vector2(room.position.x + x, room.end.y + y) - global_position

func px(a: Vector2, b: Vector2, c: Color) -> void:
	draw_rect(Rect2(a.snapped(Vector2(2, 2)), b.snapped(Vector2(2, 2))), c)

func hash1(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)

func _draw() -> void:
	if back_texture: draw_texture_rect(back_texture, Rect2(room.position - global_position, room.size), false)

func draw_front() -> void:
	var o := room.position - global_position
	var far := 1800.0
	var top := minf(rock_top, room.position.y) - global_position.y
	# flat rock out past the painted surround (which has the ragged edge, the floor and the shaft's foot)
	fill(Rect2(o.x - far, top, room.size.x + far * 2.0, room.position.y - global_position.y - top), ROCK)
	fill(Rect2(o.x - far, o.y + room.size.y, room.size.x + far * 2.0, far), ROCK)
	fill(Rect2(o.x - far, o.y, far, room.size.y), ROCK)
	fill(Rect2(o.x + room.size.x, o.y, far, room.size.y), ROCK)
	var sx := o.x + arrival - 26.0
	front.draw_rect(Rect2(sx, top, 52, o.y - top), Color8(14, 10, 16))
	var ry := o.y - 110.0
	while ry > top:
		front.draw_rect(Rect2(sx + 6, ry, 40, 4), Color8(54, 43, 57))
		ry -= 30.0
	if front_texture: front.draw_texture_rect(front_texture, Rect2(o - Vector2(MARGIN, MARGIN), room.size + Vector2(MARGIN, MARGIN) * 2.0), false)

## a pixel disc on the 2 px grid
func pdisc(n: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	c = c.snapped(Vector2(2, 2))
	var y := -r
	while y <= r:
		var w := sqrt(maxf(r * r - y * y, 0.0))
		n.draw_rect(Rect2(c + Vector2(-w, y).snapped(Vector2(2, 2)), Vector2(w * 2.0, 2).snapped(Vector2(2, 2)).max(Vector2(2, 2))), col)
		y += 2.0

func pgem(n: CanvasItem, p: Vector2, h: float, col: Color) -> void:
	p = p.snapped(Vector2(2, 2))
	var y := -h
	while y <= h * 0.5:
		var w := (h - absf(y)) if y < 0.0 else (h * 0.5 - y) * 2.0
		w = maxf(floorf(w / 4.0) * 2.0, 0.0)
		n.draw_rect(Rect2(p + Vector2(-w, y), Vector2(w * 2.0 + 2.0, 2)), col)
		y += 2.0

func draw_glow() -> void:
	var g := global_position if glow.get_parent() == self else Vector2.ZERO
	var pulse := 0.75 + 0.25 * sin(clock * 1.7)
	for c in crystals:
		var p := Vector2(c.x, c.y) - g
		pdisc(glow, p, c.z * 3.0, Color(AMBER, 0.05 * pulse))
		pgem(glow, p, c.z * 2.0, Color(AMBER.lightened(0.15), 0.9))
		glow.draw_rect(Rect2((p + Vector2(-2, -c.z * 2.0 + 4.0)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(1, 0.95, 0.8, 0.6 + 0.4 * sin(clock * 3.0 + c.x)))
	# the wheel's teeth catch what light there is; its hub glyph glows on
	var wc := wheel_at - g
	for k in 24:
		var a := TAU * k / 24.0 + TAU / 48.0
		var b := (wc + Vector2.from_angle(a) * (wheel_r + 22.0)).snapped(Vector2(2, 2))
		glow.draw_rect(Rect2(b - Vector2(2, 2), Vector2(4, 4)), Color(AMBER, 0.35 + 0.35 * sin(clock * 2.0 + k)))
	for k in 16:
		var a := TAU * k / 16.0
		glow.draw_rect(Rect2((wc + Vector2.from_angle(a) * 22.0).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(TEAL, 0.55 * pulse))
	for q in [[-10, -8], [-6, -6], [-2, -4], [2, -2], [2, 2], [-2, 6], [-6, 10]]: glow.draw_rect(Rect2(wc + Vector2(q[0], q[1]), Vector2(4, 4)), Color(TEAL, 0.75 * pulse))
	# glyph bands on the pillars, the cart's band, the stones the frieze's figures carry
	for p in PILLARS:
		for k in 4:
			glow.draw_rect(Rect2(Vector2(room.position.x + p - 20.0 + k * 12.0, room.end.y - 194.0) - g, Vector2(2, 8)), Color(TEAL, 0.6 * pulse))
			glow.draw_rect(Rect2(Vector2(room.position.x + p - 18.0 + k * 12.0, room.end.y - 194.0 + (k % 3) * 2.0) - g, Vector2(4, 2)), Color(TEAL, 0.6 * pulse))
	var f := Vector2(room.position.x + 150.0, room.end.y - 230.0) - g
	for i in range(0, 8, 2):
		glow.draw_rect(Rect2(f + Vector2((4 + i * 8 + 5 - 4) * 2.0, (54 - i * 5 - 8) * 2.0), Vector2(6, 8)), Color(AMBER, 0.85 * pulse))
	for k in 5: glow.draw_rect(Rect2(f + Vector2((81 + k * 3) * 2.0, (7 - (1 if k % 2 else 0)) * 2.0), Vector2(4, 4)), Color(TEAL, 0.5 * pulse))
	var cb := Vector2(room.position.x + CART, room.end.y) - g
	for k in 26:
		var t := k / 25.0
		glow.draw_rect(Rect2((cb + Vector2(-20, -48).lerp(Vector2(80, -60), t)).snapped(Vector2(2, 2)), Vector2(4, 2)), Color(TEAL, 0.35 * pulse))

## the rock past the surround: the fill tile laid on the world grid (2 world px an art px), or flat colour without one
func fill(r: Rect2, col: Color) -> void:
	if fill_texture == null:
		front.draw_rect(r, col)
		return
	front.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	front.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	front.draw_texture_rect_region(fill_texture, Rect2(r.position / 2.0, r.size / 2.0), Rect2((r.position + global_position) / 2.0, r.size / 2.0))
	front.draw_set_transform(Vector2.ZERO)
