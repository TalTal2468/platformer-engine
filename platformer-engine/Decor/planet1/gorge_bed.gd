class_name GorgeBed extends Node2D
## The bottom of the gorge pool, under the giant tree's waterfall: only seen by a cadet who can swim down there.
## A living riverbed: sand in drifts and ripples, mossy boulders and stones, shells, eelgrass and taller weed swaying
## in the current, moss up the cliff faces, light coming down in shafts, the falls churning bubbles in, little fish,
## and lily pads on the surface (those show from above too). Drawn on the art's 2 px grid, bluer the deeper it is.
## The node sits at 0,0; everything is world pixels.
## What never moves (sand, stones, shells, moss) is painted once; only what sways or swims is redrawn, and only while
## it is on screen.

@export var x0 := 0.0
@export var x1 := 0.0
@export var surface := 0.0
@export var bed := 0.0
## Where the waterfall comes in (world x, from..to).
@export var falls := Vector2.ZERO

const ROCKS := preload("res://Assets/Planet1/bed_rocks.png")
const SHELLS := preload("res://Assets/Planet1/bed_shells.png")
const ROCK_CUTS := [Rect2(0, 5, 24, 19), Rect2(25, 10, 18, 14), Rect2(45, 12, 14, 12), Rect2(56, 4, 28, 20), Rect2(83, 14, 13, 10)]
const SAND := Color8(150, 140, 104)
const SAND2 := Color8(176, 164, 122)
const SAND3 := Color8(124, 116, 88)
const WATER := Color(0.2, 0.47, 0.52)

var player: Player
var clock := 0.0
var rocks: Array[Dictionary] = []
var shells: Array[Vector3] = []
var grass: Array[Dictionary] = []
var fish: Array[Dictionary] = []
var pads: Array[Vector3] = []
var wall_moss: Array[Vector3] = []
var still: Node2D        # sand, boulders, shells, moss: painted once
var live: Node2D         # weed, bubbles, fish
var front: Node2D
var step_time := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	var r := RandomNumberGenerator.new()
	r.seed = 1700
	var x := x0 + 20.0
	while x < x1 - 20.0:
		rocks.append({"x": x, "cut": r.randi() % ROCK_CUTS.size(), "flip": r.randf() < 0.5})
		x += r.randf_range(60, 170)
	for i in 40: shells.append(Vector3(r.randf_range(x0, x1), r.randi() % 4, r.randf()))
	# eelgrass in clumps, a few tall weeds; greens from dark to bright
	for c in 20:
		var cx := r.randf_range(x0 + 10, x1 - 10)
		for k in r.randi_range(6, 12):
			grass.append({"x": cx + r.randf_range(-22, 22), "h": r.randf_range(30, 90) if r.randf() < 0.85 else r.randf_range(130, 210),
				"c": [Color8(48, 120, 76), Color8(70, 150, 84), Color8(40, 96, 70), Color8(96, 168, 92)][r.randi() % 4], "t": r.randf() * TAU})
	@warning_ignore("integer_division")
	for i in 24: fish.append({"p": Vector2(r.randf_range(x0, x1), r.randf_range(surface + 60, bed - 40)), "v": Vector2.ZERO, "t": r.randf() * TAU, "c": [Color8(220, 160, 90), Color8(200, 220, 230), Color8(240, 120, 90)][i / 8]})
	for i in 7: pads.append(Vector3(r.randf_range(x0 + 30, x1 - 30), r.randf_range(10, 16), r.randf()))
	for i in 40: wall_moss.append(Vector3(x0 + 2.0 if i % 2 == 0 else x1 - 6.0, r.randf_range(surface + 20, bed), r.randf_range(4, 14)))
	still = layer(draw_still)
	live = layer(draw_live)
	front = layer(draw_pads)
	front.z_index = 6
	front.z_as_relative = false

func layer(paint: Callable) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.draw.connect(paint)
	add_child(n)
	return n

## What the camera sees, in world pixels.
func view() -> Rect2:
	return get_canvas_transform().affine_inverse() * get_viewport_rect()

func _physics_process(delta: float) -> void:
	clock += delta
	if player and not Rect2(x0, surface, x1 - x0, bed - surface).grow(1200.0).has_point(player.global_position): return
	for f in fish:
		var away := Vector2.ZERO
		if player:
			var d: Vector2 = f.p - (player.global_position + Vector2(0, -25))
			if d.length() < 110.0: away = d.normalized() * 240.0
		var want := Vector2(cos(clock * 0.5 + f.t) * 46.0, sin(clock * 1.1 + f.t) * 14.0) + away
		f.v = f.v.lerp(want, delta * 2.0)
		f.p = (f.p + f.v * delta).clamp(Vector2(x0 + 12, surface + 30), Vector2(x1 - 12, bed - 20))

func _process(delta: float) -> void:
	step_time += delta
	if step_time < 1.0 / 30.0: return              # 30 times a second is plenty for pixel art
	step_time = 0.0
	var seen := view().grow(32.0)
	if not seen.intersects(Rect2(x0, surface - 12.0, x1 - x0, bed + 20.0 - surface)): return
	front.queue_redraw()
	if seen.end.y < surface: return
	queue_redraw()
	live.queue_redraw()

## The colour of something at depth y: it fades into the water the deeper it is.
func deep(c: Color, y: float) -> Color:
	return c.lerp(WATER, clampf((y - surface) / (bed - surface), 0.0, 1.0) * 0.45)

func cell(on: Node2D, p: Vector2, s: float, c: Color) -> void:
	on.draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(s, s)), c)

func dune(x: float) -> float:
	return bed + 2.0 - 6.0 * sin(x * 0.011) - 4.0 * sin(x * 0.029 + 1.0)

