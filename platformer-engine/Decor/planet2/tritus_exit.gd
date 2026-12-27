class_name TritusExit extends ShipPickup
## The end of TRITUS. The boat comes up into a dawn, the cadet climbs out on its back, and the ship comes down over the
## open sea for them. Then the sea goes dark. The keeper has followed after all: it comes up under them, through the boat,
## and takes the ship out of the air. It hangs from it, the engines not enough, until the cadet turns the landing lamps
## into its eye; it falls, and so nearly does the ship, along the tops of the waves; and as it climbs away it leaps once
## more, and shuts its jaws on nothing. The rest (up through the clouds, the planet falling away) is ARCADIA's, with this
## planet in it. Child of SeaLab. surfaced() starts it.

const SEA_MAP := preload("res://Ship/tritus_map.png")
const TOP := 20.0                 # how far the boat's back stands out of the water

var boat: SeaSub
var stand := Vector2.ZERO         # where the cadet stands (feet)
var rise := 26.0                 # how deep the boat's middle sits; it comes up a little more
var riding := false               # ... until the ship has them
var show_t := -1.0                # she shows herself
var spray: CPUParticles2D
var beast: Warden
var held := false                 # it has the ship
var lean := 0.0                   # the ship rolling
var jolt := 0.0                   # the picture shaking
var alarm := 0.0                  # red, in the cabin and over the picture
var flare := 0.0                  # the landing lamps, full on, in its eye
var boat_vel := Vector2.ZERO
var boat_spin := 0.0
var boat_loose := false
var splashes: Array = []          # [x, seconds since, how big]
var sea: Node2D                   # the water thrown up, and what is on it
var wash: ColorRect
var path := Callable()            # where its neck is, for u in 0..1
var path_t := -1.0
var path_for := 1.0
var skim := 0.0                   # the ship's wake, when it is down on the waves

func _ready() -> void:
	beam_texture = preload("res://Assets/Planet1/lamp_cone.png")
	super()
	sea = Node2D.new()
	sea.top_level = true
	sea.z_index = 9
	sea.z_as_relative = false
	sea.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sea.draw.connect(draw_sea)
	add_child(sea)
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	wash = ColorRect.new()
	wash.color = Color(1, 0.1, 0.05, 0)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(wash)

