class_name MarkedTree extends Node2D
## The dead tree on the high cliff, with a crack up its trunk that glows. When the player comes near, the next
## shower comes soon, and its first bolt of lightning hits this tree: it blows apart, leaving a burning stump,
## and the alien token that slept inside it is thrown out onto the ground. Stands on its node.

@export var texture: Texture2D = preload("res://Assets/Planet1/tree_dead.png")
@export var glow_texture: Texture2D = preload("res://Assets/Planet1/tree_dead_glow.png")
@export var stump_texture: Texture2D = preload("res://Assets/Planet1/stump.png")
@export var pixel_scale := 2
@export var rain: NodePath
@export var lightning: NodePath
## Where the player has to be (world rectangle) for the storm to come for the tree.
@export var wake_area := Rect2()
## Which way the token is thrown when the tree blows apart (1 right, -1 left).
@export var throw_side := -1.0

signal blasted(token: AlienToken)

const TRUNK_X := 50          # trunk centre in the art
const KNOT := Vector2(53, 116)   # where the token sleeps, in the art

var standing := true
var called := false
var clock := 0.0
var token: AlienToken

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bolt := get_node_or_null(lightning) as Lightning
	if bolt: bolt.struck.connect(_on_struck)

func art_origin() -> Vector2:
	return Vector2(-TRUNK_X, -texture.get_height()) * pixel_scale

func knot_position() -> Vector2:
	return global_position + art_origin() + KNOT * pixel_scale

func _process(delta: float) -> void:
	clock += delta
	if not standing: return
	queue_redraw()
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or not wake_area.has_point(player.global_position): return
	var r := get_node_or_null(rain) as Rain
	var bolt := get_node_or_null(lightning) as Lightning
	if r and not called:
		called = true
		r.rain_soon(5.0, 0.8)
	if bolt and bolt.forced == null and r and r.intensity >= bolt.min_intensity:
		bolt.strike_next(global_position + Vector2(0, -texture.get_height() * pixel_scale * 0.8), self)

func _on_struck(_at: Vector2, tree: Node2D) -> void:
	if tree == self and standing: blast()

func blast() -> void:
	standing = false
	queue_redraw()
	# splinters of grey wood, a puff of smoke, embers
	burst(40, 0.9, Vector2(0, -60), 520.0, Vector2(0, 900), [Color8(152, 134, 122), Color8(92, 76, 72)], 2.0, 4.0, Vector2(30, 90))
	burst(18, 1.6, Vector2(0, -50), 60.0, Vector2(0, -40), [Color(0.35, 0.35, 0.38, 0.7), Color(0.5, 0.5, 0.52, 0.0)], 6.0, 10.0, Vector2(26, 40))
	burst(24, 1.2, Vector2(0, -30), 180.0, Vector2(0, -60), [Color(1.0, 0.8, 0.4), Color(1.0, 0.3, 0.1, 0.0)], 1.5, 2.5, Vector2(20, 20))
	# the token, flung out of the trunk
	token = AlienToken.new()
	token.home = global_position + Vector2(throw_side * 70, -4)
	get_parent().add_child(token)
	token.global_position = knot_position()
	token.velocity = Vector2(throw_side * 170, -420)
	token.state = "flying"
	var cam := get_viewport().get_camera_2d()
	if cam:
		var t := create_tween()
		for i in 10:
			var k := 1.0 - i / 10.0
			t.tween_property(cam, "offset", Vector2(randf_range(-9, 9), randf_range(-7, 7)) * k, 0.04)
		t.tween_property(cam, "offset", Vector2.ZERO, 0.04)
	blasted.emit(token)

func burst(amount: int, life: float, at: Vector2, speed: float, grav: Vector2, colors: Array, size_min: float, size_max: float, extents: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2.UP
	p.spread = 70.0
	p.gravity = grav
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	var g := Gradient.new()
	g.set_color(0, colors[0])
	g.set_color(1, colors[1])
	p.color_ramp = g
	p.position = at
	p.z_index = 6
	p.z_as_relative = false
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

func _draw() -> void:
	var s := float(pixel_scale)
	if standing:
		var o := art_origin()
		draw_texture_rect(texture, Rect2(o, Vector2(texture.get_size()) * s), false)
		var pulse := 0.55 + 0.45 * sin(clock * 2.2)
		draw_texture_rect(glow_texture, Rect2(o, Vector2(glow_texture.get_size()) * s), false, Color(1, 1, 1, pulse))
		var k := o + KNOT * s
		for i in 3: draw_circle(k, 8.0 + i * 7.0, Color(Totem.COLORS[0], 0.08 * pulse / (i + 1)))
	else:
		var w := stump_texture.get_width()
		var h := stump_texture.get_height()
		draw_texture_rect(stump_texture, Rect2(Vector2(-TRUNK_X, -h) * s, Vector2(w, h) * s), false)
