class_name RetraniaIntro extends IntroCutscene
## Coming home, built on ARCADIA's opening (same ship, same dive), about 40 seconds:
##   space   - Terra by night, its coasts all lights, the sun just behind its edge; the ship crosses to it and dives;
##   descent - fire, cloud lit up from underneath, and out over Retrania: towers to the horizon;
##   landing - in the level: in low between the towers with the traffic and the bullet trains, down through the port's
##             rings of light into ARRO's cradle; the arms close, the hatch opens, the cadet drops out, and the camera
##             pulls back for the city.
## Coming back later in the same sitting, only the docking. Escape skips it. The ship stays in the cradle.

const EARTH := preload("res://Ship/earth_map.png")
const NIGHT := preload("res://Assets/earth/city/night_lights.png")
const NEON := preload("res://Decor/terra/neon.gdshader")
const SKYLINE := [["far", 0.667, -0.3, 0.05], ["mid", 0.667, 0.0, 0.13], ["near", 1.0, 0.22, 0.42]]        # picture, size, where its top ends up, how fast it slides
const MIST := Color(0.72, 0.82, 1.0)
const FLASH := Color(0.93, 0.74, 0.95)
const FROM := Vector2(-6600, -900)            # where the ship comes in from, seen from the pad
const HOLD := -800.0                          # how high over the pad it stops, before it goes down
const FLIGHT := 6.6

static var seen := false                      # the whole film once; after that, only the docking
var short := false
var port: AeroPort
var city: Node2D
var veil: Node2D
var towers: Array[Dictionary] = []
var cam_at := Vector2.ZERO
var follow := false
var film: Tween                               # what is playing now; skipping stops it
var rings: Tween

func _ready() -> void:
	super()
	planet_mat.shader = preload("res://Decor/terra/night_globe.gdshader")
	planet_mat.set_shader_parameter("surface", EARTH)
	planet_mat.set_shader_parameter("lights", NIGHT)
	planet_mat.set_shader_parameter("clouds", CLOUD_MAP)
	planet_mat.set_shader_parameter("turn", 0.74)
	city = Node2D.new()
	city.visible = false
	add_child(city)
	move_child(city, front.get_index())
	veil = Node2D.new()                         # the clouds, in front of the city
	veil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	veil.modulate = Color(0.52, 0.36, 0.64)
	veil.draw.connect(draw_veil)
	add_child(veil)
	move_child(veil, front.get_index())
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var neon := ShaderMaterial.new()
	neon.shader = NEON
	for l: Array in SKYLINE:
		var row := {"k": l[1], "top": l[2], "speed": l[3], "pics": []}
		for q: Array in [["", null, 1.0], ["_glow", add, 4.0], ["_neon", neon, 1.0]]:
			var s := Sprite2D.new()
			s.texture = load("res://Assets/earth/city/%s%s.png" % [l[0], q[0]])
			s.material = q[1]
			s.centered = false
			s.region_enabled = true
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if q[2] > 1.0 else CanvasItem.TEXTURE_FILTER_NEAREST
			city.add_child(s)
			row.pics.append([s, q[2]])
		towers.append(row)

func start() -> void:
	var station := get_tree().get_first_node_in_group("train_station") as TrainStation
	if TerraLine.arrived("retrania") and station:      # by train, not by ship
		finish(true)
		var home := get_parent().get_node_or_null("Homecoming") as Homecoming
		if home: home.play()
		else: station.arrive(true)
		return
	short = seen
	seen = true
	if short: lines = []
	super()
	if player == null: return
	port = get_tree().get_first_node_in_group("aero_port") as AeroPort
	drop_x = port.global_position.x + AeroPort.DOCK.x + ship_point(L_HATCH).x * WORLD_SCALE
	ground_y = 0.0
	player.global_position = Vector2(drop_x, -2.0)
	port.docked = false
	port.grip = 0.0
	if short: time = DESCENT_END

