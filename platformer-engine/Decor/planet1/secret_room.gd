class_name SecretRoom extends Node2D
## A hidden place carved into the ground (the rects are holes in the terrain). Draws its own back walls, and covers
## itself with the terrain's own grass and dirt, tile for tile, until the cadet is inside: from outside it's just
## ground. Subclasses add what's in it (override draw_inside / tick). Rects are world pixels; the node sits at 0,0.

@export var rooms: Array[Rect2] = []
## The row (tiles) of the ground's surface over it, for the grass and dirt band at the top of the cover.
@export var surface_row := 0
## 0: bare earth (a cave), 1: the builders' temple: old stone blocks, a carved frieze, pillars.
@export var style := 0
## Temple pillars standing in it: world x, and the floor they stand on (world y).
@export var pillars: Array[Vector2] = []
## How long (s) the cover takes to fade.
@export var fade := 0.35
## A material for the cover, so it matches the ground around it (e.g. the granite near the storm canyon).
@export var cover_material: Material

const ATLAS := preload("res://Assets/Planet1/terrain.png")
const TEMPLE_WALL := preload("res://Assets/Planet1/temple_wall.png")
const TEMPLE_FRIEZE := preload("res://Assets/Planet1/temple_frieze.png")
const TEMPLE_PILLAR := preload("res://Assets/Planet1/temple_pillar.png")
const EARTH := Color8(42, 28, 26)
const EARTH2 := Color8(52, 36, 32)
const WALL := Color8(44, 42, 52)
const WALL2 := Color8(50, 48, 59)
const MORTAR := Color8(32, 30, 38)
const GLOW := Color(0.45, 0.95, 0.85)

var player: Player
var cover: Node2D
var front: Node2D
var clock := 0.0
var inside := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	cover = Node2D.new()
	cover.z_index = 2
	cover.material = cover_material
	cover.z_as_relative = false
	cover.draw.connect(draw_cover)
	add_child(cover)
	front = Node2D.new()
	front.z_index = 4
	front.z_as_relative = false
	front.draw.connect(draw_front)
	add_child(front)
	setup()

func setup() -> void: pass
func tick(_delta: float) -> void: pass
func draw_inside() -> void: pass
func draw_front() -> void: pass

func mid() -> Vector2:
	return player.global_position + Vector2(0, -25) if player else Vector2.INF

func _physics_process(delta: float) -> void:
	clock += delta
	inside = false
	if player:
		for r in rooms:
			if r.grow(6.0).has_point(mid()): inside = true
	cover.modulate.a = move_toward(cover.modulate.a, 0.0 if inside else 1.0, delta / fade)
	tick(delta)
	# only animate it while the cadet is anywhere near (a far-off room keeps its last frame: it costs nothing)
	if player and bounds().grow(1200.0).has_point(player.global_position):
		queue_redraw()
		front.queue_redraw()

func bounds() -> Rect2:
	var b := rooms[0] if not rooms.is_empty() else Rect2()
	for r in rooms: b = b.merge(r)
	return b

func _draw() -> void:
	for r in rooms:
		if style == 1: temple(r)
		else: earth(r)
	draw_inside()

func earth(r: Rect2) -> void:
	draw_rect(r, EARTH)
	# lumps and stones in the earth, fixed by position
	for y in range(int(r.position.y), int(r.end.y), 16):
		for x in range(int(r.position.x), int(r.end.x), 16):
			var h := SmoothTerrain.hash1(x * 0.13 + y * 0.71)
			if h > 0.7: draw_rect(Rect2(x, y, 16, 8).intersection(r), EARTH2)
			elif h < 0.06: draw_rect(Rect2(x + 4, y + 4, 6, 4).intersection(r), Color8(70, 62, 58))

func bricks(r: Rect2) -> void:
	draw_rect(r, MORTAR)
	var row := 0
	var by := r.position.y
	while by < r.end.y:
		var bx := r.position.x - (12.0 if row % 2 == 1 else 0.0)
		var i := 0
		while bx < r.end.x:
			var b := Rect2(bx + 1, by + 1, 22, 10).intersection(r)
			if b.size.x > 0 and b.size.y > 0: draw_rect(b, WALL2 if (i + row) % 3 == 0 else WALL)
			bx += 24.0
			i += 1
		by += 12.0
		row += 1

func draw_cover() -> void:
	var done := {}
	for r in rooms:
		for ty in range(floori(r.position.y / 32.0), ceili(r.end.y / 32.0)):
			for tx in range(floori(r.position.x / 32.0), ceili(r.end.x / 32.0)):
				var band := ty - surface_row
				if band < 0: continue
				var tile := Rect2(tx * 32, ty * 32, 32, 32)
				for other in rooms:
					var cell := tile.intersection(other)
					if cell.size.x <= 0.0 or cell.size.y <= 0.0: continue
					var key := Rect2i(cell)
					if done.has(key): continue
					done[key] = true
					var row: int = [0, 5, 1][band] if band < 3 else 3
					var src := Rect2(posmod(tx, 2) * 32 + cell.position.x - tile.position.x, row * 32 + cell.position.y - tile.position.y, cell.size.x, cell.size.y)
					cover.draw_texture_rect_region(ATLAS, cell, src)

## Old temple stonework: the wall tile laid on the world grid (2 world px an art pixel), a carved frieze along the top
## of anything tall enough, shadow gathering at the top and bottom; then the pillars.
func temple(r: Rect2) -> void:
	var t := 128.0
	for ty in range(floori(r.position.y / t), ceili(r.end.y / t)):
		for tx in range(floori(r.position.x / t), ceili(r.end.x / t)):
			var tile := Rect2(tx * t, ty * t, t, t)
			var cell := tile.intersection(r)
			if cell.size.x <= 0.0 or cell.size.y <= 0.0: continue
			draw_texture_rect_region(TEMPLE_WALL, cell, Rect2((cell.position - tile.position) / 2.0, cell.size / 2.0))
	if r.size.y >= 128.0:
		var fy := r.position.y + 8.0
		var x := floorf(r.position.x / 128.0) * 128.0
		while x < r.end.x:
			var band := Rect2(x, fy, 128, 24).intersection(r)
			if band.size.x > 0.0: draw_texture_rect_region(TEMPLE_FRIEZE, band, Rect2((band.position.x - x) / 2.0, 0, band.size.x / 2.0, 12))
			x += 128.0
	for k in 4:
		draw_rect(Rect2(r.position.x, r.position.y + k * 6, r.size.x, 6), Color(0.05, 0.04, 0.08, 0.28 - k * 0.06))
		draw_rect(Rect2(r.position.x, r.end.y - (k + 1) * 8, r.size.x, 8), Color(0.05, 0.04, 0.08, 0.3 - k * 0.07))
	for p in pillars:
		if r.has_point(p + Vector2(0, -4)):
			var h := minf(176.0, p.y - r.position.y)
			draw_texture_rect_region(TEMPLE_PILLAR, Rect2(p.x - 18, p.y - h, 36, h), Rect2(0, 88 - h / 2.0, 18, h / 2.0))
