class_name LifePond extends Node2D
## A pond in a dip in the ground, dried up: cracked mud, dead reeds bent over. fill() brings the water back: it
## rises up the dip, the mud goes under, the reeds stand up green with cattails, lily pads open on the water (big
## enough to stand on, the way across), flowers come out on the banks, and at night fireflies drift over it.
## The water is shallow enough to wade through.

@export var terrain: NodePath
## The dip, left to right (world x), and where the water's surface comes up to when it is full (world y).
@export var x0 := 0.0
@export var x1 := 0.0
@export var surface := 0.0
## Where the lily pads float (world x).
@export var pads: PackedFloat32Array = []
@export var full := false

const SHALLOW := Color(0.376, 0.694, 0.71, 0.92)
const DEEP := Color(0.2, 0.47, 0.52, 0.97)
const FOAM := Color(0.86, 0.97, 0.96)
const MUD := Color8(126, 98, 72)
const MUD_DARK := Color8(92, 70, 52)
const MUD_CRACK := Color8(64, 48, 38)
const DRY := Color8(156, 128, 84)
const DRY_DARK := Color8(118, 92, 60)
const REED := Color8(40, 150, 112)
const REED_DARK := Color8(26, 110, 86)
const CATTAIL := Color8(110, 70, 46)
const PAD := Color8(52, 156, 92)
const PAD_DARK := Color8(32, 112, 70)

var ground: SmoothTerrain
var water_y := 0.0               # the water's top now (world y); the dip's lowest point when dry
var bottom := 0.0
var life := 0.0                  # 0 dry .. 1 alive
var clock := 0.0
var reeds: Node2D                # reeds and flowers: behind the player
var pad_bodies: Array[AnimatableBody2D] = []
var player: Player
var flies: Array[Vector3] = []
var splash: CPUParticles2D
var was_wet := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 5                  # the water over the player, who sinks into it
	z_as_relative = false
	ground = get_node_or_null(terrain) as SmoothTerrain
	player = get_tree().get_first_node_in_group("player") as Player
	bottom = surface
	var x := x0
	while x < x1:
		bottom = maxf(bottom, h(x))
		x += 4.0
	water_y = surface if full else bottom + 2.0
	life = 1.0 if full else 0.0
	reeds = Node2D.new()
	reeds.z_index = 4
	reeds.z_as_relative = false
	reeds.draw.connect(draw_reeds)
	add_child(reeds, false, Node.INTERNAL_MODE_FRONT)
	for px in pads:
		var b := AnimatableBody2D.new()
		b.sync_to_physics = true
		b.collision_layer = 255
		b.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(54, 8)
		shape.shape = rect
		shape.one_way_collision = true
		shape.position = Vector2(0, 2)
		shape.disabled = not full
		b.add_child(shape)
		add_child(b, false, Node.INTERNAL_MODE_FRONT)
		b.global_position = Vector2(px, water_y)
		pad_bodies.append(b)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 16: flies.append(Vector3(r.randf_range(x0, x1), r.randf_range(30.0, 110.0), r.randf() * TAU))
	splash = CPUParticles2D.new()
	splash.emitting = false
	splash.one_shot = true
	splash.explosiveness = 1.0
	splash.amount = 22
	splash.lifetime = 0.7
	splash.direction = Vector2.UP
	splash.spread = 30.0
	splash.initial_velocity_min = 100.0
	splash.initial_velocity_max = 240.0
	splash.gravity = Vector2(0, 650)
	splash.scale_amount_min = 2.0
	splash.scale_amount_max = 4.0
	splash.color = FOAM
	add_child(splash, false, Node.INTERNAL_MODE_FRONT)
	flakes = CPUParticles2D.new()
	flakes.emitting = false
	flakes.amount = 70
	flakes.lifetime = 0.8
	flakes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flakes.emission_rect_extents = Vector2(14, 4)
	flakes.direction = Vector2(-0.4, -1)
	flakes.spread = 35.0
	flakes.initial_velocity_min = 80.0
	flakes.initial_velocity_max = 230.0
	flakes.gravity = Vector2(0, 800)
	flakes.scale_amount_min = 2.0
	flakes.scale_amount_max = 4.0
	var chips := Gradient.new()
	chips.set_color(0, MUD)
	chips.set_color(1, FOAM)
	chips.add_point(0.5, MUD_DARK)
	flakes.color_initial_ramp = chips
	flakes.z_index = 6
	flakes.z_as_relative = false
	add_child(flakes, false, Node.INTERNAL_MODE_FRONT)

