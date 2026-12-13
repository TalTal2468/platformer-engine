class_name SeedShip extends Node2D
## Deep inside the mountain, through a glyph at the back of an alcove: a cavern of old blue ice, and frozen into it one
## of the builders' seed ships, the kind the sanctum shows falling out of the storm. This one never flew home. Its hatch
## hangs open over a nav stone; one of them stands frozen beside it. Touch the stone and the whole cavern fills with
## the ship's star map: its course, still set, from ARCADIA out across the dark to a small yellow star... and the third
## world round it. Draws itself and makes its own walls; `room` is world pixels. The ship's heart is still warm.

@export var room := Rect2()
## The nav stone (a LoreTerminal): reading it wakes the map; closing it, the cadet works out where the course goes.
@export var console: NodePath
@export var sleeper: Texture2D
@export var rock_top := 0.0
## The painted cavern and ship (ship_back.png), and the mountain round it (ship_front.png, MARGIN world px bigger each side).
@export var back_texture: Texture2D
@export var front_texture: Texture2D
## A seamless tile (art px) for the rock past the painted surround, so it never ends in a flat colour.
@export var fill_texture: Texture2D
@export_multiline var realise := "Third planet, blue, one moon... that's home. They were going to Earth."

const ICE_DEEP := Color8(22, 40, 70)
const ICE := Color8(44, 78, 122)
const ICE_LITE := Color8(110, 160, 205)
const FROST := Color8(205, 230, 248)
const HULL := Color8(74, 66, 62)
const HULL2 := Color8(98, 88, 80)
const RIB := Color8(46, 40, 42)
const SHELL := Color8(34, 52, 82)        # the mountain round the cavern
const TEAL := Color(0.45, 0.95, 0.85)
const SUN := Color(1.0, 0.86, 0.4)
const LIFT := 150.0
const MARGIN := 80.0
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")

var front: Node2D
var holo_node: Node2D
var clock := 0.0
var player: Player
var lift := 0.0           # how far the view is raised (so the room shows, not the rock under its floor)
var holo := 0.0          # the map: 0 dark .. 1 up
var route := 0.0         # how much of the course has drawn
var woke := false
var told := false
var was_reading := false
var stars: Array[Vector3] = []
var map_light: PointLight2D
var ship_c := Vector2.ZERO
var stone := Vector2.ZERO        # the nav stone (world)
var pilot := Vector2.ZERO        # the one frozen beside the ship (world, feet)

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
	r.seed = 3003
	ship_c = Vector2(room.position.x + room.size.x * 0.5, room.end.y - 196.0)
	stone = Vector2(room.position.x + 740.0, room.end.y)
	pilot = Vector2(room.position.x + 1350.0, room.end.y)
	for i in 120: stars.append(Vector3(r.randf(), r.randf(), r.randf_range(0.3, 1.0)))
	# light: the ship's heart, still warm, through its hatch; the cavern's own cold glow; the map's, once it's up
	for l in [[stone + Vector2(20, -90), Color(1.0, 0.62, 0.32), 260.0, 0.9], [Vector2(room.position.x + 200.0, room.position.y + 120.0), ICE_LITE, 320.0, 0.45],
			[Vector2(room.end.x - 200.0, room.position.y + 120.0), ICE_LITE, 320.0, 0.45]]:
		var light := TimeOfDay.glow_light(l[1], l[2])
		light.energy = l[3]
		light.position = (l[0] as Vector2) - global_position
		add_child(light)
	map_light = TimeOfDay.glow_light(TEAL, 520.0)
	map_light.energy = 0.0
	map_light.position = Vector2(ship_c.x, room.position.y + 170.0) - global_position
	add_child(map_light)
	front = Node2D.new()
	front.z_index = 3
	front.z_as_relative = false
	front.draw.connect(draw_front)
	add_child(front)
	holo_node = Node2D.new()
	holo_node.z_index = 2
	holo_node.z_as_relative = false
	holo_node.draw.connect(draw_holo)
	add_child(holo_node)

