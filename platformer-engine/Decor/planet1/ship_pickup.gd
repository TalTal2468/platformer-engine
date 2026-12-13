class_name ShipPickup extends Node2D
## The way home. Called from the pad, the ship comes in high through the storm, its two spotlights sweeping the
## mountain; they find the cadet and hold, it comes down over the pad on its belly thrusters, blasting the snow away,
## the hatch opens, the cadet goes up inside, and it climbs, noses up and lights its main engines. Through the cloud
## and above the storm into the dark; then from space, Arcadia falling away below. Mission complete.

signal departed

@export var field: NodePath
## The middle of the pad's deck (world).
@export var pad := Vector2.ZERO
@export var beam_texture: Texture2D
@export var cloud_texture: Texture2D
@export var peaks_texture: Texture2D

const TILT := [preload("res://Assets/Planet1/ship_tilt_0.png"), preload("res://Assets/Planet1/ship_tilt_1.png"), preload("res://Assets/Planet1/ship_tilt_2.png"),
	preload("res://Assets/Planet1/ship_tilt_3.png"), preload("res://Assets/Planet1/ship_tilt_4.png"), preload("res://Assets/Planet1/ship_tilt_5.png"),
	preload("res://Assets/Planet1/ship_tilt_6.png"), preload("res://Assets/Planet1/ship_tilt_7.png"), preload("res://Assets/Planet1/ship_tilt_8.png")]
const BIG_SHIP := preload("res://Assets/Planet1/ship_top.png")
const BIG_NOZZLES := [Vector2(59, 118), Vector2(3, 60), Vector2(29, 98), Vector2(19, 87)]
const SPHERE := preload("res://Decor/planet1/planet_sphere.gdshader")
const MAP := preload("res://Assets/Planet1/arcadia_map.png")
const CLOUD_MAP := preload("res://Assets/Planet1/arcadia_clouds.png")
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const TILT_C := Vector2(110, 46)
const TILT_STEP := -0.04
const L_PORTS := [Vector2(-57, 25), Vector2(41, 16)]
const L_HATCH := Vector2(14, 12)
const L_MAINS := [Vector2(-95, -1), Vector2(-87, 14), Vector2(-78, -20)]
const L_LAMPS := [Vector2(-30, 26), Vector2(62, 18)]
const THRUST := Color(0.55, 0.88, 1.0)
const THRUST_CORE := Color(0.92, 1.0, 1.0)
const SC := 3.0

var player: Player
var active := false
var ship_pos := Vector2.ZERO
var tilt := 0.0
var down := 0.0
var back := 0.0
var hatch := 0.0
var beams := 0.0
var lock := 0.0                     # 0 sweeping .. 1 held on the cadet
var clock := 0.0
var lamps: Array[PointLight2D] = []
var walk_to := Vector2.ZERO
var climb_from := Vector2.ZERO
var blast: CPUParticles2D
# the last shot, on its own layer over everything
var film: CanvasLayer
var film_time := -1.0
var engine_snd: AudioStreamPlayer     # the ship's engines, from the moment it appears till the picture fades
var sky_draw: Node2D
var planet: ColorRect
var planet_mat: ShaderMaterial
var front_draw: Node2D
var cover: ColorRect
var stars: Array[Vector3] = []

func _ready() -> void:
	z_index = 5
	z_as_relative = false
	player = get_tree().get_first_node_in_group("player") as Player
	var f := get_node_or_null(field) as SnowField
	if f: f.call_ship.connect(start)
	for i in 2:
		var l := PointLight2D.new()
		l.texture = beam_texture
		l.offset = Vector2(128, 0)
		l.texture_scale = 3.2
		l.energy = 0.0
		l.color = Color(1.0, 0.97, 0.85)
		add_child(l)
		lamps.append(l)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 240: stars.append(Vector3(r.randf(), r.randf(), r.randf_range(0.3, 1.0)))

