@tool
extends StaticBody2D
## One quarter of the pine tree that tree_collectable.gd fells. `slice` picks which quarter
## of the sprite to draw (0 = tip, 3 = trunk), so four stacked blocks make the whole tree.

@export var slice := 0:
	set(value):
		slice = value
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite:
		sprite.frame = slice
