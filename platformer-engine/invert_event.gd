class_name InvertEvent extends EventGroup

@export var smart_invert := true

func activate() -> void:
	if smart_invert: for event in unique_events: event.deactivate_else_activate()
	else: for event in unique_events: event.deactivate()
func deactivate() -> void: for event in unique_events: event.activate()
func deactivate_else_activate() -> void: for event in unique_events: event.activate()
func activate_if_no_deactivate() -> void: pass
func activate_only_with_deactivate() -> void: for event in unique_events: event.deactivate()
