class_name EventGroup extends Event

@export var external_events: Array[Event] = []
var unique_events = {}

func _ready() -> void:
	for event in external_events:
		if event: unique_events[event] = true
	for button_child in get_children():
		if button_child is Event:
			unique_events[button_child] = true

func activate() -> void: for event in unique_events: event.activate()
func deactivate() -> void: for event in unique_events: event.deactivate()
