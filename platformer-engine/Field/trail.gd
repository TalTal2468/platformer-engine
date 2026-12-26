extends Node2D
@onready var player: Player = $"../Player"
@onready var kit = $"../FieldKit"
const RANGE := 450.0
var rope: Node2D
var length := 0.0
var anchors: Array[Node] = []

func _ready() -> void:
	player.expedition = self
	for prop in get_children():
		if prop.kind == "anchor": anchors.append(prop)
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

func release_rope() -> void:
	rope = null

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
	if Field.tether and Input.is_action_just_pressed("tether") and not Input.is_key_pressed(KEY_CTRL):
		rope = target(direction)
		if rope:
			length = rope.global_position.distance_to(player.global_position)
			Sfx.play_part(self, "activate", -16.0, 0.0, 0.15)
	if not rope or not Input.is_action_pressed("tether"):
		rope = null
		return false
	var speed := reel_speed()
	if Input.is_action_pressed("jump"): length = maxf(54.0, length - speed * delta)
	var offset := player.global_position - rope.global_position
	var radial := offset.normalized()
	player.velocity.x += direction * 1050.0 * delta
	var limit := (length - offset.length()) / delta
	var excess := player.velocity.dot(radial) - limit
	if excess > 0: player.velocity -= radial * excess
	player.velocity = player.velocity.limit_length(820.0)
	return true

func reel_speed() -> float:
	if Field.active == "patch":
		return 200.0 + 2.0 * Field.drone_stat("patch",Upgrades.get_level("patch"))
	return 200.0

func _physics_process(delta: float) -> void:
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

func _draw() -> void:
	if rope:
		draw_line(rope.global_position, player.global_position - Vector2(0, 28), PixelUI.BG, 6)
		draw_line(rope.global_position, player.global_position - Vector2(0, 28), PixelUI.TEAL, 2)
