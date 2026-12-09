extends AnimatableBody2D


# Called when the node enters the scene tree for the first time.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
func slam():
	$GPUParticles2D.restart()
	$GPUParticles2D.emitting = true
