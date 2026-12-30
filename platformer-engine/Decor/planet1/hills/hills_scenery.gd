@tool
class_name HillsScenery extends HillsGround
## Rock that is only looked at: it stands behind the way, and nobody bumps into it.
func rebuild() -> void: if is_inside_tree(): queue_redraw()
