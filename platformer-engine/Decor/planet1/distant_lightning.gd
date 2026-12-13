class_name DistantLightning extends Node2D
## Lightning far off in the backdrop: thin bolts forking down out of the clouds behind the mountains, each lighting
## up the sky for a moment. Some in any strong shower, a lot in a held storm (Rain.hold). Put it in the backdrop
## between the clouds and the mountains, so the mountains hide where the bolts come down.

@export var rain: NodePath

const COLOR := Color(0.82, 0.9, 1.0)

var rng := RandomNumberGenerator.new()
var timer := 2.0
var bolts: Array[Dictionary] = []    # {points: Array of PackedVector2Array, age, life}

func _ready() -> void:
	rng.randomize()

func _process(delta: float) -> void:
	var r := get_node_or_null(rain) as Rain
	if r and r.intensity > 0.5:
		timer -= delta
		if timer <= 0.0:
			timer = rng.randf_range(0.3, 1.5) if r.held else rng.randf_range(2.0, 7.0)
			add_bolt()
			r.sky_flash = maxf(r.sky_flash, rng.randf_range(0.25, 0.5))
	for b in bolts: b.age += delta
	bolts = bolts.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()

func view_rect() -> Rect2:
	var xf := get_canvas_transform().affine_inverse()
	return Rect2(xf.origin, get_viewport_rect().size * xf.get_scale())

func add_bolt() -> void:
	var v := view_rect()
	var x := rng.randf_range(v.position.x + v.size.x * 0.05, v.end.x - v.size.x * 0.05)
	var top := v.position.y + v.size.y * rng.randf_range(0.08, 0.2)
	var bottom := v.position.y + v.size.y * rng.randf_range(0.42, 0.62)
	var main := PackedVector2Array()
	var p := Vector2(x, top)
	main.append(p)
	while p.y < bottom:
		p += Vector2(rng.randf_range(-14, 14), rng.randf_range(10, 22))
		main.append(p.snapped(Vector2(2, 2)))
	var paths := [main]
	for f in rng.randi_range(1, 3):
		var at := rng.randi_range(1, maxi(1, main.size() - 3))
		var q := main[at]
		var fork := PackedVector2Array([q])
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		for i in rng.randi_range(2, 5):
			q += Vector2(dir * rng.randf_range(6, 16), rng.randf_range(8, 16))
			fork.append(q.snapped(Vector2(2, 2)))
		paths.append(fork)
	bolts.append({points = paths, age = 0.0, life = rng.randf_range(0.25, 0.45)})

func _draw() -> void:
	for b in bolts:
		var age: float = b.age
		if age > 0.05 and age < 0.09: continue            # a flicker
		var a := clampf(1.0 - age / b.life, 0.0, 1.0)
		var main := true
		for path: PackedVector2Array in b.points:
			for i in path.size() - 1:
				draw_line(path[i], path[i + 1], Color(COLOR, 0.25 * a), 6.0 if main else 4.0)
			for i in path.size() - 1:
				draw_line(path[i], path[i + 1], Color(COLOR, 0.85 * a), 2.0)
			main = false
