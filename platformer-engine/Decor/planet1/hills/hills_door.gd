class_name HillsDoor extends Node2D
## The way back down to ARCADIA's falls.
var prompt: WallSign
var player: Player
var before := true
var leaving := false
func _ready() -> void: prompt = MiningState.prompt(self, "F - DOWN TO THE FALLS", NodePath(), GroveKit.GLOW)
func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var near := player.can_move and not leaving and player.global_position.distance_to(global_position) < 80.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before:
		leaving = true
		RubbleGate.arriving = true
		FallsDoor.fade_to(self, "res://planet_1.tscn")
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-110, -150)).round()
