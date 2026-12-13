class_name SequenceEvent extends EventGroup

enum OrderType {CHILDREN_EVENTS_FIRST, EXTERNAL_EVENTS_FIRST}
@export var order := OrderType.CHILDREN_EVENTS_FIRST
@export var uniform_delay := 0.0

func _ready() -> void:
	if order == OrderType.CHILDREN_EVENTS_FIRST:
		for sequence_event_child in get_children():
			if sequence_event_child is Event:
				unique_events[sequence_event_child] = true
		for event in external_events:
			if event: unique_events[event] = true
	else: super._ready()

func activate() -> void: sequence("activate")
func deactivate() -> void: sequence("deactivate")
func deactivate_else_activate() -> void: sequence("deactivate_else_activate")
func activate_if_no_deactivate() -> void: sequence("activate_if_no_deactivate")
func activate_only_with_deactivate() -> void: sequence("activate_only_with_deactivate")
func step_off_latch() -> void: sequence("step_off_latch")
func relatch() -> void: sequence("relatch")

func sequence(method_name: String) -> void:
	if uniform_delay > 0.0:
		var first_event = unique_events.keys()[0]
		first_event.call(method_name)
		for event in unique_events:
			if event != first_event:
				await get_tree().create_timer(uniform_delay).timeout
				if is_inside_tree(): event.call(method_name)
	else: for event in unique_events: event.call(method_name)
