class_name EndingCutscene extends CanvasLayer
@warning_ignore_start("shadowed_variable")
## The tutorial's ending, about 10 seconds away from play. It starts by itself when the Narrator starts `line`:
## a suit check (the oxygen / electronics pack locks on, fills up and powers the visor, the readout ticks each one
## off and the rank turns from cadet to explorer), then an airlock opens over Earth and the cadet walks out.
## From right behind, the cadet looks out at a distant galaxy and its planets. Last, the ship streaks past and leaves
## the new rank written in its wake: ARRO EXPLORER. Escape skips it.
## Then next_scene loads; with no next_scene set, the player gets control back.

@export var line: VoiceLine
@export_file("*.tscn") var next_scene := ""
@export_group("Timing (seconds into the line)")
@export var check_at := 2.3       # "You are now ready...": close-up, the pack slides in
@export var lock_at := 2.7        # it clicks into place, lights and gauges come on
@export var power_at := 3.75      # power reaches the visor, eyes open
@export var airlock_at := 5.0     # "Go out to the stars..."
@export var walk_at := 5.5
@export var walk_time := 1.4
@export var view_at := 7.0        # cut to the view from behind
@export var rank_at := 4.3        # "...an ARRO explorer": the rank on the readout changes
@export var card_at := 9.5        # cut to the title card
@export var fade_at := 12.9
@export var fade_time := 0.6

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const NEBULA := preload("res://Ship/nebula.png")
const EARTH := preload("res://Ship/earth_map.png")
const CLOUDS := preload("res://Assets/Planet1/arcadia_clouds.png")
const SPHERE := preload("res://Decor/planet1/planet_sphere.gdshader")
const SHIP := preload("res://Assets/Planet1/ship_tilt_0.png")
const SHIP_MAINS := [Vector2(15, 45), Vector2(23, 60), Vector2(32, 26)]
const PORTRAIT := preload("res://Cutscenes/cadet_portrait.png")
const PACK := preload("res://Cutscenes/cadet_pack.png")
const VISOR_RING := preload("res://Cutscenes/cadet_visor_ring.png")
const CADET_BACK := preload("res://Cutscenes/cadet_back.png")
const GALAXY := preload("res://Ship/galaxy_soft.png")
const OCEAN_PLANET := preload("res://Cutscenes/planet_ocean.png")
const FOREST_PLANET := preload("res://Cutscenes/planet_forest.png")
const RINGED_PLANET := preload("res://Cutscenes/planet_ringed.png")
const RED_PLANET := preload("res://Cutscenes/planet_red.png")
const MOON := preload("res://Cutscenes/planet_moon.png")
const WALL := preload("res://Assets/SpaceTiles.png")
const PANELS := preload("res://Assets/New Piskel (5).png")
const FLOOR := preload("res://Assets/New Piskel (5) (1).png")
const FLOOR_COLOR := Color8(165, 143, 142)
const FLOOR_SHADOW := Color8(126, 107, 106)
const HAZARD := Color8(255, 235, 59)
const HAZARD_DARK := Color8(60, 61, 54)
const EYE := Color8(227, 111, 47)
const EYE_LIT := Color8(255, 158, 84)
const OXYGEN := Color(0.36, 0.86, 1.0)
const LED := Color8(84, 224, 120)
const LED_RED := Color8(236, 62, 52)
const ROOM_LIGHT := Color(1.22, 1.22, 1.22)   # the facility is brightly lit
const ROOM_DIM := Color(0.40, 0.42, 0.48)     # out-of-focus room behind the close-up
const DOOR_TINT := Color(0.36, 0.38, 0.43)
const U := 5.0                    # portrait pixels per pixel of the player sprite
const VIEW_PIXEL := 8.0           # size of one pixel in the last shot: big and chunky
const BAR := 62.0
const LEDGE := 192.0              # how far the floor continues outside the airlock

@onready var stage: Node2D = $Stage
var sky: Node2D                   # space, behind the stage: stars, nebula, and Earth below the airlock
var globe: ColorRect
var vignette: GradientTexture2D
var stars: Array[Vector3] = []
var narrator: Node
var engine_snd: AudioStreamPlayer
var player: Player
var time := -1.0
var line_done := false
var ending := false
var black := 0.0
var old_zoom := 1.0

