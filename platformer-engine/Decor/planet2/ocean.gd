class_name Ocean extends Node2D
## TRITUS's sea, its surface at y = 0. It draws the water and everything far off, turns the light down as the cadet goes
## deeper (and the headlamp up), names each new depth, muffles sound underwater, and runs the oxygen: the pack holds
## AIR seconds of it near the surface, less the deeper it is breathed. Air comes back at the surface and at vents.
## Everything dangerous down here takes air: call hurt().
## A day here goes by in DAY_LENGTH seconds: dusk, stars and a moon, dawn. The dark reaches down into the shallows.

signal zone_entered(index: int)

const PX_PER_M := 10.0
## Each depth: its name, where it starts (px down), and how fast the air goes there.
const ZONES := [["SUNLIT SHALLOWS", 0.0, 1.0], ["KELP FOREST", 620.0, 1.25], ["THE DIM", 1350.0, 1.6], ["THE DEEP CAVERN", 2260.0, 2.2]]
const AIR := 70.0
## The light at each depth.
const LIGHT := [[0.0, Color(1, 1, 1)], [500.0, Color(0.78, 0.95, 1.0)], [1100.0, Color(0.42, 0.66, 0.86)], [1700.0, Color(0.19, 0.28, 0.48)], [2300.0, Color(0.14, 0.2, 0.38)], [3000.0, Color(0.085, 0.13, 0.27)]]
## The day in seconds: light until DUSK, then the sky turns until NIGHT, dark until DAWN, light again at DAY_LENGTH.
const DUSK := 95.0
const NIGHT := 130.0
const DAWN := 200.0
const DAY_LENGTH := 235.0
const SKY_TOP := Color(0.33, 0.66, 0.76)              # by day, as on ARCADIA
const SKY_LOW := Color(0.8, 0.91, 0.86)
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")

## The sea's left and right ends (world x).
@export var edge := Vector2(60, 43400)
## Near the surface the way right ends here: on from there it is only through the cavern below.
@export var upper_end := 10400.0
@export var upper_depth := 1500.0

## The pack comes fitted for this planet: no depth limit, and faster in the water (the aquatics upgrade).
@export var aquatics := true

var song := false                  # the cadet has let the leviathan hear its young: it follows, it doesn't hunt
var calm := false                  # ... and has given it back
var player: Player
var air := AIR
var zone := -1
var seen := {}
var clock := 0.0
var under := 0.0                  # 0 out of the water .. 1 under it
var hurt_flash := 0.0
var card := ""
var place_tint := Color(0.48, 0.56, 0.61)     # ... and what light
var place_light := 0.0             # how much of its own light it has
var goal := ""                      # what the room the cadet is in wants (LabGoals)
var goal_shown := ""
var goal_a := 0.0
var room: SeaRoom                   # one of the quests' rooms, while the cadet is in it (SeaRoom): air to breathe, its own light
var place := ""                     # somewhere with a name of its own (the laboratory)
var card_t := 99.0
var warned := 0
var drowned := false
var leaking := 0.0                # the pack is punctured (seconds left)
var told_leak := false
var jet: CPUParticles2D             # the air pouring out of it
var sheltered := 0.0              # in a vent's bubbles: hunters leave the cadet be (seconds left)
var back: ColorRect
var back_mat: ShaderMaterial
var surface: ColorRect
var tint: CanvasModulate
var hour := 20.0                  # where in the day it is (seconds)
var times: TimeOfDay
var sky: Control                  # cuts the stars off at the horizon
var lamp: PointLight2D
var beam_size := Vector2.ONE
var safe_wait := 0.0
var aura: PointLight2D
var beam: Sprite2D                 # the headlamp's light hanging in the water
var aim := 0.0
var hud: Node2D
var waves: AudioStreamPlayer
var deep: AudioStreamPlayer
var hush: Array[AudioStreamPlayer] = []      # the sound of being under: two of the same, one fading in as the other ends
var hush_on := 0
var was_wet := -1                 # whether the cadet was in the water a moment ago (-1: not known)
var wet_rest := 0.0
var muffle: AudioEffectLowPassFilter

