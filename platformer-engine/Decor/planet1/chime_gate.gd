class_name ChimeGate extends Node2D
## Three great crystals and a gate set with coloured stones. Strike the crystals (F) in the order the stones show and
## the gate opens; a wrong one and the stones go dark again.

@export var pillars: Array[Vector2] = []
@export var colors: Array[Color] = []
@export var textures: Array[Texture2D] = []
@export var order: Array[int] = [1, 0, 2, 0]
@export var gate: NodePath
## The middle of the row of stones on the gate (world).
@export var stones_at := Vector2.ZERO
@export var prompt_layer: NodePath
@export var glow_layer: NodePath

var step := 0
var solved := false
var flash: Array[float] = [0.0, 0.0, 0.0]
var fail := 0.0
var told := false
var prompts: Array[WallSign] = []
var vis: Node2D
var player: Player
var key_was_down := true

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	for i in pillars.size(): prompts.append(MiningState.prompt(self, "F - STRIKE THE CRYSTAL", prompt_layer, colors[i]))
	vis = Node2D.new()
	vis.draw.connect(draw_vis)
	var holder := get_node_or_null(glow_layer)
	if holder: holder.add_child.call_deferred(vis)
	else: add_child(vis)

func _process(delta: float) -> void:
	for i in flash.size(): flash[i] = maxf(flash[i] - delta * 1.6, 0.0)
	fail = maxf(fail - delta * 1.5, 0.0)
	vis.queue_redraw()
	if player == null: return
	var near := -1
	if not solved and player.can_move:
		for i in pillars.size():
			if absf(player.global_position.x - pillars[i].x) < 44.0 and absf(player.global_position.y - pillars[i].y) < 80.0: near = i
	var down := Input.is_action_pressed("interact")
	if near >= 0 and down and not key_was_down: strike(near)
	key_was_down = down
	for i in prompts.size():
		if not is_instance_valid(prompts[i]): continue
		prompts[i].modulate.a = move_toward(prompts[i].modulate.a, 1.0 if i == near else 0.0, delta * 6.0)
		prompts[i].global_position = pillars[i] + Vector2(-120, -170)

func strike(i: int) -> void:
	flash[i] = 1.0
	if order[step] == i:
		step += 1
		if step == order.size(): solve()
		return
	step = 1 if order[0] == i else 0       # a wrong strike starts the tune over - and may be its first note
	fail = 1.0
	if not told:
		told = true
		MiningState.say(self, "The stones went dark. Wrong order... start again.")

func solve() -> void:
	solved = true
	for p in prompts: p.queue_free()
	MiningState.say(self, "That's the order! The gate's moving...")
	var g := get_node_or_null(gate) as Node2D
	if g == null: return
	var t := create_tween()
	t.tween_interval(0.6)
	t.tween_callback(func() -> void:
		var p := CPUParticles2D.new()
		p.top_level = true
		p.global_position = stones_at + Vector2(0, 40)
		p.one_shot = true
		p.explosiveness = 0.8
		p.amount = 40
		p.lifetime = 1.4
		p.texture = load("res://Assets/Planet1/cave_chunk.png")
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(40, 90)
		p.direction = Vector2(0, -1)
		p.spread = 70.0
		p.initial_velocity_min = 40.0
		p.initial_velocity_max = 180.0
		p.gravity = Vector2(0, 700)
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		p.scale_amount_min = 1.5
		p.scale_amount_max = 3.0
		p.z_index = 7
		p.z_as_relative = false
		add_child(p)
		p.emitting = true)
	t.tween_property(g, "position:y", g.position.y + 220.0, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(g, "modulate:a", 0.0, 1.6)
	t.tween_callback(func() -> void:
		for c in g.get_children():
			if c is CollisionObject2D: c.queue_free())

func draw_vis() -> void:
	for i in pillars.size():
		var c := colors[i]
		var f := flash[i]
		Pix.disc(vis, pillars[i] + Vector2(0, -40), 70.0, Color(c, 0.05 + 0.25 * f))
		Pix.disc(vis, pillars[i] + Vector2(0, -40), 40.0, Color(c, 0.08 + 0.35 * f))
		var tex := textures[i] if i < textures.size() else null
		if tex:
			var size := tex.get_size() * 3.0
			vis.draw_texture_rect(tex, Rect2(pillars[i] - Vector2(size.x / 2.0, size.y - 4.0), size), false, Color(0.75 + f, 0.75 + f, 0.75 + f))
	if solved and step == order.size() and fail == 0.0 and get_node_or_null(gate) and (get_node(gate) as Node2D).modulate.a < 0.05: return
	for k in order.size():
		var at := stones_at + Vector2((k - (order.size() - 1) / 2.0) * 26.0, 0)
		var c := colors[order[k]]
		var lit := k < step or solved
		if fail > 0.0: c = c.lerp(Color(1, 0.15, 0.1), fail)
		var pts := PackedVector2Array([at + Vector2(0, -9), at + Vector2(8, 0), at + Vector2(0, 9), at + Vector2(-8, 0)])
		Pix.poly(vis, pts, Color(c, 1.0 if lit else 0.45))
		if lit: Pix.disc(vis, at, 16.0, Color(c, 0.25))
