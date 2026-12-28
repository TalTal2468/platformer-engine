extends Node2D
## The Coin Magnet upgrade's gloves — scene: res://magnet_gloves.tscn.
## They hover in front of the cadet while the upgrade is owned; the script only moves and shows them.

@export var follow_distance := 30.0   ## how far in front of the cadet the first glove floats
@export var gap := 12.0               ## extra distance for each glove after the first
@export var height := -40.0           ## height of the first glove above the cadet's feet
@export var drop := 14.0              ## each glove after the first sits this much lower
@export var bob_speed := 2.6
@export var bob_amount := 3.0

var player: Player = null


func _ready() -> void:
	player = get_parent() as Player
	visible = false


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	# Only while the upgrade is owned, not during a death or a cutscene, and not when switched off in the settings.
	visible = player.magnet_radius > 0.0 and not player.is_dead and player.can_move and Menu.settings.gloves
	if not visible:
		return

	var direction := 1.0
	if is_instance_valid(player.player_visuals) and player.player_visuals.scale.x != 0.0:
		direction = signf(player.player_visuals.scale.x)

	var t := Time.get_ticks_msec() * 0.001
	for i in get_child_count():
		var glove := get_child(i) as Sprite2D
		if glove == null:
			continue
		var bob: float = sin(t * bob_speed + float(i) * 2.1) * bob_amount
		glove.position = Vector2(
			direction * (follow_distance + float(i) * gap),
			height + float(i) * drop + bob
		)
		glove.scale = Vector2(direction, 1.0)