func _ready() -> void:
	add_to_group("ocean")
	var bl := CanvasLayer.new()
	bl.layer = -10
	add_child(bl)
	back = ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_mat = ShaderMaterial.new()
	back_mat.shader = preload("res://Decor/planet2/ocean_back.gdshader")
	back.material = back_mat
	back_mat.set_shader_parameter("clouds", preload("res://Assets/Planet1/clouds.png"))
	bl.add_child(back)
	times = TimeOfDay.new()
	add_child(times)
	sky = Control.new()
	sky.clip_contents = true
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl.add_child(sky)
	sky.add_child(NightSky.new())
	surface = ColorRect.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.z_index = 7
	surface.z_as_relative = false
	surface.size = Vector2(3200, 76)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://Decor/planet2/sea_surface.gdshader")
	surface.material = sm
	add_child(surface)
	tint = CanvasModulate.new()
	add_child(tint)
	var hl := CanvasLayer.new()
	hl.layer = 8
	add_child(hl)
	hud = Node2D.new()
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud.draw.connect(draw_hud)
	hl.add_child(hud)
	waves = loop("waves_ambience")
	deep = loop("cave_air")
	deep.pitch_scale = 0.55
	for i in 2:
		var h := AudioStreamPlayer.new()
		h.stream = Sfx.file("underwater")
		h.volume_db = -60.0
		add_child(h)
		hush.append(h)
	var bus := AudioServer.get_bus_index(Sfx.nature_bus())
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectLowPassFilter: muffle = AudioServer.get_bus_effect(bus, i)
	if muffle == null:
		muffle = AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(bus, muffle)
	for x: float in [edge.x, edge.y]:                 # the ends of the area
		var wall := StaticBody2D.new()
		wall.collision_layer = 255
		var c := CollisionShape2D.new()
		var b := WorldBoundaryShape2D.new()
		b.normal = Vector2.RIGHT if x == edge.x else Vector2.LEFT
		c.shape = b
		wall.add_child(c)
		wall.position.x = x
		add_child(wall)
	var lid := StaticBody2D.new()
	lid.collision_layer = 255
	var ls := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(80, upper_depth + 3000.0)
	ls.shape = box
	lid.add_child(ls)
	lid.position = Vector2(upper_end + 40.0, (upper_depth - 3000.0) / 2.0)
	add_child(lid)
	setup.call_deferred()

func _exit_tree() -> void:
	if muffle: muffle.cutoff_hz = 20500.0

func setup() -> void:                    # (once the whole level is there)
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var ground := get_tree().get_first_node_in_group("sea_floor") as SeaFloor
	if ground and ground.tex:
		back_mat.set_shader_parameter("heights", ground.tex)
		back_mat.set_shader_parameter("x0", ground.x0)
		back_mat.set_shader_parameter("step_px", SeaFloor.STEP)
		back_mat.set_shader_parameter("count", float(ground.hs.size()))
	lamp = PointLight2D.new()
	lamp.texture = preload("res://Assets/Planet1/lamp_cone.png")
	lamp.texture_scale = 2.4
	lamp.offset = Vector2(128.0 * lamp.texture_scale, 0)
	lamp.color = Color(1.0, 0.95, 0.84)
	aura = PointLight2D.new()
	aura.texture = preload("res://Assets/Planet1/cave_halo.png")
	aura.texture_scale = 4.6
	aura.color = Color(0.75, 0.9, 1.0)
	beam = Sprite2D.new()
	beam.texture = lamp.texture
	beam.offset = Vector2(128, 0)
	beam.scale = Vector2(2.2, 1.7)
	beam.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	beam.z_index = -2
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = glow
	jet = CPUParticles2D.new()
	jet.emitting = false
	jet.amount = 46
	jet.lifetime = 0.9
	jet.spread = 14.0
	jet.gravity = Vector2(0, -260)
	jet.initial_velocity_min = 150.0
	jet.initial_velocity_max = 260.0
	jet.damping_min = 160.0
	jet.damping_max = 240.0
	jet.scale_amount_min = 2.0
	jet.scale_amount_max = 6.0
	jet.color = Color(0.82, 0.95, 1.0, 0.85)
	jet.local_coords = false
	jet.z_index = 3
	for l in [lamp, aura, beam, jet]: player.add_child(l)
	if aquatics:
		player.base_aquatic = true
		player.aquatic = true
	beam_size = beam.scale
	add_to_group("suit_reserve")
	respawn_at(player.global_position + Vector2(0, 40))
	player.player_respawned.connect(func() -> void:
		air = AIR
		drowned = false)

func loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.looped(n)
	p.volume_db = -60.0
	p.bus = Sfx.nature_bus()
	add_child(p)
	p.play()
	return p

func depth() -> float:
	return maxf(player.global_position.y - 25.0, 0.0) if player else 0.0

static func light_at(y: float) -> Color:
	for i in range(1, LIGHT.size()):
		if y < LIGHT[i][0]: return (LIGHT[i - 1][1] as Color).lerp(LIGHT[i][1], clampf((y - LIGHT[i - 1][0]) / (LIGHT[i][0] - LIGHT[i - 1][0]), 0.0, 1.0))
	return LIGHT[LIGHT.size() - 1][1]

## Something hurt the cadet: that much air gone, and a shove away from it.
func hurt(cost: float, from: Vector2, shove := 420.0) -> void:
	if player == null or player.is_dead or not player.can_move or Field.domed > 0.0 or Field.safe_left > 0.0: return
	air = maxf(air - cost * lerpf(1.0, Field.drain(), 0.5), 0.0)
	hurt_flash = 1.0
	player.velocity = (player.global_position + Vector2(0, -25) - from).normalized() * shove
	Puff.burst(self, player.global_position + Vector2(0, -25), Vector2(10, 10), 16, Color8(200, 232, 255), 1.2, Vector2(60, 200), 180.0, -160.0, Vector2(3, 7), 0.8)
	Sfx.play(self, TritusSfx.bite(), -8.0)

## The pack is holed: it leaks for that long, or until the cadet breathes from a vent or gets out of the water.
func puncture(seconds: float) -> void:
	if player == null or player.is_dead or Field.domed > 0.0: return
	leaking = maxf(leaking, seconds)
	if not told_leak:
		told_leak = true
		MiningState.say(self, "It's holed the tank! Air's pouring out. A vent, or up to the surface, quickly.", true)

## Breathing from a vent.
func breathe(amount: float) -> void:
	leaking = 0.0
	air = minf(air + amount * Field.refill(), AIR)

## Air from the cadet's own kit (see Field); it stops a leak, too.
func suit_refill(share: float) -> bool:
	if player == null or not player.in_water: return false
	leaking = 0.0
	air = minf(air + AIR * share, AIR)
	return true

func respawn_at(p: Vector2) -> void:
	player.get_node("PlayerSpawnPoint").global_position = p