func surfaced(sub: SeaSub) -> void:
	if active: return
	boat = sub
	active = true
	beast = (sub.get_parent() as DeepRoad).warden
	player = get_tree().get_first_node_in_group("player") as Player
	engine_snd = Sfx.engine(self)
	boat.piloted = false
	boat.held = true
	boat.velocity = Vector2.ZERO
	boat.face = -1.0 if boat.turn < 0.0 else 1.0          # side on, whichever way it was looking
	boat.aim = 0.0 if boat.face > 0.0 else PI
	Letterbox.set_on(self, true)
	var ocean := get_tree().get_first_node_in_group("ocean") as Ocean
	ocean.hour = Ocean.DAWN + 16.0
	pad = Vector2(boat.global_position.x, -TOP)
	ship_pos = pad + Vector2(1300, -900)
	stand = pad + Vector2(-40, 0)
	Sfx.play_part(self, "wave", -12.0, 0.0, 2.0, 0.9)
	Sfx.play_part(self, "water_splash", 1.0, 0.08, 3.0, 0.8)
	Puff.burst(self, Vector2(pad.x, 0), Vector2(120, 6), 70, Color(0.85, 0.97, 1.0), 1.3, Vector2(120, 420), 70.0, 700.0, Vector2(3, 9), 0.9)
	home_zoom = player.base_zoom
	player.camera.offset = Vector2(0, -90)
	var t := create_tween()
	t.tween_interval(1.6)
	t.tween_callback(func() -> void:                         # out through the hatch in its back
		player.global_position = stand
		player.visible = true
		player.modulate.a = 0.0
		player.velocity = Vector2.ZERO
		if player.anim: player.anim.play("idle" if player.anim.sprite_frames and player.anim.sprite_frames.has_animation("idle") else "walk")
		riding = true)
	t.tween_property(player, "modulate:a", 1.0, 0.5)
	t.tween_callback(func() -> void: MiningState.say(self, "Air. Actual air.", true))
	t.tween_callback(func() -> void: zoom_to(0.62, 3.0))
	t.tween_interval(3.0)
	t.tween_callback(func() -> void:
		if ocean.calm:
			show_t = 0.0
			Sfx.play(self, TritusSfx.song(), -12.0)
			Sfx.play_part(self, "fish_splash", 0.0, 0.3, 0.0, 0.6)
			MiningState.say(self, "...There she is. And there's two of them with her now."))
	t.tween_interval(6.5 if ocean.calm else 0.6)
	t.tween_callback(func() -> void: MiningState.say(self, "They made a whole ocean to say sorry. Then they put that thing under it, to stop anyone finding out why."))
	t.tween_property(self, "beams", 1.0, 1.0).set_delay(3.5)
	t.parallel().tween_property(self, "ship_pos", pad + Vector2(180, -560), 5.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE).set_delay(3.5)
	t.tween_property(self, "lock", 1.0, 0.8)
	t.tween_property(self, "ship_pos", pad + Vector2(0, -520), 1.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		blow(true)
		blast.position = Vector2(pad.x, 0) - global_position
		blast.color = Color(0.8, 0.95, 1.0, 0.8))
	t.tween_property(self, "down", 1.0, 0.5)
	t.tween_property(self, "ship_pos", pad + Vector2(0, -176), 3.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void: zoom_to(0.8, 2.0))
	t.tween_property(self, "hatch", 1.0, 0.8)
	t.tween_callback(shadow)                                   # under them, going by
	t.tween_interval(1.5)
	t.tween_callback(func() -> void: MiningState.say(self, "...That's not one of hers.", true))
	t.tween_interval(1.5)
	t.tween_callback(func() -> void: player.player_visuals.scale.x = absf(player.player_visuals.scale.x) * (1.0 if ship_pos.x + point(L_HATCH).x > stand.x else -1.0))
	t.tween_method(func(u: float) -> void: stand.x = lerpf(pad.x - 40.0, ship_pos.x + point(L_HATCH).x, u), 0.0, 1.0, 0.45)
	t.tween_callback(func() -> void: if player.anim: player.anim.play("jump"))
	t.tween_method(func(u: float) -> void:
		stand.y = lerpf(pad.y, (ship_pos + point(L_HATCH)).y + 30.0, u)
		player.modulate.a = 1.0 - u, 0.0, 1.0, 0.7)
	t.tween_callback(func() -> void:
		player.visible = false
		riding = false
		MiningState.say(self, "It followed us up. GO! Get us off the water, GO!", true))
	t.tween_callback(func() -> void: zoom_to(0.52, 1.6))
	t.tween_property(self, "hatch", 0.0, 0.3)
	t.tween_property(self, "ship_pos", pad + Vector2(0, -520), 1.7).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: blow(false))
	t.parallel().tween_callback(breach).set_delay(0.25)
	t.tween_interval(0.74)
	t.tween_callback(seize)
	t.tween_method(dragged, 0.0, 1.0, 6.2)
	t.tween_callback(let_go)
	t.tween_method(func(u: float) -> void:                    # falling, turning over, and caught just over the waves
		ship_pos = pad + Vector2(lerpf(0.0, 620.0, u), lerpf(-250.0, -96.0, sin(minf(u * 1.6, 1.0) * PI / 2.0)))
		lean = lerpf(0.5, 0.0, u) * cos(u * 9.0), 0.0, 1.0, 1.7)
	t.tween_callback(func() -> void:
		skim = 1.0
		MiningState.say(self, "Come on, come on, UP! PULL UP!", true))
	t.tween_property(self, "back", 1.0, 0.4)
	t.parallel().tween_method(func(u: float) -> void:
		ship_pos = pad + Vector2(620.0 + 1300.0 * u * (0.5 + 0.5 * u), -96.0 - 10.0 * sin(u * 14.0))
		lean = 0.06 * sin(u * 11.0), 0.0, 1.0, 1.5)
	t.tween_callback(func() -> void:
		skim = 0.0
		climb_from = ship_pos)
	t.tween_property(self, "tilt", 1.0, 0.7)
	t.parallel().tween_callback(last_leap).set_delay(0.3)
	t.parallel().tween_method(func(u: float) -> void:
		ship_pos = climb_from + Vector2(1900.0 * (0.45 * u + 0.55 * u * u), -2500.0 * (0.35 * u + 0.65 * u * u))
		lean = 0.0
		down = 1.0 - u, 0.0, 1.0, 4.2)
	t.parallel().tween_property(player.camera, "zoom", player.camera.zoom * 0.8, 4.2)
	t.parallel().tween_callback(func() -> void: MiningState.say(self, "...Missed. You MISSED! ...Get me off this planet.", true)).set_delay(1.9)
	t.parallel().tween_callback(func() -> void:
		white_out()
		planet_mat.set_shader_parameter("surface", SEA_MAP)).set_delay(3.6)

