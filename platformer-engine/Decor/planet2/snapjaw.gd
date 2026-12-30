class_name Snapjaw extends Node2D
@warning_ignore_start("int_as_enum_without_cast")
## The kelp hunter. It patrols its patch in kicks and glides; when the cadet comes near it stops, coils back and opens
## its jaws (the warning), then lunges in a straight line. A bite costs air. Dodge sideways and it needs a moment.
## Its picture, kelp_fish_sheet.png, is 14 frames of 70 x 46 made from kelp_fish.png: 0-7 swimming, 8-9 the jaws opening,
## 10-12 lunging, 13 snapped shut.

@export var roam := 200.0
@export var sight := 290.0
@export var bite := 14.0
## If set (world px), it never leaves this.
@export var pen := Rect2()
## If set (world px), something there makes a noise: it goes to look, and takes hardly any notice of the cadet.
var lure := Vector2.INF
enum { CRUISE, WARN, LUNGE, REST }
const SHEET := preload("res://Assets/Planet2/kelp_fish_sheet.png")
const CELL := Vector2(70, 46)
const MOUTH := 48.0
var state := CRUISE
var t := 0.0
var clock := 0.0
var home := Vector2.ZERO
var way := 1.0
var face := 1.0                    # eases to `way`: turning round, it narrows and widens again
var speed := 0.0
var beat := 0.0                    # where in the tail's stroke it is
var dash := Vector2.ZERO
var bitten := false
var trail: Array[Array] = []       # where it was a moment ago, in a lunge
var ocean: Ocean
var ground: SeaFloor
var sprite: Sprite2D
var eye: Sprite2D

func _ready() -> void:
	home = position
	z_index = 3
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite = Sprite2D.new()
	sprite.texture = SHEET
	sprite.hframes = 14
	sprite.scale = Vector2(2, 2)
	add_child(sprite)
	eye = Sprite2D.new()
	eye.texture = preload("res://Assets/Planet1/cave_halo.png")
	eye.modulate = Color(1.0, 0.7, 0.25, 0.0)
	eye.scale = Vector2(0.4, 0.4)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	eye.material = m
	add_child(eye)

