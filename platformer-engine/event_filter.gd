class_name EventFilter extends EventGroup

enum FilterType {ONLY_ALLOW, FILTER_OUT}
@export var filter_type := FilterType.ONLY_ALLOW
@export var event_type := EventType.ACTIVATE

func activate() -> void:
	apply_filter(EventType.ACTIVATE, "activate")

func deactivate() -> void:
	apply_filter(EventType.DEACTIVATE, "deactivate")

func deactivate_else_activate() -> void:
	apply_filter(EventType.DEACTIVATE_ELSE_ACTIVATE, "deactivate_else_activate")

func activate_if_no_deactivate() -> void:
	apply_filter(EventType.ACTIVATE_IF_NO_DEACTIVATE, "activate_if_no_deactivate")

func activate_only_with_deactivate() -> void:
	apply_filter(EventType.ACTIVATE_ONLY_WITH_DEACTIVATE, "activate_only_with_deactivate")

func apply_filter(type: EventType, method_name: String) -> void:
	if filter_type == FilterType.ONLY_ALLOW:
		if event_type == type:
			for event in unique_events: event.call(method_name)
	elif event_type != type:
		for event in unique_events:
			event.call(method_name)
