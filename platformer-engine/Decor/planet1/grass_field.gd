@tool
class_name GrassField extends Node2D
## A strip of grass and ferns on the ground. They sway in the wind and bend away when the player walks
## through. Put the node on the ground surface: the strip runs `width` pixels to the right of it.
## Each tuft bends row by row, one whole pixel at a time, so it stays crisp pixel art.

@export var texture: Texture2D = preload("res://Assets/Planet1/grass_tufts.png")
## Length of the strip in pixels.
@export var width := 256.0:
	set(v): width = v; build()
## Tufts per 32 pixels of ground.
@export var density := 1.2:
	set(v): density = v; build()
## Which pictures from the sheet to use (0-2 grass, 3-4 ferns, 5 flowers, 6 low clump).
@export var kinds := PackedInt32Array([0, 1, 2, 3, 4, 5, 6]):
	set(v): kinds = v; build()
## Change to get a different scatter.
@export var scatter_seed := 0:
	set(v): scatter_seed = v; build()
## How strongly the wind sways the tufts.
@export var wind := 1.0
## How far the tufts lean away from the player.
@export var push := 8.0
## Optional SmoothTerrain to stand on: each tuft then sits on the ground at its spot instead of in a straight line.
@export var terrain: NodePath:
	set(v): terrain = v; build()

const CELL := Vector2i(16, 24)
var tufts: Array[Dictionary] = []
var step_time := 0.0
## The stretch (node x) on screen at the last step: only those tufts move and get drawn.
var view_x := Vector2(-INF, INF)
var heights := {}
var clock := 0.0
var y_range := Vector2.ZERO    # highest and lowest tuft base, for the on-screen check

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build.call_deferred()      # after the terrain it may stand on is ready

## Scatters the tufts (the same every time for the same seed).
func build() -> void:
	if texture == null: return
	if heights.is_empty():
		var img := texture.get_image()
		if img.is_compressed(): img.decompress()
		@warning_ignore("integer_division")
		for kind in img.get_width() / CELL.x:
			var h := 0
			for y in CELL.y:
				for x in CELL.x:
					if img.get_pixel(kind * CELL.x + x, y).a > 0.0: h = maxi(h, CELL.y - y)
			heights[kind] = h
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter_seed
	tufts.clear()
	var ground: SmoothTerrain = get_node_or_null(terrain) if is_inside_tree() and not terrain.is_empty() else null
	y_range = Vector2.ZERO
	for i in int(width / 32.0 * density):
		var kind: int = kinds[rng.randi() % kinds.size()]
		var tx := roundf(rng.randf_range(4.0, maxf(4.0, width - 4.0)))
		var ty := 0.0
		if ground:
			var at := ground.to_local(to_global(Vector2(tx, 0)))
			var h := ground.height_at(at.x)
			if h != INF: ty = roundf(to_local(ground.to_global(Vector2(at.x, h))).y) + 3.0
		y_range = Vector2(minf(y_range.x, ty), maxf(y_range.y, ty))
		tufts.append({x = tx, y = ty, kind = kind, h = heights.get(kind, 12), bend = 0.0, speed = 0.0, flip = rng.randf() < 0.5})
	tufts.sort_custom(func(a, b): return a.x < b.x)
	queue_redraw()

func _process(frame_delta: float) -> void:
	if Engine.is_editor_hint() or not on_screen(): return
	# sways 30 times a second (plenty for pixel grass; the game runs at 60+), and only the tufts in view
	step_time += frame_delta
	if step_time < 1.0 / 30.0: return
	var delta := minf(step_time, 0.1)
	step_time = 0.0
	clock += delta
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	view_x = Vector2(view.position.x - global_position.x - 64.0, view.end.x - global_position.x + 64.0)
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var feet := Vector2.INF
	var walk := 0.0
	if player:
		feet = player.global_position
		walk = player.velocity.x
	var size := player.scale.x if player else 1.0
	for t in tufts:
		if t.x < view_x.x or t.x > view_x.y: continue
		var gx: float = global_position.x + t.x
		var touching := absf(feet.y - global_position.y - t.y) < 40.0 * size
		var target := wind * (0.8 * sin(clock * 1.7 + gx * 0.012) + 0.35 * sin(clock * 3.1 + gx * 0.05))
		if SwayTree.blast_power > 0.0:                # flattened by a blast of air
			target += SwayTree.blast_push(gx, clock) * 4.0
		var stiff := 60.0     # springs back slowly, so a ripple trails behind the player
		if touching:
			var dx := gx - feet.x
			var reach := 18.0 * size + absf(walk) * 0.02
			if absf(dx) < reach:
				var close := minf(1.0, 1.6 * (1.0 - absf(dx) / reach))
				target += (signf(dx) * push + walk * 0.015) * close
				stiff = 420.0   # but gets pushed aside at once
		target *= t.h / 16.0
		t.speed += (target - t.bend) * stiff * delta
		t.speed *= exp(-6.0 * delta)
		t.bend += t.speed * delta
	queue_redraw()

func on_screen() -> bool:
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	return view.grow(32.0).intersects(Rect2(global_position + Vector2(0, y_range.x - CELL.y), Vector2(width, y_range.y - y_range.x + CELL.y + 4)))

func _draw() -> void:
	for t in tufts:
		if t.x < view_x.x or t.x > view_x.y: continue
		var h: int = t.h
		var left: float = t.x - CELL.x / 2.0
		# rows that lean by the same whole pixel go down as one strip (a tuft at rest is a single draw)
		var row := 0
		while row < h:
			var shift := roundf(t.bend * pow(float(row + 1) / h, 2.0))
			var run := 1
			while row + run < h and roundf(t.bend * pow(float(row + run + 1) / h, 2.0)) == shift: run += 1
			var src := Rect2(t.kind * CELL.x, CELL.y - row - run, CELL.x, run)
			var dst := Rect2(left + shift, t.y - row - run, CELL.x, run)
			if t.flip: dst = Rect2(left + shift + CELL.x, t.y - row - run, -CELL.x, run)
			draw_texture_rect_region(texture, dst, src)
			row += run
