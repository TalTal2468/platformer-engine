class_name HideDome extends Node2D
## Mason underwater: a dome of light round the cadet. Nothing that hunts can find what is in it, nothing can sting it.

var player: Player
var left := 4.0
var clock := 0.0

func _ready() -> void:
	z_index = 7
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m

func _process(delta: float) -> void:
	clock += delta
	left -= delta
	if left <= 0.0 or player == null or player.is_dead or not player.in_water:
		Field.domed = 0.0
		queue_free()
		return
	Field.domed = left
	var ocean := get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean: ocean.sheltered = maxf(ocean.sheltered, 0.15)
	global_position = player.global_position + Vector2(0, -26)
	queue_redraw()

func _draw() -> void:
	if left < 1.0 and fmod(left, 0.2) < 0.08: return
	var r := 58.0 * minf(clock / 0.15, 1.0)
	Pix.disc(self, Vector2.ZERO, r, Color(0.3, 0.8, 1.0, 0.1), 2.0)
	for k in 72:
		var a := k * TAU / 72.0
		var lit := pow(fposmod(k / 18.0 - clock * 0.7, 1.0), 3.0)
		draw_rect(Rect2((Vector2.from_angle(a) * r / 2.0).floor() * 2.0 - Vector2(2, 2), Vector2(4, 4)), Color(0.45, 0.92, 1.0, 0.4 + 0.6 * lit))
	for k in 8:
		var a := k * TAU / 8.0 + clock * 0.4
		draw_rect(Rect2((Vector2.from_angle(a) * r / 2.0).floor() * 2.0 - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.75, 0.4, 0.9))
