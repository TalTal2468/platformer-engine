class_name IntroCutscene extends CanvasLayer
## The planet's opening, about 31 seconds, over the three mission briefing lines:
##   space   - the cadet's little ship high above Arcadia, the planet turning below; it noses down and dives in,
##             glowing hot;
##   descent - down through the sky, clouds rushing up past, the cadet in the cockpit;
##   landing - in the level: the ship comes down over the forest on its thrusters, the trees and grass thrashing in
##             the blast; the hatch opens and the cadet (the player) drops out and lands; the ship lifts off and
##             flies away into the sky, smaller and smaller, until it is just a star.
## Escape skips it.

@export var lines: Array[VoiceLine] = []
@export var play_on_start := true
## Where the ship comes down and the cadet lands (world x); the cadet stands there at the end.
@export var drop_x := 272.0

const SHIP := preload("res://Assets/Planet1/ship.png")
const BIG_SHIP := preload("res://Assets/Planet1/ship_top.png")
## The engine nozzles in the big ship picture: the two wing pods, then the two main engines.
const BIG_NOZZLES := [Vector2(59, 118), Vector2(3, 60), Vector2(29, 98), Vector2(19, 87)]
const SHIP_HEADING := Vector2(0.884, -0.468)      # the way the big ship points on screen (up and to the right)
const EXHAUST := Vector2(-0.884, 0.468)
const DIVE_AT := 8.6
const MOONS := [preload("res://Cutscenes/planet_moon.png"), preload("res://Cutscenes/planet_red.png")]
const SPHERE := preload("res://Decor/planet1/planet_sphere.gdshader")
const MAP := preload("res://Assets/Planet1/arcadia_map.png")
const CLOUD_MAP := preload("res://Assets/Planet1/arcadia_clouds.png")
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const SPACE := Color8(8, 10, 22)
const THRUST := Color(0.55, 0.88, 1.0)
const THRUST_CORE := Color(0.92, 1.0, 1.0)
const HEAT := Color(1.0, 0.62, 0.3)
const SKY_HIGH := Color(0.1, 0.18, 0.36)
const SKY_TOP := Color(0.33, 0.66, 0.76)
const SKY_LOW := Color(0.8, 0.91, 0.86)
const LINE_AT := 0.8
const SPACE_END := 11.5
const DESCENT_END := 18.5
const LAND_END := 31.0
const HATCH := Vector2(2, 8)          # the hatch, from the ship's centre (art pixels)
const PODS := [Vector2(-13, 14), Vector2(19, 14)]
const ENGINE := Vector2(-42, -1)

var time := -1.0
var size := Vector2.ZERO
var back: Node2D
var planet: ColorRect
var planet_mat: ShaderMaterial
var front: Node2D
var cover: ColorRect                  # black or white over everything, for fades and the flash
var skip_hint: Label
var stars: Array[Vector3] = []
var clouds: Array[Dictionary] = []    # descent: {tex, x, y, z, w}, in the world ahead of the camera
var peaks: Array[Dictionary] = []     # descent: {tex, x, z, h}
var dots: Array[Vector3] = []         # descent: clumps of forest on the ground (x, z, shade)
var peak_tex: Array[Texture2D] = []
## The high peaks of the descent: the same mountains the cadet climbs at the end.
const ALPS := [preload("res://Assets/Planet1/intro_peak_0.png"), preload("res://Assets/Planet1/intro_peak_1.png"), preload("res://Assets/Planet1/intro_peak_2.png")]
const GIANTS := preload("res://Assets/Planet1/peak_giant.png")
const FOOT := Color8(92, 100, 126)
var spans := {}                       # each peak picture: where its mountain meets the bottom edge (0..1 across)
var cam_z := 0.0
var altitude := 1400.0
var shake := Vector2.ZERO
var cloud_tex: Array[ImageTexture] = []
var player: Player
var cadet: Texture2D                  # the cadet as the player is drawn (for the cockpit)
var world_ship: Node2D
var ship_pos := Vector2.ZERO          # world ship, landing shot
var ship_scale := 2.5
var ship_rot := 0.0
var thrust_down := 0.0
var thrust_back := 0.0
var hatch_open := 0.0
var glint := 0.0
var dropped := false
var landed := false
var fall_v := 0.0
var ground_y := 0.0
var dust_timer := 0.0
var done := false
var landing_started := false
var lift_started := false
var engine_snd: AudioStreamPlayer     # the ship's engines, following their thrust
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	layer = 8                          # under the subtitles (10)
	rng.seed = 11
	back = Node2D.new()
	back.draw.connect(draw_back)
	add_child(back)
	planet = ColorRect.new()
	planet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	planet_mat = ShaderMaterial.new()
	planet_mat.shader = SPHERE
	planet_mat.set_shader_parameter("surface", MAP)
	planet_mat.set_shader_parameter("clouds", CLOUD_MAP)
	planet.material = planet_mat
	add_child(planet)
	front = Node2D.new()
	front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	front.draw.connect(draw_front)
	add_child(front)
	cover = ColorRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.color = Color.BLACK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	skip_hint = Label.new()
	skip_hint.text = "ESC - SKIP"
	skip_hint.add_theme_font_override("font", FONT)
	skip_hint.add_theme_font_size_override("font_size", 14)
	skip_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	skip_hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_hint.position = Vector2(-120, 14)
	add_child(skip_hint)
	for i in 220: stars.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.3, 1.0)))
	for i in 5: cloud_tex.append(make_cloud(i))
	for t in ALPS:
		peak_tex.append(t)
		var img: Image = t.get_image()
		var y := img.get_height() - 1
		var l := 0
		while l < img.get_width() - 1 and img.get_pixel(l, y).a < 0.5: l += 1
		var r := img.get_width() - 1
		while r > l and img.get_pixel(r, y).a < 0.5: r -= 1
		spans[t] = Vector2(float(l) / img.get_width(), float(r + 1) / img.get_width())
	visible = false
	set_process(false)
	if play_on_start: start.call_deferred()

