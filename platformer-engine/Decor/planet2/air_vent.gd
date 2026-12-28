class_name AirVent extends Node2D
## A crack in the seabed breathing out bubbles of air: swimming in them fills the pack, hunters keep away from them,
## and it is where the cadet comes back to after drowning. Put it on the ground.

@export var height := 190.0
const W := 34.0
var ocean: Ocean
var clock := 0.0
var step_time := 0.0
var bubbles: Node2D
static var told := false

func _ready() -> void:
	add_to_group("air_vents")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	z_as_relative = false
	var s := Sprite2D.new()
	s.texture = preload("res://Assets/Planet2/vent.png")
	s.scale = Vector2(2, 2)
	s.position = Vector2(0, -16)
	add_child(s)
	var halo := Sprite2D.new()
	halo.texture = preload("res://Assets/Planet1/cave_halo.png")
	halo.modulate = Color(0.6, 0.95, 1.0, 0.3)
	halo.scale = Vector2(1.4, 2.4)
	halo.position = Vector2(0, -height * 0.5)
	bubbles = Node2D.new()
	bubbles.z_index = 6
	bubbles.z_as_relative = false
	bubbles.draw.connect(draw_bubbles)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	bubbles.material = m
	halo.material = m
	add_child(halo)
	add_child(bubbles)

func _physics_process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean == null or ocean.player == null: return
	clock += delta
	var d := ocean.player.global_position + Vector2(0, -25) - global_position
	if absf(d.x) < W and d.y < 10.0 and d.y > -height - 20.0 and not ocean.player.is_dead:
		ocean.sheltered = 1.5
		ocean.breathe(Ocean.AIR * 0.55 * delta)
		ocean.respawn_at(global_position + Vector2(0, -50))
		if not told and not Letterbox.busy(self):
			told = true
			MiningState.say(self, "Air, straight out of the rock. The pack's filling up.")
	step_time += delta
	if step_time > 1.0 / 30.0:
		step_time = 0.0
		if d.length() < 1100.0: bubbles.queue_redraw()

func draw_bubbles() -> void:
	for i in 26:
		var t := fposmod(clock * (0.32 + 0.1 * fposmod(i * 0.37, 1.0)) + i * 0.618, 1.0)
		var p := Vector2(sin(clock * 2.0 + i * 1.9 + t * 5.0) * (4.0 + 14.0 * t) + sin(i * 4.7) * 8.0, -32.0 - t * height)
		var s := 2.0 * (1 + i % 3)
		var q := (p / 2.0).floor() * 2.0
		var c := Color(0.82, 0.96, 1.0, 0.9 * (1.0 - t * t))
		if s <= 2.0: bubbles.draw_rect(Rect2(q, Vector2(4, 4)), c)
		else:
			for r: Rect2 in [Rect2(2, 0, s, 2), Rect2(2, s + 2, s, 2), Rect2(0, 2, 2, s), Rect2(s + 2, 2, 2, s)]: bubbles.draw_rect(Rect2(q + r.position, r.size), c)
			bubbles.draw_rect(Rect2(q + Vector2(2, 2), Vector2(2, 2)), Color(1, 1, 1, c.a))
