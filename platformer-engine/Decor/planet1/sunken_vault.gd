class_name SunkenVault extends Node2D
## Under the lake on the hidden trail, through the arch at the very bottom (too deep without the aquatics upgrade):
## a flooded vault, off on its own. The builders who stayed: rows of them asleep in the walls, standing, and in the
## middle the Keeper in a pillar of crystal. Swim up to it and its eyes open... then, one after another, everyone's.
## Draws the whole place itself (rock, alcoves, light, weed, fish) and makes its own walls; `room` is world pixels.

@export var room := Rect2()
@export var sleeper_closed: Texture2D
@export var sleeper_open: Texture2D
@export var wake_reach := 190.0
@export_multiline var wake_line := "...They didn't all leave. Some of them stayed. Down here. ...And they're awake."

const ROCK := Color8(12, 22, 24)
const ROCK2 := Color8(18, 34, 36)
const BACK := Color8(22, 48, 50)
const SILT := Color8(58, 70, 60)
const SILT2 := Color8(72, 86, 72)
const GLOW := Color(0.45, 0.95, 0.85)

var player: Player
var clock := 0.0
var woke := -1.0                       # seconds since the Keeper woke (below 0: asleep)
var alcoves: Array[Dictionary] = []    # {pos, scale, shade, delay}
var weeds: Array[Vector3] = []
var fish: Array[Dictionary] = []
var front: Node2D
var snow: Array[Vector3] = []          # specks drifting down through the water
var hanging: Array[Vector3] = []       # weed hanging from the roof
var crust: Array[Dictionary] = []      # barnacles and coral grown over the stone
var cracks: Array[PackedVector2Array] = []
var mounds: Array[Vector3] = []        # silt drifted up over the floor

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	var r := RandomNumberGenerator.new()
	r.seed = 2024
	# the walls round the room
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
	# three tiers of alcoves in the back wall, the higher ones further back (smaller, darker); woken outward from the middle
	var mid := room.get_center().x
	for tier in 3:
		var s: float = [1.0, 0.8, 0.62][tier]
		var y: float = room.end.y - 8.0 - tier * 118.0
		var step: float = 64.0 * s + 14.0
		var x := room.position.x + 50.0 + tier * 20.0
		while x < room.end.x - 40.0:
			if absf(x - mid) > 110.0 or tier > 0:
				# ages old: some have fallen out of their alcoves, some are gone, all half-buried in silt and crusted over
				var fate := r.randf()
				alcoves.append({"pos": Vector2(x, y), "scale": s, "shade": [0.62, 0.45, 0.32][tier], "delay": 0.6 + absf(x - mid) / 260.0 + tier * 0.5 + r.randf() * 0.3,
					"state": "gone" if fate < 0.1 else ("fallen" if fate < 0.22 else "standing"), "tilt": r.randf_range(-0.08, 0.08)})
			x += step
	for i in 70: snow.append(Vector3(r.randf(), r.randf(), r.randf_range(0.5, 1.0)))
	for i in 14: hanging.append(Vector3(room.position.x + r.randf() * room.size.x, r.randf_range(30, 110), r.randf() * TAU))
	for a in alcoves:
		for k in r.randi_range(1, 4):
			var s: float = a.scale
			crust.append({"p": (a.pos as Vector2) + Vector2(r.randf_range(-24, 24) * s, -r.randf_range(0, 110) * s), "r": r.randf_range(2, 5) * s, "c": [Color8(150, 110, 90), Color8(190, 120, 110), Color8(110, 150, 130), Color8(170, 170, 150)][r.randi() % 4]})
	for i in 7:
		var pts := PackedVector2Array()
		var p := Vector2(room.position.x + r.randf() * room.size.x, room.position.y + r.randf() * 60.0)
		for k in 7:
			pts.append(p)
			p += Vector2(r.randf_range(-18, 18), r.randf_range(14, 34))
		cracks.append(pts)
	var mx := room.position.x - 40.0
	while mx < room.end.x + 40.0:
		mounds.append(Vector3(mx, r.randf_range(60, 140), r.randf_range(14, 34)))
		mx += r.randf_range(70, 150)
	for i in 18: weeds.append(Vector3(room.position.x + r.randf() * room.size.x, r.randf_range(50, 150), r.randf() * TAU))
	for i in 40: fish.append({"p": room.position + Vector2(r.randf(), r.randf_range(0.2, 0.7)) * room.size, "v": Vector2(r.randf_range(-40, 40), 0), "t": r.randf() * TAU})
	# the water in front of everything, a little murky
	front = Node2D.new()
	front.z_index = 5
	front.z_as_relative = false
	front.draw.connect(draw_front)
	add_child(front)