func start() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	time = 0.0
	visible = true
	set_process(true)
	player.can_move = false
	player.player_visuals.visible = false
	Letterbox.set_on(self, true)
	engine_snd = Sfx.engine(self)
	var rain := get_node_or_null("../../Decor/Rain")
	if rain and rain.get("target") == 0.0: rain.set("timer", maxf(float(rain.get("timer")), 50.0))   # no shower during the intro
	var terrain := get_tree().get_first_node_in_group("smooth_terrain") as SmoothTerrain
	if terrain == null: terrain = get_node_or_null("../../Terrain") as SmoothTerrain
	ground_y = terrain.height_at(drop_x - terrain.global_position.x) + terrain.global_position.y if terrain else player.global_position.y
	player.global_position = Vector2(drop_x, ground_y - 2.0)
	player.velocity = Vector2.ZERO
	cadet = player.anim.sprite_frames.get_frame_texture("idle", 0)
	var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
	get_tree().create_timer(LINE_AT, false).timeout.connect(func() -> void:
		if narrator and not done:
			for l in lines: narrator.say(l))

func _unhandled_input(event: InputEvent) -> void:
	if time >= 0.0 and not done and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish(true)

func _process(delta: float) -> void:
	if done: return
	time += delta
	# the engines: burning in space, roaring down through the air, then as hard as the thrusters push
	Sfx.engine_to(engine_snd, 0.7 if time < SPACE_END else (0.95 if time < DESCENT_END else maxf(thrust_down, thrust_back)), delta)
	size = get_viewport().get_visible_rect().size
	planet_mat.set_shader_parameter("spin", time * 0.03)
	if time < SPACE_END:
		cover.color = Color(0, 0, 0, clampf(1.0 - time, 0.0, 1.0))
		if time > SPACE_END - 0.7: cover.color = Color(1, 1, 1, (time - (SPACE_END - 0.7)) / 0.7)
		place_planet()
	elif time < DESCENT_END:
		planet.visible = false
		var into := time - SPACE_END
		var white := clampf(1.0 - into / 0.35, 0.0, 1.0)
		if into > CLOUD_AT and into < BREAK: white = maxf(white, 0.5 * sin((into - CLOUD_AT) / (BREAK - CLOUD_AT) * PI))   # inside the cloud
		if time > DESCENT_END - 0.5: white = (time - (DESCENT_END - 0.5)) / 0.5
		cover.color = Color(1, 1, 1, white)
		descend(delta)
	else:
		landing(delta)
	back.queue_redraw()
	front.queue_redraw()

# ---------------------------------------------------------------- space
## The art pixel size on screen: the ship and the planet are drawn with the same chunky pixels.
func px() -> float:
	return maxf(2.0, roundf(size.y / 250.0))

## The planet seen from above and behind the ship: a huge curve of it fills the bottom of the screen, its horizon
## high up, the surface sliding away under the ship towards the bottom left.
func place_planet() -> void:
	var d := size.x * 2.6
	planet.size = Vector2(d, d)
	planet.position = Vector2(size.x * 0.62 - d / 2.0, size.y * 0.3).round()
	planet_mat.set_shader_parameter("pixels", roundf(d / px()))
	planet_mat.set_shader_parameter("flow", -SHIP_HEADING)
	planet_mat.set_shader_parameter("sun", Vector3(0.35, -0.75, 0.55))

## Where the ship is in the space shot, its size and how hard its engines burn: hanging over the planet, bobbing,
## edging forward, then at the end it opens up and dives off towards the horizon, shrinking into the atmosphere.
func space_ship() -> Dictionary:
	var p := px()
	var pos := Vector2(size.x * 0.47, size.y * 0.6) + SHIP_HEADING * p * 1.2 * time
	pos.y += roundf(sin(time * 1.1) * 1.5) * p
	var sc := p
	var flare := 0.0
	var heat := 0.0
	if time > DIVE_AT:
		var k := clampf((time - DIVE_AT) / (SPACE_END - DIVE_AT), 0.0, 1.0)
		flare = clampf(k * 3.0, 0.0, 1.0)
		pos += (SHIP_HEADING * size.x * 0.42 + Vector2(0, size.y * 0.06)) * k * k
		sc = p * lerpf(1.0, 0.12, pow(k, 1.4))
		heat = clampf((k - 0.6) / 0.25, 0.0, 1.0)
	return {"pos": pos, "scale": sc, "flare": flare, "heat": heat}

## The big ship as the space shot sees it, from above and behind: engines burning towards the camera.
func draw_big_ship(canvas: CanvasItem, pos: Vector2, sc: float, flare: float, heat: float) -> void:
	var half := BIG_SHIP.get_size() / 2.0
	canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))
	var t := time
	canvas.draw_texture(BIG_SHIP, -half)
	for i in BIG_NOZZLES.size():
		var n: Vector2 = BIG_NOZZLES[i] - half
		var main := i >= 2
		var r := (4.0 if main else 3.0)
		var length := (9.0 + 3.0 * sin(t * 31.0 + i * 1.7)) * (1.0 + flare * 2.2) * (1.3 if main else 1.0)
		canvas.draw_circle(n, r * 2.6, Color(THRUST, 0.22 + 0.12 * flare))            # the glow round it
		var steps := int(length)
		for k in steps:
			var f := float(k) / maxf(1.0, steps)
			var q := (n + EXHAUST * k).round()
			var s := roundf(r * (1.0 - f * 0.7))
			canvas.draw_rect(Rect2(q - Vector2(s, s) / 2.0, Vector2(s, s)), Color(THRUST.lerp(Color(0.3, 0.5, 1.0), f), 0.85 * (1.0 - f)))
			if f < 0.45: canvas.draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(THRUST_CORE, 1.0 - f * 2.0))
	if heat > 0.0:                                   # hitting the atmosphere: a hot glow round the nose
		var nose := Vector2(half.x - 12.0, -half.y + 14.0)
		for i in 4: canvas.draw_circle(nose - SHIP_HEADING * i * 8.0, 26.0 + i * 10.0, Color(HEAT.lerp(Color.WHITE, 0.3 - i * 0.07), 0.3 * heat / (i + 1)))
	canvas.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- descent
