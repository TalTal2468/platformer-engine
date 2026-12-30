class_name WinchPost extends Node2D
## A post on the edge of the gap with an arm out over it, for the winch that goes down to the last stake.
@export var out := 200.0
@export var tall := 170.0
func _ready() -> void: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _draw() -> void:
	draw_rect(Rect2(-8, -tall - 30, 16, tall + 32), HillsKit.INK)
	draw_rect(Rect2(-6, -tall - 28, 12, tall + 28), HillsKit.WOOD)
	draw_rect(Rect2(-6, -tall - 28, 4, tall + 28), HillsKit.WOOD.lightened(0.2))
	for k in int(out / 4.0) + 6:
		var p := Vector2(k * 4.0, -tall - 26.0 + 26.0 * k * 4.0 / (out + 24.0)).snapped(Vector2(2, 2))
		draw_rect(Rect2(p - Vector2(2, 1), Vector2(6, 4)), HillsKit.INK)
		draw_rect(Rect2(p - Vector2(1, 0), Vector2(4, 2)), HillsKit.STEEL)
	draw_rect(Rect2(-20, -tall - 4, out + 44, 14), HillsKit.INK)
	draw_rect(Rect2(-18, -tall - 2, out + 40, 10), HillsKit.WOOD)
	draw_rect(Rect2(-18, -tall - 2, out + 40, 4), Color8(236, 246, 253))
	for q: Array in [[-22, -8, 44, 10], [-14, -14, 28, 8]]: draw_rect(Rect2(q[0], q[1], q[2], q[3]), Color8(232, 243, 251))