func _process(delta: float) -> void:
	clock += delta
	if player:
		var in_room := room.grow(20.0).has_point(player.global_position)
		var want := LIFT if in_room else 0.0
		if in_room or lift > 0.0:
			lift = move_toward(lift, want, delta * 260.0)
			if player.camera: player.camera.offset.y = -lift
	var c := get_node_or_null(console)
	var reading := c != null and bool(c.get("reading"))
	if reading and not woke:
		woke = true
		Sfx.play(self, Sfx.boom(), -18.0)
	if was_reading and not reading and woke and not told:
		told = true
		MiningState.say(self, realise)
	was_reading = reading
	if woke:
		holo = move_toward(holo, 1.0, delta * 0.8)
		if holo >= 1.0: route = move_toward(route, 1.0, delta * 0.45)
	map_light.energy = 0.9 * holo
	var cam := get_viewport().get_camera_2d()
	if cam and cam.get_screen_center_position().distance_to(room.get_center()) < 2400.0:
		queue_redraw()
		holo_node.queue_redraw()

func px(a: Vector2, b: Vector2, c: Color) -> void:
	draw_rect(Rect2(a.snapped(Vector2(2, 2)), b.snapped(Vector2(2, 2))), c)

## The hull's outline: a long seed, pointed at both ends, fatter toward the back.
func hull_pts(c: Vector2, half: float, hh: float) -> PackedVector2Array:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 41:
		var u := i / 40.0
		var w := pow(sin(PI * u), 0.75) * (0.85 + 0.25 * u)
		var x := c.x - half + u * half * 2.0
		top.append(Vector2(x, c.y - hh * w).snapped(Vector2(2, 2)))
		bottom.append(Vector2(x, c.y + hh * 0.8 * w).snapped(Vector2(2, 2)))
	bottom.reverse()
	top.append_array(bottom)
	return top

func _draw() -> void:
	if back_texture: draw_texture_rect(back_texture, Rect2(room.position - global_position, room.size), false)
	# the nav stone's face wakes a little as you come near, before you touch it
	if not woke and player:
		var near := clampf(1.0 - player.global_position.distance_to(stone) / 260.0, 0.0, 1.0)
		var s := (stone - global_position + Vector2(0, -36)).snapped(Vector2(2, 2))
		for k in 8:
			var q := (s + Vector2.from_angle(TAU * k / 8.0 + clock * 0.5) * 8.0).snapped(Vector2(2, 2))
			draw_rect(Rect2(q, Vector2(2, 2)), Color(TEAL, (0.25 + 0.5 * near) * (0.7 + 0.3 * sin(clock * 3.0 + k))))

func draw_front() -> void:
	var o := room.position - global_position
	var far := 1800.0
	var top := minf(rock_top, room.position.y) - global_position.y
	fill(Rect2(o.x - far, top, room.size.x + far * 2.0, room.position.y - global_position.y - top), SHELL)
	fill(Rect2(o.x - far, o.y + room.size.y, room.size.x + far * 2.0, far), SHELL)
	fill(Rect2(o.x - far, o.y, far, room.size.y), SHELL)
	fill(Rect2(o.x + room.size.x, o.y, far, room.size.y), SHELL)
	if front_texture: front.draw_texture_rect(front_texture, Rect2(o - Vector2(MARGIN, MARGIN), room.size + Vector2(MARGIN, MARGIN) * 2.0), false)

## a pixel disc / ring on the 2 px grid
func pdisc(c: Vector2, r: float, col: Color) -> void:
	c = c.snapped(Vector2(2, 2))
	var y := -r
	while y <= r:
		var w := sqrt(maxf(r * r - y * y, 0.0))
		holo_node.draw_rect(Rect2(c + Vector2(-w, y).snapped(Vector2(2, 2)), Vector2(w * 2.0, 2).snapped(Vector2(2, 2)).max(Vector2(2, 2))), col)
		y += 2.0

func pring(c: Vector2, rx: float, ry: float, col: Color, n := 40) -> void:
	for q in n:
		var a := TAU * q / n
		holo_node.draw_rect(Rect2((c + Vector2(cos(a) * rx, sin(a) * ry)).snapped(Vector2(2, 2)), Vector2(2, 2)), col)

