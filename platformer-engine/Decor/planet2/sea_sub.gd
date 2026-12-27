class_name SeaSub extends CharacterBody2D
@warning_ignore_start("confusable_local_declaration", "shadowed_variable", "shadowed_variable_base_class")
## The builders' boat. In its berth it is only a hull to fit the four pieces to (Mooring); then the cadet drives it.
##   A D W S (or the arrows) - drive     the mouse - the lamp      hold click - burn: a narrow, fierce beam, for a while
##   right click (or F) - a singing buoy, off the way the lamp points      Shift - creep: slow, and silent
## `piloted` while the cadet is aboard. What it is heard by: `noise` (px). Child of DeepRoad.

const ART := preload("res://Assets/Planet2/sub.png")
const TURNING := preload("res://Assets/Planet2/sub_turn.png")      # turning towards us: 30, 60 and 90 degrees (head on)
const CONE := preload("res://Assets/Planet1/lamp_cone.png")
const FRAME := Vector2(112, 60)
const MIDDLE := Vector2(56, 31)
const MOUNTS := {"screw": Vector2(10, 31), "core": Vector2(50, 27), "voice": Vector2(62, 9), "lens": Vector2(103, 32)}
const LAYER := {"core": 1, "voice": 2, "lens": 3}
const FRONT_IN := 60.0             # the mouse this near to straight above, below or on it: it turns to face us...
const FRONT_OUT := 105.0           # ...and it only turns away again past this
const FAST := 360.0
const CREEP := 150.0
const BURN_FOR := 5.5              # seconds of burning in a full charge
const CHARGE_IN := 8.5
const BUOY_IN := 13.0              # seconds until another buoy is ready
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")