# ---------------------------------------------------------------- the keeper, one last time
## It swims this way: f(u) is where its neck is, u 0..1 over `seconds`.
func swim(f: Callable, seconds: float) -> void:
	path = f
	path_for = seconds
	path_t = 0.0

func fresh(p: Vector2, way: float) -> void:
	beast.lay(p, way)
	beast.form = Warden.RAGING
	beast.z_index = 4
	beast.front.z_index = 7
	beast.glare = 0.0
	beast.gape = 0.3
	beast.lid = 1.0
	beast.choke = 0.0
	beast.burn = 0.0
	beast.ring = -1.0
	beast.lead(p, way)

func shadow() -> void:
	fresh(pad + Vector2(2100, 420), PI)
	beast.cry("deep_roar", -3.0, 3, 0.8, 0.0, 0.75)
	jolt = 0.25
	var a := pad + Vector2(2100, 420)
	swim(func(u: float) -> Vector2: return a + Vector2(-4200.0 * u, -70.0 * sin(u * PI)), 5.0)

func splash(x: float, big: float) -> void:
	splashes.append([x, 0.0, big])
	Puff.burst(sea, Vector2(x, 0), Vector2(170.0 * big, 10), int(110 * big), Color(0.88, 0.98, 1.0), 1.8, Vector2(260, 1100 * big), 46.0, 1000.0, Vector2(4, 16), 0.95)
	Sfx.play(self, Sfx.boom(), -13.0)
	Sfx.play_part(self, "wave", -12.0, 0.0, 2.5, 0.7)
	Sfx.play_part(self, "water_splash", -3.0 + 2.0 * big, 0.08, 3.0, 0.9 - 0.25 * minf(big, 1.6))
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void: Sfx.play_part(self, "fish_splash", -1.0, 0.35, 2.4, 0.75))      # what it threw up, coming down
	jolt = maxf(jolt, big)

## Up from right under them, through the boat.
func breach() -> void:
	var a := pad + Vector2(-330, 1750)
	fresh(a, -PI / 2.0)
	beast.roll = 1.0
	beast.gape = 1.0
	beast.glare = 1.0
	beast.cry("epic_roar", -5.0, 4, 0.0, 0.0, 0.85)
	var b := pad + Vector2(-70, -520 + 122 * Warden.SC + 40)
	swim(func(u: float) -> Vector2: return a.bezier_interpolate(a + Vector2(0, -700), b + Vector2(-60, 500), b, u), 0.95)
	get_tree().create_timer(0.62, false).timeout.connect(func() -> void:
		splash(pad.x - 60.0, 1.2)
		boat_loose = true
		boat_vel = Vector2(-520, -900)
		boat_spin = -4.2)

