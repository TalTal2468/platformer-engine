class_name EventTrigger extends Area2D
## An invisible zone: activates its child Events (and external_events) when the player walks in.

@export var external_events: Array[Event] = []
@export var one_shot := true
@export var activate_on_ready := false
var triggered := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if activate_on_ready: fire.call_deferred()

func _on_body_entered(body: Node2D) -> void:
	if body is Player: fire()

func fire() -> void:
	if triggered and one_shot: return
	triggered = true
	var unique_events = {}
	for event in external_events:
		if event: unique_events[event] = true
	for child in get_children():
		if child is Event: unique_events[child] = true
	for event in unique_events: event.activate()
