class_name PeakRegion extends Node2D
## The peaks: while the player is up here the world below goes away and a blizzard takes over. Snow drives across the
## screen, gusts come howling down the mountain (warned a moment before) and shove the cadet back down the slope, and
## the cold eats at the suit's heat. Only the old builders' shelters warm it again; out of the wind (behind a rock, in an
## alcove) it drains no faster than usual, but nowhere else stops it. At zero the cadet freezes and goes back to the
## last shelter. Lightning lights the peaks now and then.

@export var area := Rect2()
@export var tint: NodePath
@export var outside: Array[NodePath] = []
@export var inside_only: Array[NodePath] = []
## The sky behind the mountains, flashed by the lightning.
@export var sky: NodePath
@export var light := Color(0.6, 0.66, 0.8)
## Warm: out of the wind, and the heat comes back.
@export var shelters: Array[Rect2] = []
## Out of the wind only.
@export var lees: Array[Rect2] = []
## Deep, soft snow: wading through it is slow.
@export var deep_snow: Array[Rect2] = []
## Inside the mountain (its secret places): no storm, no wind, no edge to fall off, and warm.
@export var indoors: Array[Rect2] = []
## Set by the ship pickup: no more gusts, and the suit keeps warm (it's a cutscene now).
var calm := false
## Open air: anyone in here has gone over the edge.
@export var drops: Array[Rect2] = []
## Falling below this (world y) is death.
@export var kill_y := 0.0
@export var drain := 3.2
@export var gust_drain := 7.0
@export var warm_rate := 32.0
@export var gust_push := 270.0
@export var gust_gap := Vector2(5.0, 9.0)
@export var gust_length := Vector2(2.2, 3.4)

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const WARN := 1.6

var inside := false
var player: Player
var heat := 100.0
var gust := 0.0
var gust_timer := 5.0
var gust_left := 0.0
var flash := 0.0
var thunder_timer := 4.0
var shake := 0.0
var told_cold := false
var told_gust := false
var wading := false
var storm: CanvasLayer
var snow: CPUParticles2D
var streaks: CPUParticles2D
var whiteout: ColorRect
var frost: TextureRect
var flash_rect: ColorRect
var hud: CanvasLayer
var meter: Node2D
var wind: AudioStreamPlayer
var clock := 0.0

func _ready() -> void:
	process_priority = 100              # after the time of day, so the storm's light wins
	process_physics_priority = 100      # after the player has moved: then the wind shoves it
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	player.player_respawned.connect(func() -> void:
		heat = 100.0
		told_cold = false)
	build_storm()
	build_hud()
	wind = AudioStreamPlayer.new()
	wind.stream = Sfx.roar()
	wind.bus = Sfx.nature_bus()
	wind.pitch_scale = 0.5
	wind.volume_db = -60.0
	add_child(wind)
	set_inside(false)