## A buoy that sings for a while, and sticks to whatever it runs into.
class Buoy extends Node2D:
	var vel := Vector2.ZERO
	var life := 11.0
	var clock := 0.0
	var stuck := false
	var next := 0.4
	var ignore: Array[RID] = []
	func _ready() -> void:
		add_to_group("buoys")
		z_index = 4
		z_as_relative = false
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
	func _physics_process(delta: float) -> void:
		clock += delta
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		next -= delta
		if next <= 0.0:
			next = 2.2
			Sfx.play(get_parent(), TritusSfx.sound("bell%d" % (randi() % 3)), -13.0)
		if not stuck:
			var q := PhysicsRayQueryParameters2D.create(global_position, global_position + vel * delta + vel.normalized() * 10.0, 1, ignore)
			var hit := get_world_2d().direct_space_state.intersect_ray(q)
			if hit:
				stuck = true
				global_position = hit.position - vel.normalized() * 8.0
			else: global_position += vel * delta
			vel = vel.move_toward(Vector2(0, 10), delta * 330.0)
		queue_redraw()
	func _draw() -> void:
		for k in 3:
			var u := fposmod(clock * 0.7 + k / 3.0, 1.0)
			for j in 20: draw_rect(Rect2((Vector2.from_angle(TAU * j / 20.0) * (14.0 + u * 90.0)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(1.0, 0.82, 0.45, 0.6 * (1.0 - u)))
		draw_texture_rect(LabArt.HALO, Rect2(-60, -60, 120, 120), false, Color(1.0, 0.8, 0.4, 0.45))
		draw_rect(Rect2(-8, -8, 16, 14), Color8(66, 44, 28))
		draw_rect(Rect2(-6, -6, 12, 10), Color8(226, 176, 96))
		draw_rect(Rect2(-4, 6, 8, 4), Color(1, 1, 0.8, 0.6 + 0.4 * sin(clock * 9.0)))

var fitted := {"screw": 0.0, "core": 0.0, "voice": 0.0, "lens": 0.0}      # 0 not there, eased to 1
var piloted := false
var held := false                  # something else moves it (the winch, an arm)
var stick := Vector2.ZERO
var aim := 0.0                     # where the lamp points
var burning := false
var quiet := false
var bot := false                   # (tests drive it themselves)
var charge := 1.0
var spent := false                 # burnt out: until it has some charge again
var hull := 3
var hull_max := 3
var buoys := 3
var buoys_max := 3
var buoy_t := 0.0
var pinged := 0.0                  # its call has just come back off the boat
var warden: Warden                 # what hunts it (for the readout)
var safe := 0.0                    # can't be hit again for this long
var noise := 0.0
var look := Vector2(300, 0)        # from the middle of the boat to where the pilot looks
var face := 1.0                    # the way it means to face: 1 right, -1 left, 0 towards us
var turn := 1.0                    # the way it faces, eased
var pan := Vector2.ZERO            # the camera leaning the way the pilot looks
var spin := 0.0
var clock := 0.0
var dim := 0.0
var shake := 0.0
var flash := 0.0
var bob := 0.0
var player: Player
var art: Node2D
var lamp: PointLight2D
var aura: PointLight2D
var beam: Sprite2D
var hud: Node2D
var hum: AudioStreamPlayer
var fire_was := true
var trail: CPUParticles2D

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1
	z_index = 2
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var c := CollisionShape2D.new()
	var s := CapsuleShape2D.new()
	s.radius = 36.0
	s.height = 176.0
	c.shape = s
	c.rotation = PI / 2.0
	add_child(c)
	beam = Sprite2D.new()
	beam.texture = CONE
	beam.offset = Vector2(128, 0)
	beam.z_index = -1
	var add := CanvasItemMaterial.new()
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add
	add_child(beam)
	art = Node2D.new()
	art.draw.connect(draw_boat)
	add_child(art)
	lamp = PointLight2D.new()
	lamp.texture = CONE
	lamp.offset = Vector2(128, 0)
	add_child(lamp)
	aura = TimeOfDay.glow_light(Color(0.5, 0.9, 0.95), 440.0)
	add_child(aura)
	trail = CPUParticles2D.new()
	trail.emitting = false
	trail.amount = 40
	trail.lifetime = 1.4
	trail.local_coords = false
	trail.direction = Vector2(-1, 0)
	trail.spread = 16.0
	trail.gravity = Vector2(0, -70)
	trail.initial_velocity_min = 40.0
	trail.initial_velocity_max = 130.0
	trail.scale_amount_min = 2.0
	trail.scale_amount_max = 6.0
	trail.color = Color(0.7, 0.92, 1.0, 0.5)
	add_child(trail)
	hum = Sfx.engine(self)
	hum.pitch_scale = 0.6
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	hud = Node2D.new()
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud.draw.connect(draw_hud)
	layer.add_child(hud)

func whole() -> bool:
	return fitted.values().all(func(f: float) -> bool: return f > 0.0)

func mount(what: String) -> Vector2:              # in the world
	return global_position + (MOUNTS[what] - MIDDLE) * Vector2(2.0 * turn, 2.0)

func nose() -> Vector2: return mount("lens")

func board(pl: Player) -> void:
	player = pl
	piloted = true
	pl.can_move = false
	add_collision_exception_with(pl)
	pl.velocity = Vector2.ZERO
	pl.visible = false
	pl.global_position = global_position + Vector2(0, 25)
	fire_was = true

## Fills it up again, after it was lost.
func mend() -> void:
	hull = hull_max
	charge = 1.0
	spent = false
	buoys = buoys_max
	buoy_t = 0.0
	velocity = Vector2.ZERO
	safe = 2.0
	held = false

func read_keys() -> void:
	stick = Input.get_vector("left", "right", "ui_up", "ui_down")
	if Input.is_action_pressed("jump"): stick.y = -1.0
	if Input.is_key_pressed(KEY_S): stick.y = 1.0
	stick = stick.limit_length(1.0)
	quiet = Input.is_key_pressed(KEY_SHIFT)
	look = get_global_mouse_position() - global_position
	# aimed from the nose at the mouse, or, close in, at a spot further out that way: the nose moves as the boat turns,
	# and must never pass the spot it aims at
	if look.length() > 14.0:
		var want := (global_position + look.normalized() * maxf(look.length(), 170.0) - nose()).angle()
		aim = wrapf(lerp_angle(aim, want, 1.0 - exp(-clampf(look.length() * 0.15, 4.0, 30.0) * get_physics_process_delta_time())), -PI, PI)
	burning = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var fire := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_action_pressed("interact")
	if fire and not fire_was: launch()
	fire_was = fire

func launch() -> bool:
	if buoys <= 0 or not piloted: return false
	buoys -= 1
	var b := Buoy.new()
	b.ignore = [player.get_rid()]
	b.vel = Vector2.from_angle(aim) * 780.0 + velocity * 0.4
	get_parent().add_child(b)
	b.global_position = global_position + Vector2.from_angle(aim) * 40.0
	Sfx.play_part(self, "wave", -16.0, 0.0, 0.5, 1.9)
	return true

func hurt(from: Vector2) -> void:
	if safe > 0.0: return
	hull -= 1
	safe = 2.2
	shake = 1.0
	flash = 1.0
	velocity = (global_position - from).normalized() * 520.0
	Sfx.play(self, Sfx.boom(), -14.0)
	Sfx.play(self, TritusSfx.sound("creak"), -6.0)
	Puff.burst(get_parent(), global_position, Vector2(80, 30), 40, Color8(200, 232, 255), 1.4, Vector2(60, 240), 180.0, -180.0, Vector2(3, 9), 0.8)

## Whether the burning beam is on that spot (within `off` radians, in reach, and nothing in between).
func burns(p: Vector2, off := 0.1, far := 900.0) -> bool:
	if not burning or spent or not piloted: return false
	var d := p - nose()
	if d.length() > far or (d.length() > 60.0 and absf(angle_difference(d.angle(), aim)) > off + 14.0 / d.length()): return false
	var q := PhysicsRayQueryParameters2D.create(nose(), p, 1, [player.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _physics_process(delta: float) -> void:
	if not piloted: return
	if player.visible:                                   # (a playtest jump took the cadet out of it)
		piloted = false
		return
	if bot: look = Vector2.from_angle(aim) * 300.0
	else: read_keys()
	if absf(look.x) > FRONT_OUT: face = signf(look.x)
	elif absf(look.x) < FRONT_IN or signf(look.x) != face: face = 0.0
	safe = maxf(safe - delta, 0.0)
	if burning and not spent:
		charge -= delta / BURN_FOR
		if charge <= 0.0:
			charge = 0.0
			spent = true
	else: charge = minf(charge + delta / CHARGE_IN, 1.0)
	if spent and charge > 0.25: spent = false
	if buoys < buoys_max:
		buoy_t += delta
		if buoy_t >= BUOY_IN:
			buoy_t = 0.0
			buoys += 1
	if not held:
		var top := CREEP if quiet else FAST
		velocity = velocity.move_toward(stick * top, delta * (420.0 if stick != Vector2.ZERO else 190.0))
		var was := velocity
		move_and_slide()
		if get_slide_collision_count() > 0 and was.length() - velocity.length() > 170.0:
			shake = maxf(shake, 0.35)
			Sfx.play(self, Sfx.knock(), -12.0)
	var v := velocity.length()
	noise = 1300.0 if v > 220.0 else (700.0 if v > 165.0 else (170.0 if v > 30.0 else 110.0))
	if burning and not spent: noise = maxf(noise, 480.0)
	player.global_position = global_position + Vector2(0, 25)

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	visible = player != null and player.global_position.distance_to(global_position) < 2600.0
	hud.queue_redraw()
	if not visible: return
	turn = move_toward(turn, face, delta * 5.0)
	spin += delta * (2.0 + velocity.length() * 0.05) if piloted else 0.0
	flash = move_toward(flash, 0.0, delta * 1.5)
	shake = move_toward(shake, 0.0, delta * 1.6)
	var on := 1.0 if piloted and fitted.lens > 0.0 else 0.0
	var hot := burning and not spent and piloted
	lamp.position = nose() - global_position
	lamp.rotation = aim
	var near := 1.0 if hot or bot or not piloted else clampf(look.length() / 170.0, 0.5, 1.0)        # looking straight at us: a shorter beam
	lamp.scale = lamp.scale.lerp(Vector2(4.4, 1.25) if hot else Vector2(3.4, 3.0) * near, 1.0 - exp(-14.0 * delta))
	pinged = move_toward(pinged, 0.0, delta)
	dim = move_toward(dim, 1.0 if quiet and piloted and not hot else 0.0, delta * 3.0)          # creeping, it keeps its lamp low
	lamp.energy = move_toward(lamp.energy, on * (3.4 if hot else lerpf(1.25, 0.4, dim)), delta * 14.0)
	lamp.color = Color(0.8, 1.0, 0.95) if hot else Color(1.0, 0.95, 0.82)
	lamp.enabled = lamp.energy > 0.01
	aura.energy = (1.0 if piloted else 0.35) * fitted.core
	beam.position = lamp.position
	beam.rotation = aim
	beam.scale = lamp.scale * Vector2(0.95, 0.8 if hot else 0.7)
	beam.modulate = Color(0.6, 1.0, 0.9, 0.55) * on if hot else Color(0.55, 0.8, 1.0, lerpf(0.15, 0.04, dim)) * on
	trail.position = mount("screw") - global_position
	trail.direction = Vector2(-turn, -0.4 * (1.0 - absf(turn)))
	trail.emitting = piloted and velocity.length() > 60.0
	Sfx.engine_to(hum, clampf(velocity.length() / FAST, 0.12, 0.8) if piloted else 0.0, delta, -22.0)
	if piloted and player.camera:
		# (by where the mouse is on the SCREEN: leaning by the aim would move the mouse in the world, and so the aim again)
		var half := get_viewport_rect().size * 0.5
		var lean := Vector2.from_angle(aim) if bot else ((get_viewport().get_mouse_position() - half) / half).clamp(-Vector2.ONE, Vector2.ONE)
		pan = pan.lerp(Vector2.ZERO if held else lean * Vector2(110, 90), 1.0 - exp(-6.0 * delta))
		player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 9.0 + pan
		player.resize_camera()
	art.queue_redraw()

func draw_boat() -> void:
	var tip := clampf(velocity.y / 900.0, -0.3, 0.3) * turn
	var side := -1.0 if turn < 0.0 else 1.0
	art.draw_set_transform(Vector2(0, roundf(sin(clock * 1.2) * 1.5) * 2.0 if not held else 0.0), roundf(tip * 24.0) / 24.0, Vector2(2.0 * side, 2.0))
	var tint := Color.WHITE.lerp(Color(1.0, 0.4, 0.35), flash)
	if safe > 0.0 and piloted and fposmod(clock, 0.16) < 0.06: tint.a = 0.5
	if absf(turn) < 0.93:                              # on its way round, or facing us
		var i := 0 if absf(turn) > 0.68 else (1 if absf(turn) > 0.25 else 2)
		art.draw_texture_rect_region(TURNING, Rect2(-MIDDLE, FRAME), Rect2(i * FRAME.x, 0, FRAME.x, FRAME.y), tint)
		art.draw_set_transform(Vector2.ZERO)
		var glow := (1.0 - absf(turn)) * (1.0 + 0.08 * sin(clock * 5.0))
		if piloted: art.draw_texture_rect(LabArt.HALO, Rect2(nose() - global_position - Vector2(70, 70) * glow, Vector2(140, 140) * glow), false, Color(1.0, 0.9, 0.65, 0.5 * glow))
		return
	var show := func(i: int, a: float, off := Vector2.ZERO) -> void: art.draw_texture_rect_region(ART, Rect2(-MIDDLE + off, FRAME), Rect2(i * FRAME.x, 0, FRAME.x, FRAME.y), Color(tint, tint.a * a))
	if fitted.screw > 0.0: show.call(4 + posmod(int(spin * 4.0), 4), fitted.screw, Vector2(-14.0 * (1.0 - float(fitted.screw)), 0))
	show.call(0, 1.0)
	for what: String in LAYER: if fitted[what] > 0.0: show.call(LAYER[what], fitted[what], (Vector2(14, 0) if what == "lens" else Vector2(0, -16)) * (1.0 - float(fitted[what])))
	art.draw_set_transform(Vector2.ZERO)

## Which way to go: a mark round the middle of the picture for each eye still to be lit, or for the way out.
func draw_marks() -> void:
	var road := get_parent() as DeepRoad
	if road == null or not road.stage in [1, 2]: return
	var marks: Array = []
	if road.stage == 2: marks.append([DeepRoad.SLAB.get_center(), Color(1.0, 0.78, 0.4), false])
	elif road.second.open: marks.append([road.second.r.get_center(), LabArt.GLOW, false])
	else: for e in road.eyes: marks.append([e.at, LabArt.GLOW if e.lit else Color(1.0, 0.78, 0.4), true])
	var view := hud.get_viewport_rect().size
	for m: Array in marks:
		var d: Vector2 = m[0] - global_position
		if d.length() < 520.0: continue
		var p := (view * 0.5 + Vector2(d.normalized().x * view.x * 0.36, d.normalized().y * view.y * 0.36)).snapped(Vector2(2, 2))
		var c := Color(m[1], 0.85)
		if m[2]: for y in range(-2, 3): hud.draw_rect(Rect2(p + Vector2(-(8 - absi(y) * 3), y * 2), Vector2((8 - absi(y) * 3) * 2, 2)), c)
		else: hud.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), c, false, 2.0)
		if m[2]: hud.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.03, 0.05, 0.08))
		var tip := d.normalized()
		for k in 4: hud.draw_rect(Rect2((p + tip * (16.0 + k * 3.0)).snapped(Vector2(2, 2)) - Vector2(1, 1) * (4 - k), Vector2(2, 2) * (4 - k)), c)
		hud.draw_string(FONT, p + Vector2(-14, 26), "%d M" % int(d.length() / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(c, 0.7))

func draw_hud() -> void:
	if not piloted or not visible or Letterbox.cutscene(self): return
	var at := Vector2(16, 90)                                # under the pack's own panel, clear of the subtitles
	hud.draw_rect(Rect2(at, Vector2(236, 138)), PixelUI.BG)
	hud.draw_rect(Rect2(at + Vector2(1, 1), Vector2(234, 136)), PixelUI.BORDER, false, 2.0)
	var word := func(p: Vector2, s: String, c: Color, fs := 10) -> void: hud.draw_string(FONT, at + p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	var dim := Color(0.16, 0.22, 0.28)
	word.call(Vector2(14, 24), "HULL", PixelUI.TEXT, 20)
	for k in hull_max: hud.draw_rect(Rect2(at + Vector2(96 + k * 44, 10), Vector2(38, 14)), (PixelUI.GOOD if hull > 1 else PixelUI.BAD) if k < hull else dim)
	word.call(Vector2(14, 52), "LAMP", PixelUI.TEXT, 20)
	hud.draw_rect(Rect2(at + Vector2(96, 38), Vector2(126, 14)), dim)
	hud.draw_rect(Rect2(at + Vector2(96, 38), Vector2(roundf(63.0 * charge) * 2.0, 14)), PixelUI.BAD if spent else Color(0.55, 1.0, 0.88))
	word.call(Vector2(96, 64), "HOLD LEFT CLICK - BURN", PixelUI.TEXT_DIM)
	word.call(Vector2(14, 86), "BUOYS", PixelUI.TEXT, 20)
	for k in buoys_max: hud.draw_rect(Rect2(at + Vector2(96 + k * 44, 72), Vector2(38, 14)), Color(1.0, 0.78, 0.4) if k < buoys else dim)
	if buoys < buoys_max: hud.draw_rect(Rect2(at + Vector2(96 + buoys * 44, 72), Vector2(roundf(19.0 * buoy_t / BUOY_IN) * 2.0, 14)), Color(0.5, 0.42, 0.28))
	word.call(Vector2(96, 98), "RIGHT CLICK - LET ONE GO", PixelUI.TEXT_DIM)
	var loud := 0 if noise < 200.0 else (1 if noise < 710.0 else 2)
	word.call(Vector2(14, 120), "NOISE", PixelUI.TEXT, 20)
	for k in 3: hud.draw_rect(Rect2(at + Vector2(96 + k * 44, 106), Vector2(38, 14)), ([PixelUI.GOOD, Color(1.0, 0.78, 0.4), PixelUI.BAD][loud] as Color) if k <= loud else dim)
	word.call(Vector2(96, 132), "SHIFT - CREEP: QUIET, DIM", PixelUI.TEXT_DIM)
	draw_marks()
	if warden == null or warden.state in [Warden.ASLEEP, Warden.GONE, Warden.LED]: return
	# what it is doing, and what to do about it
	var c: Color = Warden.COLORS[warden.form]
	var size := Vector2(236, 92)
	var to := at + Vector2(0, 146)
	hud.draw_rect(Rect2(to, size), PixelUI.BG)
	hud.draw_rect(Rect2(to + Vector2(1, 1), size - Vector2(2, 2)), c, false, 2.0)
	hud.draw_string(FONT, to + Vector2(14, 20), "THE KEEPER", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT_DIM)
	hud.draw_string(FONT, to + Vector2(14, 46), "STUNNED" if warden.state == Warden.DAZED else Warden.NAMES[warden.form], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c)
	for k in 2: hud.draw_string(FONT, to + Vector2(14, 66 + k * 14), Warden.TIPS[warden.form][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT if k else PixelUI.TEXT_DIM)
	var gap := warden.mouth().distance_to(global_position)              # how near it is: a mark at the edge of the picture
	if gap > 620.0 and gap < 3200.0:
		var view := hud.get_viewport_rect().size
		var d := (warden.mouth() - global_position).normalized()
		var p := (view * 0.5 + d * (view.y * 0.42)).snapped(Vector2(2, 2))
		for k in 5: hud.draw_rect(Rect2((p - d * k * 5.0 - d.orthogonal() * k * 4.0).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(c, 0.9 - gap / 4500.0))
		for k in 5: hud.draw_rect(Rect2((p - d * k * 5.0 + d.orthogonal() * k * 4.0).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(c, 0.9 - gap / 4500.0))
	if pinged > 0.0: hud.draw_string(FONT, hud.get_viewport_rect().size * 0.5 + Vector2(-66, -120), "IT FOUND YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Warden.COLORS[2], pinged))