func _process(delta: float) -> void:
	if player and player.in_water and not player.is_dashing: player.can_dash_internal = true      # out here there is no floor to touch: a dash comes back by itself
	if player == null: return
	clock += delta
	var view := get_viewport().get_visible_rect().size
	var inv := get_canvas_transform().affine_inverse()
	var cam := inv * (view / 2.0)
	var zoom := get_canvas_transform().get_scale()
	back_mat.set_shader_parameter("cam", cam)
	back_mat.set_shader_parameter("view", view / zoom)
	surface.position = Vector2(roundf(cam.x / 2.0) * 2.0 - 1600.0, -14.0)
	surface.visible = cam.y - view.y / zoom.y / 2.0 < 80.0
	# the light
	var day := day_step(delta, view, cam, zoom.y)
	var c := light_at(maxf(cam.y, 0.0)) * day.lerp(Color.WHITE, clampf(cam.y / 1500.0, 0.0, 1.0))
	place_light = move_toward(place_light, 1.0 if place != "" else 0.0, delta * 0.7)
	c = c.lerp(place_tint, place_light)
	if room: c = room.light
	tint.color = c
	if lamp:
		var dark := clampf(1.0 - c.g, 0.0, 1.0)
		var on := smoothstep(0.3, 0.8, dark)
		lamp.energy = 1.35 * on
		aura.energy = 0.85 * on
		lamp.enabled = on > 0.0
		aura.enabled = on > 0.0
		var reach := Field.lamp_reach()
		if not is_equal_approx(lamp.texture_scale, 2.4 * reach):
			lamp.texture_scale = 2.4 * reach
			lamp.offset.x = 128.0 * lamp.texture_scale
			beam.scale = beam_size * reach
		var facing := signf(player.player_visuals.scale.x) if player.player_visuals.scale.x != 0.0 else 1.0
		var want := player.velocity.angle() if player.in_water and player.velocity.length() > 70.0 else (0.0 if facing > 0.0 else PI)
		aim = lerp_angle(aim, want, 1.0 - exp(-7.0 * delta))
		lamp.position = Vector2(0, -30)
		aura.position = Vector2(0, -25)
		lamp.rotation = aim
		beam.position = lamp.position
		beam.rotation = aim
		beam.modulate = Color(0.55, 0.8, 1.0, 0.17 * on)
	hurt_flash = move_toward(hurt_flash, 0.0, delta * 1.6)
	card_t += delta
	sheltered -= delta
	breathe_step(delta)
	zones()
	# sound: waves on top, a deep hush below
	under = move_toward(under, 1.0 if cam.y > 40.0 else 0.0, delta * 2.0)
	muffle.cutoff_hz = lerpf(20500.0, 700.0, sqrt(under))
	waves.volume_db = lerpf(-14.0, -34.0, under) - (8.0 if Letterbox.cutscene(self) else 0.0)
	hush_step(delta)
	splash_step(delta)
	deep.volume_db = lerpf(-60.0, -18.0, under * clampf(0.75 + cam.y / 8000.0, 0.0, 1.0))
	hud.queue_redraw()

## The recording ends in a fade, so the other one takes over before that.
const HUSH_END := 17.5
const HUSH_MIX := 2.5
func hush_step(delta: float) -> void:
	if under <= 0.0:
		for h in hush: if h.playing: h.stop()
		return
	var now := hush[hush_on]
	if not now.playing: now.play()
	if now.get_playback_position() > HUSH_END:
		hush_on = 1 - hush_on
		hush[hush_on].volume_db = -60.0
		hush[hush_on].play()
	var loud := lerpf(-40.0, -13.0, sqrt(under)) - (8.0 if Letterbox.cutscene(self) else 0.0)
	for i in 2:
		var h := hush[i]
		var on := db_to_linear(h.volume_db - loud)
		on = move_toward(minf(on, 1.0), 1.0 if i == hush_on else 0.0, delta / HUSH_MIX)
		h.volume_db = loud + linear_to_db(maxf(on, 0.001))
		if i != hush_on and on <= 0.0: h.stop()

## Into the water, or out of it.
func splash_step(delta: float) -> void:
	wet_rest -= delta
	if player == null: return
	var wet := int(player.in_water)
	if was_wet >= 0 and wet != was_wet and wet_rest <= 0.0 and player.visible and not player.is_dead and not Letterbox.busy(self) and absf(player.velocity.y) > 60.0:
		wet_rest = 0.5
		if wet and player.velocity.y > 260.0: Sfx.play_part(self, "water_splash", -2.0, 0.08, 2.0, 1.1)
		else: Sfx.play_part(self, "fish_splash", -5.0, 0.4, 0.9, 1.1)
	was_wet = wet

