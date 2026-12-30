@tool
class_name GorgeGround extends HillsGround
## The gorge's rock: the foothills' stone in cold light, with snow where there was grass, and icicles under what hangs over.
const COLD := preload("res://Assets/Planet1/gorge/stone.png")
const GREAT := preload("res://Assets/Planet1/gorge/great.png")
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
const CICLES := preload("res://Assets/Planet1/gorge/icicles.png")
const EDGE := Color8(38, 48, 68)
@export var slope := false                  ## a whole mountainside, far enough away to be only planes and snow
@export var sheet := false                  ## a wall of old ice
@export var dry := false                    ## no snow and no icicles: it lies out of the weather

func _draw() -> void:
	if points.size() < 3: return
	fill_with(points, preload("res://Assets/Planet1/gorge/slope.png") if slope else (GREAT if great else COLD), Color(0.6, 0.64, 0.69) if bare else Color.WHITE)
	if sheet:
		fill_with(points, preload("res://Assets/Planet1/gorge/ice.png"), Color(0.66, 0.74, 0.84))
		for i in points.size():
			var a := points[i]
			var b := points[(i + 1) % points.size()]
			if b.x - a.x > absf(b.y - a.y): cap(a, b)
		return
	if great and not bare and not slope: crown()
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if absf(b.x - a.x) * 1.2 >= absf(b.y - a.y): along(a, b, b.x > a.x)
		else: side(a, b)

func crown_art() -> Texture2D: return COLD

func along(a: Vector2, b: Vector2, up: bool) -> void:
	var lo := a if up else b
	var hi := b if up else a
	var x := lo.x
	while x < hi.x:
		var w := minf(4.0 if absf(a.y - b.y) > 2.0 else 16.0, hi.x - x)
		var y := snappedf(lerpf(lo.y, hi.y, (x + w / 2.0 - lo.x) / (hi.x - lo.x)), 2.0)
		var g := x + global_position.x
		if up and not bare and not dry: draw_texture_rect_region(SNOW, Rect2(x, y - 18, w, 68), Rect2(fposmod(g / 2.0, 128.0), 0, w / 2.0, 34))
		elif up: draw_rect(Rect2(x, y, w, 4), Color8(150, 172, 200))
		else: draw_rect(Rect2(x, y - 6, w, 6), EDGE)
		x += w
	if up or bare or dry: return
	x = lo.x + 14.0
	while x < hi.x - 52.0:
		var g := x + global_position.x
		if dice(floorf(g), 3.0) > 0.42: draw_texture_rect_region(CICLES, Rect2(x, snappedf(lerpf(lo.y, hi.y, (x + 24.0 - lo.x) / (hi.x - lo.x)), 2.0) - 4, 48, 128), Rect2(int(dice(g, 8.0) * 7.99) * 24, 0, 24, 64))
		x += 44.0 + 60.0 * dice(g, 5.0)

func side(a: Vector2, b: Vector2) -> void:
	var top := a if a.y < b.y else b
	var low := b if a.y < b.y else a
	var into := 1.0 if b.y < a.y else -1.0
	var y := top.y
	while y < low.y:
		var h := minf(12.0, low.y - y)
		var x := lerpf(top.x, low.x, (y - top.y) / (low.y - top.y))
		var k := 4.0 + 2.0 * floorf(3.0 * dice(y, global_position.x))
		draw_rect(Rect2(x if into > 0.0 else x - k, y, k, h), EDGE)
		draw_rect(Rect2(x + k * into if into > 0.0 else x - k - 2.0, y, 2, h), Color8(120, 142, 176))
		if not bare and not dry and int((y - top.y) / 12.0) % 5 == 2 and dice(floorf((y + global_position.y) / 60.0), 6.0) > 0.45: draw_rect(Rect2(x if into > 0.0 else x - 14.0, y, 14, minf(6.0, h)), Color8(236, 246, 253))      # snow in the cracks
		y += h

## Snow on the upper edge of a wall of ice.
func cap(a: Vector2, b: Vector2) -> void:
	var x := a.x
	while x < b.x:
		var w := minf(8.0, b.x - x)
		draw_texture_rect_region(SNOW, Rect2(x, snappedf(lerpf(a.y, b.y, (x + w / 2.0 - a.x) / (b.x - a.x)), 2.0) - 18, w, 68), Rect2(fposmod((x + global_position.x) / 2.0, 128.0), 0, w / 2.0, 34))
		x += w
