class_name RidgeLife extends Node2D
## The animals of the ridges. HARES sit in the snow and are the same white: one sees eyes and ears. Come close, and they are off in zigzags,
## and under the snow. DEN: the mountain cat's, with its little one in it. The mother lies over it and doesn't mind, as long as one is slow.
enum Kind {HARES, DEN}
@export var kind := Kind.HARES
@export var many := 4
const HARE := preload("res://Assets/Planet1/ridges/hare.png")
const KITTEN := preload("res://Assets/Planet1/ridges/kitten.png")
var player: Player
var beasts: Array = []
var clock := 0.0
var met := false
var told := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var r := RandomNumberGenerator.new()
	r.seed = hash(String(name))
	if kind == Kind.HARES: for i in many:
		var x := (i - (many - 1) / 2.0) * 90.0 + r.randf_range(-24.0, 24.0)
		beasts.append({"home": x, "x": x, "y": 0.0, "k": r.randf(), "run": -1.0, "left": r.randf() < 0.5, "under": 0.0})

func ground(x: float, y: float) -> float:
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(to_global(Vector2(x, y - 80)), to_global(Vector2(x, y + 140)), 1))
	return to_local(hit.position).y if hit and hit.collider is GroveGround else y

func _physics_process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var me := to_local(player.global_position)
	if absf(me.x) > 2000.0: return
	clock += delta
	if not met and me.length() < (330.0 if kind == Kind.DEN else 420.0) and player.can_move:
		met = true
		Wildlife.meet("snowcat" if kind == Kind.DEN else "drifthare")
	if kind == Kind.DEN:
		if not told and me.length() < 190.0 and player.is_on_floor():
			told = true
			MiningState.say(self, "Oh. ...Oh, hello. So that's where all those prints were going. I'll be quiet. I'm already gone.", true)
			GroveKit.keep("seen", "den")
	else: for b: Dictionary in beasts:
		var d := Vector2(b.x, b.y).distance_to(me)
		if b.run < 0.0 and b.under <= 0.0 and d < (300.0 if absf(player.velocity.x) > 460.0 else 210.0):
			b.run = 0.0
			b.left = b.x < me.x
		if b.run >= 0.0:
			b.run += delta
			b.x += (-430.0 if b.left != (fposmod(b.run + b.k, 0.9) > 0.68) else 430.0) * delta
			b.y = ground(b.x, b.y)
			if b.run > 1.5 + b.k:                                          # and under it goes
				b.run = -1.0
				b.under = 9.0 + b.k * 5.0
				Puff.burst(self, Vector2(b.x, b.y - 4), Vector2(16, 4), 12, Color8(248, 252, 255), 0.6, Vector2(30, 130), 70.0, 500.0, Vector2(2, 6), 0.95)
		elif b.under > 0.0:
			b.under -= delta if absf(me.x - b.home) > 500.0 else 0.0
			if b.under <= 0.0:
				b.x = b.home
				b.y = ground(b.x, 0.0)
	queue_redraw()

func _draw() -> void:
	if kind == Kind.DEN:
		var near := player != null and to_local(player.global_position).length() < 260.0
		var f := 6 + int(clock * 1.2) % 2
		if near: f = 1 if fposmod(clock, 3.0) > 2.0 else 0
		elif fposmod(clock, 14.0) < 6.0: f = 2 + int(clock * 7.0) % 4
		HillsLife.cell(self, KITTEN, Rect2(f * 40, 0, 40, 28), Vector2(0 if f < 2 or f > 5 else sin(clock * 1.4) * 34.0, 3), cos(clock * 1.4) < 0.0 if f > 1 and f < 6 else near and to_local(player.global_position).x < 0.0, 1.5)
		return
	for b: Dictionary in beasts:
		if b.under > 0.0:
			draw_rect(Rect2(b.x - 12, b.y - 6, 24, 6), Color8(222, 234, 246))
			continue
		var u := fposmod(clock + b.k * 9.0, 7.0)
		var f := 3 + int(b.run * 15.0) % 6 if b.run >= 0.0 else (1 if u > 5.4 else 2 if u < 0.4 else 0)
		HillsLife.cell(self, HARE, Rect2(f * 40, 0, 40, 32), Vector2(b.x, b.y + 3), b.left, 1.5)

static func paint(c: CanvasItem, id: String, at: Vector2, k: float, time: float, tint: Color) -> void:
	var hare := id == "drifthare"
	var f := Rect2((1 if fmod(time, 5.0) > 3.6 else 0) * 40, 0, 40, 32) if hare else Rect2(int(time * 3.0) % 6 * 200, 0, 200, 150)
	var s := f.size * maxf(0.2, k * 0.5)
	c.draw_texture_rect_region(HARE if hare else Whiteout.HERD, Rect2((at - s / 2.0).round(), s), f, tint)
