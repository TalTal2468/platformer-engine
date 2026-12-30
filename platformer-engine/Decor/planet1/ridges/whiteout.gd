class_name Whiteout extends GrovePuzzle
## THE WHITEOUT: a field of ice full of crevasses, some of them under a lid of snow that carries nobody. The mountain cat went over here
## before the cadet, and it knows the way: where its prints are the ground holds, and where they stop with four deep marks it jumped.
## Gusts come down the field. One hears them first; then it is behind a block of ice, on a rope, or back the way one came.
@export var trail := PackedVector2Array()        ## where the cat went (from the node). A step of more than 60 is a jump
@export var aside := PackedVector2Array()        ## prints that go somewhere else
@export var lids := PackedVector3Array()         ## snow over nothing: x, y, how wide
@export var shelter := PackedVector3Array()      ## blocks of ice: x and y of the middle of their foot, how high
@export var far := 5000.0                        ## here one is through
const SNOW := preload("res://Assets/Planet1/gorge/snowtop.png")
const ICE := preload("res://Assets/Planet1/gorge/ice.png")
const HERD := preload("res://Assets/Planet1/ridges/woolback.png")
const QUIET := 4.6                               # between two gusts
const WARN := 1.1
const BLOWS := 2.3
var beat := 0.0
var force := 0.0
var white := 0.0
var bodies: Array = []
var covers: Array = []
var beyond: Node2D
var broken := PackedFloat32Array()               # since when a lid is gone, below 0 it is whole
var fog: ColorRect
var hiss: AudioStreamPlayer
var steps := -1.0                                # the herd that comes by
var seen_herd := false
var paper: Node2D

func set_up() -> void:
	for q in lids:
		var b := StaticBody2D.new()
		var s := CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		(s.shape as RectangleShape2D).size = Vector2(q.z, 16)
		s.one_way_collision = true
		b.add_child(s)
		b.position = Vector2(q.x + q.z / 2.0, q.y + 8.0)
		add_child(b)
		bodies.append(s)
		var look := GorgeGround.new()                 # from the side it looks like ground, too: only the prints tell
		look.look = 2
		look.great = true
		look.collision_layer = 0
		look.collision_mask = 0
		look.points = PackedVector2Array([Vector2(-8, 0), Vector2(q.z + 8, 0), Vector2(q.z + 8, 1500), Vector2(-8, 1500)])
		look.position = Vector2(q.x, q.y)
		add_child(look)
		covers.append(look)
		broken.append(-1.0)
	beyond = Node2D.new()
	beyond.z_index = -3
	beyond.draw.connect(draw_herd)
	add_child(beyond)
	paper = Node2D.new()
	paper.draw.connect(draw_field)
	for q in shelter:
		var b := StaticBody2D.new()
		var s := CollisionPolygon2D.new()
		s.polygon = block(q.z)
		b.position = Vector2(q.x, q.y)
		b.add_child(s)
		add_child(b)
	var layer := CanvasLayer.new()
	layer.layer = 3
	fog = ColorRect.new()
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://Decor/planet1/ridges/whiteout.gdshader")
	fog.material = m
	layer.add_child(fog)
	add_child(layer)
	add_child(paper)
	hiss = AudioStreamPlayer.new()
	hiss.stream = Sfx.looped("winter_wind")
	hiss.bus = Sfx.nature_bus()
	hiss.volume_db = -60.0
	add_child(hiss)

func block(h: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-44, 6), Vector2(-40, -h * 0.7), Vector2(-22, -h), Vector2(26, -h + 8.0), Vector2(44, -h * 0.5), Vector2(50, 6)])

## Out of the wind: a block between the cadet and where it comes from, near enough.
func covered(me: Vector2) -> bool:
	for q in shelter: if me.x < q.x + 10.0 and me.x > q.x - 190.0 and absf(me.y - q.y) < q.z: return true
	return false

