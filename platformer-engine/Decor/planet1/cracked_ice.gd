class_name CrackedIce extends Node2D
## A slab of old ice at the back of an alcove, cracked right through, warm light in the cracks. Walking into it does
## nothing; a dash into it shatters it, and behind is a hole into the mountain. `broken` gates the door behind it.
## Origin: the bottom middle, on the ground.

@export var texture: Texture2D
@export var glow_texture: Texture2D
@export var open_texture: Texture2D
@export var pixel_scale := 2.0

var player: Player
var broken := false
var shake := 0.0
var clock := 0.0
var bits: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player

func size() -> Vector2:
	return texture.get_size() * pixel_scale if texture else Vector2(80, 112)

func _physics_process(delta: float) -> void:
	clock += delta
	shake = maxf(0.0, shake - delta * 4.0)
	if not broken and player:
		var s := size()
		var box := Rect2(global_position - Vector2(s.x / 2.0 + 20.0, s.y), Vector2(s.x + 40.0, s.y + 16.0))
		if box.has_point(player.global_position):
			if player.is_dashing: smash()
	for b in bits:
		b.vel.y += 900.0 * delta
		b.pos += b.vel * delta
		b.life -= delta
	bits = bits.filter(func(b: Dictionary) -> bool: return b.life > 0.0)
	queue_redraw()

func smash() -> void:
	broken = true
	shake = 1.0
	var s := size()
	for i in 40:
		var at := Vector2(rng.randf_range(-s.x * 0.4, s.x * 0.4), -rng.randf_range(10.0, s.y - 10.0))
		bits.append({"pos": at, "vel": Vector2(rng.randf_range(-260, 260), -rng.randf_range(60, 320)), "life": rng.randf_range(0.5, 1.2),
			"size": [2.0, 4.0, 4.0, 6.0][rng.randi() % 4], "lite": rng.randf() > 0.4})
	Sfx.play(self, Sfx.boom(), -12.0)

func _draw() -> void:
	var s := size()
	var at := Vector2(-s.x / 2.0, -s.y + 16.0)
	if shake > 0.0: at.x += roundf(sin(clock * 70.0) * 3.0 * shake / 2.0) * 2.0
	var tex := open_texture if broken else texture
	if tex: draw_texture_rect(tex, Rect2(at, s), false)
	if not broken and glow_texture:
		draw_texture_rect(glow_texture, Rect2(at, s), false, Color(1, 1, 1, 0.55 + 0.35 * sin(clock * 2.2)))
	for b in bits:
		var col := Color8(214, 236, 250) if b.lite else Color8(110, 160, 205)
		draw_rect(Rect2((b.pos as Vector2).snapped(Vector2(2, 2)), Vector2(b.size, b.size)), Color(col, clampf(b.life * 2.0, 0.0, 1.0)))
