class_name CaveFall extends Node2D
## The way into the caves: walk up to the builders' door behind the falls and the cave gives way. The ground rumbles,
## rocks come down over the door, the floor drops out, and the cadet falls, slides down a long chute in the dark and
## lands in the deep caves. There's no way back up.

## Only once this node's gate_flag is true (the falls let go, the cave behind them open).
@export var gate: NodePath
@export var gate_flag := "released"
@export var reach := 90.0
## The chute, top to bottom (world points on its floor), and where the cadet lands at its foot.
@export var chute := PackedVector2Array()
@export var land := Vector2.ZERO
@export var rubble: Texture2D

var player: Player
var done := false
var quake := 0.0
var dust: CPUParticles2D

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player

func _process(delta: float) -> void:
	quake = maxf(quake - delta * 3.0, 0.0)
	if player and player.camera and (quake > 0.0 or player.camera.offset != Vector2.ZERO) and done:
		player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * quake * 10.0 if quake > 0.0 else Vector2.ZERO
	if done or player == null or not player.can_move: return
	if not gate.is_empty() and not bool(get_node(gate).get(gate_flag)): return
	if player.global_position.distance_to(global_position) < reach: run()

func say(text: String) -> void:
	var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
	if narrator == null: return
	var line := VoiceLine.new()
	line.speaker = "CADET"
	line.text = text
	narrator.say(line)

func burst(at: Vector2, amount: int, up: bool, colors: Array) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.top_level = true
	p.global_position = at
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = amount
	p.lifetime = 1.4
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(60, 6)
	p.direction = Vector2(0, -1) if up else Vector2(0, 1)
	p.spread = 50.0 if up else 15.0
	p.initial_velocity_min = 40.0 if up else 10.0
	p.initial_velocity_max = 140.0 if up else 60.0
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 8.0
	var g := Gradient.new()
	g.set_color(0, colors[0])
	g.set_color(1, colors[1])
	p.color_ramp = g
	p.z_index = 6
	p.z_as_relative = false
	add_child(p)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)
	return p

func run() -> void:
	done = true
	Letterbox.set_on(self, true)
	player.can_move = false
	player.velocity = Vector2.ZERO
	player.anim.play("idle")
	var n := get_tree().get_first_node_in_group("narrator") as Narrator
	if n: n.clear()
	say("What's that rumbling...?")
	var t := create_tween()
	# the cave shudders; grit trickles from the roof
	t.tween_callback(func() -> void:
		quake = 0.6
		Sfx.play_part(self, "stones_falling", -4.0)
		burst(global_position + Vector2(-40, -110), 30, false, [Color(0.55, 0.4, 0.4, 0.9), Color(0.5, 0.4, 0.4, 0.0)]))
	t.tween_interval(1.3)
	# rocks come down over the door and seal it
	t.tween_callback(func() -> void:
		quake = 1.4
		var heap := Sprite2D.new()
		heap.texture = rubble
		heap.scale = Vector2(2.5, 2.5)
		heap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heap.z_index = 0          # behind the cliff rock, so it only shows in the opening
		heap.z_as_relative = false
		heap.top_level = true
		heap.global_position = global_position + Vector2(30, -260)
		add_child(heap)
		var drop := create_tween()
		drop.tween_property(heap, "global_position:y", global_position.y - rubble.get_height() * 1.25 + 8.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		drop.tween_callback(func() -> void:
			quake = 2.0
			burst(global_position + Vector2(0, -10), 40, true, [Color(0.6, 0.45, 0.45, 1.0), Color(0.45, 0.35, 0.36, 0.0)])))
	t.tween_interval(0.9)
	# then the floor gives way under the cadet
	t.tween_callback(func() -> void:
		say("The floor's going—!")
		player.anim.play("fall")
		burst(player.global_position, 26, true, [Color(0.5, 0.38, 0.38, 1.0), Color(0.4, 0.3, 0.3, 0.0)]))
	t.tween_property(player, "global_position:y", player.global_position.y + 70.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(black)
	add_child(layer)
	t.parallel().tween_property(black, "color:a", 1.0, 0.45)
	t.tween_callback(func() -> void:
		player.global_position = chute[0]
		if player.camera: player.camera.reset_smoothing())
	t.tween_interval(0.35)
	t.tween_property(black, "color:a", 0.0, 0.35)
	t.tween_callback(slide.bind(layer))

## Down the chute, faster and faster, dust spraying, rocks tumbling after.
func slide(layer: CanvasLayer) -> void:
	layer.queue_free()
	player.anim.play("wall_slide")
	player.player_visuals.scale.x = absf(player.player_visuals.scale.x)     # facing down the chute
	quake = 0.5
	dust = CPUParticles2D.new()
	dust.amount = 40
	dust.lifetime = 0.7
	dust.direction = Vector2(-1, -0.6)
	dust.spread = 25.0
	dust.initial_velocity_min = 40.0
	dust.initial_velocity_max = 110.0
	dust.gravity = Vector2(0, 160)
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 5.0
	dust.color = Color(0.55, 0.42, 0.42, 0.7)
	dust.z_index = 6
	dust.z_as_relative = false
	player.add_child(dust)
	var rocks := burst(chute[0] + Vector2(-40, -40), 18, false, [Color(0.55, 0.4, 0.4, 1.0), Color(0.5, 0.38, 0.38, 0.6)])
	rocks.direction = (chute[chute.size() - 1] - chute[0]).normalized()
	rocks.lifetime = 3.0
	rocks.explosiveness = 0.2
	rocks.initial_velocity_min = 150.0
	rocks.initial_velocity_max = 260.0
	var total := 0.0
	for i in range(1, chute.size()): total += chute[i].distance_to(chute[i - 1])
	var t := create_tween()
	t.tween_method(along.bind(total), 0.0, 1.0, 3.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# off the end: a short tumble through the air, and down
	var end := chute[chute.size() - 1]
	t.tween_callback(func() -> void:
		dust.emitting = false
		player.anim.play("fall")
		player.player_visuals.rotation = 0.0)
	t.tween_method(func(u: float) -> void:
		player.global_position = end.lerp(land, u) + Vector2(0, -sin(u * PI) * 50.0), 0.0, 1.0, 0.55)
	t.tween_callback(func() -> void:
		quake = 1.2
		burst(land + Vector2(0, -2), 24, true, [Color(0.55, 0.42, 0.42, 0.9), Color(0.5, 0.4, 0.4, 0.0)])
		player.anim.play("idle")
		dust.queue_free())
	t.tween_interval(0.6)
	t.tween_callback(func() -> void:
		player.velocity = Vector2.ZERO
		Letterbox.set_on(self, false)
		player.can_move = true
		say("Ow... No way back up. Only deeper."))

func along(u: float, total: float) -> void:
	var goal := u * total
	var run_len := 0.0
	for i in range(1, chute.size()):
		var a := chute[i - 1]
		var b := chute[i]
		var seg := a.distance_to(b)
		if run_len + seg >= goal or i == chute.size() - 1:
			player.global_position = a.lerp(b, clampf((goal - run_len) / seg, 0.0, 1.0))
			player.player_visuals.rotation = (b - a).angle() * 0.8
			return
		run_len += seg
