class_name HeavySeed extends Node2D
## A seed of the big trees, for the bowls of a SeedPuzzle. Its weight shows as glowing notches.

@export_range(1, 6) var weight := 1
var home := Vector2.ZERO
var bowl: RootBowl = null
var carried := false
var bob := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	home = position
	z_index = 4

func size() -> float: return 13.0 + weight * 2.5

func _process(delta: float) -> void:
	bob += delta
	queue_redraw()

func _draw() -> void:                                       # stands on its node
	var r := size()
	var rows := int(r)
	for i in rows:
		var u := (i + 0.5) / rows * 2.0 - 1.0
		var half := snappedf(r * sqrt(1.0 - u * u) * (0.86 + 0.14 * u), 2.0)
		var y := -r * 2.0 + i * 2.0
		draw_rect(Rect2(-half - 2, y, half * 2 + 4, 2), Color8(52, 30, 26))
		draw_rect(Rect2(-half, y, half * 2, 2), Color8(150, 92, 52) if u < -0.1 else Color8(112, 64, 40) if u < 0.5 else Color8(80, 44, 32))
		draw_rect(Rect2(-half, y, half * 0.7, 2), Color(1.0, 0.86, 0.6, 0.22))
	draw_rect(Rect2(-4, -r * 2.0 - 6, 8, 8), Color8(0, 92, 59))
	draw_rect(Rect2(2, -r * 2.0 - 10, 8, 6), Color8(58, 176, 130))
	for k in weight:
		var at := Vector2((k % 3 - (minf(weight - k / 3 * 3, 3) - 1.0) / 2.0) * 10.0 - 2.0, -r - 4.0 + (k / 3) * 10.0 - (4.0 if weight > 3 else 0.0))
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(8, 8)), Color(1.0, 0.7, 0.3, 0.35))
		draw_rect(Rect2(at, Vector2(4, 4)), Color(1.0, 0.95, 0.75))
