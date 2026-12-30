class_name WinchBeams extends Node2D
## What ASTRA-4's winches hang from: a beam driven into the wall, with a stay above it. One for each: x, y where it leaves the rock,
## how far it goes, and 1 if it goes to the left.
@export var beams := PackedVector4Array()
func _ready() -> void: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _draw() -> void:
	for b in beams:
		var s := -1.0 if b.w > 0.5 else 1.0
		var at := Vector2(b.x, b.y)
		var n := int((b.z + 24.0) / 4.0)
		for k in n:                                                  # the stay
			var p := at + Vector2(s * k * 4.0, -70.0 + 66.0 * k / n)
			draw_rect(Rect2(p.snapped(Vector2(2, 2)) - Vector2(2, 1), Vector2(6, 4)), HillsKit.INK)
			draw_rect(Rect2(p.snapped(Vector2(2, 2)) - Vector2(1, 0), Vector2(4, 2)), HillsKit.STEEL)
		var x := at.x if s > 0.0 else at.x - b.z - 24.0
		draw_rect(Rect2(x, at.y - 2, b.z + 24.0, 16), HillsKit.INK)
		draw_rect(Rect2(x, at.y, b.z + 24.0, 12), HillsKit.WOOD)
		draw_rect(Rect2(x, at.y, b.z + 24.0, 4), Color8(236, 246, 253))
		for k in int(b.z / 90.0) + 1: draw_rect(Rect2(x + 30 + k * 90, at.y - 2, 10, 16), HillsKit.STEEL.darkened(0.2))
		draw_rect(Rect2(at.x + s * 6.0 - 8.0, at.y - 80, 16, 104), HillsKit.INK)
		draw_rect(Rect2(at.x + s * 6.0 - 6.0, at.y - 78, 12, 100), HillsKit.STEEL.darkened(0.25))
