class_name GroveDoor extends Node2D
## The hole in the rock the cadet came in by: F goes back out to the canyon.
var prompt: WallSign
var player: Player
var before := true
var leaving := false

func _ready() -> void: prompt = MiningState.prompt(self, "F - OUT TO THE CANYON", NodePath(), GroveKit.GLOW)

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var near := player.can_move and not leaving and player.global_position.distance_to(global_position) < 80.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before:
		leaving = true
		FallsDoor.arriving = true
		FallsDoor.fade_to(self, "res://planet_1.tscn")
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-110, -170)).round()

func _draw() -> void:
	for i in 8:                                               # daylight and falling water in the mouth of it
		var u := i / 7.0
		draw_rect(Rect2(-70 + i * 5, -150 + i * 5, 140 - i * 10, 150 - i * 5), Color(0.5, 0.8, 0.86, 0.10 + 0.09 * u))
	for k in 12: draw_rect(Rect2(-60 + k * 10, -146 + (k * 37) % 30, 4, 110), Color(0.9, 1.0, 1.0, 0.35))