## The sickles shut on the ship.
func seize() -> void:
	held = true
	path_t = -1.0
	jolt = 1.4
	alarm = 1.0
	lean = 0.35
	Sfx.play(self, TritusSfx.bite(), -3.0)
	Sfx.play(self, Sfx.boom(), -12.0)
	Sfx.play(self, TritusSfx.sound("creak"), -6.0)
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void: if held: beast.cry("dragon_roar", -5.0, 4, 1.2, 3.4, 0.85))
	Puff.burst(sea, ship_pos, Vector2(150, 50), 60, Color(1.0, 0.75, 0.35), 0.9, Vector2(120, 620), 180.0, 600.0, Vector2(3, 8), 1.0)
	MiningState.say(self, "IT'S GOT THE SHIP!", true)

## u 0..1 while it hangs from the ship: down by jerks, a little back, down again, nearly into the sea; then the lamps.
func dragged(u: float) -> void:
	var was := ship_pos
	var pull := smoothstep(0.0, 0.62, u) + 0.05 * sin(u * 40.0) * (1.0 - u)
	ship_pos = pad + Vector2(sin(u * 17.0) * 46.0, lerpf(-520.0, -190.0, pull)) + Vector2(randf_range(-4, 4), randf_range(-4, 4))
	lean = 0.35 * sin(u * 13.0 + 1.2) * (1.0 - 0.4 * u) + randf_range(-0.02, 0.02)
	down = 1.0
	jolt = maxf(jolt, 0.35 + 0.3 * absf(sin(u * 20.0)))
	beast.gape = 0.12 + 0.05 * sin(u * 50.0)
	beast.glare = 1.0
	if int(u * 9.0) != int((u - 0.003) * 9.0): Puff.burst(sea, was + Vector2(randf_range(-160, 160), randf_range(-50, 50)), Vector2(10, 10), 14, Color(1.0, 0.8, 0.4), 0.7, Vector2(80, 420), 180.0, 700.0, Vector2(3, 7), 1.0)
	if u > 0.2 and not beast.told.has("weak"):
		beast.told["weak"] = true
		MiningState.say(self, "Full thrust! It's too heavy! It's pulling us under!", true)
		Sfx.play(self, TritusSfx.sound("creak"), -2.0)
	if u > 0.62 and not beast.told.has("lamps"):
		beast.told["lamps"] = true
		MiningState.say(self, "The light. It hates the light! Landing lamps, ALL of them, NOW!", true)
	if u > 0.8:
		if flare == 0.0: Sfx.play_part(self, "activate", -4.0)
		flare = clampf((u - 0.8) / 0.06, 0.0, 1.0)
		beast.burn = clampf((u - 0.82) / 0.16, 0.0, 1.0)

func let_go() -> void:
	held = false
	jolt = 1.2
	Sfx.play(self, TritusSfx.sound("shriek"), -4.0)
	beast.gape = 1.0
	beast.glare = 0.0
	var a := beast.global_position
	swim(func(u: float) -> Vector2: return a + Vector2(-760.0 * u, -230.0 * sin(minf(u * 2.2, 1.0) * PI) * (1.0 - u) + 1900.0 * u * u), 2.1)
	get_tree().create_timer(1.15, false).timeout.connect(func() -> void:
		splash(pad.x - 380.0, 1.6)
		beast.burn = 0.0)
	create_tween().tween_property(self, "flare", 0.0, 0.8)
	create_tween().tween_property(self, "alarm", 0.35, 2.0)

