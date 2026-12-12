class_name EventTouchTrigger extends Area2D

@export var external_events: Array[Event] = []
@export var activate_only_for_player := false

var active := false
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
	if not valid_presser(): active = false

func _on_body_entered(body: Node2D) -> void:
	var valid_pushable = not activate_only_for_player and body is Pushable
	if (body is Player or valid_pushable) and not active:
		active = true
		for event in unique_events:
			event.activate()

func _on_body_exited(_body: Node2D) -> void:
	if not valid_presser() and active:
		active = false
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