## Shafts of light, behind everything else down there.
func _draw() -> void:
	# shafts of light down from the surface, swaying with it
	for k in 5:
		var lx := x0 + (x1 - x0) * (0.1 + k * 0.2) + sin(clock * 0.6 + k) * 12.0
		draw_colored_polygon(PackedVector2Array([Vector2(lx, surface), Vector2(lx + 20, surface), Vector2(lx + 70, bed), Vector2(lx + 30, bed)]), Color(0.85, 1.0, 0.9, 0.05 + 0.02 * sin(clock * 1.3 + k)))

func draw_still() -> void:
	# moss and weed up the cliff faces
	for m in wall_moss:
		for k in int(m.z / 2.0): cell(still, Vector2(m.x + (2 if k % 3 == 0 else 0), m.y + k * 2), 2, deep(Color8(46, 118, 82), m.y))
	# the sand: drifts, a lighter crest, ripple lines
	var x := x0
	while x < x1:
		var top := dune(x)
		still.draw_rect(Rect2(Vector2(x, top).snapped(Vector2(2, 2)), Vector2(2, bed + 40 - top)), deep(SAND, top))
		still.draw_rect(Rect2(Vector2(x, bed + 40.0), Vector2(2, 40)), deep(SAND3, bed))
		still.draw_rect(Rect2(Vector2(x, bed + 80.0), Vector2(2, 480)), deep(Color8(70, 64, 56), bed))
		if int(x / 2.0) % 7 == 0: cell(still, Vector2(x, bed + 60.0 + 18.0 * sin(x * 0.13)), 4, deep(Color8(96, 90, 80), bed))
		cell(still, Vector2(x, top), 2, deep(SAND2, top))
		if int(x / 2.0) % 9 < 3: cell(still, Vector2(x, top + 8 + 4 * sin(x * 0.05)), 2, deep(SAND3, top))
		x += 2.0
	# boulders, sunk into the sand
	for rk in rocks:
		var cut: Rect2 = ROCK_CUTS[rk.cut]
		var size := cut.size * 2.0
		var at := Vector2(rk.x - size.x / 2.0, dune(rk.x) - size.y + 8.0).snapped(Vector2(2, 2))
		var src := cut
		if rk.flip: src = Rect2(cut.position.x + cut.size.x, cut.position.y, -cut.size.x, cut.size.y)
		still.draw_texture_rect_region(ROCKS, Rect2(at, size), src, deep(Color.WHITE, at.y))
	for s in shells:
		still.draw_texture_rect_region(SHELLS, Rect2(Vector2(s.x, dune(s.x) + 2.0 + s.z * 6.0).snapped(Vector2(2, 2)), Vector2(12, 12)), Rect2(s.y * 6, 0, 6, 6), deep(Color.WHITE, bed))

func draw_live() -> void:
	var seen := view().grow(24.0)
	# eelgrass and weed, swaying: blades of 2 px cells, thinning at the tip
	for g in grass:
		if g.x < seen.position.x or g.x > seen.end.x: continue
		var base := Vector2(g.x, dune(g.x) + 4.0)
		var steps := int(g.h / 4.0)
		for k in steps:
			var t := float(k) / steps
			var sway: float = sin(clock * 1.4 + g.t + t * 2.2) * 14.0 * t * t
			var p := base + Vector2(sway, -g.h * t)
			cell(live, p, 4 if t < 0.5 else 2, deep(g.c if k % 5 != 0 else (g.c as Color).lightened(0.2), p.y))
			if g.h > 120.0 and k % 6 == 3: cell(live, p + Vector2(4 if k % 12 == 3 else -6, 0), 4, deep((g.c as Color).darkened(0.1), p.y))
	# the falls churning bubbles down into the pool
	for k in 22:
		var t := fposmod(clock * 0.5 + k * 0.137, 1.0)
		var bx := falls.x + fposmod(k * 37.0, falls.y - falls.x) + sin(clock * 3.0 + k) * 6.0
		var by := surface + 8.0 + (1.0 - t) * 150.0 * (0.5 + 0.5 * fposmod(k * 0.61, 1.0))
		cell(live, Vector2(bx, by), 2 if k % 3 else 4, Color(0.9, 1.0, 1.0, 0.6 * t))
	for f in fish:
		var dir := -1.0 if f.v.x < 0.0 else 1.0
		cell(live, f.p, 2, f.c)
		cell(live, f.p + Vector2(2 * dir, 0), 2, f.c)
		cell(live, f.p - Vector2(2 * dir, 0), 2, (f.c as Color).darkened(0.3))

## Lily pads on the surface, bobbing, one or two with a flower (seen from above as well).
func draw_pads() -> void:
	for p in pads:
		var y := surface - 4.0 + sin(clock * 1.2 + p.z * 6.0) * 1.5
		var w: float = p.y * 2.0
		front.draw_rect(Rect2(Vector2(p.x - w / 2.0, y).snapped(Vector2(2, 2)), Vector2(w, 4)), Color8(60, 140, 80))
		front.draw_rect(Rect2(Vector2(p.x - w / 2.0 + 2, y).snapped(Vector2(2, 2)), Vector2(w - 8, 2)), Color8(90, 170, 96))
		front.draw_rect(Rect2(Vector2(p.x + 2, y).snapped(Vector2(2, 2)), Vector2(2, 4)), Color8(40, 100, 62))
		if p.z < 0.35:
			front.draw_rect(Rect2(Vector2(p.x - 4, y - 4).snapped(Vector2(2, 2)), Vector2(8, 4)), Color8(240, 170, 200))
			front.draw_rect(Rect2(Vector2(p.x - 2, y - 6).snapped(Vector2(2, 2)), Vector2(4, 2)), Color8(255, 210, 230))