func _ready() -> void:
	visible = false
	stage.draw.connect(_draw_stage)
	sky = Node2D.new()
	sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sky.draw.connect(draw_sky)
	add_child(sky)
	move_child(sky, 0)
	globe = ColorRect.new()
	globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	globe.material = ShaderMaterial.new()
	globe.material.shader = SPHERE
	var look := {"surface": EARTH, "clouds": CLOUDS, "atmosphere": Color(0.5, 0.78, 1.0), "sun": Vector3(0.55, -0.7, 0.4), "flow": Vector2(-1, 0)}
	for k: String in look: globe.material.set_shader_parameter(k, look[k])
	add_child(globe)
	move_child(globe, 1)
	vignette = GradientTexture2D.new()
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(0.5, 0.5)
	vignette.fill_to = Vector2(1.05, 1.05)
	vignette.gradient = Gradient.new()
	vignette.gradient.offsets = PackedFloat32Array([0.45, 1.0])
	vignette.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0.04, 0.75)])
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in 170: stars.append(Vector3(r.randf(), r.randf(), pow(r.randf(), 2.0)))
	set_process(false)
	hook.call_deferred()

func hook() -> void:
	narrator = get_tree().get_first_node_in_group("narrator")
	if narrator == null: return
	narrator.line_started.connect(func(other: VoiceLine): if other == line: play())
	narrator.line_finished.connect(func(other: VoiceLine): if other == line: line_done = true)

func play() -> void:
	if time >= 0.0: return
	time = 0.0
	add_to_group("cutscene")   # hides the HUD and keeps the shop shut meanwhile
	player = get_tree().get_first_node_in_group("player")
	if player:
		old_zoom = player.base_zoom
		player.base_zoom = old_zoom * 1.35   # the player's camera eases in by itself
	visible = true
	set_process(true)

func _process(delta: float) -> void:
	time += delta
	var was := time - delta
	if time >= check_at and was < check_at and not ending:
		if player:
			player.can_move = false
			player.can_die = false
	if not ending: black = clampf((time - fade_at) / fade_time, 0.0, 1.0)
	if not ending: sounds(was)
	place_globe()
	sky.visible = time >= airlock_at and not ending
	sky.queue_redraw()
	stage.queue_redraw()
	# never cut the voice off with a scene change; without one, play resumes right away
	if not ending and black >= 1.0 and (line_done or next_scene == ""): finish()

func at(moment: float, was: float) -> bool:
	return was < moment and time >= moment

func sounds(was: float) -> void:
	if at(lock_at, was): Sfx.play(self, Sfx.knock(), -4.0)
	if at(power_at, was): Sfx.play_part(self, "activate", -12.0)
	if at(rank_at, was): Sfx.play(self, ShipSfx.blip(1320.0), -16.0)
	if at(airlock_at, was): Sfx.play(self, Sfx.knock(), -8.0)
	if at(card_at, was): engine_snd = Sfx.engine(self)
	if engine_snd: Sfx.engine_to(engine_snd, clampf(1.0 - absf(time - card_at - 0.8) / 0.9, 0.0, 1.0), get_process_delta_time())

func _unhandled_input(event: InputEvent) -> void:
	if time < 0.0 or ending or time >= fade_at or not event.is_action_pressed("ui_cancel"): return
	get_viewport().set_input_as_handled()
	if player: player.can_move = false
	if narrator: narrator.clear()
	line_done = true
	time = fade_at

func finish() -> void:
	ending = true
	if next_scene != "":
		await get_tree().create_timer(0.5).timeout
		get_tree().change_scene_to_file(next_scene)
		return
	if player:
		player.base_zoom = old_zoom
		player.can_move = true
		player.can_die = true
	var tween := create_tween()
	tween.tween_property(self, "black", 0.0, 0.8)
	await tween.finished
	visible = false
	set_process(false)