func _physics_process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ground == null: ground = get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	if ocean == null or ocean.player == null: return
	clock += delta
	t += delta
	var pl := ocean.player
	var me := pl.global_position + Vector2(0, -25)
	var to := me - global_position
	if to.length() > 1400.0: return
	var prey := pl.in_water and not pl.is_dead and pl.can_move and ocean.sheltered <= 0.0
	if lure != Vector2.INF and to.length() > 95.0: prey = false
	var tilt := 0.0
	var was := position
	match state:
		CRUISE, REST when lure != Vector2.INF:
			var there := lure + Vector2(cos(clock * 1.9) * 58.0, sin(clock * 1.9) * 30.0) - global_position
			speed = move_toward(speed, minf(250.0, there.length() * 4.0), 300.0 * delta)
			position += there.normalized() * speed * delta
			if absf(there.x) > 6.0: way = signf(there.x)
			tilt = lean(there) * 0.6
			if prey and t > 0.6: go(WARN)
		CRUISE:
			# a few strokes, then a glide
			var kick := 0.5 + 0.5 * sin(clock * 1.3 + home.x)
			speed = move_toward(speed, lerpf(44.0, 104.0, kick * kick), 120.0 * delta)
			position.x += way * speed * absf(face) * delta
			position.y = move_toward(position.y, home.y + sin(clock * 0.7) * 34.0, 46.0 * delta)
			tilt = cos(clock * 0.7) * 0.2 * way
			if (position.x - home.x) * way > roam: way = -way
			if prey and to.length() < sight and me.distance_to(home) < roam + sight and t > 0.6:
				go(WARN)
				Puff.burst(self, global_position + Vector2(way * MOUTH, 0), Vector2(4, 4), 8, Color8(200, 232, 255), 0.9, Vector2(10, 50), 180.0, -160.0, Vector2(2, 5), 0.8)
		WARN when not prey: go(CRUISE)
		WARN:
			if to.x != 0.0: way = signf(to.x)
			tilt = lean(to)
			position -= to.normalized() * 60.0 * maxf(1.0 - t / 0.45, 0.0) * delta      # coiling back
			if t > 0.6:
				dash = to.normalized() * 640.0
				bitten = false
				trail.clear()
				go(LUNGE)
				Puff.burst(self, global_position - to.normalized() * 50.0, Vector2(8, 14), 14, Color8(200, 232, 255), 0.8, Vector2(30, 120), 40.0, -120.0, Vector2(2, 6), 0.7, -to.normalized())
		LUNGE:
			tilt = lean(dash)
			position += dash * delta * clampf(1.4 - t * 1.6, 0.0, 1.0)
			if not bitten and prey and (global_position + Vector2(way * MOUTH, 0).rotated(tilt)).distance_to(me) < 46.0:
				bitten = true
				ocean.hurt(bite, global_position)
				t = maxf(t, 0.5)
			if t > 0.75: go(REST)
		REST:
			if t > 0.8:
				var back := home - position
				if absf(back.x) > 10.0: way = signf(back.x)
				speed = move_toward(speed, 80.0, 160.0 * delta)
				position = position.move_toward(home, speed * delta)
				tilt = lean(back) * 0.4 if back.length() > 10.0 else 0.0
			else: speed = 0.0
			if t > 2.4: go(CRUISE)
	if ground: position.y = minf(position.y, ground.height_at(position.x) - 40.0)
	position.y = maxf(position.y, 60.0)
	if pen.has_area(): global_position = global_position.clamp(pen.position, pen.end)
	face = move_toward(face, way, delta * (3.6 if state == CRUISE or state == REST else 9.0))
	# the picture: the tail beats as fast as it swims
	beat += delta * (3.0 + position.distance_to(was) / delta * 0.075)
	match state:
		WARN: sprite.frame = 8 if t < 0.16 else 9
		LUNGE: sprite.frame = 13 if bitten else 10 + int(clock * 16.0) % 3
		REST when t < 0.45: sprite.frame = 13
		_: sprite.frame = int(beat) % 8
	var shake := sin(clock * 46.0) * 0.16 * maxf(1.0 - t / 0.45, 0.0) if state == REST and bitten else 0.0       # worrying at it
	sprite.rotation = lerp_angle(sprite.rotation, tilt, 1.0 - exp(-14.0 * delta)) + shake
	sprite.scale = Vector2(2.0 * (signf(face) if face != 0.0 else 1.0) * maxf(absf(face), 0.3), 2.0)
	if state == WARN: sprite.scale *= Vector2(1.0 - 0.1 * minf(t / 0.3, 1.0), 1.0 + 0.06 * minf(t / 0.3, 1.0))
	if state == LUNGE and not bitten: sprite.scale *= Vector2(1.1, 0.94)
	sprite.position = Vector2(randf_range(-1.5, 1.5), 0) if state == WARN else Vector2.ZERO
	eye.position = Vector2(face * 22.0, -4.0).rotated(sprite.rotation)
	eye.modulate.a = move_toward(eye.modulate.a, 0.9 if state == WARN or (state == LUNGE and not bitten) else (0.4 if pen.has_area() else 0.0), delta * 4.0)
	if state == LUNGE or not trail.is_empty():
		if state == LUNGE: trail.append([global_position, sprite.rotation, sprite.scale, sprite.frame])
		if trail.size() > (10 if state == LUNGE else 0): trail.pop_front()
		queue_redraw()

## How far to pitch so that it points along `d`, the way it is facing.
func lean(d: Vector2) -> float:
	return clampf(d.angle() if way > 0.0 else -Vector2(-d.x, d.y).angle(), -0.8, 0.8)

func go(s: int) -> void:
	state = s
	t = 0.0

func _draw() -> void:                    # what the eye keeps of a lunge
	for i in range(0, trail.size(), 3):
		var g: Array = trail[i]
		draw_set_transform(((g[0] as Vector2) - global_position).snapped(Vector2(2, 2)), g[1], g[2])
		draw_texture_rect_region(SHEET, Rect2(-CELL / 2.0, CELL), Rect2(g[3] * CELL.x, 0, CELL.x, CELL.y), Color(0.7, 0.9, 1.0, 0.07 + 0.02 * i))
