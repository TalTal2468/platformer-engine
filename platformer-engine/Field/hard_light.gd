class_name HardLight extends StaticBody2D
## A platform of light that Mason holds up for a few seconds. It can be jumped up through; it blinks before it goes.

var left := 4.0
var wide := 96.0
var clock := 0.0

static func build(player: Player, at: Vector2, w: float, seconds: float) -> HardLight:
	var h := HardLight.new()
	h.left = seconds
	h.wide = w
	h.collision_layer = player.collision_mask
	h.collision_mask = 0
	player.get_parent().add_child(h)
	h.global_position = at
	return h

## Is that what the cadet is standing on?
static func holding(p: Player) -> bool:
	for i in p.get_slide_collision_count(): if p.get_slide_collision(i).get_collider() is HardLight: return true
	return false

func _ready() -> void:
	z_index = 4
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(wide, 10)
	c.shape = s
	c.position.y = 5
	c.one_way_collision = true
	add_child(c)

func _process(delta: float) -> void:
	clock += delta
	left -= delta
	if left <= 0.0: queue_free()
	queue_redraw()

func _draw() -> void:
	if left < 1.0 and fmod(left, 0.2) < 0.08: return
	var w := roundf(wide * minf(clock / 0.12, 1.0) / 4.0) * 4.0
	draw_rect(Rect2(-w / 2.0, 0, w, 10), Color(0.12, 0.5, 0.62, 0.55))
	draw_rect(Rect2(-w / 2.0, 0, w, 2), Color(0.85, 1.0, 1.0))
	draw_rect(Rect2(-w / 2.0, 8, w, 2), Color(0.3, 0.85, 0.95, 0.9))
	for x in range(int(-w / 2.0), int(w / 2.0), 16):                # cells of it, lit in turn
		draw_rect(Rect2(x, 0, 2, 10), Color(0.4, 0.95, 1.0, 0.8))
		if fposmod(x * 0.03 + clock * 1.6, 1.0) < 0.25: draw_rect(Rect2(x + 2, 2, 14, 6), Color(0.5, 0.95, 1.0, 0.35))
	for s: float in [-1.0, 1.0]: draw_rect(Rect2(s * w / 2.0 - 3, -2, 6, 14), Color(1.0, 0.72, 0.35))
	for k in 5: draw_rect(Rect2(roundf(sin(k * 2.7) * w * 0.4), 12 + fposmod(clock * 40.0 + k * 9.0, 26.0), 2, 4), Color(0.4, 0.95, 1.0, 0.4))
