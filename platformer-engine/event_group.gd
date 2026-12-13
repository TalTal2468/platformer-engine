class_name EventGroup extends Event

enum EventType {ACTIVATE, DEACTIVATE, DEACTIVATE_ELSE_ACTIVATE, ACTIVATE_IF_NO_DEACTIVATE, ACTIVATE_ONLY_WITH_DEACTIVATE}
@export var external_events: Array[Event] = []
var unique_events = {}
var output_labels: Dictionary = {
	EventType.ACTIVATE: "activate",
	EventType.DEACTIVATE: "deactivate",
	EventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate_else_activate",
	EventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
	EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate"}

func _ready() -> void:
	for event in external_events:
		if event: unique_events[event] = true
	for event_group_child in get_children():
		if event_group_child is Event:
			unique_events[event_group_child] = true
	if unique_events.is_empty(): push_error("There are no events attached to the EventGroup: ", get_path())
	for event in unique_events: if event == null: push_error("Unexpected null event in: ", get_path())

func activate() -> void: for event in unique_events: event.activate()
func deactivate() -> void: for event in unique_events: event.deactivate()
func deactivate_else_activate() -> void: for event in unique_events: event.deactivate_else_activate()
func activate_if_no_deactivate() -> void: for event in unique_events: event.activate_if_no_deactivate()
func activate_only_with_deactivate() -> void: for event in unique_events: event.activate_only_with_deactivate()
func step_off_latch() -> void: for event in unique_events: event.step_off_latch()
func relatch() -> void: for event in unique_events: event.relatch()