## Ground height at world x.
func h(x: float) -> float:
	if ground == null: return surface + 40.0
	return ground.height_at(x - ground.global_position.x) + ground.global_position.y

## Brings the water back: a sheet of it races in from the falls side across the dry bed, the crust breaking up and
## washing away behind it, then the pond fills over this many seconds.
func fill(seconds: float) -> void:
	if full: return
	full = true
	sweep_x = x1
	flakes.emitting = true
	var t := create_tween()
	t.tween_property(self, "sweep_x", x0 - 8.0, SWEEP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: flakes.emitting = false)
	var rise := create_tween().set_parallel()
	rise.tween_property(self, "water_y", surface, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).set_delay(SWEEP_SECONDS * 0.6)
	rise.tween_property(self, "life", 1.0, seconds * 1.2).set_trans(Tween.TRANS_SINE).set_delay(SWEEP_SECONDS * 0.6)

const SWEEP_SECONDS := 1.4
const CRUMBLE := 0.9                 # how long the crust takes to wash away once the water reaches it
var sweep_x := INF                   # how far the water has come across the bed (it comes from the right)
var wet_at := PackedFloat32Array()   # when the water reached each column of the crust (-1: not yet)
var mud_img: Image
var crumbling := false
var flakes: CPUParticles2D

## The crust where the water has reached it: its pixels go, in a crumbly order, with chips of it flying up at the
## water's front.
func crumble() -> void:
	if mud_img == null or sweep_x == INF: return
	var changed := false
	var w := mud_img.get_width()
	var any_left := false
	for px in w:
		var wx := mud_at.x + px * 2.0
		if wet_at[px] < 0.0:
			if wx >= sweep_x: wet_at[px] = clock + fposmod(sin(px * 4.1) * 91.3, 1.0) * 0.15
			else:
				any_left = true
				continue
		var age := (clock - wet_at[px]) / CRUMBLE
		if age < 0.0 or age > 1.3:
			continue
		any_left = true
		for py in mud_img.get_height():
			var c := mud_img.get_pixel(px, py)
			if c.a <= 0.0: continue
			var gate := fposmod(sin(floorf(px / 3.0) * 12.99 + floorf(py / 2.0) * 78.23) * 43758.5, 1.0)   # in small chunks
			if gate < age:
				mud_img.set_pixel(px, py, Color(0, 0, 0, 0))
				changed = true
	if changed: mud_tex.update(mud_img)
	crumbling = any_left
	flakes.global_position = Vector2(sweep_x, h(sweep_x) - 4.0)

func time() -> TimeOfDay:
	return get_tree().get_first_node_in_group("time_of_day") as TimeOfDay

func _physics_process(delta: float) -> void:
	clock += delta
	for i in pad_bodies.size():
		var b := pad_bodies[i]
		var shape := b.get_child(0) as CollisionShape2D
		shape.disabled = life < 0.45
		b.global_position = Vector2(pads[i] + roundf(sin(clock * 0.6 + i * 2.0) * 3.0), roundf(water_y + 1.0 + sin(clock * 1.4 + i) * 1.5))
	# a splash as the player drops into the water (it is shallow enough to wade)
	if player and water_y < bottom - 8.0:
		var p := player.global_position
		var wet := p.x > x0 and p.x < x1 and p.y > water_y + 4.0
		if wet and not was_wet and player.velocity.y > 150.0:
			splash.global_position = Vector2(p.x, water_y)
			splash.restart()
		was_wet = wet
	queue_redraw()
	reeds.queue_redraw()
	if sweep_x != INF and (crumbling or sweep_x > x0): crumble()

