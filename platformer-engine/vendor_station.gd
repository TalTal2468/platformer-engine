class_name VendorStation extends Node2D
## A booth on Terra that sells one category of upgrades. Walk up and press F:
## the shop opens (upgrade_shop.gd), with whoever runs it behind the counter (Keepers).

@export var category := "Movement"
@export var title := "MOVEMENT LAB"
@export var accent := Color(0.16, 0.78, 0.92)
@export var reach := 120.0

var prompt: WallSign = null
var player: Player = null
var key_was_down := true


func _ready() -> void:
	add_to_group("vendor_station")
	player = get_tree().get_first_node_in_group("player") as Player

	# The sign is the "Prompt" node in terra.tscn; a station without one gets it built in code.
	prompt = get_node_or_null("Prompt") as WallSign
	if prompt == null:
		prompt = WallSign.new()
		prompt.accent = accent
		prompt.position = Vector2(-52, -66)
		prompt.z_index = 5
		add_child(prompt)
	prompt.text = "F - TALK TO " + String(Keepers.SHOPS[category].name)
	prompt.position = Vector2(-96, 14)                           # on the pavement: not over anybody's face
	prompt.modulate.a = 0.0


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	var near: bool = player.can_move and not player.is_dead and player.global_position.distance_to(global_position) < reach
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)

	var down := Input.is_action_pressed("interact")
	if near and down and not key_was_down:
		open()
	key_was_down = down


func open() -> void:
	var shop := get_tree().get_first_node_in_group("upgrade_shop") as CanvasLayer
	if shop and shop.has_method("open_category"):
		shop.open_category(category)
