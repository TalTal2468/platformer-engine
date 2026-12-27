class_name PetDrone
extends Sprite2D
## Starter companion and three Terra drones. Scans never pick up items.

@export var follow_distance := 46.0
@export var follow_height := -62.0
@export var follow_speed := 5.0
@export var bob_amplitude := 3.0
@export var bob_speed := 3.2
@export var snap_distance := 320.0

var player: Player = null
var anchor := Vector2.ZERO
var clock := 0.0
var scan_wait := 0.0
var target_item: Node2D
var model := ""
const STARTER := preload("res://Assets/ui/drone.png")


func _ready() -> void:
	player = get_parent() as Player
	if player:
		anchor = _target()
	global_position = anchor


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	clock += delta
	var target := _target()
	# Each model has a distinct hovering gait; scan ranges and rewards are unchanged.
	var resting := player.is_on_floor() and absf(player.velocity.x) < 20.0
	if resting and player.can_move:
		match Field.active:
			"finch": target += Vector2(sin(clock * 2.5) * 14, -absf(sin(clock * 2.5)) * 10)
			"mole": target += Vector2(sin(clock * 0.9) * 5, 8)
			"patch": target += Vector2(sin(clock * 1.3) * 7, -10)
	elif player.is_dashing and Field.active != "":
		target.x -= signf(player.last_direction) * 20

	# teleported (respawn, dev warp, scene change): catch up at once instead of streaking across the level
	if anchor.distance_to(target) > snap_distance:
		anchor = target
	else:
		anchor = anchor.lerp(target, clampf(follow_speed * delta, 0.0, 1.0))

	var rate := bob_speed
	var amplitude := bob_amplitude
	match Field.active:
		"finch": rate = 6.0; amplitude = 4.0
		"mole": rate = 1.7; amplitude = 2.0
		"patch": rate = 4.0; amplitude = 5.0
	global_position = anchor + Vector2(0.0, sin(clock * rate) * amplitude)

	# face the cadet
	var side := 1.0
	if player.global_position.x < global_position.x:
		side = -1.0
	scale.x = side

	visible = not player.is_dead and not player.has_flashed_red and player.can_move and player.player_visuals.visible
	if visible: update_drone(delta)


func _target() -> Vector2:
	var facing := 1.0
	if player:
		facing = signf(player.last_direction)
		if facing == 0.0:
			facing = 1.0
	return player.global_position + Vector2(-facing * follow_distance, follow_height)

func update_drone(delta: float) -> void:
	if model != Field.active:
		model = Field.active
		texture = STARTER if model.is_empty() else null
		target_item = null
		scan_wait = 0
		queue_redraw()
	if model.is_empty(): return
	queue_redraw()
	var stat := Field.drone_stat(model, Upgrades.get_level(model))
	scan_wait -= delta
	if scan_wait <= 0:
		scan_wait = 0.22
		target_item = scan(stat)

func available(item: Node2D) -> bool:
	if not is_instance_valid(item) or not item.is_visible_in_tree() or item.is_queued_for_deletion():
		return false
	if model == "patch": return not item.get("is_felled") and not item.get("is_falling")
	return item.get("mined") != true

func scan(radius: int) -> Node2D:
	var best: Node2D
	var nearest := float(radius * radius)
	var group: String
	match model:
		"finch": group = "scout_coins"
		"mole": group = "scout_ore"
		"patch": group = "tree_collectable"
		_: return null
	for item in get_tree().get_nodes_in_group(group):
		if not available(item): continue
		var distance := player.global_position.distance_squared_to(item.global_position)
		if distance < nearest:
			nearest = distance
			best = item
	return best

func _draw() -> void:
	if model.is_empty(): return
	DroneArt.paint(self, Vector2.ZERO, model, Upgrades.get_level(model), clock)
	if not available(target_item): return
	var dir := to_local(target_item.global_position).normalized()
	var tint := Color("ffd76b") if model == "finch" else Color("71eced")
	if model == "patch": tint = Color("ff9277")
	var tip := (dir * (31 + 2*sin(clock*5))).round()
	for size in [3,2]:
		var color := tint if size == 2 else Color("132335")
		for side in [-1,1]:
			for i in 5:
				var point: Vector2 = (tip - dir*i*2 + dir.orthogonal()*side*i*1.6).round()
				draw_rect(Rect2(point-Vector2.ONE*size,Vector2.ONE*size*2),color)
