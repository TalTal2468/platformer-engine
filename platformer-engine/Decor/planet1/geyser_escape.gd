class_name GeyserEscape extends Node2D
## Out of the caves: soon after the rare earth is in hand the ground starts to boil, steam screams up through the
## cracks and a geyser blasts the cadet up the old vent, out of the mountain and onto the snowy peaks above.

@export var rig: NodePath
## The vent's mouth on the peaks (world), and where the cadet comes down.
@export var vent := Vector2.ZERO
@export var land := Vector2.ZERO
@export var puff: Texture2D

var player: Player
var shake := 0.0
var cover: ColorRect
var running := false
var smooth_speed := 0.0
var seq: Tween
var jets: Array[CPUParticles2D] = []

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	var r := get_node_or_null(rig) as MiningRig
	if r: r.mission_complete.connect(func() -> void: get_tree().create_timer(3.2).timeout.connect(start))
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	cover = ColorRect.new()
	cover.color = Color(1, 1, 1, 0)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cover)

func _process(delta: float) -> void:
	if not running or player == null or player.camera == null: return
	shake = maxf(shake - delta * 0.6, 0.0)
	player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 9.0

## Steam: white puffs shooting up from `at`, spread across `width`.
func steam(at: Vector2, width: float, amount: int, speed: float, life: float, one_shot := false) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.top_level = true
	p.global_position = at
	p.texture = puff
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width, 4)
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.6 if one_shot else 0.0
	p.direction = Vector2(0, -1)
	p.spread = 12.0
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, speed * 0.25)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(0.85, 0.9, 1.0, 0.0))
	p.color_ramp = g
	p.z_index = 7
	p.z_as_relative = false
	add_child(p)
	p.emitting = true
	return p

func start() -> void:
	if running or player == null: return
	running = true
	player.can_move = false
	player.velocity = Vector2.ZERO
	MiningState.say(self, "The ground's shaking... it's hot. Steam?!")
	shake = 0.8
	var feet := player.global_position
	jets.clear()
	for dx in [-90.0, 40.0, 130.0]: jets.append(steam(feet + Vector2(dx, 0), 6.0, 24, 320.0, 1.0))
	var t := create_tween()
	seq = t
	t.tween_interval(1.4)
	t.tween_callback(func() -> void:
		shake = 1.6
		for dx in [-40.0, 80.0]: jets.append(steam(feet + Vector2(dx, 0), 10.0, 40, 520.0, 1.2)))
	t.tween_interval(1.2)
	t.tween_callback(func() -> void:
		MiningState.say(self, "WHOA-!")
		shake = 2.5
		steam(feet, 40.0, 160, 1400.0, 1.4, true)
		if player.anim: player.anim.play("jump"))
	t.tween_property(player, "global_position:y", feet.y - 200.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(cover, "color:a", 1.0, 0.35).set_delay(0.08)
	t.tween_interval(0.25)
	t.tween_callback(func() -> void:
		for j in jets: j.queue_free()
		player.global_position = vent + Vector2(0, -10)
		player.camera.reset_smoothing()
		smooth_speed = player.camera.position_smoothing_speed
		player.camera.position_smoothing_speed = 16.0
		steam(vent, 22.0, 140, 1300.0, 1.6, true)
		steam(vent, 16.0, 30, 500.0, 1.4)
		shake = 2.0)
	t.tween_property(cover, "color:a", 0.0, 0.7)
	t.parallel().tween_property(player, "global_position:y", vent.y - 420.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void: if player.anim: player.anim.play("fall"))
	var top := vent + Vector2(0, -420)
	t.tween_method(func(u: float) -> void:
		player.global_position = Vector2(lerpf(top.x, land.x, u), lerpf(top.y, land.y, u * u)), 0.0, 1.0, 0.9)
	t.tween_callback(func() -> void:
		shake = 1.2
		var s := steam(land, 30.0, 30, 260.0, 0.8, true)
		s.color_ramp.set_color(0, Color(1, 1, 1, 1))
		player.velocity = Vector2.ZERO
		player.can_move = true
		running = false
		player.camera.offset = Vector2.ZERO
		if smooth_speed > 0.0: player.camera.position_smoothing_speed = smooth_speed
		MiningState.say(self, "...I'm out! Blown clean out of the mountain."))
	t.tween_interval(3.5)
	t.tween_callback(func() -> void: MiningState.say(self, "It's freezing up here. The suit won't hold its heat for long in this - I need to keep to shelter."))

## Stop it where it is (the dev warp uses this): the cadet is free again.
func cancel() -> void:
	if not running: return
	if seq: seq.kill()
	for j in jets:
		if is_instance_valid(j): j.queue_free()
	jets.clear()
	running = false
	cover.color.a = 0.0
	if player:
		player.can_move = true
		if player.camera: player.camera.offset = Vector2.ZERO
