@tool
class_name SeaRock extends Node2D
## A solid rock: an outline of points (px, from this node), drawn as stone with stepped pixel edges, its top edges lit
## and grown over.

@export var outline: PackedVector2Array = []:
	set(v): outline = v; queue_redraw()
## What grows along its upper edges.
@export var moss := Color8(42, 120, 90)

## Part of the ground (its strata), not a boulder.
@export var ground := false
## Off: it stands behind everything, and one swims past in front of it.
@export var solid := true

func _ready() -> void:
	if Engine.is_editor_hint() or outline.size() < 3: return
	if solid:
		var body := StaticBody2D.new()
		body.collision_layer = 255
		body.collision_mask = 0
		var c := CollisionPolygon2D.new()
		c.polygon = outline
		body.add_child(c)
		add_child(body, false, Node.INTERNAL_MODE_FRONT)
	var skin := Polygon2D.new()                      # the stone, on its own so its shader leaves the edges alone
	skin.polygon = Pix.steps(outline)
	skin.material = ShaderMaterial.new()
	(skin.material as ShaderMaterial).shader = preload("res://Decor/planet2/sea_rock.gdshader")
	(skin.material as ShaderMaterial).set_shader_parameter("atlas", preload("res://Assets/Planet1/terrain.png"))
	(skin.material as ShaderMaterial).set_shader_parameter("ground", ground)
	skin.show_behind_parent = true
	add_child(skin, false, Node.INTERNAL_MODE_FRONT)

func _draw() -> void:
	if outline.size() < 3: return
	if Engine.is_editor_hint(): draw_colored_polygon(outline, Color8(84, 94, 120))
	var clockwise := Geometry2D.is_polygon_clockwise(outline)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var out := (b - a).normalized().orthogonal() * (-1.0 if clockwise else 1.0)
		Pix.line(self, a, b, Color8(30, 28, 36), 2.0)
		if out.y < -0.35:                             # a ledge: growth on top of it, hanging over in places
			Pix.line(self, a + Vector2(0, 2), b + Vector2(0, 2), moss, 4.0)
			Pix.line(self, a + Vector2(0, -2), b + Vector2(0, -2), moss.lightened(0.15), 2.0)
			var n := int(a.distance_to(b) / 12.0)
			for k in n:
				var g := fposmod(sin((a.x + k) * 12.7 + b.y) * 437.5, 1.0)
				if g > 0.45: draw_rect(Rect2(Pix.snap(a.lerp(b, float(k) / n) + Vector2(0, 4)), Vector2(4, 4.0 + 12.0 * g)), moss.darkened(0.18))
		elif out.y > 0.35:
			Pix.line(self, a - out * 6.0, b - out * 6.0, Color(0.12, 0.11, 0.14, 0.4), 6.0)
			if ground:                                # a cavern's roof: strands hanging from it
				var m := int(a.distance_to(b) / 26.0)
				for k in m:
					var h := fposmod(sin((a.x + k * 3.0) * 7.31) * 913.7, 1.0)
					var at := a.lerp(b, (k + h) / m)
					for q in int(h * h * 26.0): draw_rect(Rect2(Pix.snap(at + Vector2(roundf(sin(q * 0.45 + k) * 1.5) * 2.0, q * 4.0)), Vector2(2, 4)), moss.darkened(0.1 + 0.3 * h))
