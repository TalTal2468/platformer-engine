class_name HoverPallet extends StaticBody2D
## One of the port's hover pallets, this node in the middle of its top. It runs on light: when the harbour tower's beam
## has touched it, it hangs there for a few seconds and can be stood on. Then its field goes out again.

const HOLD := 3.0                          # how long it stays (s)
const WARN := 0.8                          # and from when it flickers
@export var wide := 104.0

var left := 0.0
var clock := 0.0
var shape: CollisionShape2D
var harbour: HarbourLight

func _ready() -> void:
	add_to_group("hover_pallet")
	z_index = -1
	clock = position.x * 0.01
	shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(wide, 16)
	shape.shape = rect
	shape.position = Vector2(0, 8)
	shape.one_way_collision = true
	shape.disabled = true
	add_child(shape)

func _physics_process(delta: float) -> void:
	clock += delta
	if harbour == null:
		harbour = get_tree().get_first_node_in_group("harbour_light") as HarbourLight
		if harbour == null: return
	var was := left > 0.0
	left = HOLD if harbour.touches(global_position) else maxf(left - delta, 0.0)
	if was != (left > 0.0): shape.disabled = left <= 0.0
	if not was and left > 0.0: Puff.burst(self, global_position + Vector2(0, 8), Vector2(wide / 2.0, 6), 8, Color(0.6, 1.0, 0.95), 0.6, Vector2(20, 90), 180.0, -20.0, Vector2(2, 5), 0.8)
	queue_redraw()

func _draw() -> void:
	var on := left > 0.0
	if on and left < WARN: on = fposmod(clock * 9.0, 1.0) > 0.35 * (1.0 + (WARN - left))
	var w := wide / 2.0
	var bob := 2.0 * roundf(sin(clock * 2.0)) if not on else 0.0
	if on:
		for k in 4: draw_rect(Rect2(-w - 6 - k * 8, -6 - k * 8, wide + 12 + k * 16, 34 + k * 16), Color(0.4, 1.0, 0.95, 0.045))
		for k in 5:                                                     # what holds it up
			var l := roundf((w - 14.0 - k * 7.0) / 2.0) * 2.0
			draw_rect(Rect2(-l, 22.0 + k * 8.0 + 2.0 * roundf(2.0 * fposmod(clock * 3.0, 1.0)), l * 2.0, 2), Color(0.45, 1.0, 0.95, 0.6 - k * 0.11))
	draw_rect(Rect2(-w + 4, bob + 6, wide - 8, 10), Color8(44, 60, 96))
	draw_rect(Rect2(-w + 4, bob + 14, wide - 8, 2), Color8(22, 30, 54))
	for x: float in [-w, w - 18.0]:                                     # its two engines
		draw_rect(Rect2(x, bob, 18, 20), Color8(82, 108, 150))
		draw_rect(Rect2(x, bob, 18, 4), Color8(190, 214, 238))
		draw_rect(Rect2(x + 4, bob + 20, 10, 4), Color(0.5, 1.0, 0.95) if on else Color8(36, 50, 88))
	draw_rect(Rect2(-w + 18, bob, wide - 36, 6), Color(0.62, 1.0, 0.96) if on else Color8(58, 78, 120))
	for i in int((wide - 36) / 12.0): draw_rect(Rect2(-w + 20 + i * 12, bob + 1, 8, 3), Color(0.92, 1.0, 1.0) if on else Color8(74, 100, 148))      # it eats light with these
	if on: draw_rect(Rect2(-w + 18, -5, roundf((wide - 36) * minf(left / HOLD, 1.0) / 2.0) * 2.0, 2), Color(1.0, 0.9, 0.55))      # how long it has
	elif fposmod(clock, 1.4) < 0.7: for x: float in [-w + 7.0, w - 11.0]: draw_rect(Rect2(x, bob + 8, 4, 4), Color(1.0, 0.45, 0.4))