func _process(delta: float) -> void:
	super(delta)
	if done: return
	if cover.color.a > 0.0 and cover.color.r > 0.5: cover.color = Color(FLASH, cover.color.a)
	var into := time - SPACE_END
	city.visible = into > CLOUD_AT and time < DESCENT_END
	veil.visible = time >= SPACE_END and time < DESCENT_END
	veil.queue_redraw()
	if city.visible: place_city(into - BREAK)

# ---------------------------------------------------------------- space
func globe() -> Vector3:                      # the planet's middle on screen, and how wide it is
	var k := clampf((time - DIVE_AT) / (SPACE_END - DIVE_AT), 0.0, 1.0)
	return Vector3(size.x * lerpf(0.68, 0.56, k * k), size.y * lerpf(0.54, 0.58, k * k), size.y * (1.06 + 0.012 * time) * (1.0 + 2.6 * k * k * k))

func place_planet() -> void:
	var g := globe()
	var n := roundf(g.z / px())
	var room := 1.0 + 6.0 / n
	planet.size = Vector2(g.z, g.z) * room
	planet.position = (Vector2(g.x, g.y) - planet.size / 2.0).round()
	planet_mat.set_shader_parameter("pixels", n)
	planet_mat.set_shader_parameter("room", room)
	planet_mat.set_shader_parameter("flow", Vector2(-0.98, 0.2))
	planet_mat.set_shader_parameter("sun", Vector3(0.78, -0.6, -0.22))

func space_ship() -> Dictionary:
	var p := px()
	var g := globe()
	var pos := Vector2(size.x * 0.22, size.y * 0.72) + SHIP_HEADING * p * 2.0 * time
	pos.y += roundf(sin(time * 1.1) * 1.5) * p
	var sc := p * 0.8
	var come := pow(1.0 - clampf((time - 0.4) / 3.4, 0.0, 1.0), 3.0)
	pos -= (SHIP_HEADING * size.x * 0.55 + Vector2(0, -size.y * 0.2)) * come
	sc *= 1.0 + 1.6 * come
	var flare := come
	var heat := 0.0
	if time > DIVE_AT:
		var k := clampf((time - DIVE_AT) / (SPACE_END - DIVE_AT), 0.0, 1.0)
		flare = clampf(k * 3.0, 0.0, 1.0)
		pos = pos.lerp(Vector2(g.x, g.y - g.z * 0.1), smoothstep(0.0, 1.0, k))
		sc *= lerpf(1.0, 0.1, pow(k, 1.2))
		heat = clampf((k - 0.65) / 0.25, 0.0, 1.0)
	return {"pos": pos, "scale": sc, "flare": flare, "heat": heat}

func draw_space(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), SPACE)
	var p := px()
	canvas.draw_texture_rect(NEBULA, Rect2(Vector2(-size.x * 0.1 - time * 3.0, -size.y * 0.35), NEBULA.get_size() * size.x / NEBULA.get_width() * 1.3), false, Color(1.0, 0.8, 1.15))
	for s in stars:
		var at := Vector2(fposmod(s.x - time * 0.003 * s.z, 1.0) * size.x, s.y * size.y)
		var k := p * (1.0 if s.z > 0.92 else 0.5)
		canvas.draw_rect(Rect2((at / p).floor() * p, Vector2(k, k)), Color(0.9, 0.95, 1.0, s.z * (0.65 + 0.35 * sin(time * (1.0 + s.z * 3.0) + s.x * 50.0))))
	draw_sunrise(canvas)
	canvas.draw_texture_rect(MOONS[0], Rect2((Vector2(size.x * 0.1, size.y * 0.12) / p).floor() * p, MOONS[0].get_size() * p), false)

