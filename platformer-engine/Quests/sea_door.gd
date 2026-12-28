class_name SeaDoor extends RoomDoor
## A way down that TRITUS keeps to itself: buried, nothing to be seen, until it comes up out of the sand (rise()). Once up, it
## stays up. `calls`: a quest that brings it up by itself, when the cadet swims near with it.

enum Shape {ARCH, HATCH}
@export var shape := Shape.ARCH
@export var calls := ""
@export var name_of_it := ""
const TALL := 190.0
var up := 0.0
var rising := false
var risen: bool:
	get: return up >= 1.0
var glow: Node2D

func _ready() -> void:
	look = Look.STONE
	super()
	z_as_relative = false
	z_index = 0
	gate_flag = "risen"
	shut.queue_free()
	shut = WallSign.new()                       # (nothing to say while it is under the sand)
	glow = Node2D.new()
	glow.material = SideRoom.unshaded()
	glow.draw.connect(draw_glow)
	add_child(glow)
	var step := Node2D.new()                       # where one comes out: clear of the slope
	step.name = "Step"
	step.position = Vector2(0, -46)
	add_child(step)
	if Quests.flags.has("door:" + name): up = 1.0

func _exit_tree() -> void: if is_instance_valid(shut) and not shut.is_inside_tree(): shut.free()

func rise() -> void:
	if rising or up > 0.0: return
	rising = true
	Quests.flag("door:" + name)
	Sfx.play_part(self, "stones_falling", -5.0, 0.0, 3.2, 0.7)
	if player and player.camera and player.camera.has_method("shake"): player.camera.shake(0.35)
	var sea := get_tree().get_first_node_in_group("ocean") as Ocean
	if sea and name_of_it != "": sea.title(name_of_it)

func _process(delta: float) -> void:
	super(delta)
	if player == null: return
	if calls != "" and up <= 0.0 and not rising and (Quests.active(calls) or Quests.done(calls)) and player.can_move and player.global_position.distance_to(global_position) < 520.0: rise()
	if rising:
		up = move_toward(up, 1.0, delta / 2.8)
		if randf() < delta * 26.0: Puff.burst(get_parent(), global_position + Vector2(randf_range(-80, 80), -4), Vector2(20, 4), 7, Color8(176, 160, 132), 1.5, Vector2(20, 120), 70.0, 50.0, Vector2(2, 6), 0.8)
		if up >= 1.0:
			rising = false
			Sfx.play_part(self, "start_chime", -18.0, 0.0, 1.4, 0.7)
	glow.queue_redraw()

func sunk() -> Vector2: return Vector2(roundf(sin(clock * 46.0)) * 2.0 if rising else 0.0, roundf((1.0 - smoothstep(0.0, 1.0, up)) * TALL / 2.0) * 2.0)

func _draw() -> void:
	if up <= 0.0: return
	draw_set_transform(sunk())
	if shape == Shape.HATCH: hatch()
	else:
		super()
		b(-66, 0, 132, 60, Color8(52, 50, 64)); for i in 3: b(-62, 4 + i * 18, 124, 14, Color8(74, 72, 90))
		for q: Array in [[-60, -30, 8], [-48, -8, 10], [38, -52, 8], [50, -10, 12], [-40, -130, 8], [24, -132, 10]]:            # what has grown on it
			var c := Color8(226, 108, 128) if int(q[0]) % 4 == 0 else Color8(96, 176, 140)
			for k in 5: b(q[0] + (k % 3) * 4 - 4, q[1] - k * 3, q[2] - k, 4, c.darkened(0.3 - k * 0.07))
	draw_set_transform(Vector2.ZERO)

func hatch() -> void:                             # a round lid in a stone rim, half tipped up
	var stone := Color8(92, 100, 118)
	b(-92, -26, 184, 30, Color8(38, 42, 58)); b(-88, -24, 176, 26, stone); b(-88, -24, 176, 4, stone.lightened(0.35))
	for i in 9: b(-84 + i * 20, -18, 2, 20, stone.darkened(0.35))
	b(-60, -34, 120, 12, Color8(12, 18, 30))
	for i in 12: b(-60.0 + i * 3.0, -34.0 - i * 8.0, 14, 9, Color8(38, 42, 58)); b(-57.0 + i * 3.0, -33.0 - i * 8.0, 8, 8, stone.lightened(0.1 if i % 3 else 0.3))

func draw_glow() -> void:
	if up <= 0.0: return
	var beat := 0.7 + 0.3 * sin(clock * 2.0)
	glow.draw_set_transform(sunk())
	if shape == Shape.HATCH:
		for i in 7: glow.draw_rect(Rect2(-56 + i * 5, -44 - i * 16, 112 - i * 10, 16), Color(0.4, 1.0, 0.86, (0.24 - i * 0.032) * beat * up))
		glow.draw_rect(Rect2(-58, -34, 116, 4), Color(0.6, 1.0, 0.9, 0.8 * beat * up))
	else:
		glow.draw_texture_rect(LabArt.HALO, Rect2(-150, -200, 300, 300), false, Color(0.35, 0.95, 0.85, 0.3 * beat * up))
		for q: Array in [[-10, -118, 20, 2], [-10, -106, 20, 2], [-10, -118, 2, 14], [8, -118, 2, 14], [-3, -113, 6, 5]]: glow.draw_rect(Rect2(q[0], q[1], q[2], q[3]), Color(0.5, 1.0, 0.9, beat * up))
		for i in 6: glow.draw_rect(Rect2(-34, -98 + i * 16, 68, 16), Color(0.3, 0.9, 0.85, 0.05 * (i + 1) * beat * up))
