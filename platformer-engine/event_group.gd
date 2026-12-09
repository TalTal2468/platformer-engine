class_name EventGroup extends Event

@export var events: Array[Event] = []
func activate() -> void: for event in events: event.activate()
func deactivate() -> void: for event in events: event.deactivate()