## The sun, just coming round the planet's edge.
func draw_sunrise(canvas: CanvasItem) -> void:
	var p := px()
	var g := globe()
	var c := Vector2(g.x, g.y) + Vector2(0.792, -0.61) * g.z * (0.492 + 0.0028 * time)
	for i in 7: Pix.disc(canvas, c, (32.0 - i * 3.8) * p + sin(time * 1.3 + i) * p, Color(1.0, 0.8, 0.6, 0.055), p)
	for i in 70:
		for side: float in [-1.0, 1.0]: canvas.draw_rect(Rect2(((c + Vector2(side * i * p * 2.0, 0)) / p).floor() * p, Vector2(p * 2.0, p)), Color(1.0, 0.9, 0.78, 0.5 * pow(1.0 - i / 70.0, 2.0)))
	Pix.disc(canvas, c, 6.0 * p, Color(1.0, 0.9, 0.66), p)
	Pix.disc(canvas, c, 4.0 * p, Color(1, 1, 1), p)

func draw_title() -> void:
	var a := clampf((time - 3.0) / 0.7, 0.0, 1.0) * clampf((8.4 - time) / 0.7, 0.0, 1.0)
	if a <= 0.0: return
	var mid := Vector2(size.x * 0.24, size.y * 0.36)
	var half := roundf((FONT.get_string_size("RETRANIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x * 0.5 + 30.0) * (1.0 - pow(1.0 - clampf((time - 3.0) / 0.9, 0.0, 1.0), 3.0)))
	for line: Array in [["RETRANIA", 60, 0.0, Color(1.0, 0.94, 0.98)], ["CHINA, TERRA", 20, 36.0, Color(1.0, 0.5, 0.75)]]:
		var x: float = mid.x - FONT.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1]).x / 2.0
		front.draw_string(FONT, Vector2(x + 2.0, mid.y + line[2] + 2.0).round(), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color(0, 0, 0.05, 0.6 * a))
		front.draw_string(FONT, Vector2(x, mid.y + line[2]).round(), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color(line[3], a))
	for y: float in [-56.0, 12.0]: front.draw_rect(Rect2(mid.x - half, roundf(mid.y + y), half * 2.0, 2), Color(0.45, 0.9, 1.0, 0.8 * a))

# ---------------------------------------------------------------- descent: through the cloud, out over the city
func sky_colors() -> Array:
	var into := time - SPACE_END
	var k := clampf(into / CLOUD_AT, 0.0, 1.0)
	if into > BREAK: return [Color(0.05, 0.035, 0.14), Color(0.56, 0.22, 0.5)]
	return [SPACE.lerp(Color(0.05, 0.05, 0.16), k), Color(0.86, 0.36, 0.22).lerp(Color(0.34, 0.18, 0.42), smoothstep(0.2, 1.0, k))]

func place_city(t: float) -> void:
	city.position = shake
	var u := 1.0 - pow(1.0 - clampf(t / (DESCENT_END - SPACE_END - BREAK - 0.7), 0.0, 1.0), 2.4)
	for i in towers.size():
		var row := towers[i]
		var k: float = maxf(roundf(px() * row.k), 1.0)
		var y := floorf(size.y * lerpf(row.top + 0.4 + i * 0.16, row.top, u) / px()) * px()
		var slide := floorf((400.0 * i + maxf(t + 1.0, 0.0) * scroll() * row.speed) / k)
		for q: Array in row.pics:
			var s: Sprite2D = q[0]
			var w := (size.x + 120.0) / k
			s.position = Vector2(-60, y)
			s.scale = Vector2(k, k) * q[1]
			s.region_rect = Rect2(slide / q[1], 0, w / q[1], s.texture.get_height())

## Nothing but sky behind the city: the clouds go on the veil, in front of it.
func draw_land(_canvas: CanvasItem, _t: float) -> void: pass
func draw_deck(canvas: CanvasItem) -> void:
	if canvas != back: super(canvas)

func draw_puff(canvas: CanvasItem, c: Dictionary) -> void:
	if canvas == back: return
	var p := px()
	var tex: Texture2D = c.tex
	var at := lane(c.at, c.off, c.depth)
	var s: Vector2 = tex.get_size() * p * c.k
	canvas.draw_texture_rect(tex, Rect2(((at - s / 2.0) / p).floor() * p, s), false, Color(1, 1, 1, 0.95) if canvas == veil else Color(0.46, 0.3, 0.58, 0.95))

func draw_veil() -> void:
	var into := time - SPACE_END
	if into < 0.0 or time >= DESCENT_END: return
	veil.position = shake
	if into > BREAK: draw_streams(veil, into - BREAK)
	for c in clouds:
		if c.depth < 1.2: draw_puff(veil, c)
	draw_deck(veil)

## The sky roads from above: threads of white lamps one way and red ones the other, winding off between the towers.
func draw_streams(canvas: CanvasItem, t: float) -> void:
	var p := px()
	var u := 1.0 - pow(1.0 - clampf(t / 4.0, 0.0, 1.0), 2.4)
	for r in 4:
		var y := size.y * (lerpf(1.15, 0.6, u) + r * 0.085)
		var big := 1.0 + r * 0.5
		for i in 46:
			var x := fposmod(i * 97.0 * big + (t * 170.0 if r % 2 == 0 else -t * 420.0) * big, size.x * 1.4) - size.x * 0.2
			var c := Color(2.0, 2.6, 1.5) if r % 2 == 0 else Color(2.0, 0.6, 0.5)
			var at := (Vector2(x, y + sin(x * 0.004 + r) * 14.0) / p).floor() * p
			canvas.draw_rect(Rect2(at, Vector2(p * roundf(big), p)), c)
			canvas.draw_rect(Rect2(at - Vector2(p * 4.0 * big if r % 2 == 0 else 0.0, 0), Vector2(p * 5.0 * big, p)), Color(c, 0.28))

# ---------------------------------------------------------------- landing: through the city and into the cradle
func landing(delta: float) -> void:
	var into := time - DESCENT_END
	planet.visible = false
	cover.color = Color(FLASH if not short else Color.BLACK, clampf(1.0 - into / 0.5, 0.0, 1.0))
	if not landing_started: begin()
	var near := clampf(1.0 - (ground_y - ship_pos.y - 158.0) / 700.0, 0.0, 1.0) * thrust_down
	quake = maxf(quake - delta * 9.0, near * 3.0)
	dust_timer -= delta
	if near > 0.08 and dust_timer <= 0.0:
		dust_timer = 0.07
		blow_dirt(near)
	if dropped and not landed:
		fall_v += 1800.0 * delta
		player.global_position.y = minf(player.global_position.y + fall_v * delta, ground_y - 2.0)
		if player.global_position.y >= ground_y - 2.0: land_cadet()
	if follow: cam_at = Vector2(ship_pos.x + look.x, look.y)
	var cam := player.camera as Camera2D
	if cam:
		cam.zoom = Vector2(cam_zoom, cam_zoom)
		cam.offset = (cam_at - cam.global_position + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * quake / cam_zoom).round()
	if world_ship: world_ship.queue_redraw()

func begin() -> void:
	landing_started = true
	world_ship = Node2D.new()
	world_ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_ship.z_index = -5                     # in the cradle: in front of the port, behind its near arms
	world_ship.z_as_relative = false
	world_ship.draw.connect(draw_world_ship)
	player.get_parent().add_child(world_ship)
	var cam := player.camera as Camera2D
	if cam:
		saved_smoothing = cam.position_smoothing_enabled
		cam.position_smoothing_enabled = false
	ship_scale = WORLD_SCALE
	var pad := port.global_position
	var dock := pad + AeroPort.DOCK
	rings = create_tween()
	rings.tween_property(port, "calling", 1.0, 0.8)
	var t := create_tween()
	film = t
	if not short:                               # in low over the city, with the traffic
		ship_pos = pad + FROM
		thrust_back = 0.9
		thrust_down = 0.25
		cam_zoom = 0.5
		look = Vector2(420, -540)
		follow = true
		t.tween_property(self, "ship_pos", Vector2(pad.x, HOLD), FLIGHT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(self, "thrust_back", 0.0, 2.6).set_delay(FLIGHT - 3.2)
		t.parallel().tween_property(self, "thrust_down", 1.0, 2.6).set_delay(FLIGHT - 3.2)
		t.parallel().tween_property(self, "look", Vector2(60, -540), 3.0).set_delay(FLIGHT - 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		ship_pos = Vector2(pad.x, -1050)
		thrust_down = 1.0
		cam_zoom = 0.55
		cam_at = Vector2(pad.x + 60.0, -480)
	t.tween_callback(func() -> void: follow = false)
	# down through the rings
	t.tween_property(self, "ship_pos", dock, 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(self, "cam_zoom", 0.8, 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(self, "cam_at", Vector2(pad.x + 60.0, -280), 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# the arms come up round it, and hold
	t.tween_callback(func() -> void: Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -8.0))
	t.tween_property(port, "grip", 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(docked)
	t.tween_property(self, "thrust_down", 0.0, 0.5)
	t.parallel().tween_property(port, "calling", 0.0, 1.0)
	t.parallel().tween_property(self, "cam_zoom", 1.25, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(self, "cam_at", Vector2(drop_x, -130), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(port, "hatch", 1.0, 0.45).set_delay(0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.2)
	t.tween_callback(drop_cadet)

## Home: from here on the ship is the port's.
func docked() -> void:
	quake = 9.0
	world_ship.visible = false
	port.docked = true
	for x: float in [-200.0, 150.0]:             # the arms let off steam
		for side: float in [-1.0, 1.0]: Puff.burst(world_ship.get_parent(), port.global_position + Vector2(x, -100), Vector2(6, 6), 14, MIST, 1.0, Vector2(80, 260), 16.0, -30.0, Vector2(8, 18), 0.3, Vector2(side, -0.3), 5)

## Rain and mist off the pad, blown out flat both ways.
func blow_dirt(near: float) -> void:
	for p: Vector2 in L_PORTS:
		var at := Vector2(ship_pos.x + ship_point(p).x * ship_scale, ground_y - 6.0)
		for side: float in [-1.0, 1.0]:
			Puff.burst(world_ship.get_parent(), at, Vector2(16, 3), maxi(int(9 * near), 1), MIST, 1.5, Vector2(260, 640) * near, 10.0, -20.0, Vector2(10, 26), 0.2 * near, Vector2(side, -0.12), 5)
			Puff.burst(world_ship.get_parent(), at, Vector2(12, 3), maxi(int(5 * near), 1), Color(0.6, 0.85, 1.0), 0.7, Vector2(300, 700) * near, 20.0, 1100.0, Vector2(4, 6), 0.8, Vector2(side, -0.6), 5)

func drop_cadet() -> void:
	if done: return
	super()
	player.global_position = Vector2(drop_x, port.global_position.y + AeroPort.DOCK.y + 44.0)

## The cadet stands on Terra again. The camera lifts off them, back and up, until the whole city is in it.
func lift_off() -> void:
	if done: return
	lift_started = true
	create_tween().tween_property(port, "hatch", 0.0, 0.5)
	var t := create_tween()
	film = t
	if not short:
		t.tween_property(self, "cam_zoom", 0.42, 3.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.parallel().tween_property(self, "cam_at", Vector2(port.global_position.x + 1150.0, -610), 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_interval(1.1)
	t.tween_callback(func() -> void: finish(false))

func finish(skipped: bool) -> void:
	seen = true
	if skipped:
		for t: Tween in [film, rings]:
			if t: t.kill()
	if port == null: port = get_tree().get_first_node_in_group("aero_port") as AeroPort
	if port and not done:
		port.docked = true
		port.grip = 1.0
		port.calling = 0.0
		port.hatch = 0.0
	super(skipped)
