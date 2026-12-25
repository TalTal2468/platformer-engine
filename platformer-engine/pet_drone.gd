class_name PetDrone
extends Sprite2D
## A little companion drone that floats beside the cadet. Cosmetic only for now:
## it follows, bobs, turns to face the player and hides during cutscenes and deaths.

@export var follow_distance := 46.0
@export var follow_height := -62.0
@export var follow_speed := 5.0
@export var bob_amplitude := 3.0
@export var bob_speed := 3.2
@export var snap_distance := 320.0

var player: Player = null
var anchor := Vector2.ZERO
var clock := 0.0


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

	visible = not player.is_dead and player.can_move


func _target() -> Vector2:
	var facing := 1.0
	if player:
		facing = signf(player.last_direction)
		if facing == 0.0:
			facing = 1.0
	return player.global_position + Vector2(-facing * follow_distance, follow_height)