## Out of the sea again, right behind the ship, and its jaws shut a length short.
func last_leap() -> void:
	var a := climb_from + Vector2(-700, 1500)
	fresh(a, -1.2)
	beast.roll = 1.0
	beast.gape = 1.0
	beast.glare = 1.0
	beast.cry("epic_roar", -5.0, 4, 0.0, 0.0, 1.0)
	swim(func(u: float) -> Vector2:                           # an arc, out of the water and down into it again
		var s := u * 3.7
		return a + Vector2(425.0 * s, -1686.0 * s + 401.0 * s * s), 3.7)
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void: splash(a.x + 480.0, 1.5))
	get_tree().create_timer(1.55, false).timeout.connect(func() -> void:
		beast.gape = 0.0
		jolt = 0.8
		Sfx.play(self, TritusSfx.bite(), -3.0))
	create_tween().tween_property(self, "alarm", 0.0, 2.4)

func _process(delta: float) -> void:
	if active and film_time < 0.0:
		rise = move_toward(rise, 14.0, delta * 8.0)
		if boat_loose:
			boat_vel.y += (1500.0 if boat.global_position.y < 10.0 else -200.0) * delta
			if boat.global_position.y > 10.0: boat_vel = boat_vel.lerp(Vector2(0, 90), 1.0 - exp(-3.0 * delta))
			boat.global_position += boat_vel * delta
			boat.rotation += boat_spin * delta * (1.0 if boat.global_position.y < 10.0 else 0.15)
			if boat.global_position.y > 0.0 and boat_vel.y > 300.0:
				splash(boat.global_position.x, 0.5)
				boat_vel.y = 160.0
		else: boat.global_position.y = rise + sin(clock * 1.1) * 4.0
		if riding: player.global_position = stand + Vector2(0, sin(clock * 1.1) * 4.0 if stand.y > pad.y - 4.0 else 0.0)
		if show_t >= 0.0: show_t += delta
		if path_t >= 0.0:
			path_t += delta
			var u := minf(path_t / path_for, 1.0)
			var p: Vector2 = path.call(u)
			var ahead: Vector2 = path.call(minf(u + 0.02, 1.0)) - path.call(maxf(u - 0.02, 0.0))
			beast.lead(p, ahead.angle())
			if u >= 1.0: path_t = -1.0
		elif held:                                             # hanging from the ship: its skull just under it, looking up
			var way := -PI / 2.0 + 0.24 + 0.16 * sin(clock * 5.0)
			beast.lead(ship_pos - Vector2(108, 5 * signf(beast.roll)).rotated(way) * Warden.SC, way)
	var early := active and film_time < 0.0 and not player.visible and hatch <= 0.0 and down <= 0.0 and back <= 0.0 and not riding and climb_from == Vector2.ZERO and not held and path_t < 0.0
	global_position = Vector2.ZERO
	rotation = 0.0
	super(delta)
	if early: player.global_position = pad
	if not active or film_time >= 0.0:
		wash.color.a = 0.0
		if film_time > 0.4 and beast and beast.state != Warden.ASLEEP: beast.sleep()
		return
	global_position = ship_pos                                 # it rolls about its own middle
	rotation = lean
	if blast:
		blast.top_level = true
		blast.global_position = Vector2(pad.x, 0)
	if flare > 0.0: for l in lamps:
		l.energy = 3.0 * flare
		l.rotation = (beast.eye() - l.global_position).angle() - rotation
	jolt = move_toward(jolt, 0.0, delta * 0.9)
	if player.camera:
		player.camera.offset.y = lerpf(player.camera.offset.y, -120.0 if not held and path_t < 0.0 else 60.0, 0.5)
		player.camera.offset += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 34.0 * jolt * jolt
	wash.color = Color(1, 0.08, 0.04, 0.2 * alarm * (0.5 + 0.5 * sin(clock * 9.0))).lerp(Color(1, 1, 0.94, 0.55), flare * 0.6)
	for s: Array in splashes: s[1] += delta
	while not splashes.is_empty() and splashes[0][1] > 4.0: splashes.pop_front()
	sea.queue_redraw()

