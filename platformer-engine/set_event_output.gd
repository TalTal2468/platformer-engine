class_name SetEventOutput extends EventGroup

@export var output_type := EventType.ACTIVATE

func activate() -> void: call_event_method()
func deactivate() -> void: call_event_method()
func deactivate_else_activate() -> void: call_event_method()
func activate_if_no_deactivate() -> void: call_event_method()
func activate_only_with_deactivate() -> void: call_event_method()

func call_event_method() -> void:
	for event in unique_events: event.call(output_labels[output_type])