## Moves the day on, and the sky with it. The colour of its light.
func day_step(delta: float, view: Vector2, cam: Vector2, zoom: float) -> Color:
	if not Letterbox.cutscene(self): hour = fposmod(hour + delta, DAY_LENGTH)
	var p := 1.0                                       # TimeOfDay's: 1 day, 2 dusk, 3 night, 4 dawn, 5 day again
	if hour > DAWN: p = lerpf(3.0, 5.0, (hour - DAWN) / (DAY_LENGTH - DAWN))
	elif hour > NIGHT: p = 3.0
	elif hour > DUSK: p = lerpf(1.0, 3.0, (hour - DUSK) / (NIGHT - DUSK))
	times.pos = fposmod(p, 4.0)
	times.target = times.pos
	times.phase = posmod(int(roundf(p)), 4)
	var tops := TimeOfDay.TOPS.duplicate()
	var lows := TimeOfDay.HORIZONS.duplicate()
	tops[TimeOfDay.DAY] = SKY_TOP
	lows[TimeOfDay.DAY] = SKY_LOW
	var top := times.blend(tops)
	var low := times.blend(lows)
	var light := times.blend(TimeOfDay.TINTS)
	light.a = 1.0
	back_mat.set_shader_parameter("top_color", Vector3(top.r, top.g, top.b))
	back_mat.set_shader_parameter("horizon_color", Vector3(low.r, low.g, low.b))
	back_mat.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	# the sun: up out of the sea at dawn, over, and down into it at dusk
	var up_at := DAWN + 14.0
	var along := fposmod(hour - up_at, DAY_LENGTH) / (DAY_LENGTH - up_at + NIGHT - 12.0)
	back_mat.set_shader_parameter("sun", Vector2(lerpf(0.12, 0.9, along), sin(along * PI) * 330.0 - 20.0 if along < 1.0 else -400.0))
	sky.size = Vector2(view.x, clampf(view.y / 2.0 + (-46.0 - cam.y) * zoom, 0.0, view.y))
	sky.visible = sky.size.y > 0.0
	return light

## Second Wind underwater: a spot with air to spare and nothing big about is as good as firm ground.
func mark_safe(delta: float) -> void:
	safe_wait -= delta
	if safe_wait > 0.0 or not player.in_water or not player.can_move or player.is_dead or air < AIR * 0.5: return
	safe_wait = 1.0
	for d in get_tree().get_nodes_in_group("deep_one"): if (d as DeepOne).spine[0].distance_to(player.global_position) < 1500.0: return
	player.last_safe_position = player.global_position

func breathe_step(delta: float) -> void:
	if room:
		leaking = 0.0
		jet.emitting = false
		air = minf(air + AIR * 0.5 * delta, AIR)
		return
	mark_safe(delta)
	leaking = maxf(leaking - delta, 0.0) if player.in_water and not player.is_dead else 0.0
	jet.emitting = leaking > 0.0
	if leaking > 0.0:
		var facing := signf(player.player_visuals.scale.x) if player.player_visuals.scale.x != 0.0 else 1.0
		jet.position = Vector2(-facing * 16.0, -32.0)
		jet.direction = Vector2(-facing, -0.5)
	if player.is_dead or not player.in_water or Letterbox.busy(self):
		if not player.in_water and not player.is_dead: air = minf(air + AIR * 0.9 * Field.refill() * delta, AIR)
		return
	if player.global_position.y - 25.0 - player.water_top < 45.0:                                 # at the surface, or just under it
		air = minf(air + AIR * 0.7 * Field.refill() * delta, AIR)
		warned = 0
		return
	air = maxf(air - delta * (float(ZONES[maxi(zone, 0)][2]) + (3.2 if leaking > 0.0 else 0.0)) * Field.drain(), 0.0)
	if air > AIR * 0.5: warned = 0
	if warned == 0 and air < AIR * 0.3:
		warned = 1
		MiningState.say(self, "Air's running low. Up to the surface, or find a vent.", true)
	if air <= 0.0 and not drowned:
		if Field.shield_saves(player): return
		drowned = true
		player.die()

func zones() -> void:
	if room or depth() > 12000.0: return
	var z := 0
	for i in ZONES.size(): if depth() >= ZONES[i][1] - (0.0 if i > zone else 60.0): z = i
	if z == zone or Letterbox.cutscene(self): return
	zone = z
	if seen.has(z): return
	seen[z] = true
	title(ZONES[z][0])
	zone_entered.emit(z)

## A place's name across the screen for a few seconds.
func title(s: String) -> void:
	card = s
	card_t = 0.0