func beam_dir(i: int) -> Vector2:
	if flare > 0.0 and beast: return (beast.eye() - (ship_pos + point(L_LAMPS[i]).rotated(lean))).normalized().rotated(-lean)
	return super(i)

## What is thrown up out of the sea: a crown of water, and rings going out along the top of it. And her, a long way off.
func draw_sea() -> void:
	if not active or film_time >= 0.0: return
	if show_t >= 0.0: for i in 3: back_of(i)
	for s: Array in splashes:
		var t: float = s[1]
		var big: float = s[2]
		var fade := clampf(1.7 - t * 0.5, 0.0, 1.0)
		var wide := (170.0 + 280.0 * minf(t, 1.4)) * big
		var tall := maxf(980.0 * t - 560.0 * t * t, 0.0) * big
		for row in 2:                                        # a wall of water behind, a lower one in front of it
			var n := int(wide / 8.0)
			for k in range(-n, n + 1):
				var u := float(k) / n
				var rough := 0.62 + 0.2 * sin(u * 7.0 + row * 2.0 + s[0]) + 0.14 * sin(u * 23.0 + t * 3.0) + 0.16 * fposmod(sin((k + row * 31) * 12.9898) * 43758.5, 1.0)
				var h := snappedf(tall * rough * (0.5 + 0.5 * pow(absf(u), 1.5)) * sqrt(maxf(1.0 - pow(u, 4.0), 0.0)) * (1.0 if row == 0 else 0.6), 4.0)
				if h < 6.0: continue
				var x: float = snappedf(s[0] + u * wide * (1.0 if row == 0 else 0.86), 4.0)
				sea.draw_rect(Rect2(x, -h, 8, h + 14.0), Color(0.5, 0.76, 0.85, 0.75 * fade) if row == 0 else Color(0.7, 0.91, 0.95, 0.8 * fade))
				sea.draw_rect(Rect2(x, -h, 8, minf(h, 12.0 + 26.0 * fposmod(sin(k * 7.7) * 913.0, 1.0))), Color(0.96, 1.0, 1.0, 0.95 * fade))
				if k % 3 == 0: sea.draw_rect(Rect2(x, -h - 26.0 - 90.0 * fposmod(sin(k * 3.3 + row) * 517.0, 1.0), 8, 8), Color(0.94, 1.0, 1.0, 0.85 * fade))
		for k in range(-30, 31):
			var u := k / 30.0
			for j in 2:                                      # the swell running out from it
				var r: float = s[0] + signf(u) * (220.0 + (420.0 - j * 150.0) * t + absf(u) * 160.0) * big
				var hh := 26.0 * big * (1.0 - absf(absf(u) * 2.0 - 1.0)) * clampf(1.0 - t / 3.6, 0.0, 1.0)
				if hh > 2.0: sea.draw_rect(Rect2(snappedf(r, 4.0), -snappedf(hh, 2.0), 8, snappedf(hh, 2.0) + 8.0), Color(0.78, 0.95, 0.98, 0.7))
	if skim > 0.0 or (ship_pos.y > pad.y - 130.0 and lean != 0.0): for k in 72:       # its belly in the tops of the waves
		var x := ship_pos.x + 130.0 - k * 8.0
		var h := snappedf((78.0 - k * 1.0) * (0.45 + 0.3 * absf(sin(k * 0.31 - clock * 21.0)) + 0.3 * fposmod(sin(k * 12.9 + floorf(clock * 20.0)) * 437.0, 1.0)), 4.0)
		if h > 0.0:
			sea.draw_rect(Rect2(snappedf(x, 4.0), -h, 8, h + 8.0), Color(0.72, 0.92, 0.96, 0.75 - k * 0.009))
			sea.draw_rect(Rect2(snappedf(x, 4.0), -h, 8, 8), Color(1, 1, 1, 0.9 - k * 0.01))
	if beast and beast.state == Warden.LED: for i in range(1, Warden.LINKS):       # the water boiling where its body goes through it
		var a := beast.pts[i - 1]
		var b := beast.pts[i]
		if (a.y < 0.0) == (b.y < 0.0): continue
		var mid := lerpf(a.x, b.x, a.y / (a.y - b.y))
		for k in 44:
			var x := mid + (k - 22) * 8.0
			var h := snappedf(64.0 * (1.0 - absf(k - 22.0) / 23.0) * (0.4 + 0.35 * absf(sin(k * 0.5 + clock * 9.0)) + 0.4 * fposmod(sin(k * 9.7 + floorf(clock * 15.0)) * 437.0, 1.0)), 4.0)
			sea.draw_rect(Rect2(snappedf(x, 4.0), -h, 8, h + 14.0), Color(0.72, 0.92, 0.96, 0.8))
			sea.draw_rect(Rect2(snappedf(x, 4.0), -h, 8, 8), Color(1, 1, 1, 0.95))


