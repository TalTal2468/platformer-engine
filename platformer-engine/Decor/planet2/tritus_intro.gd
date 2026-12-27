class_name TritusIntro extends IntroCutscene
## TRITUS's opening, built on ARCADIA's (same ship, same dive), about 31 seconds:
##   space   - the whole planet, nothing but blue, the star coming round its edge; the ship crosses to it and dives;
##   descent - fire, storm cloud, and out over an ocean with no end to it; something long and dark rolls through the
##             waves; the ship levels off low, tearing up spray;
##   landing - it hovers over the open sea and the cadet drops in; the camera goes under too, down to the reef, and an
##             few small fish scatter.
## Escape skips it.

const SEA_MAP := preload("res://Ship/tritus_map.png")
const SEA := [Color(0.56, 0.79, 0.79), Color(0.27, 0.57, 0.62), Color(0.13, 0.36, 0.44)]
const SPRAY := Color(0.88, 0.98, 1.0)
const DEEP_DOWN := 215.0               # how far down the cadet sinks before the player takes over
var swim: SwimWater
var spray_wait := 0.0

func _ready() -> void:
	super()
	planet_mat.set_shader_parameter("surface", SEA_MAP)
	planet_mat.set_shader_parameter("atmosphere", Color(0.45, 0.8, 1.0))

func start() -> void:
	super()
	ground_y = 0.0
	if player: player.global_position = Vector2(drop_x, -2.0)
	swim = get_tree().get_first_node_in_group("swim_water") as SwimWater

# ---------------------------------------------------------------- space
func globe() -> Vector3:                  # the planet's middle on screen, and how wide it is
	var k := clampf((time - DIVE_AT) / (SPACE_END - DIVE_AT), 0.0, 1.0)
	var d := size.y * (0.98 + 0.012 * time) * (1.0 + 2.6 * k * k * k)
	return Vector3(size.x * lerpf(0.69, 0.56, k * k), size.y * lerpf(0.5, 0.56, k * k), d)

func place_planet() -> void:
	var g := globe()
	var n := roundf(g.z / px())
	var room := 1.0 + 6.0 / n
	planet.size = Vector2(g.z, g.z) * room
	planet.position = (Vector2(g.x, g.y) - planet.size / 2.0).round()
	planet_mat.set_shader_parameter("pixels", n)
	planet_mat.set_shader_parameter("room", room)
	planet_mat.set_shader_parameter("flow", Vector2(-0.96, 0.28))
	planet_mat.set_shader_parameter("sun", Vector3(0.62, -0.62, 0.42))

func space_ship() -> Dictionary:
	var p := px()
	var g := globe()
	var pos := Vector2(size.x * 0.24, size.y * 0.7) + SHIP_HEADING * p * 2.0 * time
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
		pos = pos.lerp(Vector2(g.x, g.y - g.z * 0.12), smoothstep(0.0, 1.0, k))
		sc *= lerpf(1.0, 0.1, pow(k, 1.2))
		heat = clampf((k - 0.65) / 0.25, 0.0, 1.0)
	return {"pos": pos, "scale": sc, "flare": flare, "heat": heat}

## The star coming round the planet's edge.
func draw_sunrise(canvas: CanvasItem) -> void:
	var p := px()
	var g := globe()
	var c := Vector2(g.x, g.y) + Vector2(0.74, -0.68) * g.z * (0.49 + 0.0035 * time)
	for i in 7: Pix.disc(canvas, c, (30.0 - i * 3.6) * p + sin(time * 1.3 + i) * p, Color(0.75, 0.92, 1.0, 0.055), p)
	for i in 60:
		for side: float in [-1.0, 1.0]: canvas.draw_rect(Rect2(((c + Vector2(side * i * p * 2.0, 0)) / p).floor() * p, Vector2(p * 2.0, p)), Color(0.85, 0.97, 1.0, 0.5 * pow(1.0 - i / 60.0, 2.0)))
	Pix.disc(canvas, c, 6.0 * p, Color(1.0, 0.95, 0.8), p)
	Pix.disc(canvas, c, 4.0 * p, Color(1, 1, 1), p)

func draw_title() -> void:
	var a := clampf((time - 3.0) / 0.7, 0.0, 1.0) * clampf((8.4 - time) / 0.7, 0.0, 1.0)
	if a <= 0.0: return
	var mid := Vector2(size.x * 0.24, size.y * 0.33)
	var w := FONT.get_string_size("TRITUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	var half := roundf((w * 0.5 + 40.0) * (1.0 - pow(1.0 - clampf((time - 3.0) / 0.9, 0.0, 1.0), 3.0)))
	for line in [["TRITUS", 60, 0.0, Color(0.92, 1.0, 1.0)], ["THE OCEAN PLANET", 20, 36.0, Color(0.5, 0.88, 1.0)]]:
		var x: float = mid.x - FONT.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1]).x / 2.0
		front.draw_string(FONT, Vector2(x + 2.0, mid.y + line[2] + 2.0).round(), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color(0, 0, 0.05, 0.6 * a))
		front.draw_string(FONT, Vector2(x, mid.y + line[2]).round(), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color(line[3], a))
	for y in [-56.0, 12.0]: front.draw_rect(Rect2(mid.x - half, roundf(mid.y + y), half * 2.0, 2), Color(0.5, 0.88, 1.0, 0.8 * a))

