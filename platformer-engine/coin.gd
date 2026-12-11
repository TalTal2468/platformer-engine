extends Area2D
@export var value: int = 1
@export var is_collected = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.
	body_entered.connect(on_body_entered);

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
func on_body_entered(body: Node2D):
	if is_collected:
		return
	
	if body is Player:
		is_collected=true
		body.collect_coin(value)
		queue_free()
		
		