## The three of them, a long way out: their backs rolling up out of the sea and under again.
func back_of(i: int) -> void:
	var big: float = [1.0, 0.42, 0.36][i]
	var t: float = show_t - [0.6, 1.5, 2.1][i]
	if t < 0.0 or t > 6.0: return
	var c := Vector2(pad.x - 760.0 + t * 95.0 - i * 90.0 * signf(big), 0.0)
	for k in 60:
		var u := k / 59.0
		var h := sin(u * PI) * 130.0 * big * sin(clampf((t - (1.0 - u) * 1.3) / 4.4, 0.0, 1.0) * PI)
		if h < 3.0: continue
		var x := c.x + (u - 0.5) * 620.0 * big
		var top := -roundf(h / 4.0) * 4.0
		var fin := 16.0 * big if k % 6 < 2 else 0.0
		sea.draw_rect(Rect2(snappedf(x, 4.0), top - fin, ceilf(11.0 * big / 4.0) * 4.0, -top + fin), Color8(38, 66, 84))
		sea.draw_rect(Rect2(snappedf(x, 4.0), top, ceilf(11.0 * big / 4.0) * 4.0, 4), Color8(118, 160, 168))
		if k % 5 == 0: sea.draw_rect(Rect2(snappedf(x, 4.0), top + 12.0 * big, 4, 4), Color(0.5, 1.0, 0.9))

func draw_shot() -> void:
	if film_time < ABOVE_END:
		super()
		return
	var size := get_viewport().get_visible_rect().size
	draw_departure(size, maxf(2.0, roundf(size.y / 250.0)))
	var t := film_time - ABOVE_END - 3.0
	var a := clampf(t / 0.8, 0.0, 1.0)
	if a <= 0.0: return
	var mid := Vector2(size.x / 2.0, size.y * 0.25)
	var half := roundf((FONT.get_string_size("MISSION COMPLETE", HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x * 0.5 + 40.0) * (1.0 - pow(1.0 - clampf(t / 1.0, 0.0, 1.0), 3.0)))
	for y: float in [-48.0, 12.0]: front_draw.draw_rect(Rect2(mid.x - half, roundf(mid.y + y), half * 2.0, 2), Color(0.5, 0.85, 1.0, 0.8 * a))
	for line: Array in [["MISSION COMPLETE", 50, 0.0, Color(0.92, 1.0, 1.0), a], ["THE DEEP ROAD CHARTED  -  TRITUS", 20, 38.0, Color(0.5, 0.85, 1.0), clampf((t - 0.7) / 0.6, 0.0, 1.0)]]:
		var x: float = mid.x - FONT.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1]).x / 2.0
		front_draw.draw_string(FONT, Vector2(x + 2.0, mid.y + line[2] + 2.0).round(), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color(0, 0, 0.05, 0.6 * line[4]))
		front_draw.draw_string(FONT, Vector2(x, mid.y + line[2]).round(), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color(line[3], line[4]))