## The water: in bands, deeper down darker, filling the dip up to its top; a light line along the top, glints.
## Under it the mud of the dry pond, cracked, and fading as it comes back to life.
func _draw() -> void:
	# the pond's bed below the waterline: cracked, pale mud while it is dry, dark wet silt under the water
	if mud_tex == null: bake_mud()
	draw_texture_rect(mud_tex, Rect2(mud_at, mud_tex.get_size() * 2.0), false, Color(1, 1, 1).lerp(Color(0.62, 0.6, 0.55), life))
	draw_sheet()
	var x := 0.0
	if water_y >= bottom: return
	var bands := [[0.0, 10.0, SHALLOW], [10.0, 9999.0, DEEP]]
	for band in bands:
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		x = floorf(x0 / 4.0) * 4.0
		while x <= x1:
			var g := h(x)
			var a: float = water_y + band[0]
			var b: float = minf(water_y + band[1], g + 2.0)
			if b > a:
				top.append(Vector2(x, roundf(a)))
				low.append(Vector2(x, roundf(b)))
			x += 4.0
		if top.size() < 2: continue
		low.reverse()
		var poly := top + low
		draw_colored_polygon(poly, band[2])
	# the top line and some glints moving on it
	x = floorf(x0 / 4.0) * 4.0
	while x <= x1:
		if h(x) > water_y + 1.0:
			draw_rect(Rect2(x, roundf(water_y) - 1.0, 4, 2), Color(FOAM, 0.75))
			var gl := sin(x * 0.07 + clock * 1.6) * sin(x * 0.031 - clock * 0.9)
			if gl > 0.7: draw_rect(Rect2(x, roundf(water_y) + 4.0, 6, 2), Color(1, 1, 1, 0.45))
		x += 4.0
	# lily pads
	for i in pad_bodies.size():
		var k := clampf((life - 0.35) / 0.3, 0.0, 1.0)
		if k <= 0.0: continue
		var c := pad_bodies[i].global_position
		var w := 30.0 * k
		draw_set_transform(Vector2.ZERO)
		for yy in range(-3, 4):
			var span := roundf(w * sqrt(1.0 - (yy / 3.6) * (yy / 3.6)))
			draw_rect(Rect2(c.x - span, c.y + yy * 2.0 - 2.0, span * 2.0, 2), PAD if yy < 1 else PAD_DARK)
		draw_rect(Rect2(c.x + w * 0.3, c.y - 4.0, w * 0.5, 4), Color(SHALLOW, 1.0))     # its notch
		if i == 1 and k >= 1.0:                                                       # a flower on one
			draw_rect(Rect2(c.x - 8, c.y - 10, 8, 6), Color8(242, 160, 196))
			draw_rect(Rect2(c.x - 6, c.y - 12, 4, 4), Color8(255, 220, 236))
			draw_rect(Rect2(c.x - 5, c.y - 8, 2, 2), Color8(255, 230, 120))

## Reeds round the edge of the pond and flowers on its banks; fireflies at night once it is alive again.
func draw_reeds() -> void:
	var clumps := [x0 + 30.0, x0 + 58.0, x0 + 96.0, x1 - 100.0, x1 - 66.0, x1 - 34.0, (x0 + x1) * 0.5 - 40.0, (x0 + x1) * 0.5 + 70.0]
	for ci in clumps.size():
		var cx: float = clumps[ci]
		var g := h(cx)
		var in_water := g > surface + 6.0
		for b in 7:
			var bx := roundf((cx + (b - 3) * 5.0) / 2.0) * 2.0
			var tall := (18.0 + fposmod(b * 7.3 + ci * 3.1, 1.0) * 26.0) * (0.55 + 0.45 * life)
			var lean := (1.0 - life) * (6.0 + b) * (1.0 if b % 2 == 0 else -1.0) + sin(clock * 1.3 + bx * 0.05) * 2.0 * life
			var col := DRY.lerp(REED if b % 2 == 0 else REED_DARK, life)
			if in_water and life < 0.2: col = DRY_DARK
			var base := h(bx) + 2.0
			var steps := int(tall / 2.0)
			for s in steps:
				var ts := float(s) / steps
				var p := Vector2(bx + roundf(lean * ts * ts / 2.0) * 2.0, base - s * 2.0)
				reeds.draw_rect(Rect2(p, Vector2(2, 2)), col)
			if life > 0.6 and b % 3 == 0:                 # cattails
				var top := Vector2(bx + roundf(lean / 2.0) * 2.0, base - tall)
				reeds.draw_rect(Rect2(top + Vector2(-1, 0), Vector2(4, 8)), Color(CATTAIL, (life - 0.6) / 0.4))
	# flowers on the banks, above the water
	var k := clampf((life - 0.7) / 0.3, 0.0, 1.0)
	if k > 0.0:
		var cols := [Color8(242, 160, 196), Color8(255, 238, 150), Color8(240, 244, 255), Color8(190, 160, 250)]
		for i in 14:
			var fx := roundf(lerpf(x0 - 40.0, x1 + 30.0, fposmod(i * 0.618, 1.0)) / 2.0) * 2.0
			var g := h(fx)
			if g > surface - 3.0: continue
			reeds.draw_rect(Rect2(fx, g - 6.0 * k, 2, 6.0 * k), REED_DARK)
			reeds.draw_rect(Rect2(fx - 2, g - 6.0 * k - 4.0, 6, 4), Color(cols[i % 4], k))
	# fireflies over the living pond at night
	var t := time()
	var night := t.amount(TimeOfDay.NIGHT) + t.amount(TimeOfDay.DUSK) * 0.4 if t else 0.0
	var a := night * clampf((life - 0.5) * 2.0, 0.0, 1.0)
	if a > 0.02:
		for f in flies:
			var p := Vector2(f.x + sin(clock * 0.4 + f.z) * 40.0, surface - f.y + sin(clock * 0.9 + f.z * 2.0) * 14.0)
			var blink := 0.5 + 0.5 * sin(clock * 3.0 + f.z * 5.0)
			reeds.draw_circle(p, 6.0, Color(0.85, 1.0, 0.5, 0.15 * a * blink))
			reeds.draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(2, 2)), Color(0.92, 1.0, 0.6, a * blink))