func make_cloud(i: int) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 40 + i
	var w := r.randi_range(70, 120)
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var blobs := []
	for k in r.randi_range(5, 8):
		blobs.append(Vector3(r.randf_range(12, w - 12), r.randf_range(16, 28), r.randf_range(8, 15)))
	for y in h:
		for x in w:
			var best := 0.0
			for b: Vector3 in blobs:
				var dd := Vector2(x - b.x, (y - b.y) * 1.2).length()
				best = maxf(best, 1.0 - dd / b.z)
			if best <= 0.0 or y > 32: continue
			var c := Color(0.97, 0.99, 1.0)
			if y > 25: c = Color(0.8, 0.88, 0.9)
			elif best < 0.25 and y > 18: c = Color(0.88, 0.94, 0.96)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------- drawing (space and descent)
func draw_back() -> void:
	if time < 0.0 or time >= DESCENT_END: return
	if time < SPACE_END:
		draw_space(back)
		return
	draw_descent_back(back)

func draw_cloud(canvas: CanvasItem, c: Dictionary) -> void:
	var tex: Texture2D = c.tex
	var s: float = c.scale
	var p: Vector2 = c.pos * size
	canvas.draw_texture_rect(tex, Rect2(p.round(), tex.get_size() * s), false, Color(1, 1, 1, 0.95 if c.near else 0.8))

func draw_front() -> void:
	if time < 0.0 or time >= DESCENT_END: return
	if time < SPACE_END:
		draw_motes(front)
		var sh := space_ship()
		draw_big_ship(front, sh.pos, sh.scale, sh.flare, sh.heat)
		# the planet's name
		var a := clampf((time - 2.0) / 1.0, 0.0, 1.0) * clampf((7.5 - time) / 1.0, 0.0, 1.0)
		if a > 0.0:
			var fs := int(size.y / 12.0)
			var text := "ARCADIA"
			var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			front.draw_string(FONT, Vector2(size.x / 2.0 - w / 2.0, size.y * 0.16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.85, 1.0, 0.95, a))
			var sub := "THE FOREST PLANET"
			var fs2 := int(fs * 0.35)
			var w2 := FONT.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
			front.draw_string(FONT, Vector2(size.x / 2.0 - w2 / 2.0, size.y * 0.16 + fs * 0.6), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(0.6, 0.9, 0.8, a * 0.8))
		return
	draw_descent_front(front)

## The ship, with the cadet in its cockpit, its thrusters (down: the pods under it; back: the main engine) and the
## glow of re-entry over its nose. Used in all three shots.
func draw_ship(canvas: CanvasItem, pos: Vector2, sc: float, rot: float, down: float, back_thrust: float, heat: float, hatch := 0.0) -> void:
	canvas.draw_set_transform(pos.round(), rot, Vector2(sc, sc))
	var half := SHIP.get_size() / 2.0
	var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.06)
	if down > 0.0:                                   # thruster plumes, under the hull
		for pod: Vector2 in PODS:
			var l := (10.0 + 8.0 * flick) * down
			canvas.draw_rect(Rect2(pod.x - 4.0, pod.y + 2.0, 8.0, l), Color(THRUST, 0.45 * down))
			canvas.draw_rect(Rect2(pod.x - 2.0, pod.y + 2.0, 4.0, l * 0.7), Color(THRUST_CORE, 0.9 * down))
	if back_thrust > 0.0:
		var l2 := (14.0 + 10.0 * flick) * back_thrust
		canvas.draw_rect(Rect2(ENGINE.x - l2, ENGINE.y - 3.0, l2, 6.0), Color(THRUST, 0.5 * back_thrust))
		canvas.draw_rect(Rect2(ENGINE.x - l2 * 0.7, ENGINE.y - 1.0, l2 * 0.7, 2.0), Color(THRUST_CORE, 0.95 * back_thrust))
	canvas.draw_texture(SHIP, -half)
	if cadet:                                       # the cadet at the controls, the top of them showing in the canopy
		var cs := cadet.get_size()
		var k := 9.0 / cs.y
		var src := Rect2(Vector2(0, 0), Vector2(cs.x, cs.y * 0.55))
		var dst := Rect2(Vector2(23.0 - cs.x * k / 2.0, -half.y + 4.0), Vector2(cs.x * k, cs.y * 0.55 * k))
		canvas.draw_texture_rect_region(cadet, dst, src)
		canvas.draw_rect(Rect2(Vector2(22.0, -half.y + 4.0), Vector2(5.0, 1.0)), Color(0.5, 0.85, 0.92, 0.6))   # glare on the glass
	if hatch > 0.0:                                 # the hatch open: a dark hole in the belly
		canvas.draw_rect(Rect2(HATCH.x - 6.0, HATCH.y - 1.0 - 2.0 * hatch, 12.0, 2.0 * hatch + 1.0), Color8(20, 22, 30))
	if heat > 0.0:                                  # re-entry: a hot glow wrapped round the nose, streaming back
		for i in 4:
			var r := 12.0 + i * 5.0
			canvas.draw_circle(Vector2(half.x - 4.0 + i * 2.0, 6.0 + i * 2.0), r, Color(HEAT.lerp(Color.WHITE, 0.4 - i * 0.1), 0.35 * heat / (i + 1)))
		for i in 6:
			var y := rng.randf_range(-6.0, 14.0)
			canvas.draw_rect(Rect2(-half.x - rng.randf_range(10.0, 50.0), y, rng.randf_range(10.0, 40.0), 1.0), Color(HEAT, 0.5 * heat))
	canvas.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- landing (in the level)
## The camera pulls right back for the big ship: it sweeps in over the forest braking on its belly thrusters, the
## blast thrashing the trees and grass and throwing dirt, dust and leaves out along the ground; it hangs there
## rumbling, the hatch in its middle swings open and the cadet drops out and lands. The hatch shuts, the ship climbs,
## tilts up, lights its main engine and flies off up into the sky, smaller and smaller behind the mountains, until it
## is a star that twinkles once and is gone.
## The ship side on, from level (0) to nose up (8), a little more each picture, all on the same canvas.
const TILT := [preload("res://Assets/Planet1/ship_tilt_0.png"), preload("res://Assets/Planet1/ship_tilt_1.png"), preload("res://Assets/Planet1/ship_tilt_2.png"),
	preload("res://Assets/Planet1/ship_tilt_3.png"), preload("res://Assets/Planet1/ship_tilt_4.png"), preload("res://Assets/Planet1/ship_tilt_5.png"),
	preload("res://Assets/Planet1/ship_tilt_6.png"), preload("res://Assets/Planet1/ship_tilt_7.png"), preload("res://Assets/Planet1/ship_tilt_8.png")]
