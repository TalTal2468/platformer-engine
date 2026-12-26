extends Node2D
## Simple motion for Terra's scenery: drift sideways (wrapping round) and/or bob. Tune it in the Inspector.

@export var speed := 0.0          # pixels a second; negative flies left
@export var left := -1000.0
@export var right := 4200.0
@export var bob := 0.0            # pixels up and down
@export var bob_speed := 1.6

var clock := 0.0
@onready var home_y := position.y

func _process(delta: float) -> void:
	clock += delta
	position.x += speed * delta
	if speed > 0.0 and position.x > right: position.x = left
	elif speed < 0.0 and position.x < left: position.x = right
	position.y = home_y + sin(clock * bob_speed + position.x * 0.01 * float(speed == 0.0)) * bob
