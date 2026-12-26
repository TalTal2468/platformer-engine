extends Node2D
## Arcadia movement, damage and timed gates.
@onready var player: Player = $"../Player"
@onready var kit = $"../FieldKit"
const RANGE := 450.0
const TRIAL_SECONDS := 6.0
var invulnerable := 0.0
var rope: Node2D
var length := 0.0
var echo_ready := true
var gliding := false
var remaining := 0.0
var next_gate := 0
var at_start := false
var anchors: Array[Node] = []
var gates: Array[Node] = []

func _ready() -> void:
	player.expedition = self
	player.player_respawned.connect(respawn)
	for prop in get_children():
		if prop.kind == "anchor": anchors.append(prop)
		if prop.kind == "gate": gates.append(prop)
	Field.hearts = Field.max_hearts()
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = 2
	var cable := Node2D.new()
	cable.draw.connect(draw_cable.bind(cable))
	add_child(cable, false, Node.INTERNAL_MODE_FRONT)

func draw_cable(cable: Node2D) -> void:
	# The rings hang on a disused haul line spanning the river.
	var first: Vector2 = anchors.front().position
	var last: Vector2 = anchors.back().position
	var points := [first + Vector2(-192, 19)]
	for anchor in anchors: points.append(anchor.position)
	points.append(last + Vector2(234, 74))
	for i in points.size() - 1:
		var a: Vector2 = points[i] - Vector2(0, 54)
		var b: Vector2 = points[i+1] - Vector2(0, 54)
		for x in range(int(a.x), int(b.x), 2):
			var t := inverse_lerp(a.x,b.x,x)
			var y := 2 * roundi((lerpf(a.y,b.y,t) + 32*t*(1-t)) / 2.0)
			cable.draw_rect(Rect2(x,y,2,6), Color("233344"))
			cable.draw_rect(Rect2(x,y,2,2), Color("91a6ae"))
	for end in [points.front()-Vector2(0,54), points.back()-Vector2(0,54)]:
		var foot := -64 if end.x < first.x else -128
		cable.draw_rect(Rect2(end.x-8,end.y-10,16,foot-end.y+10),Color("243440"))
		cable.draw_rect(Rect2(end.x-6,end.y-8,8,foot-end.y+8),Color("637888"))
		for y in [-6,10,foot-end.y-18]:
			cable.draw_rect(Rect2(end.x-10,end.y+y,20,6),Color("afc1c6"))

func hurt() -> void:
	if invulnerable > 0 or not player.can_die or not player.can_move or player.is_dead or player.has_flashed_red: return
	Field.hearts -= 1
	Field.changed.emit()
	if Field.hearts <= 0:
		player.die()
		return
	invulnerable = 1.6
	release_rope()
	var flash := create_tween()
	flash.tween_property(player.player_visuals, "modulate", PixelUI.BAD, 0.06)
	flash.tween_property(player.player_visuals, "modulate", Color.WHITE, 0.28)

func on_death() -> void:
	release_rope()
	remaining = 0.0
	update_gates()

func respawn() -> void:
	Field.hearts = Field.max_hearts()
	Field.changed.emit()
	invulnerable = 2.0
	echo_ready = true

func release_rope() -> void:
	rope = null
	gliding = false

func target(direction: float) -> Node2D:
	var best: Node2D
	var score := INF
	for anchor in anchors:
		var d: Vector2 = anchor.global_position - player.global_position
		if d.y > -35 or d.length() > RANGE: continue
		# Never fire through an island, trunk or player-built bridge.
		var ray := PhysicsRayQueryParameters2D.create(player.global_position - Vector2(0,28), anchor.global_position, player.collision_mask, [player.get_rid()])
		if not player.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(): continue
		var cost := d.length() + (250.0 if direction * d.x < -10 else 0.0)
		if cost < score:
			best = anchor
			score = cost
	return best

