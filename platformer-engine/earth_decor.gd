extends Node2D
## Terra scenery behind the stations: hover planters, holograms and a maglev.

const TREE := preload("res://Assets/earth/tree.png")
var clock := 0.0

func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	# maglev rail on pylons
	for i in range(-3, 14):
		draw_rect(Rect2(i * 340.0 - 30.0, -236, 12, 240), Color8(170, 170, 170))
		draw_rect(Rect2(i * 340.0 - 30.0, -236, 4, 240), Color8(112, 106, 106))
	draw_rect(Rect2(-900, -240, 5000, 10), Color8(192, 192, 192))
	draw_rect(Rect2(-900, -234, 5000, 4), Color8(24, 140, 180))
	var head := fposmod(clock * 220.0, 5200.0) - 1000.0
	for i in 4:
		var x := head - i * 92.0
		draw_rect(Rect2(x, -268, 88, 28), Color8(214, 214, 214))
		draw_rect(Rect2(x + 8, -262, 72, 10), Color8(52, 50, 50))
		draw_rect(Rect2(x, -248, 88, 4), Color8(220, 190, 30))
	# hover planters between the stations, and a slowly turning holographic globe
	for i in range(-2, 12):
		var x := 310.0 + i * 340.0
		draw_texture(TREE, Vector2(x - 36, -112 + sin(clock * 1.6 + i) * 3.0))
	var c := Vector2(130, -150)
	var holo := Color(0.1, 0.55, 0.75, 0.85)
	draw_circle(c, 34.0, Color(0.5, 0.9, 1.0, 0.35))
	draw_arc(c, 34.0, 0.0, TAU, 24, holo, 2.0)
	for k in 3:
		var half := absf(sin(clock * 0.6 + k * PI / 3.0)) * 34.0
		draw_arc(c, maxf(half, 1.0), -PI / 2, PI / 2, 12, holo, 2.0)
	draw_line(c - Vector2(34, 0), c + Vector2(34, 0), holo, 2.0)
	draw_rect(Rect2(c.x - 3, -112, 6, 112), Color8(170, 188, 196))
