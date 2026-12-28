class_name Stingray extends Node2D
@warning_ignore_start("int_as_enum_without_cast")
## Lies under the sand of the seabed with only its eyes out, and wants to be left alone. Swim low over it and it bursts up,
## backs off and brings its tail over its back (the warning: the barb lights up). Stay close and it stings where the cadet
## was: that punctures the pack, so air goes at once, and then it leaks (Ocean.puncture). Leave it alone, or get stung, and
## it goes away from the cadet and under the sand somewhere else. It never comes after anybody.
## stingray.png is 10 frames of 72 x 48: 0-7 a wingbeat, 8-9 lying flat. The tail is drawn here.

@export var sight := 215.0
@export var roam := 170.0             # how far from its own place it lies down again
@export var sting := 9.0
@export var leak := 8.0             # seconds the pack leaks for
enum { BURIED, RISE, WIND, STRIKE, RECOVER, LEAVE }
const CLOSE := 145.0                # nearer than this, and it may sting
const PATIENCE := 0.75              # seconds of that it puts up with
const N := 20
const LINK := 7.0
const DARK := Color8(96, 77, 77)
const SKIN := Color8(146, 131, 131)
const STRIPE := Color8(124, 104, 104)
const PALE := Color8(199, 189, 189)
const HOT := Color8(255, 198, 144)
var state := BURIED
var t := 0.0
var clock := 0.0
var home_x := 0.0
var way := 1.0
var face := 1.0
var vel := Vector2.ZERO
var beat := 0.0
var curl := 0.0                    # how far the tail comes up and over
var reach := 0.0                   # 0 curled .. 1 stung out to `aim`
var aim := Vector2.ZERO            # (world)
var bother := 0.0                  # how long the cadet has been too close
var rest_x := 0.0
var hit := false
var tail := PackedVector2Array()
var ocean: Ocean
var ground: SeaFloor
var sprite: Sprite2D
var barb: Sprite2D

func _ready() -> void:
	home_x = position.x
	rest_x = home_x
	clock = fposmod(home_x, 7.0)
	way = 1.0 if fposmod(home_x, 2.0) < 1.0 else -1.0
	face = way
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite = Sprite2D.new()
	sprite.texture = preload("res://Assets/Planet2/stingray.png")
	sprite.hframes = 10
	sprite.scale = Vector2(2, 2)
	add_child(sprite)
	barb = Sprite2D.new()
	barb.texture = preload("res://Assets/Planet1/cave_halo.png")
	barb.modulate = Color(1.0, 0.6, 0.25, 0.0)
	barb.scale = Vector2(0.5, 0.5)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	barb.material = m
	add_child(barb)
	tail.resize(N + 1)

func go(s: int) -> void:
	state = s
	t = 0.0

## Away from the cadet (`side`: which way they are), but not far from its own place.
func flee(side: float) -> void:
	var off := -roam if side > 0.0 else roam
	if absf(home_x + off - position.x) < 60.0: off = 0.0
	rest_x = home_x + off
	go(LEAVE)

func sand(amount: int) -> void:
	Puff.burst(self, Vector2(global_position.x, ground.height_at(global_position.x) - 4.0), Vector2(48, 4), amount, Color8(176, 160, 132), 1.5, Vector2(20, 110), 80.0, 40.0, Vector2(2, 6), 0.75)

