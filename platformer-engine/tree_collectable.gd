
extends Node2D

signal tree_felled(wood_count: int)
signal tutorial_prompt_changed(message: String, visible: bool)

@export var show_tutorial_prompt := true
@export var fall_duration := 0.85
@export var fade_duration := 0.8

@export_group("Impact Effects")
@export var camera_shake_strength := 3.0
@export var camera_shake_duration := 0.15

@onready var fall_pivot: Node2D = $FallPivot
@onready var interaction_area: Area2D = $Interaction_Area

var player_in_range: CharacterBody2D = null
var is_falling := false
var is_felled := false
var wood_count := 0
var prompt: WallSign = null


func _ready() -> void:
	add_to_group("tree_collectable")
	wood_count = fall_pivot.get_child_count()

	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

	# Own prompt, in the same ARRO pixel style as the rest of the game, so the tree
	# works in any level without a scene having to listen for tutorial_prompt_changed.
	# It lives in test_tree.tscn as the "Prompt" WallSign; a tree scene without one gets
	# the same sign built in code.
	if show_tutorial_prompt:
		prompt = get_node_or_null("Prompt") as WallSign
		if prompt == null:
			prompt = WallSign.new()
			prompt.text = "F - FELL THE TREE"
			prompt.accent = Color8(120, 220, 160)
			prompt.position = Vector2(-100, -168)
			prompt.z_index = 20
			add_child(prompt)
		prompt.modulate.a = 0.0


func _process(delta: float) -> void:
	if prompt:
		# only the tree closest to the player shows its prompt, so a row of trees does not
		# stack four signs on top of each other
		var show := player_in_range != null and not is_felled and _is_nearest_tree(player_in_range)
		prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if show else 0.0, delta * 5.0)

	if player_in_range == null:
		return

	if is_falling or is_felled:
		return

	# one press fells one tree: the one showing the prompt
	if Input.is_action_just_pressed("interact") and _is_nearest_tree(player_in_range):
		fell_tree()


func _is_nearest_tree(player: Node2D) -> bool:
	var best: Node2D = self
	var best_d: float = global_position.distance_to(player.global_position)
	for other in get_tree().get_nodes_in_group("tree_collectable"):
		if other == self or other.get("is_felled"):
			continue
		var d: float = other.global_position.distance_to(player.global_position)
		if d < best_d - 0.01:
			best = other
			best_d = d
	return best == self


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	if is_felled:
		return

	player_in_range = body as CharacterBody2D

	if player_in_range == null:
		return

	if show_tutorial_prompt:
		tutorial_prompt_changed.emit(
			"Press F to fell the tree",
			true
		)


func _on_body_exited(body: Node2D) -> void:
	if body != player_in_range:
		return

	player_in_range = null

	if show_tutorial_prompt and not is_felled:
		tutorial_prompt_changed.emit("", false)


func fell_tree() -> void:
	if is_falling or is_felled:
		return

	if not is_instance_valid(player_in_range):
		return

	is_falling = true

	if show_tutorial_prompt:
		tutorial_prompt_changed.emit("", false)

	var direction := 1.0

	if player_in_range.global_position.x > global_position.x:
		direction = -1.0

	var final_rotation := direction * PI / 2.0

	# 1. Anticipation.
	var fall_tween := create_tween()

	fall_tween.tween_property(
		fall_pivot,
		"rotation",
		-direction * 0.035,
		0.09
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	fall_tween.tween_property(
		fall_pivot,
		"rotation",
		direction * 0.025,
		0.08
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 2. Weighted fall.
	fall_tween.tween_property(
		fall_pivot,
		"rotation",
		final_rotation + direction * 0.07,
		fall_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	# 3. Impact settling.
	fall_tween.tween_property(
		fall_pivot,
		"rotation",
		final_rotation,
		0.16
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await fall_tween.finished

	is_falling = false
	is_felled = true

	interaction_area.set_deferred("monitoring", false)

	# Disable physical collision.
	for block in fall_pivot.get_children():
		var shapes := block.find_children(
			"*",
			"CollisionShape2D",
			true,
			false
		)

		for shape in shapes:
			shape.set_deferred("disabled", true)

	# 4. Impact camera shake.
	shake_camera()

	await get_tree().create_timer(0.25).timeout

	# 5. Fade away.
	var fade_tween := create_tween()

	fade_tween.tween_property(
		fall_pivot,
		"modulate:a",
		0.0,
		fade_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	await fade_tween.finished

	GameState.add_wood(wood_count + Upgrades.get_level("lumberjack"))
	if GameState.take(self): Field.fell()
	tree_felled.emit(wood_count)


func shake_camera() -> void:
	if not is_instance_valid(player_in_range):
		return

	var cameras := player_in_range.find_children(
		"*",
		"Camera2D",
		true,
		false
	)

	if cameras.is_empty():
		return

	var camera := cameras[0] as Camera2D
	var original_offset := camera.offset

	var tween := create_tween()

	tween.tween_property(
		camera,
		"offset",
		original_offset + Vector2(
			camera_shake_strength,
			camera_shake_strength * 0.5
		),
		camera_shake_duration * 0.25
	)

	tween.tween_property(
		camera,
		"offset",
		original_offset + Vector2(
			-camera_shake_strength * 0.7,
			-camera_shake_strength * 0.3
		),
		camera_shake_duration * 0.25
	)

	tween.tween_property(
		camera,
		"offset",
		original_offset,
		camera_shake_duration * 0.5
	)