var mud_tex: ImageTexture
var mud_at := Vector2.ZERO

## The dry bed, drawn once: mud in plates split by cracks (each pixel's two nearest jittered points: where they are
## nearly as near as each other, a crack), thinning out up the banks to the waterline.
func bake_mud() -> void:
	var top := surface - 2.0
	mud_at = Vector2(floorf(x0 / 2.0) * 2.0, floorf(top / 2.0) * 2.0)
	var w := int((x1 - mud_at.x) / 2.0) + 1
	var hgt := int((bottom - mud_at.y) / 2.0) + 20
	var img := Image.create(w, hgt, false, Image.FORMAT_RGBA8)
	var cell := Vector2(11, 6)                     # plate size (art pixels)
	var jitter := func(c: Vector2i) -> Vector2:
		var a := fposmod(sin(c.x * 127.1 + c.y * 311.7) * 43758.5, 1.0)
		var b := fposmod(sin(c.x * 269.5 + c.y * 183.3) * 43758.5, 1.0)
		return (Vector2(c) + Vector2(a, b)) * cell
	for px in w:
		var wx := mud_at.x + px * 2.0
		var g := roundf(h(wx) / 2.0) * 2.0
		var below := g - top
		if below <= 0.0: continue
		var deep := int(5.0 + 11.0 * clampf(below / 14.0, 0.0, 1.0))
		var gy := int((g - mud_at.y) / 2.0) - 1
		for d in deep:
			var py := gy + d
			if py < 0 or py >= hgt: continue
			var p := Vector2(px, d * 1.6)
			var home := Vector2i(floori(p.x / cell.x), floori(p.y / cell.y))
			var d1 := 1e9
			var d2 := 1e9
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var q: Vector2 = jitter.call(home + Vector2i(ox, oy))
					var dist := p.distance_to(q)
					if dist < d1:
						d2 = d1
						d1 = dist
					elif dist < d2: d2 = dist
			var c := MUD
			if d2 - d1 < 1.3: c = MUD_CRACK
			elif d2 - d1 < 2.4: c = MUD_DARK
			elif d == 0: c = DRY
			if d >= deep - 2: c = c.lerp(MUD_DARK.darkened(0.3), 0.6)
			img.set_pixel(px, py, c)
	if full and sweep_x == INF: img.fill(Color(0, 0, 0, 0))     # already full: the crust long gone
	mud_img = img
	wet_at.resize(w)
	wet_at.fill(-1.0)
	mud_tex = ImageTexture.create_from_image(img)

## The sheet of water racing over the bed ahead of the filling pond: thin, following the ground, foam churning at
## its front.
func draw_sheet() -> void:
	if sweep_x == INF or life >= 1.0: return
	var x := floorf(maxf(sweep_x, x0) / 2.0) * 2.0
	while x < x1:
		var g := roundf(h(x))
		if g > water_y + 2.0 or water_y >= bottom:          # not yet under the pond
			var th := 6.0 + 3.0 * sin(x * 0.11 - clock * 14.0)
			draw_rect(Rect2(x, g - th, 2, th + 2.0), SHALLOW)
			if fposmod(x * 0.5 + clock * 40.0, 9.0) < 2.0: draw_rect(Rect2(x, g - th, 2, 2), FOAM)
		x += 2.0
	if sweep_x > x0:                                          # the churning front
		var fx := roundf(sweep_x / 2.0) * 2.0
		var g := h(fx)
		for i in 7:
			var k := sin(clock * 22.0 + i * 1.9)
			draw_rect(Rect2(fx - 4.0 + i * 3.0, g - 10.0 - absf(k) * 8.0 - (i % 3) * 3.0, 4, 4), FOAM)
