class_name DelayEvent extends EventGroup

@export var delay := 0.0

func activate() -> void: call_after_delay("activate")
func deactivate() -> void: call_after_delay("deactivate")
func deactivate_else_activate() -> void: call_after_delay("deactivate_else_activate")
func activate_if_no_deactivate() -> void: call_after_delay("activate_if_no_deactivate")
func activate_only_with_deactivate() -> void: call_after_delay("activate_only_with_deactivate")

func call_after_delay(output_type: String) -> void:
	await get_tree().create_timer(delay).timeout
	for event in unique_events: event.call(output_type)