func work(delta: float) -> void:
	var me := to_local(player.global_position)
	beyond.queue_redraw()
	paper.queue_redraw()
	var here := inside() and me.x < far
	white = move_toward(white, 1.0 if here else 0.0, delta * 0.7)
	fog.visible = white > 0.0
	if fog.visible:
		var size := fog.get_viewport_rect().size
		var on := get_viewport().get_canvas_transform() * (player.global_position + Vector2(0, -30))
		var m := fog.material as ShaderMaterial
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("eye", on)
		m.set_shader_parameter("reach", lerpf(400.0, 210.0, force) * player.camera.zoom.x)
		m.set_shader_parameter("much", white)
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("push", force)
		m.set_shader_parameter("tone", (get_tree().current_scene.get_node("Tint") as CanvasModulate).color if get_tree().current_scene.has_node("Tint") else Color.WHITE)
	if white > 0.0 and not hiss.playing: hiss.play()
	elif white <= 0.0 and hiss.playing: hiss.stop()
	hiss.volume_db = lerpf(-60.0, lerpf(-24.0, -10.0, clampf(force + (0.35 if beat > QUIET else 0.0), 0.0, 1.0)), white)
	hiss.pitch_scale = 1.0 + 0.35 * force + (0.25 * (beat - QUIET) if beat > QUIET and beat < QUIET + WARN else 0.0)
	for i in lids.size(): lid(i, me, delta)
	if steps >= 0.0: herd(delta)
	elif not seen_herd and here and me.x > far * 0.42 and not solved:
		seen_herd = true
		steps = 0.0
	if not here: 
		beat = 0.0
		force = move_toward(force, 0.0, delta * 2.0)
		if me.x > far and player.is_on_floor() and absf(me.y) < 900.0 and not solved: finish()
		return
	beat += delta
	if beat > QUIET + WARN + BLOWS: beat = 0.0
	var on_ := beat > QUIET + WARN
	force = move_toward(force, 1.0 if on_ else 0.0, delta * 3.0)
	if beat > QUIET and beat - delta <= QUIET: Sfx.play_part(self, "wind", -9.0, 0.6, 1.4, 1.35)
	if force > 0.3: gust(me, delta)

func gust(me: Vector2, delta: float) -> void:
	var power := player.get_node_or_null("SuitPower")
	if player.is_dead or not player.can_move or covered(me) or power and (power.hung != null or power.catching != null): return
	var p := 420.0 * force
	player.velocity.x = minf(player.velocity.x, 60.0)
	player.move_and_collide(Vector2(-p * delta, 0))
	if not GameState.grove.get("seen", {}).has("gust"):
		GroveKit.keep("seen", "gust")
		MiningState.say(self, "It just pushes me along! I can hear it coming, though. I have to be behind something by then.", true)

func lid(i: int, me: Vector2, delta: float) -> void:
	var q := lids[i]
	if broken[i] >= 0.0:
		broken[i] += delta
		if broken[i] > 5.0 and absf(me.x - q.x - q.z / 2.0) > 700.0:
			broken[i] = -1.0
			(bodies[i] as CollisionShape2D).set_deferred("disabled", false)
			covers[i].visible = true
		return
	if not player.is_on_floor() or me.x < q.x + 6.0 or me.x > q.x + q.z - 6.0 or absf(me.y - q.y) > 14.0: return
	broken[i] = 0.0
	(bodies[i] as CollisionShape2D).set_deferred("disabled", true)
	covers[i].visible = false
	Sfx.play_part(self, "stones_falling", -9.0, 0.0, 0.9, 1.2)
	Puff.burst(self, Vector2(q.x + q.z / 2.0, q.y + 10.0), Vector2(q.z / 2.0, 10), 40, Color8(244, 250, 255), 0.9, Vector2(20, 120), 180.0, 700.0, Vector2(4, 12), 0.95)
	failed()

func herd(delta: float) -> void:
	var was := steps
	steps += delta
	if int(steps / 0.95) != int(was / 0.95) and steps < 17.0:
		Sfx.play(self, Sfx.knock(), lerpf(-30.0, -15.0, sin(clampf(steps / 17.0, 0.0, 1.0) * PI)))
		Sfx.play_part(self, "rocket_rumble", lerpf(-40.0, -25.0, sin(clampf(steps / 17.0, 0.0, 1.0) * PI)), 1.0, 0.4, 0.6)
	if steps > 5.0 and was <= 5.0:
		Wildlife.meet("woolback")
		MiningState.say(self, "Something's walking there. Something very, very big. ...And it doesn't care about me at all.", true)
	if steps > 20.0: steps = -1.0

func draw_herd() -> void:
	if player == null: return
	var me := to_local(player.global_position)
	if steps >= 0.0:                                     # they go by behind everything, and the snow takes most of them
		for k in 4:
			var x := me.x + 1250.0 - (steps - k * 1.5) * 165.0
			var s: Vector2 = Vector2(200, 150) * float([2.6, 3.0, 2.8, 1.6][k])
			var f := int((steps + k * 0.4) * 3.2) % 6
			var a := 0.5 * clampf(1.0 - absf(x - me.x) / 1150.0, 0.0, 1.0)
			beyond.draw_texture_rect_region(HERD, Rect2(Vector2(x - s.x / 2.0, ground_y(x) - s.y + 26.0).round(), Vector2(-s.x, s.y)), Rect2(f * 200, 0, 200, 150), Color(0.5, 0.6, 0.76, a))

