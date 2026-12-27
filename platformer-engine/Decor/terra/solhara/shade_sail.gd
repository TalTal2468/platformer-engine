class_name ShadeSail extends Node2D
@warning_ignore_start("integer_division")
## A sail stretched over an alley for shade, this node in the middle of it. Land on it, and it throws you up again.

@export var wide := 190.0
@export var throws := 1120.0
@export var tint := Color8(228, 92, 110)
@export var mast := 500.0                # how far down its poles go

var player: Player
var sag := 0.0
var speed := 0.0
var clock := 0.0

func _ready() -> void:
	z_index = -1

func _physics_process(delta: float) -> void:
	clock += delta
	speed += (-sag * 260.0 - speed * 9.0) * delta
	sag += speed * delta
	queue_redraw()
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null or player.is_dead or not player.can_move: return
	var me := player.global_position - global_position
	if absf(me.x) < wide / 2.0 + 8.0 and me.y > -8.0 and me.y < 34.0 and player.velocity.y >= 0.0:
		player.velocity.y = -throws
		player.jumps = maxi(player.jumps, player.max_jumps - 1)
		speed = 420.0
		Sfx.play_part(self, "leaves", -14.0, 0.0, 0.5, 0.7)
		Puff.burst(self, global_position, Vector2(wide / 2.0, 4), 14, Color8(255, 226, 176), 0.6, Vector2(40, 160), 60.0, 120.0, Vector2(2, 5), 0.8)

func _draw() -> void:
	var w := wide / 2.0
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(s * (w + 8) - 4, -26, 8, mast + 26), Color8(134, 84, 96))
		draw_rect(Rect2(s * (w + 8) - 4, -26, 2, mast + 26), Color8(232, 180, 134))
		draw_rect(Rect2(s * (w + 8) - 6, -32, 12, 8), Color8(84, 240, 226))
	for i in int(wide / 6.0) + 1:
		var u := i * 6.0 / wide
		var y := roundf((sin(PI * u) * (12.0 + sag) - 10.0 + 1.5 * sin(clock * 2.0 + i * 0.5)) / 2.0) * 2.0
		var c := tint if (i / 4) % 2 else Color8(255, 240, 210)
		draw_rect(Rect2(-w + i * 6, y, 6, 6), c.lightened(0.25))
		draw_rect(Rect2(-w + i * 6, y + 6, 6, 8), c.darkened(0.12))
