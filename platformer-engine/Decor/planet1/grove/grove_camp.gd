class_name GroveCamp extends Node2D
## A builders' lamp. Passed once, it burns: the cadet comes back here, and starts here on the next visit.
@export var reach := 90.0
@export var slot := "camp"               ## under which name GameState.grove keeps it (the foothills have their own)
var on := false
var glow := 0.0
var clock := 0.0
var player: Player

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	on = GameState.grove.get(slot, "") == String(name)

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var d := player.global_position - global_position
	on = GameState.grove.get(slot, "") == String(name)
	if not on and absf(d.x) < reach and absf(d.y) < 130.0 and player.is_on_floor() and not player.is_dead:
		GameState.grove[slot] = String(name)
		Progress.touch()
		player.get_node("PlayerSpawnPoint").global_position = global_position + Vector2(0, -2)
		GroveKit.chime(self, -21.0, 1.4)
	glow = move_toward(glow, 1.0 if on else 0.0, delta * 2.0)
	if absf(d.x) < 1300.0: queue_redraw()

func _draw() -> void:
	var ink := Color8(62, 48, 46)
	for q: Array in [[-14, -10, 28, 10], [-8, -58, 16, 50], [-16, -88, 32, 32]]:
		draw_rect(Rect2(q[0] - 2, q[1] - 2, q[2] + 4, q[3] + 2), ink)
		draw_rect(Rect2(q[0], q[1], q[2], q[3]), Color8(160, 144, 130))
		draw_rect(Rect2(q[0], q[1], 4, q[3]), Color8(196, 182, 166))
	draw_rect(Rect2(-18, -94, 36, 8), ink)
	draw_rect(Rect2(-16, -92, 32, 4), Color8(25, 152, 124))
	draw_rect(Rect2(-10, -82, 20, 20), ink)
	var f := 0.8 + 0.2 * sin(clock * 5.0)
	draw_rect(Rect2(-8, -80, 16, 16), Color8(74, 66, 70).lerp(Color(0.5, 1.0, 0.86), glow * f))
	draw_rect(Rect2(-4, -76, 8, 8), Color(0.9, 1.0, 0.95, glow))
	for r: float in [22.0, 40.0]: draw_rect(Rect2(-r, -72 - r, r * 2, r * 2), Color(0.5, 1.0, 0.86, 0.09 * glow * f))
	for k in 3: draw_rect(Rect2(-2, -50 + k * 14, 4, 8), Color(0.5, 1.0, 0.86, 0.15 + 0.6 * glow))
