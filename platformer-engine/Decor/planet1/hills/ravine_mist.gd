class_name RavineMist extends Node2D
## Mist lying in a ravine, from its node down. Nobody sees the ground through it. (thick: the fog in the gorge, up to its edge.)
@export var wide := 1000.0
@export var tall := 900.0
@export var thick := false
var clock := 0.0
func _ready() -> void: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
func _draw() -> void:
	var c := Color8(201, 230, 224)
	for k in 5:
		var y := k * (46.0 if thick else 74.0)
		var x := 0.0
		while x < wide:
			var w := minf(32.0, wide - x)
			var h := snappedf(12.0 * sin(x * 0.011 + k * 2.1 + clock * (0.25 + 0.06 * k)) + 7.0 * sin(x * 0.029 - clock * 0.3 + k), 2.0)
			draw_rect(Rect2(x, y + h, w, tall - y - h), Color(c.lightened(0.12 * k / 4.0), (0.62 if thick else 0.34) if k < 4 else 1.0))
			x += w
