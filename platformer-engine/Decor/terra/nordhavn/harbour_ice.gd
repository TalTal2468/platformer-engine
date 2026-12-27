@tool
class_name HarbourIce extends StaticBody2D
## The frozen harbour: this node is the left end of the ice's top. Solid to stand on; under it the water is dark.

const ICE := preload("res://Assets/earth/nordhavn/ice.png")
@export var length := 2000.0
@export var deep := 1200.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -4
	if Engine.is_editor_hint(): return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length, 200)
	shape.shape = rect
	shape.position = Vector2(length / 2.0, 100)
	add_child(shape)

func _draw() -> void:
	draw_rect(Rect2(0, 150, length, deep - 150), Color8(14, 30, 64))
	for i in 6: draw_rect(Rect2(0, 200 + i * 60, length, deep - 200 - i * 60), Color(0.02, 0.04, 0.12, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	draw_texture_rect_region(ICE, Rect2(0, 0, length / 2.0, 80), Rect2(global_position.x / 2.0, 0, length / 2.0, 80))
	draw_set_transform(Vector2.ZERO)
	for i in int(length / 210.0):                                  # snow blown together on it
		var x := 40.0 + i * 210.0 + 60.0 * fposmod(i * 0.618, 1.0)
		var w := 50.0 + 60.0 * fposmod(i * 0.377, 1.0)
		for k in 3: draw_rect(Rect2(roundf((x + k * 8.0) / 2.0) * 2.0, -2.0 - k * 2.0, roundf((w - k * 18.0) / 2.0) * 2.0, 4), Color8(214, 230, 248) if k else Color8(150, 176, 216))
