@tool
class_name SeaFloor extends Node2D
## The bottom of the sea: a line of points (world px, y down, the surface is y = 0) joined by a smooth curve. Move the
## points to reshape the ground. Drawn by a shader (sand, or stone where it is steep), solid underneath.

@export var points: PackedVector2Array = []:
	set(v):
		points = v
		if is_inside_tree(): rebuild.call_deferred()
const STEP := 32.0
const CHUNK := 1024.0
const DEPTH := 2400.0            # how far down it is drawn

var hs := PackedFloat32Array()
var x0 := 0.0
var tex: ImageTexture

func _ready() -> void:
	add_to_group("sea_floor")
	rebuild()

func height_at(x: float) -> float:
	if hs.size() < 2: return 0.0
	var u := clampf((x - x0) / STEP, 0.0, hs.size() - 1.001)
	return lerpf(hs[int(u)], hs[int(u) + 1], u - floorf(u))

func rebuild() -> void:
	for c in get_children(true):
		remove_child(c)
		c.queue_free()
	if points.size() < 2: return
	var xs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	for p in points:
		xs.append(p.x)
		ys.append(p.y)
	x0 = xs[0]
	hs.clear()
	for i in int((xs[xs.size() - 1] - x0) / STEP) + 1: hs.append(SmoothTerrain.monotone(xs, ys, x0 + i * STEP))
	tex = ImageTexture.create_from_image(Image.create_from_data(hs.size(), 1, false, Image.FORMAT_RF, hs.to_byte_array()))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://Decor/planet2/sea_floor.gdshader")
	mat.set_shader_parameter("atlas", preload("res://Assets/Planet1/terrain.png"))
	mat.set_shader_parameter("heights", tex)
	mat.set_shader_parameter("x0", x0)
	mat.set_shader_parameter("step_px", STEP)
	mat.set_shader_parameter("count", float(hs.size()))
	var end := x0 + (hs.size() - 1) * STEP
	var x := x0
	while x < end:
		var top := INF
		var low := -INF
		var k := x
		while k <= x + CHUNK:
			top = minf(top, height_at(k))
			low = maxf(low, height_at(k))
			k += STEP
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.material = mat
		r.position = Vector2(x, top - 12.0)
		r.size = Vector2(minf(CHUNK, end - x), low - top + DEPTH)
		add_child(r, false, Node.INTERNAL_MODE_FRONT)
		x += CHUNK
	if Engine.is_editor_hint(): return
	var body := StaticBody2D.new()
	body.collision_layer = 255
	body.collision_mask = 0
	for i in hs.size() - 1:
		var a := Vector2(x0 + i * STEP, hs[i])
		var b := Vector2(x0 + (i + 1) * STEP, hs[i + 1])
		var s := CollisionShape2D.new()
		var q := ConvexPolygonShape2D.new()
		var under := maxf(a.y, b.y) + 160.0
		q.points = PackedVector2Array([a, b, Vector2(b.x, under), Vector2(a.x, under)])
		s.shape = q
		body.add_child(s)
	add_child(body, false, Node.INTERNAL_MODE_FRONT)