const TILT_C := Vector2(110, 46)          # the ship's own centre in those pictures
const TILT_STEP := -0.04                  # radians between pictures
# points on the ship, in its own art pixels (x to the nose, y down)
const L_PORTS := [Vector2(-57, 25), Vector2(41, 16)]
const L_HATCH := Vector2(14, 12)
const L_MAINS := [Vector2(-95, -1), Vector2(-87, 14), Vector2(-78, -20)]
const WORLD_SCALE := 3.0
const HOVER := 250.0                     # the ship's middle above the ground, hovering
const DIRT := Color8(104, 74, 50)
const DUST := Color8(182, 168, 134)
const LEAF := Color8(52, 140, 96)

var climbing := false
var tilt := 0.0                           # 0 level .. 1 nose up

func tilt_frame() -> int:
	return clampi(roundi(tilt * 8.0), 0, 8)

## A point on the ship (its own art pixels) to where it is from the middle of the picture, at the current tilt.
func ship_point(local: Vector2) -> Vector2:
	return local.rotated(tilt_frame() * TILT_STEP) + TILT_C - TILT[0].get_size() / 2.0
var cam_zoom := 0.5
var look := Vector2(0, -260)              # extra height the camera looks up, over the ground at 70% of the screen
var quake := 0.0
var saved_smoothing := false

func hatch_world() -> Vector2:
	return ship_pos + ship_point(L_HATCH) * ship_scale

