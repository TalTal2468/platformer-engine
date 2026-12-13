class_name DelayEvent extends EventGroup

enum RetriggerBehaviorTypes {IGNORE, RESET, ALLOW_MULTIPLE}
@export var delay: Dictionary[EventType, float]
@export var retrigger_behavior := RetriggerBehaviorTypes.RESET
var awaiting_timer := false
var current_timer: SceneTreeTimer = null

func activate() -> void: call_after_delay("activate")
func deactivate() -> void: call_after_delay("deactivate")
func deactivate_else_activate() -> void: call_after_delay("deactivate_else_activate")
func activate_if_no_deactivate() -> void: call_after_delay("activate_if_no_deactivate")
func activate_only_with_deactivate() -> void: call_after_delay("activate_only_with_deactivate")

func find_delay(method_name: String) -> float:
	var output_type: EventType = output_labels.find_key(method_name)
	if delay.has(output_type): return delay[output_type]
	else: return 0.0

func call_after_delay(output_type: String) -> void:
	var active_delay := find_delay(output_type)
	if active_delay > 0.0:
		if retrigger_behavior == RetriggerBehaviorTypes.ALLOW_MULTIPLE:
			await get_tree().create_timer(active_delay).timeout
			for event in unique_events: event.call(output_type)
			return
		elif awaiting_timer and retrigger_behavior == RetriggerBehaviorTypes.IGNORE: return
		awaiting_timer = true
		current_timer = get_tree().create_timer(active_delay)
		var original_timer = current_timer
		await original_timer.timeout
		if original_timer == current_timer and is_inside_tree():
			awaiting_timer = false
			current_timer = null
			for event in unique_events: event.call(output_type)
	else: for event in unique_events: event.call(output_type)