# ---------------------------------------------------------------- drawing
func _draw_stage() -> void:
	var screen := stage.get_viewport_rect().size
	if not ending:
		if time >= card_at: draw_card(screen, time - card_at)
		elif time >= view_at: draw_view(screen, time - view_at)
		elif time >= airlock_at: draw_airlock(screen, time - airlock_at)
		elif time >= check_at: draw_systems_check(screen)
		if time >= check_at:
			stage.draw_set_transform(Vector2.ZERO)
			if time < card_at: stage.draw_texture_rect(vignette, Rect2(Vector2.ZERO, screen), false)
			var blink := maxf(cut(airlock_at), maxf(cut(view_at), cut(card_at)))     # a soft dip between the shots
			if blink > 0.0: stage.draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, blink))
	var bar := BAR * ease_out(time / 0.5) * (black if ending else 1.0)
	stage.draw_set_transform(Vector2.ZERO)
	stage.draw_rect(Rect2(0, 0, screen.x, bar), Color.BLACK)
	stage.draw_rect(Rect2(0, screen.y - bar, screen.x, bar), Color.BLACK)
	if not ending and time < fade_at: write("ESC - SKIP", Vector2(screen.x - 88.0, 24.0), 10, Color(1, 1, 1, 0.45))
	if black > 0.0: stage.draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, black))

func ease_out(x: float) -> float: return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)

func cut(moment: float) -> float: return clampf(1.0 - absf(time - moment) / 0.16, 0.0, 1.0)

