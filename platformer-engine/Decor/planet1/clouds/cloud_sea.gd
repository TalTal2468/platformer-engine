class_name CloudSea extends Node2D
## The sea of clouds itself, in front of the feet of the cliffs. The node is its left end, at the height of the surface.
@export var wide := 15000.0
@export var hole := Vector2.ZERO           ## none from x to x: there it is moved by the Rime
var clock := 0.0
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
func _draw() -> void:
	var size := get_viewport_rect().size
	var to := get_viewport().get_canvas_transform().affine_inverse()
	var a := to_local(to * Vector2.ZERO)
	var b := to_local(to * size)
	if b.y < -60.0: return
	for layer in 4:
		var x := floorf(maxf(a.x, 0.0) / 16.0) * 16.0
		while x < minf(b.x, wide):
			var id := x / 16.0 + layer * 37.0
			if x < hole.x or x > hole.y:
				var top := layer * 46.0 + roundf((sin(id * 0.55 + clock * (0.5 + layer * 0.1)) * 9.0 + sin(id * 0.21 - clock * 0.3 + layer) * 13.0) / 4.0) * 4.0
				draw_rect(Rect2(x, top, 16, maxf(b.y - top, 0.0)), [Color(1, 1, 1, 0.86), Color8(236, 244, 252), Color8(214, 228, 244), Color8(194, 212, 236)][layer])
			x += 16.0
