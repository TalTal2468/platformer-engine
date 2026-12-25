class_name Sanctum extends Node2D
## The builders' sanctum, carved into the top of the mesa where the falls pour off. Behind the seal in the cliff face
## (smashed by a triple dash): a tunnel, then a shaft where the wind blows straight up (the builders made weather) and
## carries the cadet to a room under the river bed. At its end the Watcher, a stone head: walk up to it and its
## eyes open, and it lights a map of the stars across the walls: ARCADIA, and a line out to where they went.
## Draws the rooms' walls itself (they're holes carved in the ground); rects are in world pixels.

@export var tunnel := Rect2()
@export var shaft := Rect2()
@export var chamber := Rect2()
@export var watcher_closed: Texture2D
@export var watcher_open: Texture2D
## The Watcher's feet (world), and how close the cadet must come for it to wake.
@export var watcher_at := Vector2.ZERO
@export var wake_reach := 150.0
@export var lift_speed := 460.0
@export_multiline var wake_line := "It's a map of the stars... There's ARCADIA. And that line runs out to wherever they went."

const GLOW := Color(0.45, 0.95, 0.85)
const WALL := Color8(44, 42, 52)
const WALL2 := Color8(50, 48, 59)
const MORTAR := Color8(32, 30, 38)

var player: Player
var awake := 0.0
var woke := false
var clock := 0.0
var stars: Array[Vector2] = []
var streaks: Array[Vector3] = []
var cover: Node2D
const ATLAS := preload("res://Assets/Planet1/terrain.png")

func _ready() -> void:
	process_physics_priority = -10
	player = get_tree().get_first_node_in_group("player") as Player
	var r := RandomNumberGenerator.new()
	r.seed = 404
	for i in 46: stars.append(Vector2(r.randf(), r.randf()))
	for i in 16: streaks.append(Vector3(r.randf(), r.randf(), r.randf_range(0.6, 1.0)))
	# the ground over it, drawn in the terrain's own dirt, fading away while the cadet is inside
	cover = Node2D.new()
	cover.z_index = 2
	cover.z_as_relative = false
	cover.draw.connect(draw_cover)
	add_child(cover)

func _physics_process(delta: float) -> void:
	clock += delta
	if player == null: return
	var mid := player.global_position + Vector2(0, -25)
	# the updraft: strong low in the shaft, easing off near the top so the cadet hangs there and can step off
	if shaft.has_point(mid):
		var depth := (mid.y - shaft.position.y) / shaft.size.y
		var target := -lift_speed * clampf(depth / 0.3, 0.12, 1.0)
		player.velocity.y = move_toward(player.velocity.y, target, 2600.0 * delta)
		player.jumps = player.max_jumps - 1
	if not woke and chamber.has_point(mid) and mid.distance_to(watcher_at + Vector2(0, -40)) < wake_reach:
		woke = true
		Sfx.play(self, Sfx.boom(), -20.0)
		MiningState.say(self, wake_line)
	if woke: awake = minf(1.0, awake + delta * 0.5)
	var inside := false
	for rect: Rect2 in [tunnel, shaft, chamber]:
		if rect.grow(6.0).has_point(mid): inside = true
	cover.modulate.a = move_toward(cover.modulate.a, 0.0 if inside else 1.0, delta * 3.0)
	if tunnel.merge(shaft).merge(chamber).grow(1200.0).has_point(mid): queue_redraw()

func _draw() -> void:
	for rect in [tunnel, shaft, chamber]: wall(rect)
	# a band of glyphs along the top of the room
	var y := chamber.position.y + 10.0
	for x in range(int(chamber.position.x) + 12, int(chamber.end.x) - 8, 22):
		var on := 0.18 + 0.5 * awake
		draw_rect(Rect2(x, y, 8, 2), Color(GLOW, on))
		draw_rect(Rect2(x + 3, y - 4, 2, 10), Color(GLOW, on))
	# the wind in the shaft: streaks rising, and rings of light
	for s in streaks:
		var sy := fposmod(s.y - clock * 0.55 * s.z, 1.0)
		var p := Vector2(shaft.position.x + 6.0 + s.x * (shaft.size.x - 12.0), shaft.position.y + sy * shaft.size.y)
		draw_rect(Rect2(snappedf(p.x, 2.0), snappedf(p.y, 2.0), 2, 14 + 10 * s.z), Color(0.8, 1.0, 0.96, 0.28))
	for k in 3:
		var ry := shaft.end.y - fposmod(clock * 70.0 + k * shaft.size.y / 3.0, shaft.size.y)
		var a := 0.3 * sin(PI * (shaft.end.y - ry) / shaft.size.y)
		draw_rect(Rect2(shaft.position.x + 4, snappedf(ry, 2.0), shaft.size.x - 8, 2), Color(GLOW, a))
	# the star map, lit across the room's back wall once the Watcher wakes
	if awake > 0.0: star_map()
	# the Watcher
	var tex := watcher_open if woke else watcher_closed
	if tex:
		var size := tex.get_size() * 2.0
		var at := watcher_at - global_position
		if woke:
			var glow := 0.25 + 0.1 * sin(clock * 3.0)
			draw_circle(at + Vector2(0, -size.y * 0.55), 70.0, Color(GLOW, glow * 0.25 * awake))
		draw_texture_rect(tex, Rect2(at - Vector2(size.x / 2.0, size.y), size), false)

