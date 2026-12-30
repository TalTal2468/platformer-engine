class_name GorgeCat extends Node2D
## The cat of the mountain. It is only ever seen from below, and from afar: it lies on a ledge, looks down, and when one comes nearer it gets up
## and goes, without hurrying. It wants nothing from anybody.
@export var path := PackedVector2Array([Vector2(0, 0), Vector2(260, 0)])     ## where it goes when it goes (from the node)
@export var wary := 620.0
const ART := preload("res://Assets/Planet1/gorge/cat.png")
const BIG := 1.5
var player: Player
var clock := 0.0
var gone := -1.0
var met := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = global_position.x * 0.013

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var d := player.global_position.distance_to(global_position)
	if d > 1700.0 and gone < 0.0: return
	clock += delta
	if not met and d < 1150.0 and player.can_move:
		met = true
		Wildlife.meet("snowcat")
	if gone < 0.0 and d < wary: gone = 0.0
	if gone >= 0.0: gone += delta
	if gone > 20.0 and d > 1500.0: gone = -1.0                       # by the time one comes back, so has it
	queue_redraw()

func _draw() -> void:
	if gone < 0.0:
		var f := 8 if fposmod(clock, 16.0) < 9.0 else (0 if fposmod(clock, 5.0) < 3.4 else 1)
		cell(self, f, Vector2.ZERO, player != null and player.global_position.x < global_position.x, BIG, Color.WHITE)
		return
	var go := maxf(gone - 0.9, 0.0) * 92.0
	if go == 0.0:
		cell(self, 0, Vector2.ZERO, false, BIG, Color.WHITE)
		return
	for i in path.size() - 1:
		var l := path[i].distance_to(path[i + 1])
		if go < l:
			cell(self, 2 + int(gone * 8.0) % 6, path[i].lerp(path[i + 1], go / l), path[i + 1].x < path[i].x, BIG, Color(1, 1, 1, 1.0 if i < path.size() - 2 else clampf((l - go) / 60.0, 0.0, 1.0)))
			return
		go -= l

static func cell(on: CanvasItem, f: int, at: Vector2, left: bool, k: float, c: Color) -> void:
	var s := Vector2(72, 40) * k
	on.draw_texture_rect_region(ART, Rect2((at - Vector2(s.x / 2.0, s.y - 3.0)).round(), Vector2(-s.x if left else s.x, s.y)), Rect2(f * 72, 0, 72, 40), c)

## For the wildlife pages.
static func paint(c: CanvasItem, id: String, at: Vector2, k: float, time: float, tint: Color) -> void:
	if id == "fogmoth":
		var f := int(time * 10.0) % 3
		for i in 5:
			var p := (at + Vector2(sin(time * 0.9 + i * 1.3) * 11.0, cos(time * 1.2 + i * 2.1) * 6.0) * k).snapped(Vector2(2, 2))
			var u := maxf(1.0, roundf(k * 0.4))
			c.draw_rect(Rect2(p + Vector2(-0.5, -1.5) * u, Vector2(1, 3) * u), Color8(240, 255, 250) * tint)
			for s: float in [-1.0, 1.0]: c.draw_rect(Rect2(p + Vector2(s * 2.0 - 1.5, -2 + f) * u, Vector2(3, 3 - f) * u), Color8(140, 240, 220) * tint)
		return
	var f := 8 if fmod(time, 12.0) < 4.0 else (0 if fmod(time, 5.0) < 3.6 else 1)
	var s := Vector2(72, 40) * maxf(0.5, k * 0.5)
	c.draw_texture_rect_region(ART, Rect2((at - s / 2.0).round(), s), Rect2(f * 72, 0, 72, 40), tint)