func _physics_process(delta: float) -> void:
	clock += delta
	if player:
		var keeper := keeper_at()
		if woke < 0.0 and room.grow(8.0).has_point(player.global_position) and player.global_position.distance_to(keeper) < wake_reach:
			woke = 0.0
			Sfx.play(self, Sfx.boom(), -18.0)
			MiningState.say(self, wake_line)
	if woke >= 0.0: woke += delta
	if player and not room.grow(1200.0).has_point(player.global_position): return   # far away: keep the last frame
	# fish: drift in schools, scatter from the cadet
	for f in fish:
		var away := Vector2.ZERO
		if player:
			var d: Vector2 = f.p - (player.global_position + Vector2(0, -25))
			if d.length() < 120.0: away = d.normalized() * 260.0
		var want := Vector2(cos(clock * 0.4 + f.t) * 50.0, sin(clock * 0.9 + f.t) * 18.0) + away
		f.v = f.v.lerp(want, delta * 2.0)
		f.p += f.v * delta
		f.p = f.p.clamp(room.position + Vector2(20, 30), room.end - Vector2(20, 40))
	queue_redraw()
	front.queue_redraw()

func keeper_at() -> Vector2:
	return Vector2(room.get_center().x, room.end.y)

func _draw() -> void:
	var o := -global_position
	# rock all round, far past the room (it's off on its own: nothing else should show)
	draw_rect(Rect2(room.position - Vector2(1400, 900) + o, room.size + Vector2(2800, 1800)), ROCK)
	# the back wall: lighter near the top, where the light comes in
	var bands := 8
	for b in bands:
		var h := room.size.y / bands
		draw_rect(Rect2(room.position.x + o.x, room.position.y + b * h + o.y, room.size.x, h + 1), BACK.lerp(ROCK2, float(b) / bands))
	# old cracks running down it
	for c in cracks:
		var pts := c.duplicate()
		for i in pts.size(): pts[i] += o
		draw_polyline(pts, Color8(10, 20, 22), 3.0)
	# shafts of light from cracks in the roof, swaying, rippling
	for k in 4:
		var x := room.position.x + room.size.x * (0.15 + k * 0.23) + sin(clock * 0.5 + k) * 10.0
		var pts := PackedVector2Array([Vector2(x - 10, room.position.y), Vector2(x + 14, room.position.y), Vector2(x + 90, room.end.y), Vector2(x + 30, room.end.y)])
		for i in pts.size(): pts[i] += o
		draw_colored_polygon(pts, Color(0.6, 0.95, 0.85, 0.05 + 0.02 * sin(clock * 1.7 + k)))
	# the sleepers in their alcoves (some fallen, some gone), crusted over
	for a in alcoves:
		var s: float = a.scale
		var p: Vector2 = a.pos + o
		var size := Vector2(20, 52) * 2.0 * s
		var shade: float = a.shade
		draw_rect(Rect2(p - Vector2(size.x / 2.0 + 6, size.y + 10), Vector2(size.x + 12, size.y + 10)), Color8(8, 16, 18))
		var tint := Color(shade * 0.85, shade * 1.05, shade * 0.95)
		match a.state:
			"standing":
				var open: bool = woke >= a.delay
				draw_set_transform(p, a.tilt)
				draw_texture_rect(sleeper_open if open else sleeper_closed, Rect2(-Vector2(size.x / 2.0, size.y), size), false, tint)
				draw_set_transform(Vector2.ZERO)
				if open:
					var e := p + Vector2(0, -size.y + 7.0 * 2.0 * s)
					draw_rect(Rect2(e + Vector2(-4 * s - 2, -1), Vector2(3 * s + 1, 2)), GLOW)
					draw_rect(Rect2(e + Vector2(2 * s, -1), Vector2(3 * s + 1, 2)), GLOW)
			"fallen":
				# toppled forward out of the alcove, lying half in the silt
				draw_set_transform(p + Vector2(size.y * 0.45, -size.x * 0.3), PI / 2.0 - 0.12)
				draw_texture_rect(sleeper_closed, Rect2(-Vector2(size.x / 2.0, size.y), size), false, tint.darkened(0.25))
				draw_set_transform(Vector2.ZERO)
			"gone":
				draw_rect(Rect2(p + Vector2(-size.x / 2.0, -10 * s), Vector2(size.x, 10 * s)), Color8(60, 66, 62))
	for c in crust:
		var cp: Vector2 = c.p + o
		draw_circle(cp, c.r, c.c)
		draw_circle(cp + Vector2(-1, -1), c.r * 0.45, (c.c as Color).lightened(0.25))
	# weed hanging from the roof
	for w in hanging:
		var base := Vector2(w.x, room.position.y) + o
		var prev := base
		for seg in 7:
			var t := float(seg + 1) / 7.0
			var q := base + Vector2(sin(clock * 0.9 + w.z + t * 2.5) * 8.0 * t, w.y * t)
			draw_line(prev, q, Color(0.16, 0.4, 0.32, 0.9), 3.0 - t * 1.5)
			prev = q
	# the Keeper: twice the size, in a pillar of crystal, in front of everything
	var k := keeper_at() + o
	var ks := Vector2(20, 52) * 4.0
	var crystal := Rect2(k - Vector2(ks.x / 2.0 + 22, ks.y + 34), Vector2(ks.x + 44, ks.y + 34))
	draw_rect(crystal, Color(0.4, 0.9, 0.85, 0.08 + (0.08 if woke >= 0.0 else 0.0)))
	draw_texture_rect(sleeper_open if woke >= 0.0 else sleeper_closed, Rect2(k - Vector2(ks.x / 2.0, ks.y), ks), false, Color(0.8, 0.92, 0.88))
	draw_rect(crystal, Color(GLOW, 0.5), false, 2.0)
	# a crack right through the crystal, and growth on it
	draw_polyline(PackedVector2Array([crystal.position + Vector2(14, 0), crystal.position + Vector2(30, 60), crystal.position + Vector2(22, 110), crystal.position + Vector2(40, 170)]), Color(1, 1, 1, 0.3), 2.0)
	for i in 6: draw_circle(crystal.position + Vector2(crystal.size.x - 6 - i * 3, 20 + i * 9), 3.0, Color8(150, 110, 90))
	for i in 5:
		var hx := crystal.position.x + 10 + i * 6
		draw_line(Vector2(hx, crystal.position.y + 10), Vector2(hx + 20, crystal.position.y + 60), Color(1, 1, 1, 0.12), 2.0)
	if woke >= 0.0:
		var g := clampf(woke, 0.0, 1.0) * (0.5 + 0.2 * sin(clock * 3.0))
		draw_circle(k + Vector2(0, -ks.y + 28), 60.0, Color(GLOW, 0.12 * g))
	# a column that came down long ago, lying across the floor
	draw_set_transform(Vector2(room.position.x + room.size.x * 0.72, room.end.y - 14) + o, -0.18)
	draw_rect(Rect2(-90, -14, 180, 28), Color8(92, 98, 94))
	draw_rect(Rect2(-90, -14, 180, 6), Color8(110, 118, 112))
	for i in 6: draw_rect(Rect2(-80 + i * 30, -14, 3, 28), Color8(70, 76, 72))
	draw_rect(Rect2(-90, -16, 180, 4), Color8(40, 110, 84))
	draw_set_transform(Vector2.ZERO)
	# the floor: drifts of silt over everything, stones, and glowing weed swaying up from it
	draw_rect(Rect2(room.position.x + o.x, room.end.y - 8 + o.y, room.size.x, 12), SILT)
	for m in mounds:
		draw_set_transform(Vector2(m.x, room.end.y + 4) + o, 0.0, Vector2(1.0, m.z / m.y))
		draw_circle(Vector2.ZERO, m.y, SILT)
		draw_circle(Vector2(-m.y * 0.2, -m.y * 0.15), m.y * 0.7, SILT2)
		draw_set_transform(Vector2.ZERO)
	for w in weeds:
		var base := Vector2(w.x, room.end.y - 4) + o
		var prev := base
		for seg in 8:
			var t := float(seg + 1) / 8.0
			var p := base + Vector2(sin(clock * 1.3 + w.z + t * 3.0) * 10.0 * t, -w.y * t)
			draw_line(prev, p, Color(0.2, 0.55, 0.45, 0.9), 2.0)
			prev = p
		draw_rect(Rect2(prev - Vector2(2, 2), Vector2(4, 4)), Color(GLOW, 0.6 + 0.3 * sin(clock * 2.0 + w.z)))
	for f in fish:
		draw_rect(Rect2((f.p as Vector2).snapped(Vector2(2, 2)) + o, Vector2(4, 2)), Color(0.75, 1.0, 0.95, 0.75))

