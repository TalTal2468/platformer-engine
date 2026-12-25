class_name Lightning extends Node2D
## Lightning in the heavier showers of a Rain: now and then a jagged pixel bolt strikes a tree or the ground in
## view, with a flash over the whole screen and a jolt of the camera. A struck tree lights up and throws sparks.
## Emits struck for anything that should react (strike_next sends the next bolt to a chosen place).

@export var rain: NodePath
@export var terrain: NodePath
## Strikes only while the rain is at least this strong.
@export var min_intensity := 0.5
## Seconds between strikes, at random.
@export var gap_seconds := Vector2(5.0, 14.0)
## How often a strike hits a tree in view instead of open ground.
@export var tree_chance := 0.7

signal struck(at: Vector2, tree: Node2D)

const PX := 2.0
const CORE := Color(1.0, 1.0, 0.96)
const GLOW := Color(0.72, 0.84, 1.0, 0.6)

var rng := RandomNumberGenerator.new()
var timer := 3.0
var bolts: Array[Dictionary] = []      # {points: Array of PackedVector2Array, age}
var flash: ColorRect
var forced: Variant = null             # a place the next bolt must hit, with its tree: [Vector2, Node2D]

func _ready() -> void:
	rng.randomize()
	z_index = 19                         # over the world, under the rain's own overlay
	z_as_relative = false
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer, false, Node.INTERNAL_MODE_FRONT)
	flash = ColorRect.new()
	flash.color = Color(0.86, 0.92, 1.0, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)

func _process(delta: float) -> void:
	var r := get_node_or_null(rain) as Rain
	var strong := r != null and r.intensity >= min_intensity
	if strong:
		timer -= delta
		if timer <= 0.0:
			timer = rng.randf_range(gap_seconds.x, gap_seconds.y)
			strike()
	else:
		timer = maxf(timer, rng.randf_range(1.5, 4.0))   # the first strike comes a little after the rain picks up
	for b in bolts: b.age += delta
	bolts = bolts.filter(func(b: Dictionary) -> bool: return b.age < 0.45)
	if not bolts.is_empty() or flash.color.a > 0.0: queue_redraw()
	flash.color.a = move_toward(flash.color.a, 0.0, delta * 2.2)

## The next bolt hits this place (and tree, if one), once the rain is strong enough: soon, or at once if now.
func strike_next(at: Vector2, tree: Node2D = null, now := false) -> void:
	forced = [at, tree]
	timer = 0.0 if now else minf(timer, 1.5)

func strike() -> void:
	var target := Vector2.ZERO
	var tree: Node2D = null
	if forced != null:
		target = forced[0]
		tree = forced[1]
		forced = null
	else:
		var view := view_rect()
		var trees := []
		if rng.randf() < tree_chance:
			for n in get_tree().get_nodes_in_group("lightning_trees"):
				var t := n as SwayTree
				if t and t.visible and view.grow(-60).has_point(t.global_position): trees.append(t)
		if not trees.is_empty():
			tree = trees[rng.randi() % trees.size()]
			target = tree_top(tree as SwayTree)
		else:
			var ground := get_node_or_null(terrain) as SmoothTerrain
			for i in 8:
				var x := rng.randf_range(view.position.x + 80, view.end.x - 80)
				var h := ground.height_at(x - ground.global_position.x) if ground else INF
				if h != INF and h + ground.global_position.y < view.end.y:
					target = Vector2(x, h + ground.global_position.y)
					break
			if target == Vector2.ZERO: return
	var top := view_rect().position.y - 40.0
	bolts.append({points = bolt_paths(Vector2(target.x + rng.randf_range(-120, 120), top), target), age = 0.0})
	flash.color.a = 0.32
	var r := get_node_or_null(rain) as Rain
	if r: r.sky_flash = 1.0
	shake()
	if tree: light_up(tree, target)
	if tree: Sfx.play_part(self, "thunder_loud", -4.0, 0.0, 0.0, 1.0, Sfx.nature_bus())
	else: Sfx.play_part(self, "thunder", -10.0, rng.randf_range(0.0, 50.0), 6.0, 1.0, Sfx.nature_bus())
	struck.emit(target, tree)

## Where a bolt meets a tree: a little under the top of its crown.
func tree_top(t: SwayTree) -> Vector2:
	return t.global_position + Vector2(0, -t.size.y * t.pixel_scale + 10)

func view_rect() -> Rect2:
	var xf := get_viewport().get_canvas_transform().affine_inverse()
	return Rect2(xf.origin, get_viewport().get_visible_rect().size * xf.get_scale())

## The main bolt from the sky to the target, jagged in whole pixels, and a couple of short forks off it.
func bolt_paths(from: Vector2, to: Vector2) -> Array:
	var main := PackedVector2Array()
	var steps := maxi(6, int(from.distance_to(to) / 26.0))
	for i in steps + 1:
		var k := float(i) / steps
		var p := from.lerp(to, k)
		if i > 0 and i < steps: p.x += rng.randf_range(-22, 22)
		main.append(p.snapped(Vector2(PX, PX)))
	var paths := [main]
	for f in rng.randi_range(1, 3):
		var at := rng.randi_range(1, main.size() - 3)
		var fork := PackedVector2Array([main[at]])
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		var p := main[at]
		for i in rng.randi_range(2, 4):
			p += Vector2(dir * rng.randf_range(8, 22), rng.randf_range(14, 26))
			fork.append(p.snapped(Vector2(PX, PX)))
		paths.append(fork)
	return paths

func _draw() -> void:
	for b in bolts:
		var age: float = b.age
		if age > 0.07 and age < 0.11: continue           # a flicker: off for a moment, then back
		var fade := clampf(1.0 - (age - 0.11) / 0.34, 0.0, 1.0) if age > 0.11 else 1.0
		var main := true
		for path: PackedVector2Array in b.points:
			var w := (2.0 if main else 1.0) * PX
			for i in path.size() - 1:
				draw_line(path[i], path[i + 1], Color(GLOW, GLOW.a * fade), w + 4.0 * PX)
			for i in path.size() - 1:
				draw_line(path[i], path[i + 1], Color(CORE, fade), w)
			main = false

## A struck tree glows white for a moment and throws sparks.
func light_up(tree: Node2D, at: Vector2) -> void:
	if not tree.has_meta("unlit"): tree.set_meta("unlit", tree.modulate)   # its own tint, even if struck again mid-glow
	var was: Color = tree.get_meta("unlit")
	var t := create_tween()
	t.tween_property(tree, "modulate", Color(2.2, 2.2, 2.4, was.a), 0.04)
	t.tween_property(tree, "modulate", was, 0.6)
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.amount = 26
	sparks.lifetime = 0.7
	sparks.direction = Vector2.UP
	sparks.spread = 80.0
	sparks.gravity = Vector2(0, 600)
	sparks.initial_velocity_min = 80.0
	sparks.initial_velocity_max = 220.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 3.0
	var hot := Gradient.new()
	hot.set_color(0, Color(1.0, 0.97, 0.8))
	hot.set_color(1, Color(1.0, 0.55, 0.2, 0.0))
	sparks.color_ramp = hot
	sparks.global_position = at
	sparks.z_index = 19
	sparks.z_as_relative = false
	add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)

func shake() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null: return
	var t := create_tween()
	for i in 6:
		var k := 1.0 - i / 6.0
		t.tween_property(cam, "offset", Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 3)) * k, 0.04)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.04)