func write(text: String, at_: Vector2, px: int, col: Color, centred := false) -> void:
	if centred: at_.x -= FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2.0
	stage.draw_string(FONT, at_.round() + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, 0.5 * col.a))
	stage.draw_string(FONT, at_.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

# ---------------------------------------------------------------- space
## Deep blue space with a nebula, in pixels as big as the shot's own.
func draw_sky() -> void:
	var screen := stage.get_viewport_rect().size
	var px := VIEW_PIXEL * 0.5 if time >= view_at and time < card_at else 3.0
	var drift := (time - airlock_at) * -5.0
	if time >= card_at: drift = (time - card_at) * -14.0
	for i in 16: sky.draw_rect(Rect2(0, screen.y * i / 16.0, screen.x, screen.y / 16.0 + 1.0), Color8(7, 9, 24).lerp(Color8(24, 26, 62), pow(i / 15.0, 1.5)))
	var k := maxf(screen.x / NEBULA.get_width(), screen.y / NEBULA.get_height()) * 1.3
	sky.draw_texture_rect(NEBULA, Rect2(Vector2(-screen.x * 0.12 + drift * 0.4, -screen.y * 0.12), NEBULA.get_size() * k), false, Color(1.2, 1.1, 1.3, 1.0))
	for s in stars:
		var p := Vector2(fposmod(s.x * screen.x + drift * (0.4 + s.z * 1.6), screen.x), s.y * screen.y)
		p = (p / px).floor() * px
		var tw := 0.55 + 0.45 * sin(time * (0.8 + s.z * 2.5) + s.x * 50.0)
		sky.draw_rect(Rect2(p, Vector2(px, px)), Color(0.88, 0.94, 1.0, (0.3 + 0.7 * s.z) * tw))
		if s.z > 0.86:
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: sky.draw_rect(Rect2(p + d * px, Vector2(px, px)), Color(0.7, 0.85, 1.0, 0.4 * tw))
	if time >= view_at and time < card_at:              # a shooting star, over the galaxy
		var u := (time - view_at - 0.9) / 0.7
		if u > 0.0 and u < 1.0:
			for i in 12:
				var q := screen * Vector2(0.2, 0.12) + Vector2(1.0, 0.36) * (u * 620.0 - i * px * 1.6)
				sky.draw_rect(Rect2((q / px).floor() * px, Vector2(px, px)), Color(1, 1, 1, (1.0 - i / 12.0) * (1.0 - u)))

## Earth, huge, filling the space under the airlock.
func place_globe() -> void:
	globe.visible = not ending and time >= airlock_at and time < view_at
	if not globe.visible: return
	var screen := stage.get_viewport_rect().size
	var cells := roundf(screen.y * 1.9 / 3.0)
	globe.size = Vector2(cells, cells) * 3.0
	globe.position = ((screen * Vector2(0.93, 1.42) - Vector2(26.0, 12.0) * (time - airlock_at) - globe.size / 2.0) / 3.0).round() * 3.0
	globe.material.set_shader_parameter("pixels", cells)
	globe.material.set_shader_parameter("room", 1.0 + 6.0 / cells)
	globe.material.set_shader_parameter("spin", time * 0.02)

# ---------------------------------------------------------------- the shots
func draw_systems_check(screen: Vector2) -> void:
	# start tight on the pack, then glide over to the visor as the power gets there
	var pan := smoothstep(lock_at + 0.55, power_at + 0.1, time)
	var zoom := lerpf(5.4, 3.5, pan) + 0.1 * (time - check_at)
	var focus := Vector2(34, 66).lerp(Vector2(80, 62), pan)
	var since_lock := time - lock_at
	var bump := Vector2(3.0, 0.5) * maxf(0.0, 1.0 - since_lock / 0.18) if since_lock >= 0.0 else Vector2.ZERO
	var origin := Vector2(screen.x * lerpf(0.5, 0.41, pan), screen.y * 0.46) + (bump - focus) * zoom      # leaving room for the readout
	# the facility wall behind, moving a little less than the cadet
	var back := zoom * 0.75
	stage.draw_set_transform(Vector2(screen.x * 0.5, screen.y * 0.46) - focus * back * 0.5, 0.0, Vector2(back, back))
	tiles(WALL, Rect2(0, 16, 32, 96), Rect2(-256, -192, 640, 480), ROOM_DIM)
	# a warm work light on the wall, sweeping past as the pack goes on
	stage.draw_set_transform(Vector2.ZERO)
	var lamp := screen.x * lerpf(-0.2, 1.1, smoothstep(check_at - 0.4, airlock_at, time))
	for i in 5: stage.draw_colored_polygon(PackedVector2Array([Vector2(lamp - 40.0 - i * 26.0, 0), Vector2(lamp + 40.0 + i * 26.0, 0), Vector2(lamp + 240.0 + i * 40.0, screen.y), Vector2(lamp + 40.0 - i * 40.0, screen.y)]), Color(0.75, 0.88, 1.0, 0.035))
	stage.draw_set_transform(origin, 0.0, Vector2(zoom, zoom))

	var slide := clampf((time - check_at) / (lock_at - check_at), 0.0, 1.0)
	var pack_x := roundf(-46.0 * (1.0 - slide * slide))
	stage.draw_texture(PACK, Vector2(pack_x, 0))
	if since_lock > 0.1:
		for i in 3:   # electronics come online one by one
			var on := since_lock > 0.15 + i * 0.16
			if on: stage.draw_rect(Rect2(8 + i * 6, 41, 3, 3), LED)
		var fill := roundf(12.0 * smoothstep(0.15, 0.85, since_lock))
		for y in [59, 85]: stage.draw_rect(Rect2(13, y, fill, 3), OXYGEN)
	stage.draw_texture(PORTRAIT, Vector2.ZERO)
	draw_puffs(Vector2(28, 100), Vector2(-1, 0.35), since_lock, 7)
	draw_puffs(Vector2(28, 32), Vector2(-1, -0.35), since_lock, 7)
	if since_lock > 0.0 and since_lock < 0.45:           # sparks where it bites
		for i in 14:
			var d := Vector2.from_angle(i * 2.4) * (0.5 + fposmod(i * 0.37, 1.0))
			var q := Vector2(27, 40 + i % 3 * 22) + d * 46.0 * since_lock + Vector2(0, 90.0 * since_lock * since_lock)
			stage.draw_rect(Rect2(q.round(), Vector2(1, 1)), Color(1.0, 0.85, 0.45, 1.0 - since_lock / 0.45))

	# a spark of power runs along the cable and around the visor rim
	var run := (time - (lock_at + 0.6)) / (power_at - lock_at - 0.6)
	if run > 0.0:
		var head := lerpf(27.0, 70.0, clampf(run, 0.0, 1.0))
		stage.draw_rect(Rect2(27, 80, roundf(head - 27.0), 2), OXYGEN)
	var powered := time - power_at
	if powered > 0.0:
		stage.draw_texture(VISOR_RING, Vector2.ZERO, Color(OXYGEN, 0.35 + 0.65 * maxf(0.0, 1.0 - powered / 0.5)))
		var flash := maxf(0.0, 1.0 - powered / 0.3)   # screen switching on
		for row in range(17, 85):
			if absf(row - 51) > 36.0 * ease_out(powered / 0.2): continue
			var span := visor_span((row + 0.5) / U)
			stage.draw_rect(Rect2(span.x * U, row, (span.y - span.x) * U, 1), Color(OXYGEN, flash * 0.5))

	# eyes: shut until the visor has power, then wide open
	var open := smoothstep(0.1, 0.25, powered)
	var eye_color := EYE.lerp(EYE_LIT, open)
	for x in [19.0, 23.0]:
		if open <= 0.0: stage.draw_rect(Rect2((x - 1.0) * U, 12.0 * U, 3.0 * U, U), EYE.darkened(0.35))
		else:
			var tall := roundf(lerpf(1.0, 7.0, open) * U)
			stage.draw_rect(Rect2(x * U, roundf(10.5 * U - tall / 2.0), U, tall), eye_color)
	# a shine sweeps across the glass
	var sweep := (powered - 0.35) / 0.6
	if sweep > 0.0 and sweep < 1.0:
		for row in range(17, 85):
			var span := visor_span((row + 0.5) / U)
			var mid := lerpf(50.0, 190.0, sweep) - row * 0.45
			for band in [[0.0, 9.0], [13.0, 4.0]]:
				var a := maxf(mid + band[0], span.x * U)
				var b := minf(mid + band[0] + band[1], span.y * U)
				if b > a: stage.draw_rect(Rect2(a, row, b - a, 1), Color(1, 1, 1, 0.22))

	draw_readout(screen)

## The suit's readout beside the helmet: each system ticked off as it comes on, and the rank.
func draw_readout(screen: Vector2) -> void:
	stage.draw_set_transform(Vector2.ZERO)
	var a := smoothstep(lock_at + 0.8, lock_at + 1.1, time)
	if a <= 0.0: return
	var box := Rect2(Vector2(screen.x * 0.7 + 30.0 * (1.0 - a), screen.y * 0.22).round(), Vector2(262, 172))
	stage.draw_rect(box, Color(0.03, 0.07, 0.13, 0.86 * a))
	stage.draw_rect(Rect2(box.position, Vector2(4, box.size.y)), Color(OXYGEN, a))
	stage.draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color(OXYGEN, 0.5 * a))
	write("SUIT CHECK", box.position + Vector2(18, 26), 20, Color(OXYGEN, a))
	var rows := [["OXYGEN", lock_at + 0.75], ["POWER", power_at - 0.15], ["VISOR", power_at + 0.2]]
	for i in rows.size():
		var y := box.position.y + 54.0 + i * 22.0
		write(rows[i][0], Vector2(box.position.x + 18.0, y), 20, Color(0.8, 0.88, 0.96, a))
		if time >= rows[i][1]: write("OK", Vector2(box.end.x - 44.0, y), 20, Color(LED, a))
		else: write("..", Vector2(box.end.x - 44.0, y), 20, Color(0.5, 0.6, 0.7, a))
	stage.draw_rect(Rect2(box.position + Vector2(18, 112), Vector2(box.size.x - 36.0, 1)), Color(OXYGEN, 0.35 * a))
	write("RANK", box.position + Vector2(18, 128), 10, Color(0.55, 0.66, 0.78, a))
	var since := time - rank_at
	if since < 0.0: write("CADET", box.position + Vector2(18, 152), 20, Color(0.8, 0.88, 0.96, a))
	else:
		stage.draw_rect(Rect2(box.position + Vector2(12, 133), Vector2(box.size.x - 24.0, 26)), Color(1.0, 0.62, 0.3, 0.16 + 0.7 * maxf(0.0, 1.0 - since / 0.35)))
		write("ARRO EXPLORER", box.position + Vector2(18, 152), 20, Color(1.0, 0.78, 0.5))

