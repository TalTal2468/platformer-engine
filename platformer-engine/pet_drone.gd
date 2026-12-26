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
var charge := 0.0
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

	# teleported (respawn, dev warp, scene change): catch up at once instead of streaking across the level
	if anchor.distance_to(target) > snap_distance:
		anchor = target
	else:
		anchor = anchor.lerp(target, clampf(follow_speed * delta, 0.0, 1.0))

	global_position = anchor + Vector2(0.0, sin(clock * bob_speed) * bob_amplitude)

	# face the cadet
	var side := 1.0
	if player.global_position.x < global_position.x:
		side = -1.0
	scale.x = side

	visible = not player.is_dead and not player.has_flashed_red and player.can_move and player.player_visuals.visible
	if player.is_dead: charge = 0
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
	if model == "patch":
		if not player.expedition or Field.hearts >= Field.max_hearts():
			charge = 0
			return
		charge += delta / stat
		if charge >= 1 and Field.heal():
			charge = 0
			Field.notice.emit("PATCH   /   +1 HEART")
		return
	scan_wait -= delta
	if scan_wait <= 0:
		scan_wait = 0.22
		target_item = scan(stat)

func scan(radius: int) -> Node2D:
	var best: Node2D
	var nearest := float(radius * radius)
	var group := "scout_coins" if model == "finch" else "scout_ore"
	for item in get_tree().get_nodes_in_group(group):
		if not item.is_visible_in_tree() or item.is_queued_for_deletion(): continue
		if item.get("mined") == true: continue
		var distance := player.global_position.distance_squared_to(item.global_position)
		if distance < nearest:
			nearest = distance
			best = item
	return best

func _draw() -> void:
	if model.is_empty(): return
	DroneArt.paint(self, Vector2.ZERO, model, Upgrades.get_level(model), clock)
	if model == "patch" and charge > 0:
		draw_rect(Rect2(-12,14,24,4),Color("132335"))
		draw_rect(Rect2(-11,15,roundi(charge*22),2),Color("95efd5"))
	if not is_instance_valid(target_item) or not target_item.is_visible_in_tree(): return
	if target_item.get("mined") == true: return
	var dir := to_local(target_item.global_position).normalized()
	var tint := Color("ffd76b") if model == "finch" else Color("71eced")
	var tip := (dir * (31 + 2*sin(clock*5))).round()
	for size in [3,2]:
		var color := tint if size == 2 else Color("132335")
		for side in [-1,1]:
			for i in 5:
				var point: Vector2 = (tip - dir*i*2 + dir.orthogonal()*side*i*1.6).round()
				draw_rect(Rect2(point-Vector2.ONE*size,Vector2.ONE*size*2),color)
