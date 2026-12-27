class_name SpeedBelt extends StaticBody2D
## A moving walkway over the sand, this node: its top left corner. It carries whoever stands on it to the right, and whoever
## jumps off keeps the speed for a moment.

@export var long := 700.0
@export var pace := 320.0
@export var drop := 180.0                # how far down its legs go

var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -2
	constant_linear_velocity = Vector2(pace, 0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(long, 26)
	shape.shape = rect
	shape.position = Vector2(long / 2.0, 13)
	add_child(shape)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	for x in range(60, int(long) - 40, 200):                           # legs, like palms
		draw_rect(Rect2(x - 8, 26, 16, drop - 26), Color8(188, 128, 108))
		draw_rect(Rect2(x - 8, 26, 4, drop - 26), Color8(252, 214, 160))
		draw_rect(Rect2(x + 4, 26, 4, drop - 26), Color8(134, 84, 96))
		for k in 6: draw_rect(Rect2(x - 8 - (6 - k) * 8, 26 + k * 6, 16 + (6 - k) * 16, 6), Color8(188, 128, 108) if k % 2 else Color8(214, 152, 120))
		draw_rect(Rect2(x - 14, drop - 12, 28, 12), Color8(134, 84, 96))
		draw_rect(Rect2(x - 2, 70, 4, maxf(drop - 96.0, 0.0)), Color8(84, 240, 226))
	draw_rect(Rect2(0, 0, long, 26), Color8(58, 40, 98))
	draw_rect(Rect2(0, 0, long, 8), Color8(34, 24, 66))
	draw_rect(Rect2(0, 18, long, 8), Color8(188, 128, 62))
	draw_rect(Rect2(0, 18, long, 2), Color8(255, 206, 120))
	for x in range(0, int(long), 48):                                  # it runs
		var q := fposmod(x + clock * pace, long)
		for j in 4: draw_rect(Rect2(minf(floorf(q / 2.0) * 2.0 + j * 4, long - 6), j * 2, 6, 2), Color8(84, 240, 226))
		for j in 4: draw_rect(Rect2(minf(floorf(q / 2.0) * 2.0 + 16 - j * 4, long - 6), 10 + j * 2, 6, 2), Color(0.33, 0.94, 0.88, 0.45))
	for i in 12:                                                       # and takes the air along
		var u := fposmod(clock * 1.3 + i * 0.37, 1.0)
		draw_rect(Rect2(floorf(u * (long - 60.0) / 2.0) * 2.0, -8 - (i * 7) % 30, 30, 2), Color(1.0, 0.95, 0.8, 0.35 * sin(PI * u)))
