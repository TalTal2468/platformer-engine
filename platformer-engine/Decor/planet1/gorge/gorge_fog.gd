class_name GorgeFog extends Node2D
## The fog over everything in the gorge. It thins round the cadet and round every lamp (nodes in "gorge_lamp"; how far, their `shine`). In the
## hall of the echo it is so thick that one sees no further than a step, until that is solved.
@export var hall := Rect2()
@export var echo: NodePath
@export var banks := PackedVector3Array()      ## from this x on: where it starts to thicken, and where it is as thick as it gets
var bank := Vector2.ZERO
var clock := 0.0
var thick := 0.0
var player: Player
var paint: ShaderMaterial
var view := Rect2()

func _ready() -> void:
	z_index = 5
	z_as_relative = false
	process_priority = 110
	paint = ShaderMaterial.new()
	paint.shader = preload("res://Decor/planet1/gorge/gorge_fog.gdshader")
	material = paint

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var size := get_viewport_rect().size
	var back := get_viewport().get_canvas_transform().affine_inverse()
	view = Rect2(back * Vector2.ZERO, back.basis_xform(size)).abs().grow(16.0)
	var puzzle := get_node_or_null(echo) as GrovePuzzle
	var to := 0.0
	if hall.has_point(player.global_position): to = 0.5 if puzzle and puzzle.solved else 0.95
	thick = move_toward(thick, to, delta * 0.7)
	var want := Vector2(300, 900)
	for b in banks: if player.global_position.x >= b.x: want = Vector2(b.y, b.z)
	bank = want if bank == Vector2.ZERO else bank.lerp(want, minf(delta * 1.5, 1.0))
	paint.set_shader_parameter("bank", bank)
	var lights := PackedVector4Array([Vector4(player.global_position.x, player.global_position.y - 26.0, lerpf(470.0, 200.0, clampf(thick, 0.0, 1.0)), 0.0)])
	for l: Node2D in get_tree().get_nodes_in_group("gorge_lamp"):
		if lights.size() >= 16 or not view.grow(400.0).has_point(l.global_position): continue
		lights.append(Vector4(l.global_position.x, l.global_position.y - 60.0, l.get("shine"), 1.0))
	paint.set_shader_parameter("many", lights.size())
	while lights.size() < 16: lights.append(Vector4(0, 0, 1, 0))
	paint.set_shader_parameter("lights", lights)
	paint.set_shader_parameter("corner", view.position)
	paint.set_shader_parameter("size", view.size)
	paint.set_shader_parameter("time", clock)
	paint.set_shader_parameter("thick", thick)
	queue_redraw()

func _draw() -> void: draw_texture_rect(preload("res://Decor/planet1/gorge/white.tres"), Rect2(view.position - global_position, view.size), false)
