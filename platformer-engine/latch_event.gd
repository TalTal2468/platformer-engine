class_name LatchEvent extends Event
## Passes only the first activate() on to its child Events (and events) and ignores deactivate(),
## so stepping off a button doesn't undo what it did (e.g. a door stays open).

@export var events: Array[Event] = []
var latched := false

func activate() -> void:
	if latched: return
	latched = true
	var unique_events = {}
	for event in events:
		if event: unique_events[event] = true
	for child in get_children():
		if child is Event: unique_events[child] = true
	for event in unique_events: event.activate()