# ---------------------------------------------------------------- descent: out over the sea
func draw_land(canvas: CanvasItem, t: float) -> void:
	var p := px()
	var u := 1.0 - pow(1.0 - clampf(t / (DESCENT_END - SPACE_END - BREAK - 0.7), 0.0, 1.0), 2.4)
	var line := floorf(size.y * lerpf(0.98, 0.52, u) / p) * p            # the horizon
	var rows := int((size.y + 40.0 - line) / p)
	# far showers standing on the horizon
	for i in 3:
		var sx := fposmod(size.x * (0.2 + 0.37 * i) - t * 14.0, size.x * 1.2) - size.x * 0.1
		for j in 9: canvas.draw_rect(Rect2(floorf((sx + (j - 4) * 5.0 * p) / p) * p, line - 34.0 * p, 5.0 * p, 34.0 * p), Color(0.5, 0.66, 0.78, 0.16 * (1.0 - absf(j - 4) / 5.0)))
	for i in rows:
		var k := float(i) / maxf(size.y * 0.5 / p, 1.0)                  # 0 at the horizon, about 1 at our feet
		var c: Color = (SEA[0] as Color).lerp(SEA[1], clampf(k * 3.0, 0.0, 1.0)).lerp(SEA[2], clampf(k * 1.3 - 0.3, 0.0, 1.0))
		var swell := sin(log(0.03 + k) * 9.0 - t * 5.0)
		canvas.draw_rect(Rect2(-40, line + i * p, size.x + 80, p), c.lightened(0.07) if swell > 0.45 else c)
	# the sun's road across it, and white caps rushing by, bigger and faster the nearer they are
	for i in 230:
		var s: Vector3 = stars[i % stars.size()]
		var k := pow(s.y, 1.8)
		var y := line + (2.0 + k * size.y * 0.5 / p) * p
		if i < 70:
			if sin(t * 7.0 + i * 3.0) < 0.1: continue
			canvas.draw_rect(Rect2(Vector2(size.x * 0.8 + (s.x - 0.5) * (30.0 + 190.0 * k) * p, y).snapped(Vector2(p, p)), Vector2((2.0 + 5.0 * k) * p, p)), Color(1.0, 0.97, 0.82, 0.85))
		else:
			var x := fposmod(s.x * size.x * 1.3 - t * (60.0 + 1500.0 * k) * size.y / 648.0, size.x * 1.3) - size.x * 0.15
			canvas.draw_rect(Rect2(Vector2(x, y).snapped(Vector2(p, p)), Vector2(roundf(2.0 + 16.0 * k) * p, p)), Color(SPRAY, 0.35 + 0.45 * s.z))
	canvas.draw_rect(Rect2(-40, line, size.x + 80, p), Color(0.93, 1.0, 1.0, 0.9))
	# the only land there is: one needle of rock, far off
	var nx := size.x * 0.17 - t * 6.0
	for j in 13: canvas.draw_rect(Rect2(Vector2(nx - (1.0 + j * 0.34) * p, line - (13 - j) * p).snapped(Vector2(p, p)), Vector2(roundf(2.0 + j * 0.6) * p, p)), Color(0.3, 0.44, 0.55))
	draw_back_of_it(canvas, t - 1.9, line)
	# spray off the water under the ship, once it is down low
	var low := smoothstep(2.4, 4.4, t)
	if low > 0.0:
		var sx := size.x * lerpf(0.42, 0.62, smoothstep(0.6, 4.7, t))
		for i in 70:
			var s: Vector3 = stars[i]
			var age := fposmod(s.x * 7.0 + t * 1.5, 1.0)
			var q := Vector2(sx - age * size.x * 0.55, size.y * 0.8 - sin(age * PI) * (4.0 + 34.0 * s.y) * p + (age * 10.0 + s.z * 6.0) * p)
			Pix.disc(canvas, q, roundf(1.0 + 3.0 * age + 2.0 * s.z) * p, Color(SPRAY, 0.4 * low * (1.0 - age)), p)