## Left and right edge of the dark glass at a height, in sprite pixels (matches the portrait art).
static func visor_span(y: float) -> Vector2:
	var k := absf(y - 10.2) / 7.0
	if k >= 1.0: return Vector2.ZERO
	var half := 6.1 * pow(1.0 - pow(k, 2.8), 1.0 / 2.8)
	return Vector2(21.6 - half, 21.6 + half)

## Little square puffs of air, `age` seconds after they were let out.
func draw_puffs(at: Vector2, direction: Vector2, age: float, count: int) -> void:
	if age <= 0.0 or age > 0.6: return
	var t := age / 0.6
	for i in count:
		var spread := fposmod(i * 0.618, 1.0) - 0.5
		var p := at + (direction.normalized() * (0.4 + fposmod(i * 0.37, 1.0)) + direction.orthogonal() * spread * 0.7) * 30.0 * ease_out(t)
		var size := roundf(lerpf(5.0, 2.0, t))
		stage.draw_rect(Rect2(p.round(), Vector2(size, size)), Color(0.92, 0.95, 1.0, 0.8 * (1.0 - t)))

## Side view at the game's own scale: the floor is y = 0 and the airlock door stands at x = 0.
func draw_airlock(screen: Vector2, t: float) -> void:
	var eased := smoothstep(0.0, 2.6, t)
	var zoom := lerpf(2.7, 2.0, eased)
	var origin := Vector2(screen.x * lerpf(0.5, 0.2, eased), screen.y * 0.74)
	stage.draw_set_transform(origin.round(), 0.0, Vector2(zoom, zoom))
	var left := floorf(-origin.x / zoom / 64.0) * 64.0
	var rise := 128.0 * smoothstep(0.15, 0.75, t)
	tiles(WALL, Rect2(0, 16, 32, 96), Rect2(left, -288, -left, 288), ROOM_LIGHT)
	# walking out, then standing at the edge
	var go := clampf((time - walk_at) / walk_time, 0.0, 1.0)
	var feet := lerpf(-104.0, LEDGE - 34.0, go - sin(go * TAU) / TAU * 0.35)
	# door, then the frame it slides up into
	tiles(PANELS, Rect2(64, 64, 64, 64), Rect2(0, -128 - rise, 64, 128), DOOR_TINT)
	tiles(PANELS, Rect2(64, 0, 64, 32), Rect2(0, -32 - rise, 64, 32), ROOM_LIGHT)
	tiles(PANELS, Rect2(64, 64, 64, 64), Rect2(0, -352, 64, 192), ROOM_LIGHT)
	tiles(PANELS, Rect2(64, 0, 64, 32), Rect2(0, -160, 64, 32), ROOM_LIGHT)
	stage.draw_rect(Rect2(-12, -148, 8, 8), Color8(70, 72, 80))
	stage.draw_rect(Rect2(-10, -146, 4, 4), LED if t > 0.1 else LED_RED)
	tiles(FLOOR, Rect2(0, 64, 64, 64), Rect2(left, 0, LEDGE - left, 192), ROOM_LIGHT)
	tiles(PANELS, Rect2(64, 0, 64, 32), Rect2(LEDGE - 64, 0, 64, 32), ROOM_LIGHT)
	# Earthlight spilling in through the doorway, and a warning light turning until the door is up
	var lit := clampf(rise / 128.0, 0.0, 1.0)
	stage.draw_colored_polygon(PackedVector2Array([Vector2(0, -rise), Vector2(0, 0), Vector2(-150, 0)]), Color(0.55, 0.8, 1.0, 0.2 * lit))
	stage.draw_rect(Rect2(-150, 0, LEDGE + 150.0, 3), Color(0.7, 0.9, 1.0, 0.35 * lit))
	if lit < 1.0 and fmod(t, 0.36) < 0.18: stage.draw_rect(Rect2(left, -288, LEDGE - left, 480), Color(1.0, 0.25, 0.15, 0.08))
	for i in 4:                                           # lamps along the edge, running out towards the stars
		var on := posmod(int(t * 8.0) - i, 6) < 2
		stage.draw_rect(Rect2(76 + i * 36, 3, 6, 3), Color(1.0, 0.7, 0.3) if on else Color(0.45, 0.32, 0.2))
	stage.draw_rect(Rect2(roundf(feet) - 13.0, 0, 26, 2), Color(0, 0, 0, 0.3))
	draw_player(Vector2(roundf(feet), 0), go)
	draw_puffs(Vector2(62, -10), Vector2(1, -0.2), t - 0.15, 9)
	draw_puffs(Vector2(62, -60), Vector2(1, 0.1), t - 0.25, 9)

