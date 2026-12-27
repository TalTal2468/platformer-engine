class_name SwimWater extends Node2D
## Water the cadet can swim in. Put the node at the top-left of the surface; `size` is the water's width and depth.
## While the cadet's middle is under the surface it sets player.in_water (the player swims), tints the cadet,
## and makes the effects: air bubbles from the back pack rising and popping at the surface, ripples where the
## cadet breaks the surface, and a splash of droplets leaping out.

@export var size := Vector2(1024, 512)
@export var tint := Color(0.72, 0.9, 1.0)
## How deep (px under the surface) the cadet can dive without the aquatics upgrade (player.aquatic); 0: no limit.
@export var max_depth := 0.0
@export var too_deep := "Too deep... the pressure's crushing the pack. I need better aquatic capabilities."
var warned := false

const BUBBLE := Color8(200, 232, 255)
var player: Player
var inside := false
var bubbles: Array[Dictionary] = []     # p, v, r, t
var rings: Array[Dictionary] = []       # x, t
var drops: Array[Dictionary] = []       # p, v, t
var puff := 0.0
var ripple := 0.0

func _ready() -> void:
	add_to_group("swim_water")
	z_index = 6
	z_as_relative = false
	process_physics_priority = -10      # before the player moves, so it swims from this frame on

func _physics_process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
		if player == null: return
	var mid := player.global_position + Vector2(0, -25) - global_position
	var now := mid.x > 0.0 and mid.x < size.x and mid.y > 6.0 and mid.y < size.y and not player.is_dead
	if now != inside:
		inside = now
		if now or is_equal_approx(player.water_top, global_position.y):
			player.in_water = now
			player.water_top = global_position.y
			player.anim.self_modulate = tint if now else Color.WHITE
		if not now and player.velocity.y < -150.0: splash(mid.x, 14)
		if now: ring(mid.x)
	if inside and max_depth > 0.0 and not player.aquatic and mid.y > max_depth:
		player.velocity.y = minf(player.velocity.y, -90.0)
		if not warned:
			warned = true
			MiningState.say(self, too_deep)
	if not inside: warned = false
	if inside:
		var facing := signf(player.player_visuals.scale.x) if player.player_visuals.scale.x != 0.0 else 1.0
		var moving := player.velocity.length() > 60.0
		puff -= delta
		if puff <= 0.0:
			puff = randf_range(0.08, 0.18) if moving else randf_range(0.35, 0.8)
			# out of the pack's vents, a few at a time: where the pack is with the cadet pitched over (on top, swimming)
			var pack := mid + on_body(Vector2(-18.0, randf_range(-8.0, 6.0)), facing)
			for k in (randi_range(1, 3) if moving else 1):
				bubbles.append({"p": pack + Vector2(randf_range(-3, 3), randf_range(-3, 3)), "v": Vector2(-facing * randf_range(10, 40), randf_range(-70, -40)), "r": [2.0, 2.0, 3.0, 4.0].pick_random(), "t": randf() * TAU})
			# the kicking feet churn up a little froth too
			if moving and randf() < 0.5: bubbles.append({"p": mid + on_body(Vector2(randf_range(-4.0, 6.0), 26.0), facing), "v": Vector2(-facing * 30.0, -30.0), "r": 2.0, "t": 0.0})
		# at the surface: ripples spreading from the cadet
		if mid.y < 40.0:
			ripple -= delta
			if ripple <= 0.0:
				ripple = 0.5 if moving else 0.9
				ring(mid.x)
	for k in range(bubbles.size() - 1, -1, -1):
		var b: Dictionary = bubbles[k]
		b.t = (b.t as float) + delta
		var v: Vector2 = b.v
		v.y = maxf(v.y - 90.0 * delta, -150.0)               # rising faster as they go
		v.x *= 1.0 - 2.0 * delta
		b.v = v
		b.p = (b.p as Vector2) + v * delta + Vector2(sin((b.t as float) * 7.0) * 0.6, 0)
		if (b.p as Vector2).y <= 2.0 or (b.p as Vector2).x < 0.0 or (b.p as Vector2).x > size.x:
			if (b.p as Vector2).y <= 2.0 and (b.r as float) >= 3.0: ring((b.p as Vector2).x, 0.5)
			bubbles.remove_at(k)
	for k in range(rings.size() - 1, -1, -1):
		rings[k].t = (rings[k].t as float) + delta
		if rings[k].t > 0.9: rings.remove_at(k)
	for k in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[k]
		d.t = (d.t as float) + delta
		var dv: Vector2 = d.v
		dv.y += 900.0 * delta
		d.v = dv
		d.p = (d.p as Vector2) + dv * delta
		if (d.p as Vector2).y > 0.0 and dv.y > 0.0:
			drops.remove_at(k)
	queue_redraw()

func ring(x: float, strength := 1.0) -> void:
	rings.append({"x": x, "t": 0.0, "s": strength})

func splash(x: float, n: int) -> void:
	for k in n:
		drops.append({"p": Vector2(x + randf_range(-10, 10), -2), "v": Vector2(randf_range(-150, 150), randf_range(-420, -200)), "t": 0.0})
	ring(x)

func _draw() -> void:
	var px := 2.0
	for b in bubbles:
		var p := ((b.p as Vector2) / px).floor() * px
		var r: float = b.r
		if r <= 2.0:
			draw_rect(Rect2(p, Vector2(px, px)), Color(BUBBLE, 0.85))
			continue
		var s := px * (r - 1.0)
		# a hollow ring with a glint
		draw_rect(Rect2(p + Vector2(px, 0), Vector2(s - px, px)), BUBBLE)
		draw_rect(Rect2(p + Vector2(px, s), Vector2(s - px, px)), BUBBLE)
		draw_rect(Rect2(p + Vector2(0, px), Vector2(px, s - px)), BUBBLE)
		draw_rect(Rect2(p + Vector2(s, px), Vector2(px, s - px)), BUBBLE)
		draw_rect(Rect2(p + Vector2(px, px), Vector2(px, px)), Color(1, 1, 1, 0.9))
	for rg in rings:
		var t: float = rg.t
		var w := roundf((6.0 + 60.0 * t) * (rg.s as float) / px) * px
		var a := (1.0 - t / 0.9) * 0.8
		var x: float = rg.x
		draw_rect(Rect2(Vector2(x - w - 8.0, -2.0).snapped(Vector2(px, px)), Vector2(8, px)), Color(1, 1, 1, a))
		draw_rect(Rect2(Vector2(x + w, -2.0).snapped(Vector2(px, px)), Vector2(8, px)), Color(1, 1, 1, a))
	for d in drops:
		draw_rect(Rect2(((d.p as Vector2) / px).floor() * px, Vector2(px, px) * 1.5), Color(0.86, 0.96, 1.0, 0.95))

## A point on the cadet's body (in the picture: x forward, y down, from its middle) to where it is in the water,
## with the cadet turned and facing as it is.
func on_body(p: Vector2, facing: float) -> Vector2:
	var q := p.rotated(player.anim.rotation)
	return Vector2(q.x * facing, q.y)
