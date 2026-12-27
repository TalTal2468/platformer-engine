class_name DeepOne extends Node2D
## The thing in the drop: an eel as long as a ship, circling in the dark. Go below its line and it comes. It eats.

@export var ring := Vector2(620, 330)       # how wide it circles round its home
@export var hunt_below := 2750.0            # world y: any deeper, over here, and it hunts
@export var from_x := 8150.0
## The stones' lights it keeps away from (world), and how far.
@export var lights: PackedVector2Array = []
@export var shy := 135.0
const RINGS := 26
const GAP := 40.0
const HEAD := preload("res://Assets/Planet2/deep_head.png")
const HEAD_GLOW := preload("res://Assets/Planet2/deep_head_glow.png")
const RING := preload("res://Assets/Planet2/deep_ring.png")

var spine := PackedVector2Array()
var home := Vector2.ZERO
var clock := 0.0
var anger := 0.0
var speed := 200.0
var way := 1.0
var gape := 0.0
var heading := 0.0
var ocean: Ocean
var glow: Node2D
var told := false
var told_light := false

func _ready() -> void:
	add_to_group("deep_one")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_level = true
	home = position
	position = Vector2.ZERO
	z_index = 2
	z_as_relative = false
	for i in RINGS + 1: spine.append(home + Vector2(-i * GAP, 0))
	glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(glow)

func _physics_process(delta: float) -> void:
	if ocean == null: ocean = get_tree().get_first_node_in_group("ocean") as Ocean
	if ocean == null or ocean.player == null: return
	var pl := ocean.player
	var me := pl.global_position + Vector2(0, -25)
	if me.distance_to(home) > 3200.0: return
	clock += delta
	var near_it := pl.in_water and me.y > hunt_below - 300.0 and me.x > from_x
	var prey := pl.in_water and pl.can_move and not pl.is_dead and me.y > hunt_below and me.x > from_x and not ocean.song and not ocean.calm
	var safe := false
	for q in lights: if me.distance_to(q + Vector2(0, -70)) < shy: safe = true
	if prey and ocean.sheltered > 0.0: prey = false              # hidden: in a dome, by a flare
	if prey and safe:
		if not told_light:
			told_light = true
			MiningState.say(self, "It's stopped. It won't come into the stone's light. Stone to stone, then, and quick.", true)
		prey = false
	anger = move_toward(anger, 1.0 if prey else 0.0, delta * (0.5 if prey else 0.8))
	if prey and not told:
		told = true
		Sfx.play_part(self, "monster_growl", -4.0, 0.0, 0.0, 0.7)
		MiningState.say(self, "Something's down here. Something big. UP. NOW.", true)
	if not prey and anger <= 0.0: told = false
	var goal := home + Vector2(cos(clock * 0.24) * ring.x, sin(clock * 0.48) * ring.y)
	var fast := 210.0
	if near_it and (safe or ocean.song or ocean.calm): goal = me + Vector2.from_angle(clock * 0.45) * Vector2(520, 330)      # round and round, looking
	if near_it and (safe or ocean.song or ocean.calm) and spine[0].distance_to(me) < 330.0: goal = spine[0] + (spine[0] - me)      # ... but not into the light
	if anger > 0.35 and not safe:
		goal = me
		fast = lerpf(260.0, 560.0, anger)
	speed = move_toward(speed, fast, delta * 300.0)
	# it can't turn on the spot: the head swings round towards where it is going
	var off := angle_difference(heading, (goal - spine[0]).angle())
	var nimble := lerpf(2.6, 4.2, anger)
	if anger > 0.35 and absf(off) > 0.7: speed = move_toward(speed, 240.0, delta * 900.0)      # slows to come round
	heading += clampf(off, -nimble * delta, nimble * delta)
	var turned := heading
	spine[0] += Vector2.from_angle(turned + sin(clock * 3.0) * 0.06) * speed * delta
	for i in range(1, spine.size()): spine[i] = spine[i - 1] + (spine[i] - spine[i - 1]).normalized() * GAP
	if absf(cos(turned)) > 0.15: way = signf(cos(turned))
	var near := minf(spine[0].distance_to(me), (spine[0] + Vector2.from_angle(turned) * 110.0).distance_to(me))      # its throat or its jaws
	gape = move_toward(gape, 1.0 if anger > 0.35 and near < 420.0 else 0.0, delta * 5.0)
	if prey and anger > 0.35 and near < 92.0:
		Sfx.play(self, TritusSfx.bite(), -2.0)
		pl.velocity = Vector2.ZERO
		pl.die()
	queue_redraw()
	glow.queue_redraw()

func size_at(i: int) -> float:
	var u := float(i) / RINGS
	return lerpf(2.5, 0.5, pow(u, 1.3)) * (0.86 if i < 2 else 1.0)

func _draw() -> void:
	for i in range(RINGS, 0, -1):
		var s := size_at(i)
		var a := (spine[i - 1] - spine[i]).angle()
		if cos(a) < 0.0: draw_set_transform(spine[i], a, Vector2(1, -1))
		else: draw_set_transform(spine[i], a)
		draw_texture_rect(RING, Rect2(Vector2(-36, -41) * s, Vector2(72, 72) * s), false)
	draw_head(self, HEAD)
	draw_set_transform(Vector2.ZERO)

func draw_head(on: Node2D, tex: Texture2D) -> void:
	var a := (spine[0] - spine[1]).angle()
	on.draw_set_transform(spine[0], a, Vector2(1, -1) if cos(a) < 0.0 else Vector2.ONE)
	on.draw_texture_rect_region(tex, Rect2(-70, -105, 275, 200), Rect2(110 if gape > 0.4 else 0, 0, 110, 80))

func draw_glow() -> void:
	for i in range(2, RINGS):
		var s := size_at(i)
		var beat := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(clock * 2.4 - i * 0.55), 3.0)
		glow.draw_rect(Rect2((spine[i] / 2.0).floor() * 2.0 - Vector2(3, 3) * s, Vector2(6, 6) * s), Color(Color(0.3, 0.9, 1.0).lerp(Color(1.0, 0.35, 0.2), anger), beat))
	draw_head(glow, HEAD_GLOW)
	glow.draw_set_transform(Vector2.ZERO)
	if ocean and ocean.calm: for k in 11:              # the young one, keeping up
		var u := spine[0] + Vector2(-60.0 + sin(clock * 0.8) * 90.0 - k * 7.0 * way, 130.0 + sin(clock * 2.6 - k * 0.5) * 9.0)
		glow.draw_rect(Rect2(u.snapped(Vector2(2, 2)), Vector2(8, 8) if k < 2 else Vector2(6, 6) if k < 7 else Vector2(4, 4)), Color(0.6, 1.0, 0.9, 1.0 - k * 0.06))
