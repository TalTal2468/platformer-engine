class_name PickaxePickup extends Node2D
## A miner's pickaxe left in the caves, driven into the ground. Take it: good for a few swings at the ore.

@export var texture: Texture2D
@export var prompt_layer: NodePath
@export var reach := 60.0

var prompt: WallSign
var player: Player
var key_was_down := true
var taken := false

func _ready() -> void:
	prompt = MiningState.prompt(self, "F - TAKE THE PICKAXE", prompt_layer)
	player = get_tree().get_first_node_in_group("player") as Player

func _process(delta: float) -> void:
	if taken or player == null: return
	var near := player.can_move and player.global_position.distance_to(global_position) < reach
	var down := Input.is_action_pressed("interact")
	if near and down and not key_was_down: take()
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = global_position + Vector2(-110, -130)

func take() -> void:
	taken = true
	var s := MiningState.state(self)
	if s:
		s.add_pickaxe()
		MiningState.say(self, ["A miner's pickaxe. Worn, but it'll dig.", "Another pick. Good, that one was wearing thin.", "One more pickaxe. Should be enough for the rig."][mini(s.picks_found - 1, 2)])
	MiningState.pop(self, prompt_layer, global_position + Vector2(0, -60), "+%d SWINGS" % MiningState.SWINGS, Color(0.95, 0.8, 0.5))
	prompt.queue_free()
	visible = false

func _draw() -> void:
	if texture == null: return
	draw_set_transform(Vector2.ZERO, -0.35, Vector2(2, 2))
	draw_texture(texture, Vector2(-8, -15))
