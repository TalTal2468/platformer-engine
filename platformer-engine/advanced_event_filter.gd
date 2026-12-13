class_name AdvancedEventFilter extends EventFilter

const OUTPUT_MAP := {
	[FilterType.ONLY_ALLOW, EventType.ACTIVATE]: {
		EventType.ACTIVATE: "activate",
		EventType.DEACTIVATE: "",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "activate_if_no_deactivate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate"},
	[FilterType.ONLY_ALLOW, EventType.DEACTIVATE]: {
		EventType.ACTIVATE: "",
		EventType.DEACTIVATE: "deactivate",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: ""},
	[FilterType.ONLY_ALLOW, EventType.ACTIVATE_IF_NO_DEACTIVATE]: {
		EventType.ACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE: "",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "activate_if_no_deactivate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: ""},
	[FilterType.ONLY_ALLOW, EventType.DEACTIVATE_ELSE_ACTIVATE]: {
		EventType.ACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE: "deactivate",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate_else_activate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: ""},
	[FilterType.ONLY_ALLOW, EventType.ACTIVATE_ONLY_WITH_DEACTIVATE]: {
		EventType.ACTIVATE: "activate_only_with_deactivate",
		EventType.DEACTIVATE: "",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate"},

	[FilterType.FILTER_OUT, EventType.ACTIVATE]: {
		EventType.ACTIVATE: "",
		EventType.DEACTIVATE: "deactivate",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: ""},
	[FilterType.FILTER_OUT, EventType.DEACTIVATE]: {
		EventType.ACTIVATE: "activate",
		EventType.DEACTIVATE: "",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "activate_if_no_deactivate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate"},
	[FilterType.FILTER_OUT, EventType.ACTIVATE_IF_NO_DEACTIVATE]: {
		EventType.ACTIVATE: "activate_only_with_deactivate",
		EventType.DEACTIVATE: "deactivate",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate"},
	[FilterType.FILTER_OUT, EventType.DEACTIVATE_ELSE_ACTIVATE]: {
		EventType.ACTIVATE: "activate_only_with_deactivate",
		EventType.DEACTIVATE: "",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: "activate_only_with_deactivate"},
	[FilterType.FILTER_OUT, EventType.ACTIVATE_ONLY_WITH_DEACTIVATE]: {
		EventType.ACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE: "deactivate",
		EventType.ACTIVATE_IF_NO_DEACTIVATE: "activate_if_no_deactivate",
		EventType.DEACTIVATE_ELSE_ACTIVATE: "deactivate_else_activate",
		EventType.ACTIVATE_ONLY_WITH_DEACTIVATE: ""}}

func activate() -> void: apply_filter(EventType.ACTIVATE)
func deactivate() -> void: apply_filter(EventType.DEACTIVATE)
func deactivate_else_activate() -> void: apply_filter(EventType.DEACTIVATE_ELSE_ACTIVATE)
func activate_if_no_deactivate() -> void: apply_filter(EventType.ACTIVATE_IF_NO_DEACTIVATE)
func activate_only_with_deactivate() -> void: apply_filter(EventType.ACTIVATE_ONLY_WITH_DEACTIVATE)

func apply_filter(type: EventType, _method_name: String = "") -> void:
	var filter_key = [filter_type, event_type]
	var output_method: String = OUTPUT_MAP[filter_key].get(type)
	if output_method.is_empty(): return
	for event in unique_events: event.call(output_method)