func landing(delta: float) -> void:
	var into := time - DESCENT_END
	planet.visible = false
	cover.color = Color(1, 1, 1, clampf(1.0 - into / 0.5, 0.0, 1.0))
	if not landing_started:
		landing_started = true
		world_ship = Node2D.new()
		world_ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		world_ship.z_index = 4
		world_ship.z_as_relative = false
		world_ship.draw.connect(draw_world_ship)
		player.get_parent().add_child(world_ship)
		var ship_cam := player.camera as Camera2D
		if ship_cam:
			saved_smoothing = ship_cam.position_smoothing_enabled
			ship_cam.position_smoothing_enabled = false
		SwayTree.blast_reach = 1100.0
		ship_scale = WORLD_SCALE
		var hover := Vector2(drop_x - ship_point(L_HATCH).x * ship_scale, ground_y - HOVER)
		ship_pos = hover + Vector2(-1700, -1150)
		thrust_down = 1.0
		var t := create_tween()
		t.tween_property(self, "ship_pos", hover, 3.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(self, "cam_zoom", 0.62, 3.6).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(self, "look", Vector2.ZERO, 3.6).set_trans(Tween.TRANS_SINE)
		t.tween_interval(0.7)
		t.tween_property(self, "hatch_open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.25)
		t.tween_callback(drop_cadet)
	# the blast: strongest when the ship is low, hitting the ground under it
	var height := ground_y - ship_pos.y
	var near := clampf(1.0 - (height - HOVER) / 800.0, 0.0, 1.0) * thrust_down
	SwayTree.blast_at = Vector2(ship_pos.x, ground_y)
	SwayTree.blast_power = near
	quake = maxf(quake - delta * 8.0, near * 4.0)
	dust_timer -= delta
	if near > 0.08 and dust_timer <= 0.0:
		dust_timer = 0.06
		blow_dirt(near)
	if dropped and not landed:
		fall_v += 1800.0 * delta
		player.global_position.y = minf(player.global_position.y + fall_v * delta, ground_y - 2.0)
		if player.global_position.y >= ground_y - 2.0: land_cadet()
	# the camera: pulled back, framing the ship and the ground, shaking with the rumble
	var cam := player.camera as Camera2D
	if cam:
		cam.zoom = Vector2(cam_zoom, cam_zoom)
		var shake_px := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * quake
		var target := Vector2(drop_x, ground_y - 0.2 * size.y / cam_zoom) + look
		cam.offset = ((target - cam.global_position) * cam_zoom + shake_px).round()   # the offset works out in screen pixels
	if world_ship: world_ship.queue_redraw()

## Dirt, dust and leaves torn up by the thrusters, blown out along the ground both ways, and leaves ripped from the
## trees round about.
func blow_dirt(near: float) -> void:
	var parent := world_ship.get_parent()
	for port: Vector2 in L_PORTS:
		var gx := ship_pos.x + ship_point(port).x * ship_scale
		var at := Vector2(gx, ground_y - 6.0)
		for side: float in [-1.0, 1.0]:
			Puff.burst(parent, at, Vector2(16, 3), maxi(int(12 * near), 1), DUST, 1.8, Vector2(300, 760) * near, 14.0, -30.0, Vector2(22, 46), 0.65 * near, Vector2(side, -0.18), 5)
			Puff.burst(parent, at, Vector2(12, 3), maxi(int(8 * near), 1), DIRT, 1.1, Vector2(360, 900) * near, 30.0, 1100.0, Vector2(5, 11), 1.0, Vector2(side, -0.75), 5)
			Puff.burst(parent, at, Vector2(20, 4), maxi(int(5 * near), 1), LEAF, 1.4, Vector2(300, 760) * near, 35.0, 260.0, Vector2(4, 7), 1.0, Vector2(side, -0.5), 5)
	if rng.randf() < near:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var leaf_at := Vector2(ship_pos.x + side * rng.randf_range(300, 900), ground_y - rng.randf_range(120, 420))
		Puff.burst(parent, leaf_at, Vector2(60, 40), 10, LEAF.darkened(rng.randf_range(0.0, 0.3)), 1.6, Vector2(300, 700) * near, 20.0, 120.0, Vector2(4, 7), 1.0, Vector2(side, -0.1), 5)

func drop_cadet() -> void:
	dropped = true
	player.global_position = hatch_world() + Vector2(0, 8)
	player.player_visuals.visible = true
	player.anim.play("fall")
	fall_v = 120.0

func land_cadet() -> void:
	landed = true
	player.anim.play("idle")
	Puff.burst(player.get_parent(), Vector2(player.global_position.x, ground_y - 4.0), Vector2(14, 2), 18, DUST, 0.8, Vector2(80, 200), 70.0, -10.0, Vector2(5, 10), 0.7, Vector2.UP, 5)
	quake = maxf(quake, 7.0)
	var sq := create_tween()
	player.anim.scale = Vector2(1.9, 1.1)
	sq.tween_property(player.anim, "scale", Vector2(1.5, 1.5), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.8, false).timeout.connect(lift_off)

func lift_off() -> void:
	if done: return
	lift_started = true
	var t := create_tween()
	t.tween_property(self, "hatch_open", 0.0, 0.35)
	# up off the ground on the belly thrusters, easing forward a touch
	t.tween_property(self, "ship_pos", ship_pos + Vector2(50, -190), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# then it starts to move off, the nose coming up bit by bit, the main engine waking
	t.tween_property(self, "ship_pos", ship_pos + Vector2(250, -250), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(self, "tilt", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(self, "thrust_back", 0.35, 1.5)
	t.parallel().tween_property(self, "thrust_down", 0.4, 1.5)
	# now it opens up: the main engine flares and it's gone, off into the distance
	t.tween_callback(func() -> void: fly_from = ship_pos; climbing = true)
	t.tween_property(self, "thrust_back", 1.0, 0.25)
	t.parallel().tween_property(self, "thrust_down", 0.0, 0.6)
	t.parallel().tween_method(fly, 0.0, 1.0, 3.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.tween_property(self, "glint", 1.0, 0.25)
	t.tween_property(self, "glint", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: finish(false))

var fly_from := Vector2.ZERO
const FLY_TO := Vector2(640, 170)       # where it vanishes, from where the climb starts: just over the far mountains
const FLY_DEPTH := 34.0

## Flying off into the distance (u 0..1): it shrinks as it goes further away and slides towards the point in the sky
## where it vanishes, slipping behind the far mountains once it is small.
func fly(u: float) -> void:
	var d := 1.0 + FLY_DEPTH * u
	ship_scale = WORLD_SCALE / d
	ship_pos = fly_from + FLY_TO * (1.0 - 1.0 / d) * (FLY_DEPTH + 1.0) / FLY_DEPTH
	if ship_scale < 0.9: world_ship.z_index = -60

func draw_world_ship() -> void:
	var at := world_ship.to_local(ship_pos)
	var tex: Texture2D = TILT[tilt_frame()]
	var angle := tilt_frame() * TILT_STEP
	var half := tex.get_size() / 2.0
	if ship_scale > 0.2 or glint <= 0.0:
		var bob := Vector2(0, roundf(sin(time * 2.2) * 1.5 * (1.0 - tilt)))
		world_ship.draw_set_transform(at + bob * ship_scale, 0.0, Vector2(ship_scale, ship_scale))
		var flick := 0.8 + 0.2 * sin(time * 47.0)
		if thrust_down > 0.0:                      # the belly thrusters: columns of blue fire down to the ground
			var reach := (ground_y - ship_pos.y) / ship_scale
			for port: Vector2 in L_PORTS:
				var n := ship_point(port)
				var l := minf(reach - n.y, 70.0) * flick * thrust_down
				for k in int(l / 2.0):
					var f := k * 2.0 / l
					var w := roundf(10.0 * (1.0 - f * 0.4))
					world_ship.draw_rect(Rect2(n.x - w / 2.0, n.y + k * 2.0, w, 2.0), Color(THRUST.lerp(Color(0.3, 0.5, 1.0), f), 0.7 * (1.0 - f)))
					if f < 0.5: world_ship.draw_rect(Rect2(n.x - 2.0, n.y + k * 2.0, 4.0, 2.0), Color(THRUST_CORE, 1.0 - f * 2.0))
				world_ship.draw_circle(Vector2(n.x, reach - 2.0), 24.0 * thrust_down * clampf(1.0 - (reach - 100.0) / 200.0, 0.0, 1.0), Color(THRUST, 0.18))
		var mains: Array = L_MAINS
		if thrust_back > 0.0:                       # the main engine, pushing it off into the sky
			var aft := Vector2(-1, 0).rotated(angle)
			for i in mains.size():
				var n: Vector2 = ship_point(mains[i])
				var l := (20.0 + 8.0 * flick) * thrust_back * (1.4 if i == 0 else 1.0)
				for k in int(l):
					var f := k / l
					var s := roundf((7.0 if i == 0 else 5.0) * (1.0 - f * 0.7))
					var q := (n + aft * k * 1.5).round()
					world_ship.draw_rect(Rect2(q - Vector2(s, s) / 2.0, Vector2(s, s)), Color(THRUST.lerp(Color(0.3, 0.5, 1.0), f), 0.85 * (1.0 - f)))
					if f < 0.45: world_ship.draw_rect(Rect2(q - Vector2(1.5, 1.5), Vector2(3, 3)), Color(THRUST_CORE, 1.0 - f * 2.0))
		world_ship.draw_texture(tex, -half)
		if hatch_open > 0.0 and not climbing:       # the hatch: a dark opening, its door swung down on a hinge, light inside
			var h := ship_point(L_HATCH)
			world_ship.draw_rect(Rect2(h.x - 10.0, h.y - 1.0, 20.0, 3.0), Color8(16, 18, 26))
			var tip := Vector2(h.x - 10.0, h.y + 1.0) + Vector2(20.0, 0).rotated(hatch_open * 1.35)
			world_ship.draw_line(Vector2(h.x - 10.0, h.y + 1.0), tip, OR_DARK, 2.0)
			world_ship.draw_colored_polygon(PackedVector2Array([Vector2(h.x - 8.0, h.y + 1.0), Vector2(h.x + 8.0, h.y + 1.0), Vector2(h.x + 16.0, h.y + 40.0), Vector2(h.x - 16.0, h.y + 40.0)]), Color(1.0, 0.86, 0.5, 0.16 * hatch_open))
		world_ship.draw_set_transform(Vector2.ZERO)
	if glint > 0.0:                                   # the last of it: a star, twinkling once
		var s := 3.0 + 14.0 * glint
		world_ship.draw_rect(Rect2(at - Vector2(s, 1.5), Vector2(s * 2.0, 3)), Color(1, 1, 1, glint))
		world_ship.draw_rect(Rect2(at - Vector2(1.5, s), Vector2(3, s * 2.0)), Color(1, 1, 1, glint))
		world_ship.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(1, 1, 1, glint))

## The end (or skipped): the cadet on the ground at the drop point, the player in control.
func finish(skipped: bool) -> void:
	if done: return
	done = true
	if engine_snd:
		var e := engine_snd
		engine_snd = null
		var ft := e.create_tween()
		ft.tween_property(e, "volume_db", -60.0, 1.5 if not skipped else 0.3)
		ft.tween_callback(e.queue_free)
	SwayTree.blast_power = 0.0
	if world_ship: world_ship.queue_free()
	SwayTree.blast_reach = 520.0
	if player:
		player.player_visuals.visible = true
		player.anim.scale = Vector2(1.5, 1.5)
		if skipped:
			player.global_position = Vector2(drop_x, ground_y - 2.0)
			var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
			if narrator:
				narrator.queue.clear()
				if narrator.current:
					narrator.stop()
					narrator._on_finished()
		var cam := player.camera as Camera2D
		if cam:
			if skipped: cam.offset = Vector2.ZERO
			else: cam.create_tween().tween_property(cam, "offset", Vector2.ZERO, 1.2).set_trans(Tween.TRANS_SINE)   # ease back down to the cadet
			if landing_started: cam.position_smoothing_enabled = saved_smoothing
		player.velocity = Vector2.ZERO
		player.can_move = true
	Letterbox.set_on(self, false)
	visible = false
	set_process(false)

# ---------------------------------------------------------------- space shot, the rest
func draw_space(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), SPACE)
	var p := px()
	for s in stars:
		var at := Vector2(fposmod(s.x - time * 0.003 * s.z, 1.0) * size.x, s.y * size.y * 0.55)
		var tw := 0.65 + 0.35 * sin(time * (1.0 + s.z * 3.0) + s.x * 50.0)
		var k := p * (1.0 if s.z > 0.92 else 0.5)
		canvas.draw_rect(Rect2((at / p).floor() * p, Vector2(k, k)), Color(0.9, 0.95, 1.0, s.z * tw))
	# two far moons, like the rest of this system's planets
	canvas.draw_texture_rect(MOONS[0], Rect2((Vector2(size.x * 0.12, size.y * 0.1) / p).floor() * p, MOONS[0].get_size() * p), false)
	canvas.draw_texture_rect(MOONS[1], Rect2((Vector2(size.x * 0.86, size.y * 0.05) / p).floor() * p, MOONS[1].get_size() * p * 0.5), false, Color(1, 1, 1, 0.8))

## Specks of dust and ice streaming past between the ship and the planet, so it feels like it is really moving.
func draw_motes(canvas: CanvasItem) -> void:
	var p := px()
	var speed := 260.0 + 900.0 * clampf((time - DIVE_AT) / 1.5, 0.0, 1.0)
	for i in 40:
		var s: Vector3 = stars[i]
		var at := Vector2(s.x * size.x, s.y * size.y) + EXHAUST * time * speed * s.z
		at = Vector2(fposmod(at.x, size.x + 200.0) - 100.0, fposmod(at.y, size.y * 0.75) + size.y * 0.3)
		var a := 0.15 + 0.35 * s.z
		for k in 3: canvas.draw_rect(Rect2(((at - EXHAUST * k * p * 1.5) / p).floor() * p, Vector2(p, p)), Color(0.85, 0.95, 1.0, a * (1.0 - k * 0.3)))

# ---------------------------------------------------------------- descent: space to sky, past the high peaks
## A quick dive, about 7 seconds, seen from the side: the ship side on, nose down, burning through the top of the
## atmosphere in the dark; it plunges into the cloud deck and out the bottom into the blue, then drops past the snowy
## peaks, near ones whipping by, far ranges rising slowly, until the forest comes rushing up.
const SIDE_SHIP := preload("res://Assets/Planet1/ship_side.png")
const SIDE_NOZZLES := [Vector2(8, 20), Vector2(2, 36), Vector2(33, 19)]
const SIDE_BURN := [Vector2(137, 162), Vector2(128, 158), Vector2(106, 141), Vector2(84, 120)]
const DIVE := Vector2(0.682, 0.731)          # the way the ship is diving, on screen
const ACROSS := Vector2(-0.731, 0.682)       # at right angles to it, to the belly side
const CLOUD_AT := 1.6          # the ship hits the top of the cloud deck
const BREAK := 2.3             # and comes out of the bottom
const SCROLL := 1500.0         # how fast the world rushes past, px a second at 1009 px high
const HAZE := Color(0.72, 0.88, 0.9)
const OR_DARK := Color8(150, 64, 42)

func ship_spot() -> Vector2:
	return Vector2(size.x * 0.42, size.y * 0.42)

func scroll() -> float:
	return SCROLL * size.y / 1009.0

## Where something with this depth (parallax: 1 moves with the ship's own speed) is on screen: it passes the ship
## at time `at` (seconds into the dive), `off` px out to the side.
func lane(at: float, off: float, depth: float) -> Vector2:
	var into := time - SPACE_END
	return ship_spot() + ACROSS * off * size.y / 1009.0 + DIVE * (at - into) * scroll() * depth

func descend(_delta: float) -> void:
	var into := time - SPACE_END
	if peaks.is_empty():
		for i in 8: peaks.append({"tex": peak_tex[i % 3], "at": 2.5 + i * 0.62 + rng.randf_range(-0.1, 0.1), "off": (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(330.0, 620.0), "depth": 1.0, "k": 1.0, "haze": 0.0})
		for i in 9: peaks.append({"tex": peak_tex[i % 3], "at": 2.6 + i * 1.1 + rng.randf_range(-0.2, 0.2), "off": rng.randf_range(-750.0, 750.0), "depth": 0.33, "k": 0.55, "haze": 0.4})
		peaks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth)
		for i in 26: clouds.append({"tex": cloud_tex[i % cloud_tex.size()], "at": rng.randf_range(CLOUD_AT - 0.5, BREAK + 0.6), "off": rng.randf_range(-900.0, 900.0),
			"depth": rng.randf_range(0.5, 2.2), "k": rng.randf_range(1.0, 2.6)})
	var q := 0.0
	if into < CLOUD_AT: q = 1.0 - into / CLOUD_AT * 0.5
	elif into < BREAK: q = 0.7
	else: q = 0.2
	var p := px()
	shake = (Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * q * 2.5).round() * p
	back.position = shake
	front.position = shake

## One snowy peak: grey-teal rock, lit on the left and in shadow on the right, snow on top, forest at the foot.
func make_peak(i: int) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 70 + i
	var w := 150
	var h := 110
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := w * r.randf_range(0.45, 0.55)
	var ridge := PackedFloat32Array()
	ridge.resize(w)
	var jag := 0.0
	for x in w:
		jag = clampf(jag + r.randf_range(-1.6, 1.6), -6.0, 6.0)
		var t := absf(x - cx) / (w * 0.5)
		ridge[x] = 3.0 + (h - 3.0) * pow(t, 1.0) + jag * t * (1.0 - t)
	var split := cx
	for y in h:
		split = lerpf(cx, w * 0.5, float(y) / h) + r.randf_range(-1.5, 1.5)
		var snow := h * 0.42 + r.randf_range(-3, 3)
		for x in w:
			if y < ridge[x]: continue
			var lit := x < split
			var c := Color8(128, 158, 168) if lit else Color8(72, 94, 112)
			if y < snow - (8.0 if lit else 0.0) + sin(x * 0.4) * 3.0: c = Color8(244, 250, 252) if lit else Color8(178, 202, 222)
			img.set_pixel(x, y, c)
	for x in w:
		var y := int(ceil(ridge[x]))
		if y < h: img.set_pixel(x, y, img.get_pixel(x, y).lightened(0.25))
	return ImageTexture.create_from_image(img)

func sky_colors() -> Array:
	var into := time - SPACE_END
	var k := clampf(into / CLOUD_AT, 0.0, 1.0)
	var top := SPACE.lerp(SKY_HIGH, k)
	var low := Color(0.55, 0.32, 0.3).lerp(Color(0.5, 0.62, 0.78), k)     # the burn lighting the air orange, then blue
	if into > BREAK:
		var k2 := clampf((into - BREAK) / 1.5, 0.0, 1.0)
		top = SKY_HIGH.lerp(SKY_TOP, k2)
		low = Color(0.62, 0.78, 0.86).lerp(HAZE, k2)
	return [top, low]

## A peak with its summit at `at`, the mountain carrying on down past the bottom of the screen.
func draw_peak(canvas: CanvasItem, at: Vector2, tex: Texture2D, k: float, tint: Color) -> void:
	var p := px()
	var w := tex.get_width() * k
	var h := tex.get_height() * k
	var top := (Vector2(at.x - w / 2.0, at.y) / p).floor() * p
	if top.y > size.y + 40.0 or top.x > size.x + 40.0 or top.x + w < -40.0: return
	canvas.draw_texture_rect(tex, Rect2(top, Vector2(w, h)), false, tint)
	var foot := top.y + h - p
	if foot < size.y + 40.0:            # the slopes going on down, spreading out as they go: lit side and shaded side
		var down := size.y + 40.0 - foot
		var sp: Vector2 = spans.get(tex, Vector2(0, 1))
		var l := top.x + w * sp.x
		var r := top.x + w * sp.y
		var spread := down * (r - l) / (2.0 * h) * 0.9
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(l, foot), Vector2(r, foot), Vector2(r + spread, foot + down), Vector2(l - spread, foot + down)]), FOOT * tint)

## The cloud deck: a flat layer the ship dives into, its top lumpy with cloud.
func draw_deck(canvas: CanvasItem) -> void:
	var into := time - SPACE_END
	var p := px()
	var top := ship_spot().y + (CLOUD_AT - into) * scroll() * DIVE.y
	var bottom := ship_spot().y + (BREAK - into) * scroll() * DIVE.y + size.y * 0.2
	if top > size.y + 60.0 or bottom < -200.0: return
	var drift := -into * scroll() * DIVE.x
	canvas.draw_rect(Rect2(-40, top, size.x + 80, bottom - top), Color(0.93, 0.95, 0.98))
	var tex := cloud_tex[0]
	var k := p * 2.5
	var w := tex.get_width() * k
	var x := fposmod(drift, w) - w
	var i := 0
	while x < size.x + 40.0:
		var t := cloud_tex[i % cloud_tex.size()]
		canvas.draw_texture_rect(t, Rect2((Vector2(x, top - t.get_height() * k * 0.8) / p).floor() * p, t.get_size() * k), false)
		canvas.draw_texture_rect(t, Rect2((Vector2(x + w * 0.4, bottom - t.get_height() * k * 0.3) / p).floor() * p, t.get_size() * k), false, Color(0.86, 0.9, 0.95))
		x += w * 0.8
		i += 1

func draw_descent_back(canvas: CanvasItem) -> void:
	var into := time - SPACE_END
	var p := px()
	var g := Rect2(-40, -40, size.x + 80, size.y + 80)
	var sc := sky_colors()
	var bands := 14
	for i in bands:
		var k := float(i) / bands
		canvas.draw_rect(Rect2(g.position.x, g.position.y + k * g.size.y, g.size.x, g.size.y / bands + 1.0), (sc[0] as Color).lerp(sc[1], k))
	if into < BREAK:
		for s in stars:
			canvas.draw_rect(Rect2((Vector2(s.x * size.x, s.y * size.y) / p).floor() * p, Vector2(p, p) * 0.5), Color(1, 1, 1, s.z * clampf(1.0 - into / CLOUD_AT, 0.0, 1.0)))
	if into > BREAK - 0.3:
		# the far range rising slowly out of the haze, then the nearer peaks
		var rise := (into - BREAK) * scroll() * 0.08
		var gk := p * 1.3
		var gt := Vector2(size.x * 0.5 - GIANTS.get_width() * gk * 0.5, size.y * 0.72 - rise * 0.6)
		canvas.draw_texture_rect(GIANTS, Rect2((gt / p).floor() * p, GIANTS.get_size() * gk), false, Color.WHITE.lerp(HAZE, 0.7))
		canvas.draw_rect(Rect2(-40, floorf(gt.y / p) * p + GIANTS.get_height() * gk - p, size.x + 80, size.y), FOOT * Color.WHITE.lerp(HAZE, 0.7))
		for i in 7:
			var at := Vector2(size.x * (i / 6.0) - fposmod(into * 6.0, 40.0), size.y * 0.98 - rise + (i % 2) * size.y * 0.06)
			draw_peak(canvas, at, peak_tex[i % 3], p * 1.1, Color.WHITE.lerp(HAZE, 0.62))
		for pk in peaks:
			draw_peak(canvas, lane(pk.at, pk.off, pk.depth), pk.tex, p * pk.k, Color.WHITE.lerp(HAZE, pk.haze))
		draw_canopy(canvas)
	for c in clouds:
		if c.depth < 1.2: draw_puff(canvas, c)
	draw_deck(canvas)

func draw_puff(canvas: CanvasItem, c: Dictionary) -> void:
	var p := px()
	var tex: Texture2D = c.tex
	var at := lane(c.at, c.off, c.depth)
	var w: float = tex.get_width() * p * c.k
	var h: float = tex.get_height() * p * c.k
	canvas.draw_texture_rect(tex, Rect2((Vector2(at.x - w / 2.0, at.y - h / 2.0) / p).floor() * p, Vector2(w, h)), false, Color(1, 1, 1, 0.95))

## The forest roof coming up fast at the end of the dive.
func draw_canopy(canvas: CanvasItem) -> void:
	var into := time - SPACE_END
	var top := size.y + 80.0 - (into - 5.8) * scroll() * 0.45
	if top > size.y + 80.0: return
	var p := px()
	canvas.draw_rect(Rect2(-40, top, size.x + 80, size.y + 80 - top), Color(0.12, 0.36, 0.28))
	for row in 3:
		var x := -fposmod(into * scroll() * 0.3 + row * 70.0, 120.0) - 60.0
		var i := row * 5
		var y0 := top + row * 14.0 * p
		while x < size.x + 60.0:
			var r := (7.0 + (i * 37 % 6)) * p
			var c: Color = [Color(0.1, 0.3, 0.24), Color(0.14, 0.4, 0.3), Color(0.2, 0.5, 0.36)][(i + row) % 3]
			var at := (Vector2(x, y0 + (i * 53 % 5) * p) / p).floor() * p
			canvas.draw_circle(at, r, c)
			canvas.draw_circle(at - Vector2(r * 0.3, r * 0.35), r * 0.45, c.lightened(0.15))
			x += r * 1.25
			i += 1

func draw_descent_front(canvas: CanvasItem) -> void:
	var into := time - SPACE_END
	var p := px()
	var heat := clampf(1.0 - (into - 0.6) / (CLOUD_AT), 0.0, 1.0)
	var sc := p
	var pos := ship_spot() + (Vector2(sin(into * 2.3), sin(into * 3.1)) * 2.0).round() * p
	draw_side_ship(canvas, pos, sc, 0.7, heat)
	# streaks rushing past: fire up high, wind lower down
	for i in 50:
		var s: Vector3 = stars[i]
		var r := fposmod(s.z * 3.0 - into * (1.6 + s.x * 1.2), 1.0)
		var a := Vector2(s.x * size.x * 1.4, s.y * size.y * 1.4) + DIVE * (r - 0.5) * size.x * 1.6 - Vector2(size.x * 0.2, size.y * 0.2)
		var streak := (40.0 + 120.0 * s.y) * size.y / 1009.0
		if heat > 0.0: canvas.draw_line(a, a - DIVE * streak, Color(HEAT.lerp(Color.WHITE, s.y * 0.5), heat * 0.6), p)
		elif into > BREAK and i % 2 == 0: canvas.draw_line(a, a - DIVE * streak * 1.5, Color(1, 1, 1, 0.22), maxf(1.0, p * 0.5))
	if heat > 0.0: canvas.draw_rect(Rect2(-40, -40, size.x + 80, size.y + 80), Color(1.0, 0.45, 0.2, 0.1 * heat))
	for c in clouds:
		if c.depth >= 1.2: draw_puff(canvas, c)

## The ship side on, diving: engines burning back up the way it came, and in the thin air up high, fire peeling
## off its nose and belly.
func draw_side_ship(canvas: CanvasItem, pos: Vector2, sc: float, flare: float, heat: float) -> void:
	var half := SIDE_SHIP.get_size() / 2.0
	canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))
	if heat > 0.0:                                     # the shock ahead of the nose
		var nose: Vector2 = SIDE_BURN[0] - half
		for i in 4: canvas.draw_circle(nose + DIVE * (4.0 - i * 3.0), 22.0 + i * 9.0, Color(HEAT.lerp(Color.WHITE, 0.45 - i * 0.1), 0.28 * heat / (i + 1)))
	canvas.draw_texture(SIDE_SHIP, -half)
	for i in SIDE_NOZZLES.size():
		var n: Vector2 = SIDE_NOZZLES[i] - half
		var r := 4.0 if i == 0 else 3.0
		var length := (9.0 + 3.0 * sin(time * 31.0 + i * 1.7)) * (1.0 + flare * 1.6)
		canvas.draw_circle(n, r * 2.4, Color(THRUST, 0.25))
		for k in int(length):
			var f := k / length
			var q := (n - DIVE * k * 1.4).round()
			var s := roundf(r * (1.0 - f * 0.7))
			canvas.draw_rect(Rect2(q - Vector2(s, s) / 2.0, Vector2(s, s)), Color(THRUST.lerp(Color(0.3, 0.5, 1.0), f), 0.85 * (1.0 - f)))
			if f < 0.45: canvas.draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(THRUST_CORE, 1.0 - f * 2.0))
	if heat > 0.0:                                     # tongues of fire streaming back along the belly
		var colors := [Color(1, 1, 0.9), Color(1.0, 0.86, 0.4), Color(1.0, 0.55, 0.2), Color(0.85, 0.25, 0.15)]
		for i in SIDE_BURN.size():
			var at: Vector2 = SIDE_BURN[i] - half + ACROSS * 2.0
			var l := (26.0 + 12.0 * sin(time * 27.0 + i * 2.3)) * (1.0 - i * 0.15) * heat
			for j in int(l):
				var f := j / l
				var s := roundf(6.0 - f * 5.0)
				var q := (at - DIVE * j * 1.6 + ACROSS * (f * 6.0 + sin(time * 40.0 + j) * 0.8)).round()
				canvas.draw_rect(Rect2(q - Vector2(s, s) / 2.0, Vector2(s, s)), Color(colors[mini(3, int(f * 4.0))], (1.0 - f) * 0.9 * heat))
	canvas.draw_set_transform(Vector2.ZERO)
