class_name SunRing extends Node2D
## A ring of gathered sunlight, this node in its middle. Whoever dashes through it is thrown on, to the next one, and has a
## jump and a dash again after it. Walking or falling through does nothing.

const WIDE := 34.0                       # how close in front or behind counts
const TALL := 96.0                       # and how far over or under its middle

@export var carry := 0.34                # how long it keeps the dash going (s)
@export var rise := 0.0                  # and how fast upward meanwhile

var player: Player
var last := Vector2.ZERO
var clock := 0.0
var flash := 0.0
var rested := 0.0
var front: Node2D

func _ready() -> void:
	add_to_group("sun_ring")
	z_index = -1
	clock = position.x * 0.01
	front = Node2D.new()                       # the half of it that is nearer than the cadet
	front.z_as_relative = false
	front.z_index = 5
	front.draw.connect(half.bind(front, 1.0))
	add_child(front)

func _physics_process(delta: float) -> void:
	clock += delta
	rested -= delta
	flash = move_toward(flash, 0.0, delta * 1.6)
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var me := player.global_position + Vector2(0, -25) - global_position
	if player.is_dashing and not player.in_water and rested <= 0.0 and absf((me.y + last.y) / 2.0) < TALL and (absf(me.x) < WIDE or (signf(me.x) != signf(last.x) and absf(me.x - last.x) < 90.0)): throw()
	last = me
	if absf(me.x) > 1500.0: return
	queue_redraw()
	front.queue_redraw()

func throw() -> void:
	rested = 0.5
	flash = 1.0
	player.dash_timer = maxf(player.dash_timer, carry)
	player.dash_cooldown_timer = 0.0
	player.can_dash_internal = true
	player.jumps = maxi(player.jumps, player.max_jumps - 1)
	player.velocity.y = -rise
	Sfx.play(self, preload("res://Assets/Sounds/drone_flare.wav"), -17.0)
	Puff.burst(self, global_position, Vector2(8, 50), 22, Color(1.0, 0.84, 0.45), 0.8, Vector2(120, 380), 40.0, 60.0, Vector2(3, 6), 0.7)

func _draw() -> void:
	for k in 4: Pix.disc(self, Vector2.ZERO, 34.0 + k * 20.0 + 20.0 * flash, Color(1.0, 0.76, 0.36, 0.05 + 0.08 * flash), 4.0)
	half(self, -1.0)
	for i in 3:                                                      # which way
		var x := -26.0 + i * 22.0 + 2.0 * roundf(4.0 * fposmod(clock * 1.4, 1.0))
		var a := 0.35 + 0.5 * maxf(sin(clock * 5.0 - i), 0.0)
		for j in 5: draw_rect(Rect2(x + (4 - absi(j - 2) * 2) * 2, (-10 + j * 4) - rise * 0.03 * i, 6, 4), Color(1.0, 0.95, 0.72, a))

func half(on: Node2D, way: float) -> void:
	var gold := Color8(255, 206, 120).lerp(Color.WHITE, flash)
	for y in range(-88, 90, 4):
		var x := roundf(sqrt(maxf(1.0 - pow(y / 90.0, 2.0), 0.0)) * 15.0) * 2.0 * way
		var spark := fposmod(y * 0.011 * way + clock * 0.9, 1.0) < 0.12
		on.draw_rect(Rect2(x - 6, y, 12, 4), Color8(150, 74, 88))
		on.draw_rect(Rect2(x - 4, y, 8, 4), Color.WHITE if spark else (gold if way > 0.0 else gold.darkened(0.25)))
		on.draw_rect(Rect2(x - 4, y, 2, 4), Color8(255, 246, 214))
	if way > 0.0: for s: float in [-1.0, 1.0]:
		on.draw_rect(Rect2(-8, s * 92 - 6, 16, 12), Color8(188, 128, 62))
		on.draw_rect(Rect2(-4, s * 92 - 4, 8, 8), Color8(84, 240, 226))
