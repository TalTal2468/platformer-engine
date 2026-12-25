class_name MinersLift extends Node2D
## The miners' lift: a cage on cables, up the shaft to the high ledge. Its crank handle is gone - find it lying about,
## fit it (F at the cage) and ride. Once it works it can be called from either end.

@export var width := 224.0
@export var rise := 672.0
@export var handle_at := Vector2.ZERO
@export var handle_texture: Texture2D
@export var prompt_layer: NodePath

var platform: AnimatableBody2D
var cage: Node2D
var handle: Sprite2D
var handle_prompt: WallSign
var crank_prompt: WallSign
var has_handle := false
var fitted := false
var at_top := false
var moving := false
var player: Player
var key_was_down := true
var grumbled := 0.0

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	platform = AnimatableBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 14)
	shape.shape = rect
	shape.position = Vector2(0, 7)
	platform.add_child(shape)
	add_child(platform)
	cage = Node2D.new()
	cage.draw.connect(draw_cage)
	platform.add_child(cage)
	handle = Sprite2D.new()
	handle.texture = handle_texture
	handle.scale = Vector2(2, 2)
	handle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	handle.top_level = true
	handle.global_position = handle_at + Vector2(0, -10)
	add_child(handle)
	handle_prompt = MiningState.prompt(self, "F - TAKE THE CRANK HANDLE", prompt_layer)
	crank_prompt = MiningState.prompt(self, "F - TURN THE CRANK", prompt_layer)

func on_cage() -> bool:
	var p := player.global_position
	return absf(p.x - platform.global_position.x) < width / 2.0 and absf(p.y - platform.global_position.y) < 40.0

## In the shaft (or at its top) but the cage is at the other end.
func can_call() -> bool:
	if not fitted or on_cage(): return false
	var p := player.global_position
	if absf(p.x - global_position.x) > width / 2.0 + 120.0: return false
	var top_y := global_position.y - rise
	return (at_top and absf(p.y - global_position.y) < 60.0) or (not at_top and absf(p.y - top_y) < 60.0)

func _process(delta: float) -> void:
	grumbled -= delta
	if moving or player == null or player.global_position.distance_to(global_position) < rise + 1600.0: queue_redraw()    # (far off: nothing to see)
	if player == null: return
	var down := Input.is_action_pressed("interact")
	var pressed := down and not key_was_down
	key_was_down = down
	var free := player.can_move and not moving
	var near_handle := free and not has_handle and player.global_position.distance_to(handle_at) < 60.0
	var near_crank := free and (on_cage() or can_call())
	if pressed and near_handle:
		has_handle = true
		handle.visible = false
		MiningState.say(self, "A crank handle. Looks like it fits something big.")
	elif pressed and near_crank:
		if fitted: ride()
		elif has_handle:
			fitted = true
			MiningState.say(self, "It fits the lift's crank. Let's hope the cables hold...")
			ride()
		elif grumbled <= 0.0:
			grumbled = 6.0
			MiningState.say(self, "The lift's crank has no handle. There must be one lying around here somewhere.")
	handle_prompt.modulate.a = move_toward(handle_prompt.modulate.a, 1.0 if near_handle else 0.0, delta * 6.0)
	handle_prompt.global_position = handle_at + Vector2(-130, -120)
	crank_prompt.text = "F - CALL THE LIFT" if can_call() else "F - TURN THE CRANK"
	crank_prompt.modulate.a = move_toward(crank_prompt.modulate.a, 1.0 if near_crank else 0.0, delta * 6.0)
	crank_prompt.global_position = player.global_position + Vector2(-110, -150)

func ride() -> void:
	moving = true
	Sfx.play_part(self, "wheel_gravel", -6.0, 0.0, 3.4, 0.8)
	var riding := on_cage()
	if riding:
		player.can_move = false
		player.velocity = Vector2.ZERO
	var from := platform.position.y
	var to := 0.0 if at_top else -rise
	var t := create_tween()
	t.tween_method(func(y: float) -> void:
		platform.position.y = y
		if riding: player.global_position.y = platform.global_position.y - 1.0, from, to, 3.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		at_top = not at_top
		moving = false
		if riding:
			player.velocity = Vector2.ZERO
			player.can_move = true)

## Cables from the pulley at the top of the shaft down to the cage.
func _draw() -> void:
	var top := Vector2(0, -rise - 90.0)
	var cage_top := platform.position + Vector2(0, -90)
	for s in [-1.0, 1.0]:
		Pix.line(self, top + Vector2(s * 20.0, 0), cage_top + Vector2(s * width * 0.3, 0), Color(0.45, 0.45, 0.5), 2.0)
	Pix.disc(self, top, 14.0, Color(0.35, 0.35, 0.4))
	Pix.disc(self, top, 5.0, Color(0.2, 0.2, 0.24))

## The cage: a floor of plates, corner posts, a roof frame, bars on the sides, the crank on its post.
func draw_cage() -> void:
	var w := width / 2.0
	var steel := Color(0.62, 0.62, 0.64)
	var dark := Color(0.3, 0.3, 0.34)
	cage.draw_rect(Rect2(-w, 0, width, 12), dark)
	cage.draw_rect(Rect2(-w, 0, width, 3), steel)
	for x in [-w, w - 6.0]: cage.draw_rect(Rect2(x, -90, 6, 90), steel)
	cage.draw_rect(Rect2(-w, -92, width, 6), steel)
	cage.draw_rect(Rect2(-w, -60, width, 3), Color(0.85, 0.55, 0.2))
	for k in 5: cage.draw_rect(Rect2(-w + 3.0, -86 + k * 17.0, 3, 10), dark)
	cage.draw_rect(Rect2(w - 40.0, -40, 8, 40), dark)
	if fitted:
		var a := Time.get_ticks_msec() * 0.006 if moving else 0.6
		Pix.line(cage, Vector2(w - 36.0, -38), Vector2(w - 36.0, -38) + Vector2.from_angle(a) * 14.0, Color(0.6, 0.4, 0.25), 3.0)
