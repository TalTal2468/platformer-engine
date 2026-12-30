class_name GorgeDoor extends Node2D
## From one part of the way up to the next: F, and it fades over.
@export var words := "UP TO THE FOOTHILLS"
@export_file("*.tscn") var to := ""
@export var rope := false              ## ASTRA-4 left a rope here
var prompt: WallSign
var player: Player
var before := true
var leaving := false
func _ready() -> void: prompt = MiningState.prompt(self, "F - " + words, NodePath(), GroveKit.GLOW)
func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var near := player.can_move and not leaving and player.is_on_floor() and player.global_position.distance_to(global_position) < 90.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before:
		leaving = true
		FallsDoor.fade_to(self, to)
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-110, -150)).round()

func _draw() -> void: if rope: for k in 44: draw_rect(Rect2(46.0 + roundf(sin(k * 0.6) * 1.2) * 2.0, -k * 38.0 - 44.0, 4, 38), Color8(232, 122, 58) if k % 2 else Color8(250, 214, 170))
