@tool
class_name GroveGround extends StaticBody2D
## The ground of the grown wood: any outline (clockwise), filled with soil, bark, rock, heartwood or leaves, with moss
## along whatever faces up and roots hanging from whatever faces down.

enum Look {SOIL, BARK, ROCK, WOOD, LEAF}
@export var points := PackedVector2Array([Vector2(0, 0), Vector2(640, 0), Vector2(640, 400), Vector2(0, 400)]):
	set(v): points = v; rebuild()
@export var look := Look.SOIL:
	set(v): look = v; queue_redraw()
@export var bare := false            # no moss
@export var one_way := false         # a ledge one can jump up through
const FILLS := [preload("res://Assets/Planet1/grove/t_soil.png"), preload("res://Assets/Planet1/grove/t_bark.png"), preload("res://Assets/Planet1/grove/t_rock.png"), preload("res://Assets/Planet1/grove/t_wood.png"), preload("res://Assets/Planet1/grove/t_leaf.png")]
const TOPS := [preload("res://Assets/Planet1/grove/e_moss.png"), preload("res://Assets/Planet1/grove/e_moss.png"), preload("res://Assets/Planet1/grove/e_moss.png"), preload("res://Assets/Planet1/grove/e_gold.png"), preload("res://Assets/Planet1/grove/e_leafy.png")]
const ROOTS := preload("res://Assets/Planet1/grove/e_roots.png")
const INK := [Color8(64, 41, 34), Color8(76, 42, 42), Color8(122, 108, 96), Color8(30, 14, 10), Color8(0, 92, 59)]
var shape: CollisionPolygon2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rebuild()

func rebuild() -> void:
	if not is_inside_tree(): return
	if shape == null:
		shape = CollisionPolygon2D.new()
		add_child(shape, false, Node.INTERNAL_MODE_FRONT)
	shape.polygon = points
	shape.one_way_collision = one_way
	queue_redraw()

func _draw() -> void:
	if points.size() < 3: return
	var uv := PackedVector2Array()
	for p in points: uv.append((p + global_position) / (FILLS[look].get_size() * 2.0))
	draw_colored_polygon(points, Color(0.42, 0.46, 0.55) if bare else Color.WHITE, uv, FILLS[look])
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if absf(b.x - a.x) * 1.2 >= absf(b.y - a.y): along(a, b, b.x > a.x)
		else: side(a, b)

func deepest(x: float, y: float) -> float:
	var best := y
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if b.x < a.x and x <= a.x and x >= b.x: best = maxf(best, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	return best

func along(a: Vector2, b: Vector2, up: bool) -> void:
	var lo := a if up else b
	var hi := b if up else a
	var x := lo.x
	while x < hi.x:
		var w := minf(4.0 if absf(a.y - b.y) > 2.0 else 32.0, hi.x - x)
		var y := snappedf(lerpf(lo.y, hi.y, (x + w / 2.0 - lo.x) / (hi.x - lo.x)), 2.0)
		var u := fposmod((x + global_position.x) / 2.0, 128.0)
		if up:
			if not bare: draw_texture_rect_region(TOPS[look], Rect2(x, y - 8, w, TOPS[look].get_height() * 2.0), Rect2(u, 0, w / 2.0, TOPS[look].get_height()))
			else: draw_rect(Rect2(x, y, w, 4), INK[look].lightened(0.35))
		else:
			draw_rect(Rect2(x, y - 6, w, 6), INK[look])
			if look != Look.LEAF: draw_texture_rect_region(ROOTS, Rect2(x, y - 2, w, 80), Rect2(u, 0, w / 2.0, 40))
		x += w

func side(a: Vector2, b: Vector2) -> void:
	var top := a if a.y < b.y else b
	var low := b if a.y < b.y else a
	var into := 1.0 if b.y < a.y else -1.0                    # clockwise: going up, the inside is on the right
	var y := top.y
	while y < low.y:
		var h := minf(12.0, low.y - y)
		var x := lerpf(top.x, low.x, (y - top.y) / (low.y - top.y))
		var k := 4.0 + 2.0 * floorf(3.0 * fposmod(sin(y * 0.37 + global_position.x) * 43.7, 1.0))
		draw_rect(Rect2(x if into > 0.0 else x - k, y, k, h), INK[look])
		draw_rect(Rect2(x + k * into if into > 0.0 else x - k - 2.0, y, 2, h), Color(INK[look].lightened(0.3), 0.7))
		y += h
