class_name LaunchBoard extends Node2D
## The console on the viewing pier: F sends off the rocket out there.

var player: Player
var prompt: WallSign
var key_down := true
var clock := 0.0

func _ready() -> void:
	z_index = -3
	player = get_tree().get_first_node_in_group("player") as Player
	prompt = WallSign.new()
	prompt.accent = Color(1.0, 0.62, 0.35)
	prompt.text = "F - LAUNCH"
	prompt.position = Vector2(-62, -124)
	prompt.z_as_relative = false
	prompt.z_index = 5
	prompt.modulate.a = 0.0
	add_child(prompt)

func rocket() -> RocketLaunch: return get_tree().get_first_node_in_group("rocket_launch") as RocketLaunch

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
	if player == null: return
	var near := player.can_move and player.global_position.distance_to(global_position) < 90.0
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near and rocket().ready_to_go() else 0.0, delta * 6.0)
	var down := Input.is_action_pressed("interact")
	if near and down and not key_down:
		if rocket().ignite(): Field.notice.emit("IGNITION")
		else: Field.notice.emit("THE NEXT ONE IS STILL ON ITS WAY TO THE PAD")
	key_down = down

func _draw() -> void:
	var on := rocket() != null and rocket().ready_to_go()
	draw_rect(Rect2(-34, -44, 68, 44), Color8(206, 208, 226))
	draw_rect(Rect2(-34, -44, 8, 44), Color8(246, 240, 240))
	draw_rect(Rect2(18, -44, 16, 44), Color8(150, 150, 186))
	draw_rect(Rect2(-42, -54, 84, 12), Color8(60, 66, 108))
	draw_rect(Rect2(-42, -54, 84, 2), Color8(150, 160, 210))
	for i in 5: draw_rect(Rect2(-36 + i * 10, -50, 6, 4), Color(0.45, 0.95, 1.0) if int(clock * 3.0) % 5 != i else Color(1, 1, 1))
	draw_rect(Rect2(20, -62, 16, 10), Color(1.0, 0.3, 0.25) if on and fposmod(clock, 1.0) < 0.6 else Color8(120, 50, 60))
	draw_rect(Rect2(20, -62, 16, 3), Color(1.0, 0.7, 0.6) if on else Color8(160, 80, 90))
	draw_rect(Rect2(-18, -32, 30, 14), Color8(240, 128, 76))