## Straight from behind at eye level: the cadet on the edge of the floor, looking into the galaxy.
## Everything slides a little as the camera settles, nearer things further, for depth.
func draw_view(screen: Vector2, t: float) -> void:
	var drift := Vector2(1.0 - ease_out(t / 3.2), 0.0)
	stage.draw_set_transform(Vector2.ZERO)
	var heart := screen * Vector2(0.53, 0.345) + drift * 8.0
	for i in 5: Pix.disc(stage, heart, 330.0 - i * 58.0 + 8.0 * sin(t * 1.4), Color(0.45, 0.45, 1.0, 0.035), VIEW_PIXEL)
	view_sprite(GALAXY, screen * Vector2(0.53, 0.345) + drift * 8.0)
	view_sprite(RED_PLANET, screen * Vector2(0.27, 0.60) + drift * 14.0)
	view_sprite(RINGED_PLANET, screen * Vector2(0.88, 0.22) + drift * 18.0)
	view_sprite(FOREST_PLANET, screen * Vector2(0.14, 0.31) + drift * 22.0)
	var ocean := screen * Vector2(0.83, 0.585) + drift * 30.0
	var orbit := -2.5 + t * 0.2
	view_sprite(OCEAN_PLANET, ocean)
	view_sprite(MOON, ocean + Vector2(cos(orbit) * 156.0, sin(orbit) * 110.0))
	# the floor, seen almost edge-on
	var px := VIEW_PIXEL
	var feet := Vector2(screen.x * 0.5, 528.0 + screen.y - 648.0) - drift * 24.0
	var edge := feet.y - px * 3.0
	stage.draw_rect(Rect2(0, edge, screen.x, screen.y - edge), FLOOR_COLOR)
	stage.draw_rect(Rect2(0, edge, screen.x, px * 2.0), HAZARD_DARK)
	for i in range(-12, 13): stage.draw_rect(Rect2(feet.x + (i * 12 - 3) * px, edge, px * 6.0, px * 2.0), HAZARD)
	for i in 4: stage.draw_rect(Rect2(feet.x - px * (34 - i * 7), edge + px * 2.0, px * (68 - i * 14), screen.y - edge), Color(0.6, 0.62, 1.0, 0.05))   # the galaxy shining on the floor
	stage.draw_rect(Rect2(feet.x - px * 9.0, feet.y - px, px * 18.0, px * 2.0), FLOOR_SHADOW)
	# breathing: the body sinks a pixel over the boots and comes back up
	var size := CADET_BACK.get_size()
	var from := Vector2(feet.x - px * 11.0, feet.y - size.y * px).round()
	var dip := px if sin(t * 2.6) > 0.3 else 0.0
	stage.draw_texture_rect_region(CADET_BACK, Rect2(from + Vector2(0, (size.y - 7.0) * px), Vector2(size.x, 7) * px), Rect2(0, size.y - 7.0, size.x, 7))
	stage.draw_texture_rect_region(CADET_BACK, Rect2(from + Vector2(0, dip), Vector2(size.x, size.y - 7.0) * px), Rect2(0, 0, size.x, size.y - 7.0))