func _physics_process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ground == null: ground = get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	if ocean == null or ocean.player == null or ground == null: return
	clock += delta
	t += delta
	var pl := ocean.player
	var me := pl.global_position + Vector2(0, -25)
	var to := me - global_position
	if to.length() > 1400.0: return
	var prey := pl.in_water and not pl.is_dead and pl.can_move and ocean.sheltered <= 0.0
	var bed := ground.height_at(position.x)
	var slope := atan2(ground.height_at(position.x + 40.0) - ground.height_at(position.x - 40.0), 80.0)
	var tilt := clampf(vel.y / 260.0, -0.5, 0.5) * way
	var want := Vector2.ZERO
	var bend := 0.25
	match state:
		BURIED:
			position.y = bed + 1.0
			tilt = slope
			bend = 0.0
			vel = Vector2.ZERO
			if prey and to.length() < sight and to.y < 40.0 and t > 3.0:
				if to.x != 0.0: way = signf(to.x)
				bother = 0.0
				aim = Vector2.ZERO
				go(RISE)
				sand(34)
				Sfx.play_part(self, "sand", 0.0, 0.8, 1.7, 1.1)
		RISE:
			want = Vector2(way * -70.0, -150.0)
			if t > 0.45: go(WIND)
		WIND:                                                   # it faces what it is afraid of, and backs away from it
			want = Vector2(way * -34.0, 0)
			bend = 4.3
			if to.x != 0.0 and aim == Vector2.ZERO: way = signf(to.x)
			if to.length() < CLOSE: bother += delta
			elif aim == Vector2.ZERO: bother = maxf(bother - delta, 0.0)
			if bother > PATIENCE - 0.22 and aim == Vector2.ZERO: aim = me       # it has made up its mind: move now
			if bother > 0.0 and aim != Vector2.ZERO: bother += delta if to.length() >= CLOSE else 0.0
			if bother > PATIENCE:
				hit = false
				go(STRIKE)
			elif aim == Vector2.ZERO and (not prey or to.length() > sight + 25.0 or t > 2.6): flee(to.x)
		STRIKE:
			bend = 4.3
			reach = move_toward(reach, 1.0, delta / 0.11)
			if not hit and reach > 0.55 and prey and to_global(tail[N]).distance_to(me) < 42.0:
				hit = true
				ocean.hurt(sting, global_position, 300.0)
				ocean.puncture(leak)
				Sfx.play(self, TritusSfx.sting(), -8.0)
			if t > 0.3: go(RECOVER)
		RECOVER:
			bend = 0.6
			reach = move_toward(reach, 0.0, delta / 0.35)
			if t > 0.7:
				aim = Vector2.ZERO
				flee(to.x)
		LEAVE:
			var spot := Vector2(rest_x, ground.height_at(rest_x) - 6.0) - position
			want = spot.limit_length(1.0) * minf(230.0, 30.0 + spot.length() * 1.6)
			if absf(spot.x) > 14.0: way = signf(spot.x)
			if spot.length() < 12.0:
				go(BURIED)
				sand(26)
				Sfx.play_part(self, "sand", -9.0, 1.0, 1.4, 0.9)
	if state != BURIED:
		vel = vel.lerp(want, 1.0 - exp(-4.0 * delta))
		position += vel * delta
		position.y = minf(position.y, bed - (4.0 if state == LEAVE or state == RISE else 26.0))
	z_index = 1 if state == BURIED else 3                # under the sand's edge, or over it
	face = move_toward(face, way, delta * 4.5)
	beat += delta * (5.0 + vel.length() * 0.03 + (5.0 if state == RISE else 0.0)) * (0.45 if state == WIND else 1.0)
	if state == BURIED: sprite.frame = 9 if fposmod(clock, 3.7) < 0.14 else 8
	else: sprite.frame = int(beat) % 8
	sprite.scale = Vector2(2.0 * (signf(face) if face != 0.0 else 1.0) * maxf(absf(face), 0.35), 2.0)
	sprite.rotation = lerp_angle(sprite.rotation, tilt, 1.0 - exp(-8.0 * delta))
	curl = lerpf(curl, bend, 1.0 - exp(-(9.0 if state == WIND else 5.0) * delta))
	shape_tail()
	barb.position = tail[N]
	barb.modulate.a = move_toward(barb.modulate.a, 0.95 if state == WIND or state == STRIKE else 0.0, delta * 5.0)
	queue_redraw()

## The tail: from the back of the body it trails out behind, waving; `curl` brings it up and over the back, `reach` sends
## the end of it to `aim`.
func shape_tail() -> void:
	var p := Vector2(-42, 1)
	var end := (to_local(aim).rotated(-sprite.rotation) * Vector2(way, 1)).limit_length(190.0) if reach > 0.0 else Vector2.ZERO
	for i in N + 1:
		var k := float(i) / N
		var q := p
		if reach > 0.0: q = p.lerp(Vector2(-42, 1).lerp(Vector2(-70, -120), k).lerp(Vector2(-70, -120).lerp(end, k), k), reach)
		tail[i] = (q * Vector2(face, 1)).rotated(sprite.rotation)
		p += Vector2.from_angle(PI + curl * pow(k, 0.7) + sin(clock * 3.2 - i * 0.42) * (0.05 + 0.3 * k) * (0.15 if state == BURIED else 1.0)) * LINK

func _draw() -> void:
	for i in N:
		var a := tail[i]
		var b := tail[i + 1]
		var w := 8.0 if i < 4 else (6.0 if i < 9 else (4.0 if i < 15 else 2.0))
		var c := (SKIN if i % 4 < 2 else STRIPE) if i < 15 else DARK
		var steps := maxi(int(a.distance_to(b) / 3.0), 1)
		for s in steps:
			var at := (a.lerp(b, float(s) / steps) - Vector2(w, w) / 2.0).snapped(Vector2(2, 2))
			draw_rect(Rect2(at, Vector2(w, w)), c)
			if w > 4.0: draw_rect(Rect2(at + Vector2(0, w - 2.0), Vector2(w, 2)), DARK)
	var dir := (tail[N] - tail[N - 1]).normalized()          # the barb, saw-edged
	var hot := barb.modulate.a > 0.1
	for s in 7: draw_rect(Rect2((tail[N] + dir * s * 2.0).snapped(Vector2(2, 2)), Vector2(4, 4) if s in [1, 3] else Vector2(2, 2)), HOT if hot else PALE)
