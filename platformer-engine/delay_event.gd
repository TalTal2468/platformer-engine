class_name DelayEvent extends EventGroup

enum RetriggerBehaviorTypes {IGNORE, RESET, ALLOW_MULTIPLE}
enum DelayEventType {ACTIVATE, DEACTIVATE, DEACTIVATE_ELSE_ACTIVATE, ACTIVATE_IF_NO_DEACTIVATE, ACTIVATE_ONLY_WITH_DEACTIVATE, STEP_OFF_LATCH}
@export var delay: Dictionary[DelayEventType, float]
@export var retrigger_behavior := RetriggerBehaviorTypes.RESET
@export var allow_relatch := true

var awaiting_timer := false
var current_timer: SceneTreeTimer = null
var delay_output_labels: Dictionary = {
	DelayEventType.ACTIVATE: "activate",
	DelayEventType.DEACTIVATE: "deactivate",
	DelayEventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate_else_activate",
	DelayEventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
	DelayEventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate",
	DelayEventType.STEP_OFF_LATCH: "step_off_latch"}

func activate() -> void: call_after_delay("activate")
func deactivate() -> void: call_after_delay("deactivate")
func deactivate_else_activate() -> void: call_after_delay("deactivate_else_activate")
func activate_if_no_deactivate() -> void: call_after_delay("activate_if_no_deactivate")
func activate_only_with_deactivate() -> void: call_after_delay("activate_only_with_deactivate")
func relatch() -> void: call_after_delay("relatch")
func step_off_latch() -> void: call_after_delay("step_off_latch")

func find_delay(method_name: String) -> float:
	if not method_name == "relatch":
		var output_type: DelayEventType = delay_output_labels.find_key(method_name)
		if delay.has(output_type): return delay[output_type]
		else: return 0.0
	return 0.0

func call_after_delay(output_type: String) -> void:
	var active_delay := find_delay(output_type)
	if active_delay > 0.0 or (allow_relatch and output_type == "relatch"):
		if retrigger_behavior == RetriggerBehaviorTypes.ALLOW_MULTIPLE:
			await get_tree().create_timer(active_delay).timeout
			if is_inside_tree(): call_method(output_type)
			return
		elif awaiting_timer and retrigger_behavior == RetriggerBehaviorTypes.IGNORE: return
		awaiting_timer = true
		current_timer = get_tree().create_timer(active_delay)
		var original_timer = current_timer
		await original_timer.timeout
		if original_timer == current_timer and is_inside_tree():
			awaiting_timer = false
			current_timer = null
			call_method(output_type)
	else: for event in unique_events: event.call(output_type)

func call_method(output_type) -> void:
	if output_type == "step_off_latch":
		for event in unique_events: event.deactivate_else_activate()
	else: for event in unique_events: event.call(output_type)