func build_storm() -> void:
	storm = CanvasLayer.new()
	storm.layer = 2
	add_child(storm)
	var size := get_viewport().get_visible_rect().size
	whiteout = ColorRect.new()
	whiteout.color = Color(0.82, 0.88, 1.0, 0.1)
	whiteout.set_anchors_preset(Control.PRESET_FULL_RECT)
	whiteout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	storm.add_child(whiteout)
	snow = flakes(size, 700, 2.6, Vector2(520, 900), Vector2(1.5, 4.0), Color(1, 1, 1, 0.85), null)
	var streak_img := Image.create(2, 14, false, Image.FORMAT_RGBA8)
	streak_img.fill(Color(1, 1, 1, 0.7))
	streaks = flakes(size, 160, 0.9, Vector2(1300, 1900), Vector2(1.0, 2.0), Color(1, 1, 1, 0.0), ImageTexture.create_from_image(streak_img))
	streaks.particle_flag_align_y = true
	# frost creeping in from the edges of the view as the suit gets colder
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.93, 1.0, 0.0))
	g.set_color(1, Color(0.85, 0.93, 1.0, 1.0))
	g.add_point(0.55, Color(0.85, 0.93, 1.0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	gt.width = 256
	gt.height = 256
	frost = TextureRect.new()
	frost.texture = gt
	frost.stretch_mode = TextureRect.STRETCH_SCALE
	frost.set_anchors_preset(Control.PRESET_FULL_RECT)
	frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frost.modulate.a = 0.0
	storm.add_child(frost)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(0.9, 0.95, 1.0, 0.0)
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	storm.add_child(flash_rect)

## Snow blowing across the whole screen, from the right (down the mountain).
func flakes(size: Vector2, amount: int, life: float, speed: Vector2, scale_range: Vector2, color: Color, tex: Texture2D) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = Vector2(size.x * 0.75, size.y * 0.5)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x * 0.6, size.y * 0.65)
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.direction = Vector2(-1, 0.28)
	p.spread = 9.0
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector2(0, 90)
	p.scale_amount_min = scale_range.x
	p.scale_amount_max = scale_range.y
	p.color = color
	p.texture = tex
	storm.add_child(p)
	return p

func build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 12
	add_child(hud)
	meter = Node2D.new()
	meter.position = Vector2(28, 28)
	meter.draw.connect(draw_meter)
	hud.add_child(meter)

## The suit's heat: a bar going from warm orange to icy blue, shaking when it's low; "GUST" flashing when one's coming.
func draw_meter() -> void:
	if Letterbox.cutscene(self): return
	var k := heat / 100.0
	var jitter := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (2.0 if k < 0.3 else 0.0)
	meter.draw_string(FONT, Vector2(0, 12) + jitter, "SUIT HEAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.95, 1.0))
	var bar := Rect2(Vector2(0, 22) + jitter, Vector2(240, 16))
	meter.draw_rect(bar.grow(3), Color(0.05, 0.06, 0.1, 0.85))
	var c := Color(0.55, 0.8, 1.0).lerp(Color(1.0, 0.6, 0.25), k)
	if k < 0.3 and fmod(clock, 0.5) < 0.25: c = Color(1.0, 0.25, 0.2)
	meter.draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), c)
	for i in range(1, 10): meter.draw_rect(Rect2(bar.position + Vector2(bar.size.x * i / 10.0, 0), Vector2(2, bar.size.y)), Color(0.05, 0.06, 0.1, 0.6))
	var warm := in_any(shelters, player.global_position) or (2 in Field.found and sheltered())
	if warm: meter.draw_string(FONT, Vector2(252, 36), "WARMING", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.7, 0.35))
	if gust_left <= 0.0 and gust_timer < WARN and fmod(clock, 0.3) < 0.18:
		meter.draw_string(FONT, Vector2(0, 66), "!! GUST INCOMING", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.85, 0.4))
	elif gust > 0.3:
		meter.draw_string(FONT, Vector2(0, 66), "<<< GUST", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.8, 0.9, 1.0))

func set_inside(v: bool) -> void:
	inside = v
	storm.visible = v
	hud.visible = v
	for p in inside_only:
		var n := get_node_or_null(p)
		if n: n.set("visible", v)
	if v:
		wind.play()
	else:
		wind.stop()
		set_wading(false)

func in_any(rects: Array[Rect2], at: Vector2) -> bool:
	for r in rects:
		if r.has_point(at): return true
	return false

func sheltered() -> bool:
	var at := player.global_position + Vector2(0, -20)
	return in_any(shelters, at) or in_any(lees, at) or in_any(indoors, at)

func say(text: String) -> void:
	MiningState.say(self, text)

