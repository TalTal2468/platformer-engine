class_name CountEvent extends Event
## Fires its child Events (and `events`) once activate() has been called `required` times,
## e.g. three latched buttons that together open one door. deactivate() is ignored.

@export var required := 3
@export var events: Array[Event] = []
var count := 0

func activate() -> void:
	count += 1
	if count != required: return
	var unique_events = {}
	for event in events:
		if event: unique_events[event] = true
	for child in get_children():
		if child is Event: unique_events[child] = true
	for event in unique_events: event.activate()