func text(at: Vector2, s: String, fs: int, c: Color) -> void:
	hud.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0.05, 0.6 * c.a))
	hud.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func draw_hud() -> void:
	var size := get_viewport().get_visible_rect().size
	var low := clampf(1.0 - air / (AIR * 0.3), 0.0, 1.0)
	if hurt_flash > 0.0: hud.draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.1, 0.15, 0.14 * hurt_flash))
	if low > 0.0:                                      # the edges of sight closing in
		var beat := 0.75 + 0.25 * sin(clock * 6.0)
		for i in 9:
			var k := (1.0 - i / 9.0) * low * beat
			var e := 16.0 * i
			hud.draw_rect(Rect2(e, e, size.x - e * 2.0, size.y - e * 2.0), Color(0, 0, 0.04, 0.5 * k), false, 16.0)
	if Letterbox.cutscene(self): return
	# the pack: oxygen and depth
	var at := Vector2(16, 16)
	hud.draw_rect(Rect2(at, Vector2(236, 66)), PixelUI.BG)
	hud.draw_rect(Rect2(at + Vector2(1, 1), Vector2(234, 64)), PixelUI.BORDER, false, 2.0)
	var col := PixelUI.TEAL if low <= 0.0 else (PixelUI.BAD if fmod(clock, 0.5) < 0.3 else PixelUI.TEXT)
	hud.draw_rect(Rect2(at, Vector2(4, 66)), col)
	text(at + Vector2(14, 22), "OXYGEN", 20, PixelUI.TEXT)
	var n := 12
	for i in n:
		var full := air / AIR * n > i
		hud.draw_rect(Rect2(at + Vector2(96 + i * 11, 10), Vector2(8, 12)), col if full else PixelUI.BORDER_DIM)
	text(at + Vector2(14, 50), "%d M" % (room.metres if room else int(depth() / PX_PER_M)), 20, PixelUI.GOLD)
	text(at + Vector2(96, 50), (room.title if room else (place if place != "" else ZONES[maxi(zone, 0)][0])), 10, PixelUI.TEXT_DIM)
	if leaking > 0.0:                                  # the pack is holed
		hud.draw_rect(Rect2(at + Vector2(0, 72), Vector2(236, 26)), PixelUI.BG)
		hud.draw_rect(Rect2(at + Vector2(0, 72), Vector2(4, 26)), PixelUI.BAD)
		hud.draw_rect(Rect2(at + Vector2(4, 94), Vector2(232.0 * leaking / 8.0, 4)).intersection(Rect2(at, Vector2(236, 98))), PixelUI.BAD)
		text(at + Vector2(14, 91), "PACK LEAKING", 20, PixelUI.BAD if fmod(clock, 0.4) < 0.25 else PixelUI.TEXT)
	# what this room wants
	if goal != goal_shown and goal_a <= 0.0: goal_shown = goal
	goal_a = move_toward(goal_a, 1.0 if goal == goal_shown and goal != "" else 0.0, get_process_delta_time() * 3.0)
	if goal_a > 0.0 and goal_shown != "":
		var gw := roundf(FONT.get_string_size(goal_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) + 44.0
		var box := Rect2(roundf((size.x - gw) / 2.0), 16, gw, 32)
		hud.draw_rect(box, Color(PixelUI.BG, 0.86 * goal_a))
		hud.draw_rect(box, Color(PixelUI.BORDER, 0.9 * goal_a), false, 2.0)
		for q: Array in [[0.0, 2.0], [2.0, 6.0], [4.0, 10.0], [6.0, 6.0], [8.0, 2.0]]: hud.draw_rect(Rect2(box.position.x + 12.0 + q[0], 32.0 - q[1] / 2.0, 2, q[1]), Color(PixelUI.GOLD, goal_a))
		text(box.position + Vector2(30, 23), goal_shown, 20, Color(PixelUI.TEXT, goal_a))
	# the name of a new depth
	if card_t < 4.5:
		var a := clampf(card_t / 0.5, 0.0, 1.0) * clampf((4.5 - card_t) / 0.8, 0.0, 1.0)
		var mid := Vector2(size.x / 2.0, size.y * 0.26)
		var w := FONT.get_string_size(card, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var half := roundf((w * 0.5 + 30.0) * (1.0 - pow(1.0 - clampf(card_t / 0.8, 0.0, 1.0), 3.0)))
		text(mid - Vector2(w / 2.0, 0), card, 40, Color(0.92, 1.0, 1.0, a))
		for y: float in [-40.0, 12.0]: hud.draw_rect(Rect2(mid.x - half, roundf(mid.y + y), half * 2.0, 2), Color(0.45, 0.85, 1.0, 0.8 * a))
