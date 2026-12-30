class_name RootBowl extends Node2D
## A bowl grown out of a root, standing on the ground. What is in it pulls on the root (see SeedPuzzle).

var seeds: Array[HeavySeed] = []
var shake := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2

func weight() -> int: return seeds.reduce(func(a: int, s: HeavySeed) -> int: return a + s.weight, 0)

## Where the next seed goes.
func place(i: int) -> Vector2: return position + Vector2([0, -26, 26, -10, 14][i % 5], -44 - (i / 3) * 26)

func _process(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta * 3.0)
	queue_redraw()

func _draw() -> void:
	var y0 := roundf(3.0 * sin(shake * 18.0) * shake) * 2.0
	for r in 10:                                             # the bowl
		var half := snappedf(56.0 - 3.6 * r * r * 0.12 * 1.6 - r * 1.2, 2.0)
		draw_rect(Rect2(-half - 2, -46 + r * 3 + y0, half * 2 + 4, 4), Color8(62, 34, 34))
		draw_rect(Rect2(-half, -46 + r * 3 + y0, half * 2, 3), Color8(168, 90, 84) if r < 2 else Color8(126, 62, 62) if r < 6 else Color8(103, 55, 55))
		draw_rect(Rect2(-half, -46 + r * 3 + y0, 8, 3), Color8(190, 112, 98))
	for k in 5:                                              # its root goes into the ground
		draw_rect(Rect2(-20 + k * 2 - 2, -18 + k * 4, 40 - k * 4 + 4, 5), Color8(62, 34, 34))
		draw_rect(Rect2(-20 + k * 2, -18 + k * 4, 40 - k * 4, 5), Color8(126, 62, 62))
	for s: float in [-1.0, 1.0]: for k in 6: draw_rect(Rect2(s * (18 + k * 9) - 4, -4 + snappedf(4.0 * sin(k * 1.3), 2.0), 10, 6), Color8(103, 55, 55))