## The ship's star map over the cavern: a beam up from the stone, stars, ARCADIA, and the course drawing itself across
## to a yellow star with its worlds, the third one marked.
func draw_holo() -> void:
	if holo <= 0.0: return
	var flick := holo * (0.85 + 0.15 * sin(clock * 23.0)) * (0.6 if fmod(clock, 3.1) < 0.08 else 1.0)
	var g := global_position
	var mc := (Vector2(ship_c.x, room.position.y + 175.0) - g).snapped(Vector2(2, 2))
	var span := Vector2(room.size.x * 0.24, 85.0)
	var s := stone - g + Vector2(0, -58)
	# the beam: stepped, widening rows
	var y := 0.0
	while y < s.y - (mc.y + span.y):
		var t := y / (s.y - (mc.y + span.y))
		var w := lerpf(6.0, span.x * 0.6, t)
		holo_node.draw_rect(Rect2(Vector2(lerpf(s.x, mc.x, t) - w, s.y - y).snapped(Vector2(2, 2)), Vector2(w * 2.0, 2).snapped(Vector2(2, 2))), Color(TEAL, 0.07 * flick * (1.0 if int(y) % 8 else 1.6)))
		y += 2.0
	for st in stars:
		var p := mc + Vector2((st.x * 2.0 - 1.0) * span.x, (st.y * 2.0 - 1.0) * span.y)
		holo_node.draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(2, 2)), Color(TEAL.lightened(0.3), 0.7 * st.z * flick * (0.6 + 0.4 * sin(clock * 2.0 + st.x * 40.0))))
	var home := mc + Vector2(-span.x * 0.82, span.y * 0.35)
	var dest := mc + Vector2(span.x * 0.72, -span.y * 0.15)
	pdisc(home, 7.0, Color(0.5, 1.0, 0.6, flick))
	pdisc(home + Vector2(-2, -2), 3.0, Color(0.8, 1.0, 0.85, flick))
	pring(home, 13.0 + 2.0 * sin(clock * 3.0), 13.0 + 2.0 * sin(clock * 3.0), Color(0.5, 1.0, 0.6, 0.6 * flick), 20)
	holo_node.draw_string(FONT, (home + Vector2(-34, 30)).snapped(Vector2(2, 2)), "ARCADIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 1.0, 0.7, flick))
	# the course: a long dashed arc, drawing itself out
	var ctrl := (home + dest) / 2.0 + Vector2(0, -span.y * 1.1)
	var n := 70
	for i in int(n * route):
		if i % 3 == 2: continue
		var t := float(i) / n
		var a := home.lerp(ctrl, t).lerp(ctrl.lerp(dest, t), t)
		holo_node.draw_rect(Rect2(a.snapped(Vector2(2, 2)), Vector2(4, 2)), Color(TEAL, 0.9 * flick))
	if route < 0.98: return
	# where it goes: a small yellow star, eight worlds round it, the third one blue and marked
	var k := clampf((route - 0.98) / 0.02, 0.0, 1.0)
	pdisc(dest, 13.0, Color(SUN, 0.15 * flick * k))
	pdisc(dest, 8.0, Color(SUN, flick * k))
	for w in 8:
		var rr := 18.0 + w * 9.0
		pring(dest, rr, rr * 0.4, Color(TEAL, 0.25 * flick * k), 24 + w * 6)
		var ang := clock * (0.6 / (w + 1)) + w * 1.7
		var pp := dest + Vector2(cos(ang) * rr, sin(ang) * rr * 0.4)
		var col := Color(0.35, 0.65, 1.0) if w == 2 else Color(TEAL.lightened(0.2))
		pdisc(pp, 3.0 if w == 2 else 1.0, Color(col, flick * k))
		if w == 2:
			holo_node.draw_rect(Rect2((pp + Vector2.from_angle(clock * 2.0) * 7.0).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(1, 1, 1, flick * k))
			pring(pp, 9.0 + 2.0 * sin(clock * 4.0), 9.0 + 2.0 * sin(clock * 4.0), Color(1.0, 0.9, 0.5, 0.8 * flick * k), 16)

## the rock past the surround: the fill tile laid on the world grid (2 world px an art px), or flat colour without one
func fill(r: Rect2, col: Color) -> void:
	if fill_texture == null:
		front.draw_rect(r, col)
		return
	front.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	front.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	front.draw_texture_rect_region(fill_texture, Rect2(r.position / 2.0, r.size / 2.0), Rect2((r.position + global_position) / 2.0, r.size / 2.0))
	front.draw_set_transform(Vector2.ZERO)
