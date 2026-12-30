class_name WindVane extends Node2D
## A pod on a stalk: turned, it lets the other wind through (GustGarden asks for the key).
var way := 1.0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	for y in 14: draw_rect(Rect2(snappedf(2.0 * sin(y * 0.7), 2.0) - 4, -y * 6.0 - 6, 10, 6), Color8(0, 66, 44)); draw_rect(Rect2(snappedf(2.0 * sin(y * 0.7), 2.0) - 2, -y * 6.0 - 6, 4, 6), Color8(40, 148, 110))
	for k in 9:
		var u := k / 8.0
		var x := way * (-20.0 + u * 58.0)
		var h := 30.0 * (1.0 - u) + 6.0 + 3.0 * sin(clock * 7.0 + k)
		draw_rect(Rect2(snappedf(x, 2.0) - 4, -92 - snappedf(h / 2.0, 2.0) - 2, 10, snappedf(h, 2.0) + 4), Color8(60, 34, 20))
		draw_rect(Rect2(snappedf(x, 2.0) - 4, -92 - snappedf(h / 2.0, 2.0), 10, snappedf(h, 2.0)), Color8(238, 176, 74) if k % 2 else Color8(255, 224, 140))
