class_name CustomEventOutputRemap extends EventGroup

enum CustomEventType {
	ACTIVATE,
	DEACTIVATE,
	DEACTIVATE_ELSE_ACTIVATE,
	ACTIVATE_IF_NO_DEACTIVATE,
	ACTIVATE_ONLY_WITH_DEACTIVATE,
	RELATCH,
	STEP_OFF_LATCH}
@export var remap_input_and_output: Dictionary[CustomEventType, CustomEventType]
var custom_output_labels: Dictionary = {
	CustomEventType.ACTIVATE: "activate",
	CustomEventType.DEACTIVATE: "deactivate",
	CustomEventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate_else_activate",
	CustomEventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
	CustomEventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate",
	CustomEventType.RELATCH: "relatch",
	CustomEventType.STEP_OFF_LATCH: "step_off_latch"}

func activate() -> void: remap_event("activate")
func deactivate() -> void: remap_event("deactivate")
func deactivate_else_activate() -> void: remap_event("deactivate_else_activate")
func activate_if_no_deactivate() -> void: remap_event("activate_if_no_deactivate")
func activate_only_with_deactivate() -> void: remap_event("activate_only_with_deactivate")
func step_off_latch() -> void: remap_event("step_off_latch")
func relatch() -> void: remap_event("relatch")

func remap_event(method_name: String) -> void:
	var input_type: CustomEventType = custom_output_labels.find_key(method_name)
	if remap_input_and_output.has(input_type):
		for event in unique_events:
			event.call(custom_output_labels[remap_input_and_output[input_type]])
	else: for event in unique_events: event.call(method_name)