## In front of the cadet: the murk of deep water, thicker towards the edges, with specks drifting down through it.
func draw_front() -> void:
	var o := -global_position
	# the rock all round the vault (it's deep under the lake): no void past its walls or under its floor
	var far := 1600.0
	front.draw_rect(Rect2(room.position.x - far + o.x, room.end.y + 6.0 + o.y, room.size.x + far * 2.0, far), ROCK)
	front.draw_rect(Rect2(room.position.x - far + o.x, room.position.y - far + o.y, room.size.x + far * 2.0, far), ROCK)
	front.draw_rect(Rect2(room.position.x - far + o.x, room.position.y + o.y, far, room.size.y + 6.0), ROCK)
	front.draw_rect(Rect2(room.end.x + o.x, room.position.y + o.y, far, room.size.y + 6.0), ROCK)
	var k := 0
	var ex := 0.0
	while ex < room.size.x:
		var d := 4.0 + fposmod(sin(k * 12.9898) * 43758.5453, 1.0) * 10.0
		front.draw_rect(Rect2(room.position.x + ex + o.x, room.end.y + 6.0 - d * 0.5 + o.y, 8.0, d * 0.5 + 2.0), ROCK2)
		front.draw_rect(Rect2(room.position.x + ex + o.x, room.position.y + o.y, 8.0, d), ROCK)
		ex += 8.0
		k += 1
	front.draw_rect(Rect2(room.position.x + o.x, room.end.y + 6.0 + o.y, room.size.x, 2.0), SILT2)
	front.draw_rect(Rect2(room.position + o, room.size), Color(0.08, 0.32, 0.32, 0.16))
	for i in 6:
		var w := 40.0 + i * 30.0
		front.draw_rect(Rect2(room.position.x + o.x, room.position.y + o.y, w, room.size.y), Color(0.02, 0.06, 0.07, 0.08))
		front.draw_rect(Rect2(room.end.x - w + o.x, room.position.y + o.y, w, room.size.y), Color(0.02, 0.06, 0.07, 0.08))
	for s in snow:
		var y := fposmod(s.y + clock * 0.02 * s.z, 1.0)
		var x := s.x + sin(clock * 0.6 + s.y * 20.0) * 0.006
		front.draw_rect(Rect2((room.position + Vector2(x, y) * room.size + o).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.8, 0.9, 0.85, 0.35 * s.z))
