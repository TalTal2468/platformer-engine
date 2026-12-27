class_name BasketLine extends Node2D
## Baskets hung on a rope from here to `to`: something to jump along. Each sinks while it is stood in, and comes up again.

@export var to := Vector2(740, -40)
@export var sag := 90.0
@export var decks: PackedVector2Array = []       # where the baskets hang, from here
@export var sink := 90.0                         # px a second
@export var deepest := 92.0

const HALF := 54.0
const CLOTH := [Color8(214, 60, 96), Color8(250, 184, 64), Color8(48, 160, 164), Color8(236, 112, 56), Color8(118, 80, 168)]
var bodies: Array[AnimatableBody2D] = []
var down: PackedFloat32Array = []
var player: Player
var clock := 0.0

func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	for d in decks:
		var b := AnimatableBody2D.new()
		b.sync_to_physics = false
		b.position = d
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(HALF * 2.0, 14)
		shape.shape = rect
		shape.position = Vector2(0, 7)
		shape.one_way_collision = true
		b.add_child(shape)
		add_child(b)
		bodies.append(b)
		down.append(0.0)

func _physics_process(delta: float) -> void:
	clock += delta
	if player == null: return
	for i in bodies.size():
		var at := bodies[i].global_position
		var on := player.is_on_floor() and absf(player.global_position.x - at.x) < HALF + 8.0 and absf(player.global_position.y - at.y) < 14.0
		down[i] = move_toward(down[i], deepest if on else 0.0, delta * (sink if on else 170.0))
		bodies[i].position = decks[i] + Vector2(0, down[i])
	queue_redraw()

func rope(u: float) -> Vector2: return to * u + Vector2(0, sag * 4.0 * u * (1.0 - u))

func _draw() -> void:
	for m in [Vector2.ZERO, to]:                                  # what it is tied to
		draw_rect(Rect2(m.x - 8, m.y - 14, 16, 18), Color8(150, 92, 40))
		draw_rect(Rect2(m.x - 8, m.y - 14, 16, 4), Color8(255, 212, 108))
	var last := Vector2.ZERO
	for i in 25:
		var q := rope(i / 24.0)
		if i > 0:
			Pix.line(self, last, q, Color8(84, 58, 62), 4.0)
			var f := (last + q) / 2.0                                    # bunting
			var h := 14.0 + 2.0 * roundf(sin(clock * 2.0 + i))
			draw_rect(Rect2(roundf(f.x / 2.0) * 2.0 - 8, roundf(f.y / 2.0) * 2.0, 16, h * 0.5), CLOTH[i % 5])
			draw_rect(Rect2(roundf(f.x / 2.0) * 2.0 - 4, roundf(f.y / 2.0) * 2.0 + h * 0.5, 8, h * 0.4), CLOTH[i % 5])
		last = q
	for i in bodies.size():
		var d := bodies[i].position.round()
		var top := rope(clampf(decks[i].x / to.x, 0.0, 1.0)) + Vector2(0, down[i] * 0.35)
		for s: float in [-1.0, 1.0]: Pix.line(self, top, d + Vector2(s * (HALF - 4.0), 0), Color8(120, 86, 70), 2.0)
		draw_rect(Rect2(top.x - 6, top.y - 4, 12, 10), Color8(150, 92, 40))
		draw_rect(Rect2(d.x - HALF, d.y, HALF * 2, 6), Color8(226, 176, 110))
		for k in 5:
			var w := HALF * 2.0 - 6.0 - k * 8.0
			draw_rect(Rect2(d.x - w / 2, d.y + 6 + k * 6, w, 6), CLOTH[(i + k) % 5].darkened(0.06 * k))
			for x in range(int(-w / 2) + 4, int(w / 2) - 4, 12): draw_rect(Rect2(d.x + x + (k % 2) * 6, d.y + 8 + k * 6, 4, 2), Color8(255, 240, 210))
