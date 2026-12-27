class_name BuilderStones extends Node2D
## A row of the builders' stones marking a way. Each one lights as the cadet comes near, and stays lit.

@export var spots: PackedVector2Array = []        # their feet (world)
@export var near := 420.0
const STONE := preload("res://Assets/Planet1/ruin_obelisk.png")
const HALO := preload("res://Assets/Planet1/cave_halo.png")
const GLOW := Color(0.36, 1.0, 0.86)
var lit: PackedFloat32Array = []
var awake: Array[bool] = []
var clock := 0.0
var step_time := 0.0
var player: Player
var glow: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	z_as_relative = false
	lit.resize(spots.size())
	for i in spots.size(): awake.append(false)
	glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	clock += delta
	for i in spots.size():
		if not awake[i] and player.global_position.distance_to(spots[i]) < near: awake[i] = true
		if awake[i]: lit[i] = move_toward(lit[i], 1.0, delta * 0.8)
	step_time += delta
	if step_time > 1.0 / 30.0:
		step_time = 0.0
		glow.queue_redraw()

func _draw() -> void:
	var s := STONE.get_size() * 2.0
	for q in spots: draw_texture_rect(STONE, Rect2(to_local(q) - Vector2(s.x / 2.0, s.y - 14.0), s), false, Color(0.86, 0.95, 1.0))

func draw_glow() -> void:
	for i in spots.size(): mark(glow, to_local(spots[i]) + Vector2(0, -128), 2.5, (0.12 + 0.88 * lit[i]) * (0.85 + 0.15 * sin(clock * 2.0 - i * 0.7)))

## The builders' sign: a ring with an eye in it.
static func mark(on: Node2D, at: Vector2, s: float, a: float) -> void:
	on.draw_texture_rect(HALO, Rect2(at - Vector2(51, 51) * s, Vector2(102, 102) * s), false, Color(GLOW, 0.4 * a))
	for k in 20: on.draw_rect(Rect2((at + Vector2.from_angle(TAU * k / 20.0) * 6.0 * s).snapped(Vector2(2, 2)), Vector2(s, s) * 1.2), Color(GLOW, a))
	on.draw_rect(Rect2((at - Vector2(s, s)).snapped(Vector2(2, 2)), Vector2(s, s) * 2.6), Color(0.9, 1.0, 0.97, a))
