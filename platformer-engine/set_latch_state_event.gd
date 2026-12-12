class_name SetLatchStateEvent extends Event

enum ButtonStates {LATCHED, UNLATCHED}
@export var connected_buttons: Array[EventButton] = []
@export var state := ButtonStates.LATCHED

func activate() -> void:
	for button in connected_buttons:
		if state == ButtonStates.LATCHED: button.latch_button()
		else: button.unlatch_button()