func point(local: Vector2) -> Vector2:
	var k := clampi(roundi(tilt * 8.0), 0, 8)
	return (local.rotated(k * TILT_STEP) + TILT_C - TILT[0].get_size() / 2.0) * SC

func beam_dir(i: int) -> Vector2:
	var sweep := Vector2(sin(clock * (0.9 + i * 0.35) + i * 2.0) * 0.55, 1.0).normalized()
	var to := (player.global_position + Vector2(0, -24) - (ship_pos + point(L_LAMPS[i]))).normalized()
	return sweep.slerp(to, lock)

func start() -> void:
	if active: return
	active = true
	engine_snd = Sfx.engine(self)
	player.can_move = false
	player.velocity = Vector2.ZERO
	MiningState.say(self, "Calling the ship... come on, find me.", true)
	var peaks := get_node_or_null("../Peaks")
	if peaks: peaks.set("calm", true)
	ship_pos = pad + Vector2(1000, -900)
	var t := create_tween()
	create_tween().tween_property(player, "base_zoom", player.base_zoom * 0.62, 2.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_interval(1.5)
	t.tween_callback(func() -> void: player.can_move = true)
	t.tween_property(self, "beams", 1.0, 1.0)
	t.parallel().tween_property(self, "ship_pos", pad + Vector2(-650, -600), 5.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "ship_pos", pad + Vector2(220, -560), 3.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		MiningState.say(self, "Over here! HERE!"))
	t.tween_property(self, "lock", 1.0, 1.2)
	t.tween_callback(func() -> void:
		MiningState.say(self, "There - it's seen me!", true)
		Letterbox.set_on(self, true)
		player.can_move = false
		player.velocity = Vector2.ZERO)
	t.tween_property(self, "ship_pos", pad + Vector2(0, -520), 2.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: blow(true))
	t.tween_property(self, "down", 1.0, 0.5)
	t.tween_property(self, "ship_pos", pad + Vector2(0, -172), 3.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "hatch", 1.0, 0.8)
	t.tween_callback(func() -> void:
		walk_to = Vector2(ship_pos.x + point(L_HATCH).x, player.global_position.y)
		if player.anim: player.anim.play("walk")
		player.player_visuals.scale.x = 1.0 if walk_to.x > player.global_position.x else -1.0)
	t.tween_method(func(u: float) -> void:
		player.global_position.x = lerpf(player.global_position.x, walk_to.x, u), 0.0, 1.0, 1.4)
	t.tween_callback(func() -> void: if player.anim: player.anim.play("jump"))
	t.tween_method(func(u: float) -> void:
		var h := ship_pos + point(L_HATCH)
		player.global_position = Vector2(walk_to.x, lerpf(pad.y, h.y + 30.0, u))
		player.modulate.a = 1.0 - u, 0.0, 1.0, 1.1)
	t.tween_callback(func() -> void:
		player.visible = false
		MiningState.say(self, "Rare earth's aboard. Let's go home."))
	t.tween_property(self, "hatch", 0.0, 0.6)
	t.tween_interval(0.6)
	t.tween_property(self, "ship_pos", pad + Vector2(0, -520), 2.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: blow(false))
	t.tween_property(self, "tilt", 1.0, 1.4)
	t.parallel().tween_property(self, "back", 1.0, 1.0)
	t.parallel().tween_property(self, "beams", 0.0, 1.0)
	t.tween_callback(func() -> void: climb_from = ship_pos)
	t.tween_method(func(u: float) -> void:
		ship_pos = climb_from + Vector2(1500, -2200) * u * u
		down = 1.0 - u, 0.0, 1.0, 3.6)
	t.parallel().tween_property(player.camera, "zoom", player.camera.zoom * 0.55, 3.6)
	t.parallel().tween_callback(white_out).set_delay(2.8)

func blow(on: bool) -> void:
	if on:
		blast = CPUParticles2D.new()
		blast.position = pad - global_position
		blast.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		blast.emission_rect_extents = Vector2(240, 4)
		blast.amount = 160
		blast.lifetime = 1.3
		blast.direction = Vector2(1, -0.4)
		blast.spread = 180.0
		blast.initial_velocity_min = 200.0
		blast.initial_velocity_max = 620.0
		blast.gravity = Vector2(0, 260)
		blast.scale_amount_min = 3.0
		blast.scale_amount_max = 9.0
		blast.color = Color(0.95, 0.97, 1.0, 0.85)
		add_child(blast)
		blast.emitting = true
	elif blast:
		blast.emitting = false

func _process(delta: float) -> void:
	clock += delta
	if film_time >= 0.0:
		film_time += delta
		run_film()
		Sfx.engine_to(engine_snd, 1.0 - (cover.color.a if film_time > FADE_AT else 0.0), delta)
		return
	if active: Sfx.engine_to(engine_snd, maxf(0.4, maxf(down, back)), delta, -18.0)
	if not active: return
	if player.visible == false:
		player.global_position = ship_pos + Vector2(0, 40)          # the camera rides with the ship
	if blast: blast.emitting = blast.emitting and ship_pos.y > pad.y - 420.0
	for i in 2:
		var at := ship_pos + point(L_LAMPS[i])
		lamps[i].global_position = at
		lamps[i].rotation = beam_dir(i).angle()
		lamps[i].energy = 1.6 * beams
	if player.camera:
		var hover := down > 0.5 and ship_pos.y > pad.y - 700.0
		player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (4.0 if hover else 0.0)
	queue_redraw()

func _draw() -> void:
	if not active or film_time >= 0.0: return
	var k := clampi(roundi(tilt * 8.0), 0, 8)
	var tex: Texture2D = TILT[k]
	var at := ship_pos - global_position
	var flick := 0.8 + 0.2 * sin(clock * 47.0)
	# the spotlights, faint in the driving snow
	for i in 2:
		if beams <= 0.0: break
		var o := at + point(L_LAMPS[i])
		var d := beam_dir(i)
		var n := d.orthogonal()
		var far := 900.0
		Pix.poly(self, PackedVector2Array([o + n * 4.0, o - n * 4.0, o + d * far - n * 150.0, o + d * far + n * 150.0]),
			Color(1.0, 0.97, 0.85, 0.14 * beams))
		Pix.poly(self, PackedVector2Array([o + n * 2.0, o - n * 2.0, o + d * far - n * 60.0, o + d * far + n * 60.0]),
			Color(1.0, 0.98, 0.9, 0.12 * beams))
		Pix.disc(self, o, 8.0, Color(1, 1, 0.9, beams))
	draw_set_transform(at, 0.0, Vector2(SC, SC))
	var reach := (pad.y - ship_pos.y) / SC
	if down > 0.0:
		for port: Vector2 in L_PORTS:
			var nn := point(port) / SC
			var l := minf(reach - nn.y, 80.0) * flick * down
			for s in int(l / 2.0):
				var f := s * 2.0 / l
				var w := roundf(10.0 * (1.0 - f * 0.4))
				draw_rect(Rect2(nn.x - w / 2.0, nn.y + s * 2.0, w, 2.0), Color(THRUST.lerp(Color(0.3, 0.5, 1.0), f), 0.7 * (1.0 - f)))
	if back > 0.0:
		var dir := Vector2(-1, 0).rotated(k * TILT_STEP)
		for i in L_MAINS.size():
			var nn := point(L_MAINS[i]) / SC
			var l := (22.0 + 8.0 * flick) * back * (1.4 if i == 0 else 1.0)
			for s in int(l):
				var f := s / l
				var sz := roundf((7.0 if i == 0 else 5.0) * (1.0 - f * 0.7))
				var q := (nn + dir * s * 1.5).round()
				draw_rect(Rect2(q - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(THRUST.lerp(Color(0.3, 0.5, 1.0), f), 0.85 * (1.0 - f)))
	draw_texture(tex, -tex.get_size() / 2.0)
	if hatch > 0.0:
		var h := point(L_HATCH) / SC
		draw_rect(Rect2(h.x - 10.0, h.y - 1.0, 20.0, 3.0), Color8(16, 18, 26))
		Pix.poly(self, PackedVector2Array([Vector2(h.x - 8.0, h.y + 1.0), Vector2(h.x + 8.0, h.y + 1.0), Vector2(h.x + 18.0, h.y + 60.0), Vector2(h.x - 18.0, h.y + 60.0)]), Color(1.0, 0.86, 0.5, 0.2 * hatch))
	draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- the last shot
func white_out() -> void:
	film = CanvasLayer.new()
	film.layer = 30
	add_child(film)
	sky_draw = Node2D.new()
	sky_draw.draw.connect(draw_sky)
	film.add_child(sky_draw)
	planet = ColorRect.new()
	planet_mat = ShaderMaterial.new()
	planet_mat.shader = SPHERE
	planet_mat.set_shader_parameter("surface", MAP)
	planet_mat.set_shader_parameter("clouds", CLOUD_MAP)
	planet_mat.set_shader_parameter("sun", Vector3(0.35, -0.75, 0.55))
	planet.material = planet_mat
	planet.visible = false
	planet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.add_child(planet)
	front_draw = Node2D.new()
	front_draw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	front_draw.draw.connect(draw_film)
	film.add_child(front_draw)
	cover = ColorRect.new()
	cover.color = Color(1, 1, 1, 0)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.add_child(cover)
	var t := create_tween()
	t.tween_property(cover, "color:a", 1.0, 0.8)
	t.tween_callback(func() -> void: film_time = 0.0)
	t.tween_property(cover, "color:a", 0.0, 1.0)

const ABOVE_END := 7.0
const FADE_AT := 19.0

func run_film() -> void:
	var size := get_viewport().get_visible_rect().size
	if film_time >= ABOVE_END and not planet.visible:
		planet.visible = true
		var c := create_tween()
		cover.color = Color(1, 1, 1, 0.9)
		c.tween_property(cover, "color:a", 0.0, 0.8)
	if planet.visible:
		var u := clampf((film_time - ABOVE_END) / 10.0, 0.0, 1.0)
		var d := size.x * lerpf(2.4, 0.9, 1.0 - pow(1.0 - u, 2.0))
		var p := maxf(2.0, roundf(size.y / 250.0))
		planet.size = Vector2(d, d)
		planet.position = Vector2(size.x * 0.5 - d / 2.0, lerpf(size.y * 0.45, size.y * 0.62, u)).round()
		planet_mat.set_shader_parameter("pixels", roundf(d / p))
		planet_mat.set_shader_parameter("flow", Vector2(-0.9, 0.4))
		planet_mat.set_shader_parameter("spin", film_time * 0.02)
	if film_time > FADE_AT and cover.color.a < 1.0 and cover.color != Color(0, 0, 0, 1):
		cover.color = Color(0, 0, 0, clampf((film_time - FADE_AT) / 2.0, 0.0, 1.0))
		if cover.color.a >= 1.0: departed.emit()
	sky_draw.queue_redraw()
	front_draw.queue_redraw()

func draw_sky() -> void:
	var size := get_viewport().get_visible_rect().size
	var p := maxf(2.0, roundf(size.y / 250.0))
	if film_time < ABOVE_END:
		# above the storm: the sky darkening overhead, stars coming out, the cloud sea dropping away below, the
		# summits poking through it
		var u := film_time / ABOVE_END
		var top := Color(0.2, 0.26, 0.42).lerp(Color(0.02, 0.03, 0.08), u)
		var low := Color(0.55, 0.62, 0.78).lerp(Color(0.12, 0.16, 0.3), u)
		for i in 24:
			var y := size.y * i / 24.0
			sky_draw.draw_rect(Rect2(0, y, size.x, size.y / 24.0 + 1.0), top.lerp(low, float(i) / 23.0))
		for s in stars:
			var a := clampf(u * 1.6 - 0.3, 0.0, 1.0) * s.z
			sky_draw.draw_rect(Rect2(Vector2(s.x * size.x, s.y * size.y * 0.8).snapped(Vector2(p, p)), Vector2(p, p) * (1.0 if s.z > 0.9 else 0.5)), Color(0.9, 0.95, 1.0, a))
		var sink := size.y * (0.55 + 0.6 * u * u)
		if peaks_texture:
			var pk := p * 0.6
			var pw := peaks_texture.get_width() * pk
			for k in 3: sky_draw.draw_texture_rect(peaks_texture, Rect2(Vector2(k * pw - fposmod(film_time * 20.0, pw), sink - peaks_texture.get_height() * pk * 0.7), Vector2(pw, peaks_texture.get_height() * pk)), false, Color(0.7, 0.76, 0.9))
		if cloud_texture:
			var cw := cloud_texture.get_width() * p * 0.8
			for row in 3:
				var y := sink + row * 22.0 * p * 0.5
				for k in 4: sky_draw.draw_texture_rect(cloud_texture, Rect2(Vector2(k * cw - fposmod(film_time * (30.0 + row * 25.0) + row * 300.0, cw), y), Vector2(cw, cloud_texture.get_height() * p * 0.8)), false, Color(0.82, 0.86, 0.95) * (1.0 - row * 0.08))
			sky_draw.draw_rect(Rect2(0, sink + 90.0 * p * 0.5, size.x, size.y), Color(0.72, 0.76, 0.88))
			# lightning flickering in the storm below
			if fmod(film_time, 2.3) < 0.08: Pix.disc(sky_draw, Vector2(size.x * fposmod(film_time * 0.37, 1.0), sink + 60.0), 90.0, Color(0.9, 0.95, 1.0, 0.35))
		return
	sky_draw.draw_rect(Rect2(Vector2.ZERO, size), Color8(8, 10, 22))
	for s in stars:
		var tw := 0.65 + 0.35 * sin(film_time * (1.0 + s.z * 3.0) + s.x * 50.0)
		sky_draw.draw_rect(Rect2(Vector2(s.x * size.x, s.y * size.y).snapped(Vector2(p, p)), Vector2(p, p) * (1.0 if s.z > 0.92 else 0.5)), Color(0.9, 0.95, 1.0, s.z * tw))

func draw_film() -> void:
	var size := get_viewport().get_visible_rect().size
	var p := maxf(2.0, roundf(size.y / 250.0))
	if film_time < ABOVE_END:
		# the ship climbing out of the storm, nose up, engines blazing
		var tex: Texture2D = TILT[8]
		var at := Vector2(size.x * 0.5, size.y * 0.42 + sin(film_time * 2.0) * 4.0)
		var rot := -0.5
		front_draw.draw_set_transform(at, rot, Vector2(p, p) * 0.8)
		var flick := 0.8 + 0.2 * sin(film_time * 47.0)
		for i in L_MAINS.size():
			var nn: Vector2 = (L_MAINS[i] as Vector2).rotated(8 * TILT_STEP) + TILT_C - tex.get_size() / 2.0
			var dir := Vector2(-1, 0).rotated(8 * TILT_STEP)
			var l := (34.0 + 10.0 * flick) * (1.4 if i == 0 else 1.0)
			for s in int(l):
				var f := s / l
				var sz := roundf((8.0 if i == 0 else 6.0) * (1.0 - f * 0.7))
				front_draw.draw_rect(Rect2((nn + dir * s * 1.5).round() - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(THRUST.lerp(Color(0.3, 0.5, 1.0), f), 0.9 * (1.0 - f)))
		front_draw.draw_texture(tex, -tex.get_size() / 2.0)
		front_draw.draw_set_transform(Vector2.ZERO)
		return
	draw_departure(size, p)
	# the words
	var a := clampf((film_time - ABOVE_END - 3.0) / 1.5, 0.0, 1.0)
	if a > 0.0:
		var fs := int(size.y / 13.0)
		for line in [["MISSION COMPLETE", fs, 0.16, Color(0.85, 1.0, 0.95)], ["RARE EARTH SECURED  -  ARCADIA", int(fs * 0.36), 0.16 + 0.075, Color(0.6, 0.9, 0.8)]]:
			var text: String = line[0]
			var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, line[1]).x
			var col: Color = line[3]
			front_draw.draw_string(FONT, Vector2(size.x / 2.0 - w / 2.0, size.y * line[2]), text, HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color(col, a))

## From space: the ship from behind, flying off into the distance. It shrinks toward one point in the dark (where it
## is heading), down to the glow of its engines, which twinkles once like a star and is gone.
const AWAY := 7.5          # seconds to fly out of sight
func draw_departure(size: Vector2, p: float) -> void:
	var t := film_time - ABOVE_END
	var u := clampf(t / AWAY, 0.0, 1.0)
	var k := 0.97 * pow(1.0 - u, 1.5) + 0.03           # how near it still is (1 = right in front of us)
	var from_pt := Vector2(size.x * 0.42, size.y * 0.66)
	var vanish := Vector2(size.x * 0.68, size.y * 0.3)
	var at := (vanish + (from_pt - vanish) * k).snapped(Vector2(p, p))
	var sc := p * 1.2 * k
	var half := BIG_SHIP.get_size() / 2.0
	var heading := (vanish - from_pt).normalized()
	if t < AWAY and BIG_SHIP.get_height() * sc >= 28.0:
		front_draw.draw_set_transform(at, 0.0, Vector2(sc, sc))
		for i in BIG_NOZZLES.size():
			var n: Vector2 = BIG_NOZZLES[i] - half
			Pix.disc(front_draw, n, (4.0 if i >= 2 else 3.0) * 3.0, Color(THRUST, 0.35))
			for s in 14:
				var f := s / 14.0
				var sz := roundf(4.0 * (1.0 - f * 0.7))
				front_draw.draw_rect(Rect2((n - heading * s * 1.5).round() - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(THRUST, 0.85 * (1.0 - f)))
		front_draw.draw_texture(BIG_SHIP, -half)
		front_draw.draw_set_transform(Vector2.ZERO)
	elif t < AWAY:
		# too far to make out: just the engines, a bright point getting fainter
		var dot := maxf(p, roundf(BIG_SHIP.get_height() * sc / 3.0 / p) * p)
		front_draw.draw_rect(Rect2(at - Vector2(dot, dot) / 2.0, Vector2(dot, dot)), Color(THRUST_CORE, 0.5 + 0.5 * (1.0 - u)))
		front_draw.draw_rect(Rect2(at - Vector2(dot, dot) * 1.5, Vector2(dot, dot) * 3.0), Color(THRUST, 0.25 * (1.0 - u)))
	else:
		# one last twinkle where it went, then nothing but stars
		var g := clampf((t - AWAY) / 0.7, 0.0, 1.0)
		if g < 1.0:
			var arm := roundf((2.0 + 6.0 * sin(g * PI)) ) * p
			var col := Color(1, 1, 1, 1.0 - g * g)
			front_draw.draw_rect(Rect2(at - Vector2(arm, p / 2.0), Vector2(arm * 2.0, p)), col)
			front_draw.draw_rect(Rect2(at - Vector2(p / 2.0, arm), Vector2(p, arm * 2.0)), col)
			front_draw.draw_rect(Rect2(at - Vector2(p, p), Vector2(p, p) * 2.0), Color(THRUST_CORE, 1.0 - g))
