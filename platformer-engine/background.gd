extends Node2D

@export var texture: Texture2D

@export var cols := 100
@export var rows := 100
@export var tile_size := 64

func _ready():
	randomize()

	for x in range(cols):
		for y in range(rows):
			var sprite := Sprite2D.new()

			sprite.texture = texture

			sprite.position = Vector2(
				(x - cols / 2.0) * tile_size,
				(y - rows / 2.0) * tile_size
			)

			sprite.flip_h = randf() > 0.5
			sprite.flip_v = randf() > 0.5

			add_child(sprite)
