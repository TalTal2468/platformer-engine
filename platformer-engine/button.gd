class_name EventButton extends EventTouchTrigger

@onready var button_visual = $ButtonVisual
@export var latch := false
var height_animation_tween: Tween
var already_valid_presser := false

func _physics_process(delta: float) -> void:
	animate_height(15 if active else 25)
	super._physics_process(delta)

func _on_body_entered(body: Node2D) -> void:
	super._on_body_entered(body)
	if valid_presser() and active and latch and not already_valid_presser:
		already_valid_presser = true
		should_unlatch = false
		for event in unique_events: event.relatch()

func _on_body_exited(body: Node2D) -> void:
	super._on_body_exited(body)
	if not valid_presser():
		already_valid_presser = false
		if active: for event in unique_events: event.step_off_latch()

func animate_height(target_height: float) -> void:
	if target_height == button_visual.size.y: return
	if height_animation_tween and height_animation_tween.is_valid():
		height_animation_tween.kill()
	height_animation_tween = create_tween()
	height_animation_tween.set_trans(Tween.TRANS_CUBIC)
	height_animation_tween.set_ease(Tween.EASE_OUT)
	height_animation_tween.tween_method(set_height, button_visual.size.y, target_height, 0.1)

func set_height(height: float) -> void:
	button_visual.size.y = height
	button_visual.position.y = -height

func should_latch() -> bool: return latch

func latch_button() -> void:
	if not active:
		active = true
		if trigger_type == TriggerType.ACTIVATE_ON_ENTER_DEACTIVATE_ON_EXIT:
			for event in unique_events: event.activate()
		else:
			for event in unique_events:
				if activate_next_toggle: event.activate()
				else: event.deactivate_else_activate()
			activate_next_toggle = not activate_next_toggle

func unlatch_button() -> void:
	if active and not valid_presser():
		active = false
		if trigger_type == TriggerType.ACTIVATE_ON_ENTER_DEACTIVATE_ON_EXIT:
			for event in unique_events:
				event.deactivate()
	elif active and valid_presser(): should_unlatch = true
