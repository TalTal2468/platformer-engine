class_name SetEventOutput extends EventGroup

@export var output_type := EventType.ACTIVATE
var output_labels: Dictionary = {
	EventType.ACTIVATE: "activate",
	EventType.DEACTIVATE: "deactivate",
	EventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate_else_activate",
	EventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
	EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate",
}

func activate() -> void: for event in unique_events: event.call(output_labels[output_type])
func deactivate() -> void: for event in unique_events: event.call(output_labels[output_type])
func deactivate_else_activate() -> void: for event in unique_events: event.call(output_labels[output_type])
func activate_if_no_deactivate() -> void: for event in unique_events: event.call(output_labels[output_type])
func activate_only_with_deactivate() -> void: for event in unique_events: event.call(output_labels[output_type])