func wall(rect: Rect2) -> void:
	var r := Rect2(rect.position - global_position, rect.size)
	draw_rect(r, MORTAR)
	var bw := 24.0
	var bh := 12.0
	var row := 0
	var by := r.position.y
	while by < r.end.y:
		var bx := r.position.x - (bw / 2.0 if row % 2 == 1 else 0.0)
		var i := 0
		while bx < r.end.x:
			var b := Rect2(bx + 1, by + 1, bw - 2, bh - 2).intersection(r)
			if b.size.x > 0 and b.size.y > 0: draw_rect(b, WALL2 if (i + row) % 3 == 0 else WALL)
			bx += bw
			i += 1
		by += bh
		row += 1

func star_map() -> void:
	var area := Rect2(chamber.position - global_position + Vector2(16, 18), Vector2(chamber.size.x - 170, chamber.size.y - 60))
	var a := awake
	for i in stars.size():
		var p := area.position + stars[i] * area.size
		var tw := 0.5 + 0.5 * sin(clock * 2.0 + i)
		draw_rect(Rect2(snappedf(p.x, 2.0), snappedf(p.y, 2.0), 2, 2), Color(0.85, 1.0, 0.97, a * (0.35 + 0.45 * tw)))
	# ARCADIA, low on the left: a green world in a ring
	var home := area.position + Vector2(area.size.x * 0.08, area.size.y * 0.78)
	draw_circle(home, 6.0, Color(0.35, 0.8, 0.5, a))
	draw_arc(home, 11.0, 0, TAU, 24, Color(GLOW, a * 0.8), 2.0)
	# where they went: far up on the right, under a turning ring of glyphs
	var there := area.position + Vector2(area.size.x * 0.92, area.size.y * 0.12)
	draw_circle(there, 4.0, Color(1, 1, 1, a))
	for k in 6:
		var ang := clock * 0.6 + k * TAU / 6.0
		draw_rect(Rect2(there + Vector2(cos(ang), sin(ang)) * 16.0 - Vector2(2, 2), Vector2(4, 4)), Color(GLOW, a))
	# the line between, drawn out a dash at a time, and one more world marked along the way
	var n := 24
	for k in int(n * a):
		if k % 2 == 1: continue
		draw_line(home.lerp(there, float(k) / n), home.lerp(there, float(k + 1) / n), Color(GLOW, a * 0.9), 2.0)
	var stop := home.lerp(there, 0.5) + Vector2(0, 10)
	draw_circle(stop, 4.0, Color(0.8, 0.5, 0.35, a))
	draw_arc(stop, 8.0, 0, TAU, 16, Color(GLOW, a * 0.5 * (0.6 + 0.4 * sin(clock * 4.0))), 2.0)

## The dirt over the rooms, tile for tile like the terrain round it (the first tiles of the tunnel are left open:
## the mouth shows in the cliff face once the seal is gone).
func draw_cover() -> void:
	var mouth := Rect2(tunnel.position + Vector2(48, 0), tunnel.size - Vector2(48, 0))
	for rect: Rect2 in [mouth, shaft, chamber]:
		var r := Rect2(rect.position - global_position, rect.size)
		for ty in range(floori(r.position.y / 32.0), ceili(r.end.y / 32.0)):
			for tx in range(floori(r.position.x / 32.0), ceili(r.end.x / 32.0)):
				var cell := Rect2(tx * 32, ty * 32, 32, 32).intersection(r)
				if cell.size.x <= 0.0 or cell.size.y <= 0.0: continue
				var row := 1 if ty == -56 else 3          # the dirt row under the grass, then deep dirt
				var src := Rect2(posmod(tx, 2) * 32 + cell.position.x - tx * 32, row * 32 + cell.position.y - ty * 32, cell.size.x, cell.size.y)
				cover.draw_texture_rect_region(ATLAS, cell, src)
