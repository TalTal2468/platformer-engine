class_name Jelly extends Node2D
## A jelly pulsing slowly up and down, lit from inside. Its trailing arms sting: that costs air.

@export var travel := 130.0
@export var tint := Color(1, 1, 1)
@export var size := 2.0
var clock := 0.0
var home := Vector2.ZERO
var wait := 0.0
var step_time := 0.0
var ocean: Ocean

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	home = position
	clock = fposmod(home.x * 0.37 + home.y * 0.11, 30.0)
	z_index = 4
	z_as_relative = false
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m

func _physics_process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean == null or ocean.player == null: return
	clock += delta
	wait -= delta
	position = home + Vector2(sin(clock * 0.17) * 60.0, sin(clock * 0.22) * travel - absf(sin(clock * 1.5)) * 10.0)
	var d := ocean.player.global_position + Vector2(0, -25) - global_position
	if d.length() > 1100.0: return
	if wait <= 0.0 and not Wildlife.friend("jelly") and absf(d.x) < 14.0 * size and d.y > -10.0 * size and d.y < 44.0 * size and ocean.player.can_move and not ocean.player.is_dead:
		wait = 1.2
		ocean.hurt(9.0, global_position, 260.0)
		Sfx.play(self, TritusSfx.sting(), -14.0)
	step_time += delta
	if step_time > 1.0 / 30.0:
		step_time = 0.0
		queue_redraw()

func _draw() -> void:
	var flash := clampf(wait, 0.0, 1.0)
	var c := tint.lerp(Color(1.6, 1.6, 1.6), flash)
	draw_texture_rect(preload("res://Assets/Planet1/cave_halo.png"), Rect2(-60.0 * size, -60.0 * size, 120.0 * size, 120.0 * size), false, Color(0.8 * c.r, 0.5 * c.g, c.b, 0.28))
	for arm in 6:
		var x := (arm - 2.5) * 3.6
		for k in 17:
			var sway := sin(clock * 1.6 - k * 0.35 + arm) * k * 0.22
			draw_rect(Rect2(((Vector2(x + sway, 6.0 + k * (2.0 + (arm % 3) * 0.3)) * size) / 2.0).floor() * 2.0, Vector2(4, 4) if k % 4 else Vector2(6, 4)), Color(0.86, 0.6, 1.0, 0.75 - k * 0.04) * c)
	var frame := [0, 1, 2, 1][int(clock * 2.6) % 4] as int
	draw_texture_rect_region(preload("res://Assets/Planet2/jelly.png"), Rect2(-14.0 * size, -10.0 * size, 28.0 * size, 20.0 * size), Rect2(frame * 28, 0, 28, 20), c)
