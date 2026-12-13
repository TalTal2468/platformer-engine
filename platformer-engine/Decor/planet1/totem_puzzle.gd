class_name TotemPuzzle extends Node2D
## The totem puzzle. Each totem wakes while the stone box with its symbol sits on the plate in front of it.
## When all three are awake together, the ground shakes, a mound of earth rises and the giant tree grows out
## of it, to be climbed up to the high cliff. Stays solved. Near a totem, F calls the stones back to where
## they started (in case one gets stuck).

@export var totems: Array[NodePath] = []
@export var plates: Array[NodePath] = []
@export var boxes: Array[NodePath] = []
## The ground that rises (a SmoothTerrain, starting sunk by rise_by px) and the tree that grows out of it.
@export var mound: NodePath
@export var tree: NodePath
@export var rise_by := 56.0
@export var solved := false

signal puzzle_solved

var hold := 0.0
var prompt: WallSign
var key_was_down := false
var dust: CPUParticles2D

func _ready() -> void:
	prompt = WallSign.new()
	prompt.text = "F - RESET STONES"
	prompt.accent = Totem.COLORS[0]
	prompt.modulate.a = 0.0
	prompt.z_index = 5
	add_child(prompt, false, Node.INTERNAL_MODE_FRONT)
	var m := get_node_or_null(mound) as Node2D
	dust = CPUParticles2D.new()
	dust.amount = 60
	dust.lifetime = 1.4
	dust.emitting = false
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(110, 4)
	dust.direction = Vector2.UP
	dust.spread = 40.0
	dust.gravity = Vector2(0, 220)
	dust.initial_velocity_min = 60.0
	dust.initial_velocity_max = 170.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	var earth := Gradient.new()
	earth.set_color(0, Color8(120, 84, 66))
	earth.set_color(1, Color(Color8(86, 52, 42), 0.0))
	dust.color_ramp = earth
	dust.z_index = 4
	dust.z_as_relative = false
	add_child(dust, false, Node.INTERNAL_MODE_FRONT)
	if m:
		var cx := mound_centre_x(m as SmoothTerrain)
		dust.global_position = m.global_position + Vector2(cx, (m as SmoothTerrain).height_at(cx) - 4.0)
		if not solved: m.position.y += rise_by
	if solved:
		var t := get_node_or_null(tree) as RisingTree
		if t: t.risen = true

func mound_centre_x(m: SmoothTerrain) -> float:
	if m.segments.is_empty(): return 0.0
	var seg := m.segments[0]
	return (seg[0].x + seg[seg.size() - 1].x) / 2.0 * 32.0

func _physics_process(delta: float) -> void:
	var all := true
	for i in totems.size():
		var plate := get_node_or_null(plates[i]) as TotemPlate
		var on := plate != null and plate.satisfied
		var totem := get_node_or_null(totems[i]) as Totem
		if totem: totem.lit = solved or on
		all = all and on
	if not solved:
		hold = hold + delta if all else 0.0
		if hold > 0.6: solve()
	# the reset prompt, near the totems while the puzzle is unsolved
	var near := not solved and player_near()
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 5.0)
	if near and prompt.modulate.a > 0.0:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		prompt.global_position = Vector2(p.global_position.x - 70, p.global_position.y - 150)
	var down := InputMap.has_action("interact") and Input.is_action_pressed("interact")
	if down and not key_was_down and near: reset_stones()
	key_was_down = down

func player_near() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null: return false
	for path in totems:
		var t := get_node_or_null(path) as Node2D
		if t and absf(p.global_position.x - t.global_position.x) < 48.0 and absf(p.global_position.y - t.global_position.y) < 80.0: return true
	return false

func reset_stones() -> void:
	for path in boxes:
		var b := get_node_or_null(path)
		if b and b.has_method("reset_box"): b.reset_box()

func solve() -> void:
	solved = true
	puzzle_solved.emit()
	shake(5.5)
	dust.emitting = true
	var m := get_node_or_null(mound) as SmoothTerrain
	var t := create_tween()
	if m:
		t.tween_property(m, "position:y", m.position.y - rise_by, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_callback(func() -> void: make_solid(m))
	var tree_node := get_node_or_null(tree) as RisingTree
	if tree_node:
		t.tween_callback(tree_node.rise)
		t.tween_interval(tree_node.rise_seconds)
	t.tween_callback(func() -> void: dust.emitting = false)

## The risen ground turns solid; if the player is standing inside it, they are lifted onto it first.
func make_solid(m: SmoothTerrain) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p:
		var top := m.height_at(p.global_position.x - m.global_position.x)
		if top != INF and p.global_position.y > top + m.global_position.y - 2.0:
			p.global_position.y = top + m.global_position.y - 2.0
	m.solid = true

## Shakes the camera for a while, strongest at the start of the rumble.
func shake(seconds: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null: return
	var t := create_tween()
	var steps := int(seconds / 0.05)
	for i in steps:
		var k := 1.0 - float(i) / steps
		t.tween_property(cam, "offset", Vector2(randf_range(-5, 5), randf_range(-4, 4)) * k, 0.05)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.05)