func draw_field() -> void:
	if player == null: return
	var me := to_local(player.global_position)
	for q in shelter: if absf(q.x - me.x) < 1600.0: serac(q)
	pawmarks(me)

func ground_y(x: float) -> float:
	var y := 0.0
	var least := INF
	for p in trail: if absf(p.x - x) < least:
		least = absf(p.x - x)
		y = p.y
	return y

func serac(q: Vector3) -> void:
	var at := Vector2(q.x, q.y)
	var p := block(q.z)
	var big := PackedVector2Array()
	var body := PackedVector2Array()
	var uv := PackedVector2Array()
	for v in p:
		big.append(at + v + Vector2(signf(v.x) * 4.0, -4.0 if v.y < -10.0 else 0.0))
		body.append(at + v)
		uv.append((v + Vector2(q.x, 0)) / 192.0)
	paper.draw_colored_polygon(big, Color8(38, 62, 104))
	paper.draw_colored_polygon(body, Color(0.86, 0.94, 1.0), uv, ICE)
	paper.draw_colored_polygon(PackedVector2Array([body[0], body[1], body[2], body[2] + Vector2(12, 4), body[1] + Vector2(14, 0), body[0] + Vector2(14, 0)]), Color(0.95, 1.0, 1.0, 0.75))
	paper.draw_colored_polygon(PackedVector2Array([body[3], body[4], body[5], body[5] - Vector2(20, 0), body[4] - Vector2(18, 0)]), Color(0.2, 0.38, 0.62, 0.42))
	for k in 6: paper.draw_texture_rect_region(SNOW, Rect2(at.x - 26 + k * 9, at.y - q.z - 14 + k * 1.3, 9, 44), Rect2(fposmod(q.x + k * 4.5, 100.0), 0, 4.5, 22))
	paper.draw_texture_rect_region(SNOW, Rect2(at.x - 60, at.y - 20, 120, 68), Rect2(fposmod(q.x, 60.0), 0, 60, 34))

## The cat's way: pairs of pads, and where it took off and came down four deep ones close together.
func pawmarks(me: Vector2) -> void:
	for a in aside: paw(a, false, 1.0)
	for i in trail.size():
		var a := trail[i]
		if absf(a.x - me.x) > 900.0: continue
		var jump_on := i + 1 < trail.size() and trail[i + 1].distance_to(a) > 60.0
		var jump_off := i > 0 and trail[i - 1].distance_to(a) > 60.0
		var fade := 1.0 - 0.45 * force
		if jump_on or jump_off: for k in 3: paw(a + Vector2(-20 + k * 20, 0), true, fade)
		else: paw(a + Vector2(0, 0), false, fade)

## One print in the snow, seen from the side and a little from above: a pad and three toes, in a dent with a bright rim.
func paw(at: Vector2, hard: bool, a: float) -> void:
	at = at.snapped(Vector2(2, 2)) + Vector2(0, 10)
	var c := Color(0.3, 0.45, 0.7, a)
	for q: Array in [[-8, -10, 18, 6], [-6, -4, 14, 2], [-4, -2, 10, 2]]: paper.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color(0.91, 0.96, 1.0, a))
	paper.draw_rect(Rect2(at + Vector2(-4, -6), Vector2(10, 4 if not hard else 6)), c)
	paper.draw_rect(Rect2(at + Vector2(-2, -8), Vector2(6, 2)), c)
	for k in 3: paper.draw_rect(Rect2(at + Vector2(-6 + k * 6, -12 + 2 * absi(k - 1)), Vector2(4, 2)), c)

func eye() -> Dictionary:
	var me := to_local(player.global_position)
	var next := trail[-1]
	for i in trail.size() - 1: if trail[i].x > me.x + 20.0 and trail[i + 1].distance_to(trail[i]) > 60.0:
		next = trail[i + 1]
		break
	return {"title": title, "goal": goal, "pieces": [], "spots": [[player.global_position if inside() else global_position]], "steps": [[to_global(next) + Vector2(0, -40), "THE CAT CAME DOWN HERE"]], "done": 0, "of": 0}
