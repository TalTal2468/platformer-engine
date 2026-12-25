class_name WarningLight extends Node2D
## A doorway light: red until its door has moved (or its button has been pressed once), then green.

@export var door: Node2D
## Optional: an EventButton to watch instead of a door.
@export var button: Node2D
@export var locked_color := Color(0.93, 0.25, 0.2)
@export var open_color := Color(0.3, 0.85, 0.45)

@onready var lamp: Sprite2D = $Lamp
var door_start := Vector2.ZERO
var is_open := false

func _ready() -> void:
	if door: door_start = door.position
	lamp.modulate = locked_color

func _process(_delta: float) -> void:
	if is_open: return
	if (door and door.position.distance_to(door_start) > 4.0) or (button and button.get("pressed")):
		is_open = true
		lamp.modulate = open_color
