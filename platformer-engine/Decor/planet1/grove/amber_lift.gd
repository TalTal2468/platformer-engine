class_name AmberLift extends AnimatableBody2D
## A plate of amber on the rising sap: stood on, it carries the cadet `rise` up, and comes back down once they are gone.
@export var rise := 1400.0
@export var wide := 236.0
var home := 0.0
var at := 0.0
var wait := 0.0
var speed := 0.0
var clock := 0.0
var player: Player

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	home = position.y
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(wide, 24)
	c.shape = s
	c.position = Vector2(0, 12)
	c.one_way_collision = true
	add_child(c)

func _physics_process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var d := player.global_position - global_position
	var on := absf(d.x) < wide / 2.0 and absf(d.y) < 12.0 and player.is_on_floor()
	wait = wait + delta if on else 0.0
	var to := at
	if on and wait > 0.35 and at < rise: to = rise
	elif not on and absf(d.x) > wide or player.is_dead or d.y > 60.0: to = 0.0 if player.global_position.y > home + get_parent().global_position.y - rise * 0.5 else rise
	speed = move_toward(speed, 330.0 if to != at else 0.0, delta * 420.0)
	if to != at: at = move_toward(at, to, speed * delta)
	if on and to == rise and at < 8.0 and d.y > -1.0: player.global_position.y = global_position.y - 2.0        # walked on from the floor beside it: set on the plate, or it would rise past them
	position.y = home - at
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-wide / 2.0, 0, wide, 26), Color(0.4, 0.2, 0.08))
	draw_rect(Rect2(-wide / 2.0 + 2, 0, wide - 4, 22), Color(0.95, 0.62, 0.2))
	draw_rect(Rect2(-wide / 2.0 + 2, 0, wide - 4, 4), Color(1.0, 0.96, 0.74))
	for k in 6: draw_rect(Rect2(-wide / 2.0 + 20 + k * 36, 8 + (k % 2) * 4, 14, 4), Color(1.0, 0.84, 0.5))
	for i in 9:                                              # the sap column that lifts it
		var x := -72.0 + i * 18.0
		draw_rect(Rect2(x, 26, 10, at + 10.0), Color(0.93, 0.56, 0.16, 0.75))
		var y := fposmod(-clock * 260.0 + i * 47.0, 90.0)
		while y < at: draw_rect(Rect2(x + 2, 26 + snappedf(y, 2.0), 4, 30), Color(1.0, 0.86, 0.5, 0.8)); y += 90.0
