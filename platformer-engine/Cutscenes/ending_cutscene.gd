class_name EndingCutscene extends CanvasLayer
## The tutorial's ending, about 7 seconds away from play. It starts by itself when the Narrator starts `line`:
## a systems check (the oxygen / electronics pack locks on, fills up and powers the visor), then an
## airlock opens and the cadet walks out.
## Last shot: from right behind him, the cadet looks out at a distant galaxy and its planets. Fade to black.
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
@export var fade_at := 9.4
@export var fade_time := 0.6

const PORTRAIT := preload("res://Cutscenes/cadet_portrait.png")
const PACK := preload("res://Cutscenes/cadet_pack.png")
const VISOR_RING := preload("res://Cutscenes/cadet_visor_ring.png")
const CADET_BACK := preload("res://Cutscenes/cadet_back.png")
const GALAXY := preload("res://Cutscenes/galaxy.png")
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
@onready var space: SpaceBackground = $Space
var player: Player
var time := -1.0
var line_done := false
var ending := false
var black := 0.0
var old_zoom := 1.0

func _ready() -> void:
	visible = false
	space.visible = false
	space.process_mode = Node.PROCESS_MODE_DISABLED
	stage.draw.connect(_draw_stage)
	set_process(false)
	hook.call_deferred()

func hook() -> void:
	var narrator = get_tree().get_first_node_in_group("narrator")
	if narrator == null: return
	narrator.line_started.connect(func(other: VoiceLine): if other == line: play())
	narrator.line_finished.connect(func(other: VoiceLine): if other == line: line_done = true)

func play() -> void:
	if time >= 0.0: return
	time = 0.0
	player = get_tree().get_first_node_in_group("player")
	if player:
		old_zoom = player.base_zoom
		player.base_zoom = old_zoom * 1.35   # the player's camera eases in by itself
	visible = true
	set_process(true)

func _process(delta: float) -> void:
	time += delta
	if time >= check_at and not space.visible and not ending:
		space.visible = true
		space.process_mode = Node.PROCESS_MODE_INHERIT
		space.drift_speed = Vector2(14, -3)
		if player:
			player.can_move = false
			player.can_die = false
	if not ending: black = clampf((time - fade_at) / fade_time, 0.0, 1.0)
	stage.queue_redraw()
	# never cut the voice off with a scene change; without one, play resumes right away
	if not ending and black >= 1.0 and (line_done or next_scene == ""): finish()

func finish() -> void:
	ending = true
	if next_scene != "":
		await get_tree().create_timer(0.5).timeout
		get_tree().change_scene_to_file(next_scene)
		return
	space.visible = false
	space.process_mode = Node.PROCESS_MODE_DISABLED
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
		if time >= view_at:
			space.fixed_zoom = 4.0   # bigger stars to go with it
			draw_view(screen, time - view_at)
		elif time >= airlock_at: draw_airlock(screen, time - airlock_at)
		elif time >= check_at: draw_systems_check(screen)
	var bar := BAR * ease_out(time / 0.5) * (black if ending else 1.0)
	stage.draw_set_transform(Vector2.ZERO)
	stage.draw_rect(Rect2(0, 0, screen.x, bar), Color.BLACK)
	stage.draw_rect(Rect2(0, screen.y - bar, screen.x, bar), Color.BLACK)
	if black > 0.0: stage.draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, black))

func ease_out(x: float) -> float: return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)

func draw_systems_check(screen: Vector2) -> void:
	# start tight on the pack, then glide over to the visor as the power gets there
	var pan := smoothstep(lock_at + 0.55, power_at + 0.1, time)
	var zoom := lerpf(5.4, 3.5, pan) + 0.1 * (time - check_at)
	var focus := Vector2(34, 66).lerp(Vector2(80, 62), pan)
	var since_lock := time - lock_at
	var bump := Vector2(3.0, 0.5) * maxf(0.0, 1.0 - since_lock / 0.18) if since_lock >= 0.0 else Vector2.ZERO
	var origin := Vector2(screen.x * 0.5, screen.y * 0.46) + (bump - focus) * zoom
	# the facility wall behind, moving a little less than the cadet
	var back := zoom * 0.75
	stage.draw_set_transform(Vector2(screen.x * 0.5, screen.y * 0.46) - focus * back * 0.5, 0.0, Vector2(back, back))
	tiles(WALL, Rect2(0, 16, 32, 96), Rect2(-256, -192, 640, 480), ROOM_DIM)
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
	var zoom := lerpf(2.7, 2.2, eased)
	var origin := Vector2(screen.x * lerpf(0.46, 0.22, eased), screen.y * 0.74)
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
	draw_player(Vector2(roundf(feet), 0), go)
	draw_puffs(Vector2(62, -10), Vector2(1, -0.2), t - 0.15, 9)
	draw_puffs(Vector2(62, -60), Vector2(1, 0.1), t - 0.25, 9)

## Straight from behind at eye level: the cadet on the edge of the floor, looking into the galaxy.
## Everything slides a little as the camera settles, nearer things further, for depth.
func draw_view(screen: Vector2, t: float) -> void:
	var drift := Vector2(1.0 - ease_out(t / 3.2), 0.0)
	stage.draw_set_transform(Vector2.ZERO)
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
	stage.draw_rect(Rect2(feet.x - px * 9.0, feet.y - px, px * 18.0, px * 2.0), FLOOR_SHADOW)
	var size := CADET_BACK.get_size() * px
	stage.draw_texture_rect(CADET_BACK, Rect2(Vector2(feet.x - px * 11.0, feet.y - size.y).round(), size), false)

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
