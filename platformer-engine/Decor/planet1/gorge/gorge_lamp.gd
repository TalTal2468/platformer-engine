class_name GorgeLamp extends Node2D
## One of ASTRA-4's lamps, on a crook. Where one burns there is ground to stand on: that was their rule for the fog.
@export var shine := 330.0
@export var flip := false
var clock := 0.0
var light := Node2D.new()                 # what burns: as bright at night as by day
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("gorge_lamp")
	light.material = GroveKit.light()
	light.draw.connect(burn)
	add_child(light)
	clock = global_position.x * 0.01
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
	light.queue_redraw()
func box(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(-x - w if flip else x, y, w, h), c)
func _draw() -> void:
	var sway := 2.0 * roundf(sin(clock * 1.6))
	box(-5, -88, 10, 90, HillsKit.INK); box(-3, -86, 6, 86, HillsKit.WOOD); box(-3, -86, 2, 86, HillsKit.WOOD.lightened(0.2))
	box(-5, -92, 34, 8, HillsKit.INK); box(-3, -90, 30, 4, HillsKit.WOOD)
	box(21 + sway / 2.0, -84, 2, 8, HillsKit.INK)
	var x := 12.0 + sway
	box(x, -78, 20, 28, HillsKit.INK); box(x + 2, -76, 16, 24, HillsKit.STEEL.darkened(0.25))
	for q: Array in [[-14, -6, 28, 8], [-10, -10, 18, 4]]: box(q[0], q[1], q[2], q[3], Color8(232, 243, 251))
func lit(x: float, y: float, w: float, h: float, c: Color) -> void: light.draw_rect(Rect2(-x - w if flip else x, y, w, h), c)
func burn() -> void:
	var x := 12.0 + 2.0 * roundf(sin(clock * 1.6))
	var f := 0.85 + 0.15 * sin(clock * 6.0) * sin(clock * 2.3)
	lit(x + 4, -72, 12, 16, Color8(255, 196, 92)); lit(x + 7, -68, 6, 10, Color8(255, 246, 206))
	for r: float in [20.0, 38.0, 62.0]: lit(x + 10 - r, -64 - r, r * 2, r * 2, Color(1.0, 0.78, 0.4, 0.09 * f))
