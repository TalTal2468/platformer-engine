class_name SkyGondola extends Node2D
## A cable car. This node: its deck at the lower end; `to`: the deck at the upper end, from here. Get in and it goes over;
## stand by the other end and it comes to fetch. Left alone it waits at the lower end.

const ART := preload("res://Assets/earth/cusco/gondola.png")
const DROP := 124.0                      # the deck, below the cable
const HALF := 72.0

@export var to := Vector2(-1120, -400)
@export var time := 3.4
@export var mast_low := Vector2(200, 0)  # where the masts stand, from here
@export var mast_high := Vector2(-1320, -400)

var body: AnimatableBody2D
var player: Player
var u := 0.0
var way := 0                             # -1 going down, 0 standing, 1 going up
var waited := 0.0
var fresh := true                        # whoever is in it has got in since it stopped
var clock := 0.0

func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	body = AnimatableBody2D.new()
	body.sync_to_physics = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(HALF * 2.0, 14)
	shape.shape = rect
	shape.position = Vector2(0, 7)
	shape.one_way_collision = true
	body.add_child(shape)
	add_child(body)
	var car := Node2D.new()
	car.draw.connect(func() -> void:
		car.draw_texture_rect(ART, Rect2(-80, -DROP, 160, 152), false))
	body.add_child(car)

func aboard() -> bool:
	return player.is_on_floor() and absf(player.global_position.x - body.global_position.x) < HALF + 8.0 and absf(player.global_position.y - body.global_position.y) < 14.0

func _physics_process(delta: float) -> void:
	clock += delta
	if player == null: return
	if way == 0:
		var on := aboard()
		if not on: fresh = true
		waited = waited + delta if on and fresh else 0.0
		var here := global_position + to * roundf(u)
		var there := global_position + to * (1.0 - roundf(u))
		var me := player.global_position
		var called := not on and player.can_move and me.distance_to(there) < 420.0 and me.distance_to(here) > 420.0 and absf(me.y - there.y) < 120.0
		var alone := not on and u == 1.0 and me.distance_to(here) > 700.0      # nobody up there: it goes back down to wait
		if waited > 0.3 or called or alone:
			way = 1 if u < 0.5 else -1
			Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -26.0)
	else:
		u = clampf(u + way * delta / time, 0.0, 1.0)
		if u == 0.0 or u == 1.0:
			way = 0
			waited = 0.0
			fresh = false
	body.position = to * (u * u * (3.0 - 2.0 * u))
	queue_redraw()

func _draw() -> void:
	var slope := to.y / to.x
	var up := Vector2(0, -DROP)
	var a := Vector2(mast_low.x, mast_low.x * slope) + up
	var b := Vector2(mast_high.x, mast_high.x * slope) + up
	for m: Array in [[a, mast_low], [b, mast_high]]:              # the masts, with a wheel on top
		var head: Vector2 = m[0]
		var foot: Vector2 = m[1]
		draw_rect(Rect2(foot.x - 10, head.y, 20, foot.y - head.y), Color8(134, 124, 130))
		draw_rect(Rect2(foot.x - 10, head.y, 6, foot.y - head.y), Color8(222, 210, 192))
		draw_rect(Rect2(foot.x - 18, foot.y - 12, 36, 12), Color8(84, 78, 92))
		Pix.disc(self, head, 18, Color8(150, 92, 40))
		Pix.disc(self, head, 14, Color8(220, 156, 58))
		var spin := u * 40.0
		for k in 4: Pix.line(self, head, head + Vector2.from_angle(spin + k * PI / 2.0) * 13.0, Color8(255, 246, 196), 2.0)
	Pix.line(self, a, b, Color8(54, 44, 66), 4.0)
	Pix.line(self, a - Vector2(0, 2), b - Vector2(0, 2), Color8(176, 164, 158), 2.0)
