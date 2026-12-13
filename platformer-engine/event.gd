class_name Event extends Node

func activate() -> void: pass
func deactivate() -> void: pass

func deactivate_else_activate() -> void:
	if overrides_deactivate(): deactivate()
	else: activate()

func activate_if_no_deactivate() -> void:
	if not overrides_deactivate(): activate()

func activate_only_with_deactivate() -> void:
	if overrides_deactivate(): activate()

func relatch() -> void: pass
func step_off_latch() -> void: pass

func overrides_deactivate() -> bool:
	return get_script().has_script_method("deactivate")
