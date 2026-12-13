class_name EventTouchTrigger extends Area2D

enum TriggerType {ACTIVATE_ON_ENTER_DEACTIVATE_ON_EXIT, TOGGLE_ACTIVATE_OR_DEACTIVATE_ON_ENTER}
@export var external_events: Array[Event] = []
@export var trigger_type := TriggerType.ACTIVATE_ON_ENTER_DEACTIVATE_ON_EXIT
@export var activate_only_for_player := false

var active := false
var activate_next_toggle := true
var unique_events = {}

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	for event in external_events:
		if event: unique_events[event] = true
	for ETTchild in get_children():
		if ETTchild is Event:
			unique_events[ETTchild] = true

func _physics_process(_delta: float) -> void:
	if not valid_presser() and not should_latch() and active:
		active = false
		if trigger_type == TriggerType.ACTIVATE_ON_ENTER_DEACTIVATE_ON_EXIT:
			for event in unique_events:
				event.deactivate()

func _on_body_entered(body: Node2D) -> void:
	var valid_pushable = not activate_only_for_player and body is Pushable
	if (body is Player or valid_pushable) and not active:
		active = true
		if trigger_type == TriggerType.ACTIVATE_ON_ENTER_DEACTIVATE_ON_EXIT:
			for event in unique_events: event.activate()
		else:
			for event in unique_events:
				if activate_next_toggle: event.activate()
				else: event.deactivate_else_activate()
			activate_next_toggle = not activate_next_toggle

func _on_body_exited(_body: Node2D) -> void:
	if not valid_presser() and not should_latch() and active:
		active = false
		if trigger_type == TriggerType.ACTIVATE_ON_ENTER_DEACTIVATE_ON_EXIT:
			for event in unique_events:
				event.deactivate()

func valid_presser() -> bool:
	var valid = false
	for body in get_overlapping_bodies():
		var valid_pushable = not activate_only_for_player and body is Pushable
		if body is Player or valid_pushable:
			valid = true
			break
	return valid

func should_latch() -> bool: return false