## Called by Player after gravity and jump input, before its single move_and_slide.
## Only cancel outward radial speed. The tangential component survives release.
func swing(delta: float, direction: float) -> bool:
	if player.is_on_floor(): echo_ready = true
	if 1 in Field.found and echo_ready and not player.can_dash_internal and not player.is_on_floor():
		echo_ready = false
		player.can_dash_internal = true
		player.dash_cooldown_timer = minf(player.dash_cooldown_timer, 0.12)
	gliding = not rope and 0 in Field.found and Input.is_action_pressed("jump") and player.velocity.y > 120
	if gliding: player.velocity.y = 120
	if Field.tether and Input.is_action_just_pressed("tether") and not Input.is_key_pressed(KEY_CTRL):
		rope = target(direction)
		if rope:
			length = rope.global_position.distance_to(player.global_position)
			Sfx.play_part(self, "activate", -16.0, 0.0, 0.15)
	if not rope or not Input.is_action_pressed("tether"):
		rope = null
		return false
	gliding = false
	var speed := 270.0 if Upgrades.get_level("power_reel") > 0 else 200.0
	if Input.is_action_pressed("jump"): length = maxf(54.0, length - speed * delta)
	var offset := player.global_position - rope.global_position
	var radial := offset.normalized()
	player.velocity.x += direction * 1050.0 * delta
	var limit := (length - offset.length()) / delta
	var excess := player.velocity.dot(radial) - limit
	if excess > 0: player.velocity -= radial * excess
	player.velocity = player.velocity.limit_length(820.0)
	return true

func _physics_process(delta: float) -> void:
	invulnerable -= delta
	queue_redraw()
	if not player.can_move or player.is_dead or player.has_flashed_red or Letterbox.cutscene(self):
		release_rope()
		return
	var at := player.global_position
	var hint := ""
	if rope or (Field.tether and target(Input.get_axis("left","right"))):
		hint = "HOLD Q  TETHER" if not rope else "JUMP  REEL IN    RELEASE Q  LET GO"
	for prop in get_children():
		if not prop.visible or absf(at.x - prop.global_position.x) > 145: continue
		var message: String = prop.visit(player)
		if message != "": hint = message
	kit.context = hint
	trial(delta, at)

func trial(delta: float, at: Vector2) -> void:
	if Field.completed.has(Field.TRIAL): return
	var near := absf(at.x - gates[0].position.x) < 32 and absf(at.y - gates[0].position.y) < 155
	if near and not at_start and remaining <= 0:
		next_gate = 1
		remaining = TRIAL_SECONDS
	at_start = near
	if remaining <= 0: return
	remaining -= delta
	if remaining <= 0:
		update_gates()
		Field.notice.emit("SWITCHBACK   /   TOUCH START TO RETRY")
		return
	var gap: Vector2 = at - gates[next_gate].position
	if absf(gap.x) < 35 and gap.y >= -215 and gap.y <= 18:
		next_gate += 1
		Sfx.play_part(self, "activate", -14.0, 0.0, 0.25, 1.0 + next_gate * 0.1)
		if next_gate == gates.size():
			Field.complete(Field.TRIAL)
			remaining = 0.0
	update_gates()

func update_gates() -> void:
	for i in gates.size():
		var on := Field.completed.has(Field.TRIAL) or (remaining > 0 and i < next_gate)
		if gates[i].lit != on:
			gates[i].lit = on
			gates[i].queue_redraw()

func _draw() -> void:
	if rope:
		draw_line(rope.global_position, player.global_position - Vector2(0, 28), PixelUI.BG, 6)
		draw_line(rope.global_position, player.global_position - Vector2(0, 28), PixelUI.TEAL, 2)
	if gliding:
		for side in [-1, 1]:
			for i in 5:
				var pos := player.global_position + Vector2(side * (9 + i*7) - 4, -45 - i*3)
				draw_rect(Rect2(pos, Vector2(8, 16-i*2)), PixelUI.BORDER_DIM)
				draw_rect(Rect2(pos+Vector2(1,1), Vector2(6, 11-i*2)), PixelUI.GOLD)
