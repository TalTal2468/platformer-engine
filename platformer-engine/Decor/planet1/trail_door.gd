class_name TrailDoor extends Node2D
## One end of a hidden trail: walk up to it and a prompt appears; press F and the screen fades while the player is
## taken to the other end (another TrailDoor).

@export var to: NodePath
@export var prompt_text := "F - TAKE THE HIDDEN TRAIL"
@export var reach := 56.0
## Only usable once this node's gate_flag is true (e.g. the falls released); empty: always.
@export var gate: NodePath
@export var gate_flag := ""
## Where to put the prompt (the caves' glow layer, so the dark doesn't swallow it); empty: over the door.
@export var prompt_layer: NodePath

var prompt: WallSign
var player: Player
var key_was_down := true
var busy := false

func _ready() -> void:
	if not prompt_layer.is_empty():
		prompt = MiningState.prompt(self, prompt_text, prompt_layer, Color(0.45, 0.95, 0.85))
	else:
		prompt = WallSign.new()
		prompt.text = prompt_text
		prompt.modulate.a = 0.0
		prompt.z_index = 7
		prompt.z_as_relative = false
		prompt.top_level = true
		add_child(prompt, false, Node.INTERNAL_MODE_FRONT)
	player = get_tree().get_first_node_in_group("player") as Player

func _process(delta: float) -> void:
	var near := player != null and player.can_move and player.global_position.distance_to(global_position) < reach and (gate.is_empty() or bool(get_node(gate).get(gate_flag)))
	var down := Input.is_action_pressed("interact")
	if near and down and not key_was_down and not busy: go()
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near and not busy else 0.0, delta * 6.0)
	prompt.global_position = global_position + Vector2(-110, -150)

func go() -> void:
	var other := get_node_or_null(to) as Node2D
	if other == null: return
	busy = true
	player.can_move = false
	player.velocity = Vector2.ZERO
	var layer := CanvasLayer.new()
	layer.layer = 20
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	add_child(layer)
	var t := create_tween()
	t.tween_property(black, "color:a", 1.0, 0.45)
	t.tween_callback(func() -> void:
		player.global_position = other.global_position
		if player.camera: (player.camera as Camera2D).reset_smoothing())
	t.tween_interval(0.25)
	t.tween_property(black, "color:a", 0.0, 0.45)
	t.tween_callback(func() -> void:
		layer.queue_free()
		player.can_move = true
		busy = false)