## The title card: the ship streaks across, and the new rank is left written in the glow behind it.
func draw_card(screen: Vector2, t: float) -> void:
	stage.draw_set_transform(Vector2.ZERO)
	var mid := Vector2(screen.x / 2.0, screen.y * 0.5)
	var x := lerpf(-screen.x * 0.35, screen.x * 1.45, clampf(t / 1.5, 0.0, 1.0))
	var tail := x - 280.0
	var fade := clampf(1.0 - (t - 1.2) / 0.8, 0.0, 1.0)
	for i in 5:                                           # the wake: a band of light, thinning out
		var h := (30.0 - i * 6.0) * (0.35 + 0.65 * fade)
		stage.draw_rect(Rect2(0, roundf(mid.y - h / 2.0), clampf(tail, 0.0, screen.x), roundf(h)), Color(OXYGEN.lerp(Color.WHITE, i / 5.0), 0.16 * fade))
	# the words, letter by letter as the ship passes them
	var word := "ARRO EXPLORER"
	var px := 60
	var wide := FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at_ := mid.x - wide / 2.0
	for i in word.length():
		var c := word[i]
		var since := (tail - at_) / (screen.x * 1.2)
		if since > 0.0: write(c, Vector2(at_, mid.y + 20.0), px, Color(1, 1, 1).lerp(Color(1.0, 0.72, 0.42), clampf(since * 4.0, 0.0, 1.0)))
		at_ += FONT.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var under := clampf((t - 1.5) / 0.4, 0.0, 1.0)
	if under > 0.0:
		var half := roundf(wide * 0.5 * ease_out(under))
		for y in [-46.0, 38.0]: stage.draw_rect(Rect2(mid.x - half, mid.y + y, half * 2.0, 3), Color(OXYGEN, 0.8 * under))
		write("YOU ARE CLEARED FOR DEEP SPACE", Vector2(mid.x, mid.y + 66.0), 20, Color(0.75, 0.9, 1.0, under), true)
	# the ship itself
	if x < screen.x * 1.4:
		stage.draw_set_transform(Vector2(x, mid.y - 8.0).round(), 0.0, Vector2(2, 2))
		var half_ship := SHIP.get_size() / 2.0
		for i in SHIP_MAINS.size():
			var from: Vector2 = SHIP_MAINS[i] - half_ship
			var l := 60.0 + 8.0 * sin(time * 41.0 + i * 2.0)
			for k in int(l):
				var f := k / l
				var s := roundf((8.0 if i == 0 else 6.0) * (1.0 - f * 0.75))
				stage.draw_rect(Rect2(from.x - k, roundf(from.y - s / 2.0), 1, s), Color(Color(0.95, 1, 1).lerp(OXYGEN, minf(f * 4.0, 1.0)), 0.85 * (1.0 - f)))
		stage.draw_texture(SHIP, -half_ship)
		stage.draw_set_transform(Vector2.ZERO)

