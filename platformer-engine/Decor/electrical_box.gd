class_name ElectricalBox extends Node2D
## Wall-mounted electrical box: a steady green power LED and a blinking amber/red activity LED.

@export var blink_rate := 1.3
@onready var power_led: CanvasItem = $PowerLED
@onready var activity_led: CanvasItem = $ActivityLED
var t := 0.0

func _ready() -> void:
	t = randf() * 10.0

func _process(delta: float) -> void:
	t += delta
	power_led.modulate.a = 0.85 + 0.15 * sin(t * 9.0)
	activity_led.modulate.a = 1.0 if fmod(t * blink_rate, 1.0) < 0.35 else 0.15