## Something rolling through the waves a way off: hump after hump of a long dark back, fins along it, water pouring off.
func draw_back_of_it(canvas: CanvasItem, t: float, line: float) -> void:
	if t < 0.0 or t > 3.4: return
	var p := px()
	var y := line + 26.0 * p
	for h in 5:
		var u := (t - h * 0.26) / 2.1
		if u <= 0.0 or u >= 1.0: continue
		var r: float = [30.0, 27.0, 23.0, 17.0, 10.0][h] * p
		var up: float = sin(u * PI) * r * 0.62
		var c := Vector2(size.x * 0.4 - [0.0, 40.0, 77.0, 108.0, 131.0][h] * p + t * 16.0 * p, y + r - up)
		for j in int(up / p):
			var yy := y - j * p
			var half := sqrt(maxf(r * r - pow(yy - c.y, 2.0), 0.0))
			canvas.draw_rect(Rect2(Vector2(c.x - half, yy).snapped(Vector2(p, p)), Vector2(half * 2.0, p)), Color(0.07, 0.16, 0.27) if yy > c.y - r + 2.5 * p else Color(0.22, 0.38, 0.5))
		for f in 5:                                              # a row of fins, swept back
			var fx: float = c.x + (f - 2) * r * 0.24
			var fy: float = c.y - sqrt(maxf(r * r - pow(fx - c.x, 2.0), 0.0))
			if fy < y: for j in 5: canvas.draw_rect(Rect2(Vector2(fx - (2.0 + j * 0.8) * p, fy - j * p).snapped(Vector2(p, p)), Vector2((4.0 - j * 0.7) * p, p)), Color(0.07, 0.16, 0.27))
		var w := sqrt(maxf(r * r - pow(y - c.y, 2.0), 0.0))
		for side: float in [-1.0, 1.0]: canvas.draw_rect(Rect2(Vector2(c.x + side * w - 4.0 * p, y).snapped(Vector2(p, p)), Vector2(8.0 * p, 2.0 * p)), SPRAY)

# ---------------------------------------------------------------- in the level: over the water, and into it
## The thrusters beat the sea flat and throw it out sideways.
func blow_dirt(near: float) -> void:
	var parent := world_ship.get_parent()
	for port: Vector2 in L_PORTS:
		var at := Vector2(ship_pos.x + ship_point(port).x * ship_scale, ground_y - 2.0)
		for side: float in [-1.0, 1.0]:
			Puff.burst(parent, at, Vector2(16, 3), maxi(int(9 * near), 1), SPRAY, 1.3, Vector2(260, 640) * near, 12.0, -20.0, Vector2(10, 26), 0.3 * near, Vector2(side, -0.16), 7)
			Puff.burst(parent, at, Vector2(12, 3), maxi(int(10 * near), 1), Color(0.6, 0.9, 0.95), 0.9, Vector2(300, 760) * near, 24.0, 1200.0, Vector2(4, 8), 1.0, Vector2(side, -0.7), 7)
		if swim and rng.randf() < 0.3: swim.ring(at.x + rng.randf_range(-60.0, 60.0) - swim.global_position.x, 1.6)

func land_cadet() -> void:
	landed = true
	var at := Vector2(player.global_position.x, 0.0)
	if swim: swim.splash(at.x - swim.global_position.x, 46)
	Puff.burst(player.get_parent(), at, Vector2(18, 3), 40, SPRAY, 1.0, Vector2(140, 460), 34.0, 900.0, Vector2(5, 12), 0.95, Vector2.UP, 7)
	Sfx.play_part(self, "wave", -13.0, 0.0, 2.2, 1.25)
	Sfx.play_part(self, "water_splash", 1.0, 0.08, 3.0, 0.95)
	quake = 6.0
	player.anim.play("swim_idle")
	# under with the cadet: a plunge in a cloud of bubbles, slowing, and the reef coming into view
	var t := create_tween()
	t.tween_property(player, "global_position:y", DEEP_DOWN * 0.62, 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(player, "global_position:y", DEEP_DOWN, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Puff.burst(player.get_parent(), at + Vector2(0, 90), Vector2(20, 50), 60, SPRAY, 2.2, Vector2(20, 110), 60.0, -190.0, Vector2(3, 9), 0.85, Vector2.UP, 6)
	var c := create_tween()
	c.tween_property(self, "look", Vector2(0, 250), 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	c.tween_property(self, "look", Vector2(110, 270), 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	create_tween().tween_property(self, "cam_zoom", 0.86, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.6)
	get_tree().create_timer(0.5, false).timeout.connect(lift_off)

## The ship is gone with a roar, up over the surface. Then it is quiet, and the cadet is alone down there.
func lift_off() -> void:
	if done: return
	lift_started = true
	var t := create_tween()
	t.tween_property(self, "hatch_open", 0.0, 0.3)
	t.parallel().tween_property(self, "ship_pos", ship_pos + Vector2(500, -900), 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "tilt", 1.0, 1.2)
	t.parallel().tween_property(self, "thrust_down", 0.0, 1.4)
	t.parallel().tween_property(self, "thrust_back", 0.0, 1.8)
	t.tween_interval(3.6)
	t.tween_callback(func() -> void: finish(false))

func finish(skipped: bool) -> void:
	super(skipped)
	if player and skipped: player.global_position = Vector2(drop_x, 40.0)
