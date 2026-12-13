@tool
class_name FellTree extends SwayTree
## A tree the player can cut down. Stand by the trunk and press "interact" (F) a few times: chips fly,
## it creaks, and it falls to the right, becoming a log bridge you can walk on. The stump stays behind.
## Put the node where the trunk meets the ground, like a SwayTree.

## Picture row where the cut is: rows below it are the stump.
@export var cut_row := 466:
	set(v): cut_row = v; rebuild()
## How far it falls, in degrees: a little past 90 so the far end rests on the ground across the gap.
@export var fall_degrees := 91.5
## Chops needed.
@export var chops := 3
## How close the player has to stand to the trunk, in pixels.
@export var reach := 60.0
## The log is solid from this far past the cut, so it starts out over the gap, clear of anyone standing by the stump.
@export var solid_from := 40.0

signal felled

var top: Node2D                 # everything above the cut: this is what falls
var log_body: StaticBody2D
var log_shape: CollisionShape2D
var prompt: Node2D
var chips: CPUParticles2D
var leaves: CPUParticles2D
var pivot := Vector2.ZERO       # where the falling part hinges: the far edge of the trunk at the cut
var hits := 0
var key_was_down := false
var state := "standing"         # standing, falling, down

func _ready() -> void:
	super._ready()
	rebuild()

func rebuild() -> void:
	if not is_inside_tree() or texture == null: return
	measure()
	for n in [top, prompt, chips]:
		if n: n.queue_free()
	var s := float(pixel_scale)
	var img := texture.get_image()
	if img.is_compressed(): img.decompress()
	# the trunk's edges at the cut
	var lo := size.x
	var hi := 0
	for x in size.x:
		if img.get_pixel(x, cut_row).a > 0.5:
			lo = mini(lo, x)
			hi = maxi(hi, x)
	pivot = Vector2((hi + 1 - trunk_x) * s, -(size.y - cut_row) * s)
	top = Node2D.new()
	top.position = pivot
	top.draw.connect(draw_top)
	add_child(top, false, Node.INTERNAL_MODE_FRONT)
	# the log: solid only once it is down
	log_body = StaticBody2D.new()
	log_body.collision_layer = 255
	log_body.collision_mask = 255
	top.add_child(log_body)
	log_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var thick := (hi + 1 - lo) * s
	var length := cut_row * s - solid_from
	rect.size = Vector2(thick, length)
	log_shape.shape = rect
	log_shape.position = Vector2(-thick / 2.0, -solid_from - length / 2.0)
	log_shape.disabled = true
	log_body.add_child(log_shape)
	# wood chips at the cut, flying back towards the player
	chips = CPUParticles2D.new()
	chips.emitting = false
	chips.one_shot = true
	chips.amount = 12
	chips.lifetime = 0.7
	chips.explosiveness = 1.0
	chips.direction = Vector2(-1, -1.2)
	chips.spread = 35.0
	chips.initial_velocity_min = 70.0
	chips.initial_velocity_max = 150.0
	chips.gravity = Vector2(0, 420)
	chips.scale_amount_min = 2.0
	chips.scale_amount_max = 3.0
	var wood := Gradient.new()
	wood.set_color(0, Color8(222, 178, 120))
	wood.set_color(1, Color8(148, 78, 78))
	chips.color_initial_ramp = wood
	chips.position = Vector2((lo - trunk_x) * s, pivot.y - 4)
	chips.z_index = 3
	add_child(chips, false, Node.INTERNAL_MODE_FRONT)
	# the prompt
	var tag := WallSign.new()
	tag.text = "F - CUT"
	tag.accent = Color8(120, 220, 160)
	tag.position = Vector2(-48, pivot.y - 92)
	prompt = tag
	prompt.modulate.a = 0.0
	prompt.z_index = 5
	add_child(prompt, false, Node.INTERNAL_MODE_FRONT)
	queue_redraw()

func _draw() -> void:
	draw_rows(self, cut_row, size.y, Vector2.ZERO, 0)      # the stump

func draw_top() -> void:
	draw_rows(top, 0, cut_row, -pivot, shift_top if state == "standing" else 0.0)

func redraw_lean() -> void:
	if top: top.queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	if state == "standing": super._process(delta)
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if player_near() else 0.0, delta * 5.0)

func player_near() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or state != "standing": return false
	var d := player.global_position - global_position
	return absf(d.x) < reach and absf(d.y) < 64.0

## A chop for each press of the key: caught from the key event itself, and also checked every physics frame,
## so no press is missed however short it is or however slowly frames are drawn.
func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not InputMap.has_action("interact"): return
	if event.is_action_pressed("interact") and not event.is_echo() and not key_was_down and player_near():
		key_was_down = true
		chop()

func poll_key() -> void:
	if not InputMap.has_action("interact"): return
	var down := Input.is_action_pressed("interact")
	if down and not key_was_down and player_near(): chop()
	key_was_down = down

## Once down, the log turns solid, but only when no one is inside it (the player dies if something solid overlaps them).
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	poll_key()
	if state != "down" or not log_shape.disabled: return
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = log_shape.shape
	q.transform = log_shape.global_transform
	q.collision_mask = 0xFFFFFFFF
	q.exclude = [log_body.get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(q):
		if hit.collider is CharacterBody2D: return
	log_shape.disabled = false

func chop() -> void:
	if state != "standing": return
	hits += 1
	chips.restart()
	Sfx.play_part(self, "leaves", -12.0, 0.0, 0.8, randf_range(0.9, 1.1))
	var shake := create_tween()
	for i in 4:
		shake.tween_property(top, "position:x", pivot.x + (3.0 if i % 2 == 0 else -3.0), 0.03)
	shake.tween_property(top, "position:x", pivot.x, 0.03)
	if hits >= chops: fall()

func fall() -> void:
	state = "falling"
	Sfx.play_part(self, "tree_fall", -4.0)
	shift_top = 0
	rustle = 0.0
	top.queue_redraw()
	var t := create_tween()
	t.tween_interval(0.15)
	t.tween_property(top, "rotation", deg_to_rad(3.0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)   # creak
	t.tween_property(top, "rotation", deg_to_rad(fall_degrees), 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(landed)
	t.tween_property(top, "rotation", deg_to_rad(fall_degrees - 1.2), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(top, "rotation", deg_to_rad(fall_degrees), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): state = "down"; felled.emit())

## Leaves burst out where the crown hits the ground.
func landed() -> void:
	leaves = CPUParticles2D.new()
	leaves.one_shot = true
	leaves.amount = 40
	leaves.lifetime = 1.4
	leaves.explosiveness = 0.9
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(110, 30)
	leaves.direction = Vector2(0, -1)
	leaves.spread = 70.0
	leaves.initial_velocity_min = 40.0
	leaves.initial_velocity_max = 130.0
	leaves.gravity = Vector2(0, 160)
	leaves.damping_min = 20.0
	leaves.damping_max = 40.0
	leaves.scale_amount_min = 2.0
	leaves.scale_amount_max = 3.0
	var green := Gradient.new()
	green.set_color(0, Color8(40, 148, 110))
	green.set_color(1, Color8(18, 101, 72))
	leaves.color_initial_ramp = green
	leaves.z_index = 4
	var tip := top.global_transform * Vector2(0, -cut_row * pixel_scale * 0.88)
	add_child(leaves, false, Node.INTERNAL_MODE_FRONT)
	leaves.global_position = tip
	leaves.emitting = true
