class_name ToggleLatchStateEvent extends Event

@export var connected_buttons: Array[EventButton] = []

func activate() -> void:
	for button in connected_buttons:
		if button.active: button.unlatch_button()
		else: button.latch_button()
