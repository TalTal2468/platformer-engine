class_name OreDeposit extends Node2D
## A lump of ore in the cave floor (energy crystal, copper or iron). With a pickaxe: three strikes and it's out, one
## swing off the pick. Without one, the cadet can only look at it.

@export var kind := "copper"
@export var texture: Texture2D
@export var spent_texture: Texture2D
@export var prompt_layer: NodePath
@export var reach := 64.0

var prompt: WallSign
var player: Player
var key_was_down := true
var mined := false
var busy := false
var grumbled := 0.0

func _ready() -> void:
	add_to_group("scout_ore")
	prompt = MiningState.prompt(self, "F - LOOK AT THE " + MiningState.NAMES[kind], prompt_layer)
	player = get_tree().get_first_node_in_group("player") as Player

func _process(delta: float) -> void:
	grumbled -= delta
	if mined or player == null: return
	if (Field.equipped("finch") or Field.equipped("iris")):
		queue_redraw()
	var st := MiningState.state(self)
	if st and st.briefed and prompt.text.begins_with("F - LOOK"):
		prompt.text = "F - MINE " + MiningState.NAMES[kind]

	var near := player.can_move and player.global_position.distance_to(global_position) < reach
	var down := Input.is_action_pressed("interact")
	if near and down and not key_was_down and not busy: strike()
	key_was_down = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near and not busy else 0.0, delta * 6.0)
	prompt.global_position = global_position + Vector2(-120, -120)

func strike() -> void:
	var s := MiningState.state(self)
	if s == null or not s.briefed:
		if grumbled <= 0.0:
			grumbled = 6.0
			MiningState.say(self, {"crystal": "An energy crystal. Pretty... no idea what I'd need it for yet.",
				"copper": "Copper ore. Might be useful. I'll leave it till I know what for.", "iron": "Iron ore. Heavy. Not until I know what it's for."}[kind])
		return
	if s.still_needed(kind) <= 0:
		if grumbled <= 0.0:
			grumbled = 6.0
			MiningState.say(self, "M-7 has all the %s it needs. Save the swings." % MiningState.NAMES[kind].to_lower())
		return
	if s.swings <= 0:
		if grumbled <= 0.0:
			grumbled = 6.0
			MiningState.say(self, "I can't dig this out with my hands. I need a pickaxe.")
		return
	Sfx.play_part(self, "pickaxe", -6.0, 0.0, 2.2)
	busy = true
	player.can_move = false
	player.velocity = Vector2.ZERO
	var colors := {"crystal": Color(1.0, 0.75, 0.3), "copper": Color(0.85, 0.55, 0.3), "iron": Color(0.6, 0.58, 0.62)}
	var t := create_tween()
	for i in 3:
		t.tween_callback(func() -> void: chips(colors[kind]))
		t.tween_property(self, "position:x", position.x + 3.0, 0.05)
		t.tween_property(self, "position:x", position.x, 0.08)
		t.tween_interval(0.22)
	t.tween_callback(func() -> void:
		s.swing()
		s.carried[kind] += 1
		if GameState.take(self): player.collect_coin(1 + Upgrades.get_level("salvager"))   # every lump dug out is also worth coins for the upgrade shop
		mined = true
		busy = false
		player.can_move = true
		prompt.queue_free()
		queue_redraw()
		MiningState.pop(self, prompt_layer, global_position + Vector2(0, -60), "+1 " + MiningState.NAMES[kind], colors[kind].lightened(0.3)))

func chips(color: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(0, -18)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 10
	p.lifetime = 0.6
	p.direction = Vector2(0, -1)
	p.spread = 60.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 140.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = color
	p.z_index = 6
	p.z_as_relative = false
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func _draw() -> void:
	var tex := spent_texture if mined else texture
	if tex: draw_texture_rect(tex, Rect2(Vector2(-tex.get_width(), -tex.get_height() * 2 + 4), tex.get_size() * 2), false)
	# Ore Sense: a glint over the lump when the player is near
	if not mined and tex and player != null and (Field.equipped("finch") or Field.equipped("iris")):
		var dist := player.global_position.distance_to(global_position)
		if dist < 260.0:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
			var c := Color(1.0, 0.95, 0.6, 0.25 + 0.55 * pulse)
			var top := Vector2(-tex.get_width() * 0.5, -tex.get_height() * 2.0 - 6.0)
			draw_line(top, top + Vector2(0, -10), c, 2.0)
			draw_line(top + Vector2(-6, 4), top + Vector2(6, 4), c, 2.0)
