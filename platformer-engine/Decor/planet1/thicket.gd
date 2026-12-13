class_name Thicket extends Node2D
## A wall of bramble at the forest's edge. Walking or an ordinary dash only shakes it (a few leaves fall); a triple dash
## (player.triple_dash) smashes straight through: it bursts into leaves and twigs, and what's left is flattened brush.
## Origin: the bottom middle, on the ground.

@export var texture: Texture2D
@export var broken_texture: Texture2D
@export var bits_texture: Texture2D
@export var pixel_scale := 2.0
## The solid part, as wide as the picture and much taller (the forest behind it can't be jumped either).
@export var block := Vector2(64, 1536)

var player: Player
var body: StaticBody2D
var broken := false
var wobble := 0.0
var bits: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	body = StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = block
	shape.shape = rect
	shape.position = Vector2(0, -block.y / 2.0)
	body.add_child(shape)
	add_child(body)

func _physics_process(delta: float) -> void:
	wobble = maxf(0.0, wobble - delta * 3.0)
	if not broken and player and player.is_dashing:
		var dx := player.global_position.x - global_position.x
		var up := global_position.y - player.global_position.y
		var near := absf(dx) < block.x / 2.0 + 64.0 and up > -20.0 and up < 260.0
		if near and signf(-dx) == signf(player.dash_direction.x):
			if player.triple_dash: smash()
			elif wobble < 0.5: shake(dx)
	for b in bits:
		b.vel.y += 900.0 * delta
		b.vel.x *= 1.0 - delta * 1.5
		b.pos += b.vel * delta
		b.rot += b.spin * delta
		b.life -= delta
	bits = bits.filter(func(b: Dictionary) -> bool: return b.life > 0.0)
	if wobble > 0.0 or not bits.is_empty(): queue_redraw()

## Bounced off it: it rustles and drops a few leaves.
func shake(dx: float) -> void:
	wobble = 1.0
	for i in 5: fling(Vector2(signf(dx) * 20.0, -rng.randf_range(40, 150)), 90.0, 0.4)

func smash() -> void:
	broken = true
	wobble = 1.0
	body.queue_free()
	var dir := signf(player.dash_direction.x)
	for i in 46: fling(Vector2(rng.randf_range(-28, 28), -rng.randf_range(10, 170)), 330.0, 1.0, dir)
	Sfx.play(self, Sfx.boom(), -22.0)
	Sfx.play_part(self, "leaves", -2.0)
	queue_redraw()

func fling(at: Vector2, power: float, life: float, dir := 0.0) -> void:
	var v := Vector2(rng.randf_range(-1.0, 1.0) * power * 0.6 + dir * power, -rng.randf_range(0.3, 1.0) * power)
	bits.append({"pos": at, "vel": v, "rot": rng.randf() * TAU, "spin": rng.randf_range(-12, 12),
		"kind": rng.randi() % 5, "life": rng.randf_range(0.6, 1.2) * life + 0.3})

func _draw() -> void:
	var tex := broken_texture if broken else texture
	if tex:
		var size := tex.get_size() * pixel_scale
		var sway := sin(Time.get_ticks_msec() * 0.04) * 4.0 * wobble
		# the top sways more than the bottom: draw it in slices
		var slices := 6
		for s in slices:
			var h0 := tex.get_height() * float(s) / slices
			var h1 := tex.get_height() * float(s + 1) / slices
			var off := sway * (1.0 - float(s) / slices)
			draw_texture_rect_region(tex, Rect2(Vector2(-size.x / 2.0 + roundf(off), -size.y + h0 * pixel_scale), Vector2(size.x, (h1 - h0) * pixel_scale)),
				Rect2(0, h0, tex.get_width(), h1 - h0))
	if bits_texture == null: return
	for b in bits:
		draw_set_transform(b.pos, b.rot, Vector2.ONE * pixel_scale * 1.5)
		draw_texture_rect_region(bits_texture, Rect2(-2, -2, 4, 4), Rect2(b.kind * 4 + (3 if b.kind == 4 else 0), 0, 4, 4), Color(1, 1, 1, clampf(b.life * 2.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)
