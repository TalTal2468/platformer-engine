class_name Flare extends Node2D
## Lumen's flare: it drifts out, hangs there and burns. Hunters keep out of its light, and on land it is warm.

var player: Player
var left := 8.0
var reach := 200.0
var way := 1.0
var clock := 0.0
var from := Vector2.ZERO
var lamp: PointLight2D
var dark := 0.0                  # how dark the place is (0..1): a light in broad daylight only bleaches it

func _ready() -> void:
	from = global_position
	z_index = 7
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	lamp = TimeOfDay.glow_light(Color(1.0, 0.86, 0.6), reach * 1.7)
	add_child(lamp)

func _process(delta: float) -> void:
	clock += delta
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	var out := 1.0 - pow(1.0 - minf(clock / 0.7, 1.0), 3.0)
	global_position = from + Vector2(way * 130.0 * out, -30.0 * out + sin(clock * 1.6) * 6.0)
	lamp.energy = 2.4 * dark * minf(left / 1.2, 1.0) * (0.92 + 0.08 * sin(clock * 23.0))
	if player and not player.is_dead and player.global_position.distance_to(global_position) < reach:
		if player.in_water:
			var ocean := get_tree().get_first_node_in_group("ocean") as Ocean
			if ocean: ocean.sheltered = maxf(ocean.sheltered, 0.15)
		else: Field.suit_refill(0.09 * delta)
	queue_redraw()

func _draw() -> void:
	var k := minf(left / 1.2, 1.0)
	for i in 5: Pix.disc(self, Vector2.ZERO, reach * (0.86 - i * 0.16), Color(1.0, 0.72, 0.42, 0.045 * dark * k), 4.0)      # the water or the air round it, lit in rings
	for i in 4: Pix.disc(self, Vector2.ZERO, (36.0 - i * 8.0) * (0.9 + 0.1 * sin(clock * 11.0 + i)), Color(1.0, 0.7, 0.3, 0.12 * k), 2.0)
	Pix.disc(self, Vector2.ZERO, 8.0, Color(1.0, 0.95, 0.75, k), 2.0)
	for i in 60:                                              # how far it reaches
		if i % 3 == 2: continue
		draw_rect(Rect2((Vector2.from_angle(i * TAU / 60.0 + clock * 0.1) * reach / 2.0).floor() * 2.0, Vector2(4, 4)), Color(1.0, 0.8, 0.45, 0.35 * k))
	for i in 14:                                              # sparks falling off it
		var t := fposmod(clock * 0.9 + i * 0.37, 1.0)
		draw_rect(Rect2((Vector2(sin(i * 5.1) * 30.0 * t, t * t * 60.0) / 2.0).floor() * 2.0, Vector2(4, 4) * (1.0 - t * 0.5)), Color(1.0, 0.7, 0.3, (1.0 - t) * k))
