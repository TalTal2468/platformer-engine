class_name AlienToken extends CharacterBody2D
## The alien token from the marked tree. It lies glowing on the ground; F next to it picks it up and it floats
## over the player's head; F again throws it in an arc the way the player faces. It bounces and comes to rest
## wherever it lands, to be picked up again. If it falls far below where it was found (off the cliff), or the
## player dies carrying it, it comes back there.

@export var texture: Texture2D = preload("res://Assets/Planet1/token.png")
@export var pixel_scale := 2
## Where it comes back to.
@export var home := Vector2.ZERO
## How far below home it may fall before it comes back.
@export var fall_limit := 360.0

signal picked_up
signal thrown
signal landed(at: Vector2)

const GRAVITY := 1500.0
const HOLD := Vector2(0, -74)       # over the player's head
const REACH := 60.0
const THROW := Vector2(440, -500)

## rest, carried, flying, or gone (taken by the canyon).
var state := "rest"
var player: Player
var prompt: WallSign
var key_was_down := false
var clock := 0.0
var back_in := -1.0
var sparkle: CPUParticles2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_layer = 0                 # nothing bumps into it
	collision_mask = 2                  # it lands on the ground and on ledges, not on the player or the stones
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0 * pixel_scale
	shape.shape = circle
	add_child(shape, false, Node.INTERNAL_MODE_FRONT)
	add_to_group("alien_token")
	z_index = 5
	z_as_relative = false
	if home == Vector2.ZERO: home = global_position
	player = get_tree().get_first_node_in_group("player") as Player
	if player: player.player_death.connect(_on_player_death)
	prompt = WallSign.new()
	prompt.modulate.a = 0.0
	prompt.accent = Totem.COLORS[0]
	prompt.z_index = 7
	prompt.z_as_relative = false
	prompt.top_level = true
	add_child(prompt, false, Node.INTERNAL_MODE_FRONT)
	sparkle = CPUParticles2D.new()
	sparkle.amount = 6
	sparkle.lifetime = 1.0
	sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 10.0
	sparkle.gravity = Vector2(0, -20)
	sparkle.initial_velocity_min = 2.0
	sparkle.initial_velocity_max = 8.0
	sparkle.scale_amount_min = 1.0
	sparkle.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.set_color(0, Totem.COLORS[0])
	fade.set_color(1, Color(Totem.COLORS[0], 0.0))
	sparkle.color_ramp = fade
	add_child(sparkle, false, Node.INTERNAL_MODE_FRONT)

func _physics_process(delta: float) -> void:
	clock += delta
	if state == "carried":
		var target := player.global_position + HOLD + Vector2(0, sin(clock * 3.0) * 3.0)
		global_position = global_position.lerp(target, 1.0 - exp(-delta * 18.0))
		velocity = Vector2.ZERO
	else:
		fall(delta)
	if back_in >= 0.0:
		back_in -= delta
		if back_in < 0.0: go_home()
	handle_key()
	update_prompt(delta)
	queue_redraw()

func fall(delta: float) -> void:
	velocity.y += GRAVITY * delta
	var before := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if absf(n.x) > 0.7: velocity.x = n.x * absf(before.x) * 0.4     # bounce off walls
	if is_on_floor():
		if before.y > 260.0: velocity.y = -before.y * 0.35              # a little bounce
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if state == "flying" and absf(velocity.x) < 20.0 and before.y <= 260.0:
			state = "rest"
			landed.emit(global_position)
	if global_position.y > home.y + fall_limit and back_in < 0.0:
		back_in = 0.8

## The key is checked every frame for a fresh press (as the tree chopping does), so no press is missed.
func handle_key() -> void:
	if not InputMap.has_action("interact") or player == null: return
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down:
		if state == "carried": throw()
		elif state == "rest" and near(): pick_up()
	key_was_down = down

func near() -> bool:
	return (player.global_position + Vector2(0, -24)).distance_to(global_position) < REACH

func pick_up() -> void:
	state = "carried"
	back_in = -1.0
	picked_up.emit()

func throw() -> void:
	var dir := signf(player.last_direction) if player.last_direction != 0.0 else 1.0
	state = "flying"
	global_position = player.global_position + HOLD + Vector2(dir * 10, 0)
	velocity = Vector2(dir * THROW.x + player.velocity.x * 0.4, THROW.y)
	if test_move(global_transform, Vector2.ZERO):                  # never start inside a wall
		global_position = player.global_position + Vector2(0, -26)
	thrown.emit()

func go_home() -> void:
	state = "rest"
	back_in = -1.0
	velocity = Vector2.ZERO
	global_position = home + Vector2(0, -24)
	scale = Vector2(0.2, 0.2)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Taken by the canyon: it stops, glows bright, sinks into the water and is gone.
func consume(into_y: float) -> void:
	state = "gone"
	set_physics_process(false)
	prompt.visible = false
	var t := create_tween().set_parallel()
	t.tween_property(self, "global_position:y", into_y, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "scale", Vector2(2.2, 2.2), 1.2)
	t.tween_property(self, "modulate", Color(3, 3, 3, 0), 1.4)
	t.chain().tween_callback(queue_free)

func _on_player_death() -> void:
	if state == "carried": go_home()

func update_prompt(delta: float) -> void:
	var text := ""
	if state == "carried": text = "F - THROW"
	elif state == "rest" and player and near(): text = "F - PICK UP"
	if text != "" and prompt.text != text: prompt.text = text
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if text != "" else 0.0, delta * 6.0)
	var over := player.global_position if state == "carried" else global_position
	prompt.global_position = over + Vector2(-56, -150 if state == "carried" else -90)

func _draw() -> void:
	var s := float(pixel_scale)
	var pulse := 0.6 + 0.4 * sin(clock * 3.0)
	for i in 3: draw_circle(Vector2.ZERO, 9.0 + i * 6.0, Color(Totem.COLORS[0], 0.1 * pulse / (i + 1)))
	var size := Vector2(texture.get_size()) * s
	draw_texture_rect(texture, Rect2(-size / 2.0, size), false)