func _process(delta: float) -> void:
	if player == null: return
	clock += delta
	var now := area.has_point(player.global_position)
	if now != inside: set_inside(now)
	if not inside: return
	for p in outside:
		var n := get_node_or_null(p)
		if n: n.set("visible", false)
	var home := in_any(indoors, player.global_position + Vector2(0, -20))
	storm.visible = not home
	if home:
		heat = minf(heat + warm_rate * delta, 100.0)
		gust = 0.0
		gust_left = 0.0
		wind.volume_db = move_toward(wind.volume_db, -40.0, delta * 30.0)
		var cm := get_node_or_null(tint) as CanvasModulate
		if cm: cm.color = light
		if player.camera: player.camera.offset = Vector2.ZERO
		frost.modulate.a = 0.0
		meter.queue_redraw()
		return
	weather(delta)
	var lee := sheltered()
	if in_any(shelters, player.global_position + Vector2(0, -20)):
		heat = minf(heat + warm_rate * delta, 100.0)
	elif lee and 2 in Field.found and player.can_move and not player.is_dead:
		heat = minf(100.0, heat + warm_rate * 0.4 * delta)
	elif player.can_move and not player.is_dead and not calm:
		heat -= (gust_drain if gust > 0.3 and not lee else drain) * delta * Upgrades.get_multiplier("thermal_lining")
		if heat < 35.0 and not told_cold:
			told_cold = true
			say("Can't feel my fingers... I need to find shelter, fast.")
		if heat <= 0.0:
			if player.expedition:
				player.expedition.hurt()
				heat = 20.0
			else:
				heat = 0.0
				player.die()
	if (player.global_position.y > kill_y or in_any(drops, player.global_position)) and not player.is_dead and player.can_move: player.die()
	frost.modulate.a = pow(clampf(1.0 - heat / 100.0, 0.0, 1.0), 1.4) * 0.95
	meter.queue_redraw()

func weather(delta: float) -> void:
	if calm:
		gust_left = 0.0
		gust_timer = maxf(gust_timer, 5.0)
	# gusts: a warning, then a few seconds of wind fit to knock you off a ledge
	if gust_left > 0.0:
		gust_left -= delta
		gust = move_toward(gust, 1.0, delta * 2.5)
	else:
		gust = move_toward(gust, 0.0, delta * 1.2)
		gust_timer -= delta
		if gust_timer <= 0.0:
			gust_left = randf_range(gust_length.x, gust_length.y)
			if inside and not calm: Sfx.play_part(self, "wind", -4.0, 0.0, 0.0, randf_range(0.55, 0.75), Sfx.nature_bus())
			gust_timer = randf_range(gust_gap.x, gust_gap.y)
			if not told_gust:
				told_gust = true
				say("This wind's going to throw me off the mountain! Get behind something!")
	var rising := clampf(1.0 - gust_timer / WARN, 0.0, 1.0) if gust_left <= 0.0 else 0.0
	snow.speed_scale = 1.0 + 1.3 * gust
	streaks.color = Color(1, 1, 1, 0.75 * gust)
	whiteout.color.a = 0.08 + 0.32 * gust + 0.05 * sin(clock * 0.7)
	wind.volume_db = lerpf(-16.0, -3.0, maxf(gust, rising * 0.5))
	wind.pitch_scale = 0.45 + 0.25 * gust
	# lightning: a flash over everything, the peaks lit, thunder a moment later
	thunder_timer -= delta
	if thunder_timer <= 0.0:
		thunder_timer = randf_range(4.0, 11.0)
		flash = 1.0
		var delay := randf_range(0.2, 1.1)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if inside:
				Sfx.play(self, Sfx.boom(), -8.0)
				shake = 0.6)
	flash = maxf(flash - delta * 3.5, 0.0)
	var f := flash * (0.6 + 0.4 * sin(clock * 60.0))
	flash_rect.color.a = 0.35 * f
	var cm := get_node_or_null(tint) as CanvasModulate
	if cm: cm.color = light.lerp(Color(1, 1, 1), f)
	var s := get_node_or_null(sky) as CanvasItem
	if s: s.modulate = Color(1, 1, 1).lerp(Color(1.8, 1.8, 2.0), f)
	shake = maxf(shake - delta * 1.5, 0.0)
	if player.camera and player.can_move: player.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (shake * 6.0 + gust * 2.5)

func _physics_process(delta: float) -> void:
	if not inside or player == null or player.is_dead or not player.can_move: return
	set_wading(in_any(deep_snow, player.global_position))
	if gust > 0.05 and not sheltered():
		player.move_and_collide(Vector2(-gust_push * gust * delta, 0))

## Wading through deep snow: half speed, and a heave to get out of it.
func set_wading(v: bool) -> void:
	if v == wading or player == null: return
	wading = v
	player.terrain_slow = 0.5 if v else 1.0
	player.update_movement_stats()