## Draws a picture of the last shot centred on a point.
func view_sprite(texture: Texture2D, at: Vector2) -> void:
	var size := texture.get_size() * VIEW_PIXEL
	stage.draw_texture_rect(texture, Rect2((at - size / 2.0).round(), size), false)

## The player's own walk and idle animations, standing at `feet`.
func draw_player(feet: Vector2, go: float) -> void:
	if player == null: return
	var frames: SpriteFrames = player.anim.sprite_frames
	var walking := go > 0.0 and go < 1.0
	var texture: Texture2D
	if walking: texture = frames.get_frame_texture("walk", int((time - walk_at) * 12.0) % frames.get_frame_count("walk"))
	else: texture = frames.get_frame_texture("idle", 0)
	stage.draw_texture(texture, feet - Vector2(24, 42))

## Repeats a region of a sheet over an area, cutting off what sticks out.
func tiles(texture: Texture2D, region: Rect2, area: Rect2, tint := Color.WHITE) -> void:
	var y := 0.0
	while y < area.size.y:
		var x := 0.0
		while x < area.size.x:
			var size := Vector2(minf(region.size.x, area.size.x - x), minf(region.size.y, area.size.y - y))
			stage.draw_texture_rect_region(texture, Rect2(area.position + Vector2(x, y), size), Rect2(region.position, size), tint)
			x += region.size.x
		y += region.size.y
