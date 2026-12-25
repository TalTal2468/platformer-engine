class_name StoneBox extends Pushable
## A carved stone block for the totem puzzle: pushed like any box, and marked with one totem's symbol.
## It wakes that totem when it rests on the totem's plate (TotemPlate).

const ART := ["res://Assets/Planet1/box_moon.png", "res://Assets/Planet1/box_sun.png", "res://Assets/Planet1/box_blood.png"]

## 0 moon, 1 sun, 2 blood.
@export_range(0, 2) var symbol := 0:
	set(v):
		symbol = v
		if is_node_ready(): $Art.texture = load(ART[symbol])

func _ready() -> void:
	$Art.texture = load(ART[symbol])
	super._ready()

## A stone never rides on the player's head (it would crush them against the next thing they walk into):
## landing on them, it slides off to the side they are not walking to.
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_collider() is Player and c.get_normal().y < -0.5:
			var p := c.get_collider() as Player
			var side := signf(global_position.x - p.global_position.x)
			if side == 0.0: side = -signf(p.velocity.x) if p.velocity.x != 0.0 else 1.0
			velocity.x = side * 260.0
			move_and_collide(Vector2(side * 260.0 * delta, 0.0))
