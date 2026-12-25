class_name SuitAbilityEvent extends Event
## Turns suit features on (or off) on the player, using the Player's own feature switches.
## Used by the tutorial to hand out controls as the player reaches each lesson.

@export_flags("Move", "Jump", "Double Jump", "Gravity Flip", "Dash", "Size Change", "Wall Mechanics") var features := 0
@export var enable := true
@export var revert_on_deactivate := false

func activate() -> void: apply(enable)

func deactivate() -> void:
	if revert_on_deactivate: apply(not enable)

func apply(on: bool) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if not player: return
	if features & 1: player.can_move = on
	if features & 2: player.can_jump = on
	if features & 4:
		# the base count, so bought upgrades stay on top of it (and buying one later doesn't undo the lesson)
		player.base_max_jumps = 2 if on else 1
		player.apply_upgrades()
	if features & 8: player.can_toggle_gravity = on
	if features & 16: player.can_dash = on
	if features & 32: player.can_change_size = on
	if features & 64: player.wall_mechanics_enabled = on
