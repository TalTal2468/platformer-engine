class_name SolIntro extends CanvasLayer
## The way to Solhara, about 36 seconds, once a sitting:
##   falcon - a falcon over the dunes with the sun going down behind it; the train comes up from behind, and they race;
##   mirage - the city, swimming upside down in the heat over the sand, until it stands still and is real;
##   lights - the sun goes, and the lights come on, tower by tower;
##   level  - into the station; the camera goes out along the Sun Run to the tower, and back.
## After that, coming here is only the last part. Escape skips.

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const DUNES := preload("res://Assets/earth/solhara/dunes.png")
const RAIL := preload("res://Assets/earth/city/rail.png")
const P := 2.0
const TRAIN_AT := 3.2                     # it comes into the picture
const MIRAGE := 8.6
const REAL := 14.4
const LIGHTS := 16.6
const RIDE_END := 23.2
const WHITE := Color8(255, 232, 190)
const TURQ := Color(0.4, 1.0, 0.93)

static var seen := false

@export var lines: Array[VoiceLine] = []
const LINE_AT := [1.6, 9.4, 16.8, 25.6]

var time := -1.0
var size := Vector2(1152, 648)
var done := false
var landed := false
var said := 0
var player: Player
var station: TrainStation
var sky: DesertSky
var back: Node2D
var train: BeachTrain
var front: Node2D
var over: Node2D
var cover: ColorRect
var skip_hint: Label
var hum: AudioStreamPlayer
var wind: AudioStreamPlayer
var film: Tween

func _ready() -> void:
	layer = 7
	sky = DesertSky.new()
	sky.film = true
	add_child(sky)
	sky.remove_from_group("desert_sky")
	back = painter(draw_back)
	train = BeachTrain.new()
	train.cars = 9
	train.scale = Vector2(P, P)
	add_child(train)
	front = painter(draw_front)
	over = painter(draw_words)
	cover = ColorRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.color = Color.BLACK
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skip_hint = PixelUI.label("ESC - SKIP", 10, Color(1, 1, 1, 0.55))
	add_child(skip_hint)
	skip_hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_hint.position = Vector2(-90, 14)
	visible = false
	set_process(false)
	sky.set_process(false)
	start.call_deferred()

func painter(f: Callable) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	n.draw.connect(f)
	add_child(n)
	return n

func start() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	station = get_tree().get_first_node_in_group("train_station") as TrainStation
	TerraLine.arriving = ""
	if player == null or station == null or done: return
	if seen:                                      # been here: only the train coming in
		done = true
		station.arrive(true)
		return
	seen = true
	time = 0.0
	visible = true
	set_process(true)
	sky.set_process(true)
	player.freeze_player()
	player.player_visuals.visible = false
	train.cadet = station.face()
	Letterbox.set_on(self, true)
	hum = Sfx.engine(self)
	wind = AudioStreamPlayer.new()
	wind.stream = Sfx.looped("wind")
	wind.volume_db = -32.0
	add_child(wind)
	wind.play()

func _unhandled_input(event: InputEvent) -> void:
	if time >= 0.0 and not done and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish(true)

func _process(delta: float) -> void:
	if done: return
	time += delta
	size = get_viewport().get_visible_rect().size
	if said < lines.size() and said < LINE_AT.size() and time >= LINE_AT[said]:
		var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
		if narrator: narrator.say(lines[said])
		said += 1
	if landed: return
	Sfx.engine_to(hum, 0.34 * smoothstep(TRAIN_AT - 1.0, TRAIN_AT + 2.0, time), delta, -25.0)
	if time >= RIDE_END:
		into_the_level()
		return
	var c := Color(0, 0, 0, clampf(1.0 - time / 1.4, 0.0, 1.0))
	if time > RIDE_END - 0.8: c = Color(WHITE, clampf((time - RIDE_END + 0.8) / 0.7, 0.0, 1.0))
	cover.color = c
	sky.box = size
	sky.high = 260.0 * (1.0 - smoothstep(0.0, 5.0, time))
	sky.slide = 260.0 + time * 210.0
	sky.sun = lerpf(0.1, 0.55, smoothstep(0.0, REAL, time)) + 0.62 * smoothstep(REAL, LIGHTS + 2.0, time)
	sky.city = 0.72 * smoothstep(MIRAGE - 0.6, MIRAGE + 2.4, time) if time < REAL - 1.2 else lerpf(0.72, 1.0, smoothstep(REAL - 1.2, REAL, time))
	if time >= REAL: sky.city = 1.0
	sky.lamps = smoothstep(LIGHTS, LIGHTS + 4.2, time)
	sky.modulate = Color.WHITE.lerp(Color(0.72, 0.66, 0.9), smoothstep(REAL + 0.6, LIGHTS + 2.0, time))
	train.position = (Vector2(nose(), rail_y()) / P).round() * P + Vector2(0, P if sin(time * 23.0) > 0.93 else 0.0)
	for n: Node2D in [back, front, over]: n.queue_redraw()

func rail_y() -> float: return roundf((size.y * 0.8 + 240.0 * (1.0 - smoothstep(TRAIN_AT - 1.6, TRAIN_AT + 1.4, time))) / P) * P
func nose() -> float: return lerpf(-300.0, size.x * 0.5 + 620.0, smoothstep(TRAIN_AT, TRAIN_AT + 5.6, time)) + 36.0 * sin(time * 0.6)

## The falcon: alone in the middle, then down beside the train, over it, and away up to the city.
func falcon_at() -> Vector2:
	var a := Vector2(size.x * 0.5 + 30.0 * sin(time * 0.7), size.y * 0.42 + 14.0 * sin(time * 1.3))
	var b := Vector2(size.x * 0.66 + 90.0 * sin(time * 0.9), rail_y() - 150.0 + 16.0 * sin(time * 2.1))
	var c := Vector2(size.x * 0.8, size.y * 0.24)
	return a.lerp(b, smoothstep(TRAIN_AT, TRAIN_AT + 2.6, time)).lerp(c, smoothstep(MIRAGE + 1.0, REAL - 1.0, time)) + Vector2(900.0, -260.0) * pow(maxf(time - LIGHTS, 0.0) / 4.0, 2.0)

func tile(on: Node2D, tex: Texture2D, y: float, go: float, tint := Color.WHITE) -> void:
	var w := tex.get_width() * P
	var x := -fposmod(floorf(go / P) * P, w)
	while x < size.x:
		on.draw_texture_rect(tex, Rect2(x, y, w, tex.get_height() * P), false, tint)
		x += w

func dusk() -> Color: return Color.WHITE.lerp(Color(0.62, 0.54, 0.84), smoothstep(REAL + 0.6, LIGHTS + 2.0, time))

func draw_back() -> void:
	var y := rail_y()
	if y - 340.0 < size.y:                                          # the dune the line runs on
		tile(back, DUNES, y - 250.0, time * 330.0, dusk())
		back.draw_rect(Rect2(0, y + 10.0, size.x, size.y), Color8(150, 74, 88) * dusk())
	tile(back, RAIL, y - P, time * 860.0)

func draw_front() -> void:
	var y := rail_y()
	var tail := nose() - 120.0
	for i in 70:                                                     # the sand it throws up, rolling away behind
		var u := fposmod(time * 0.8 + i * 0.137, 1.0)
		var a := fposmod(i * 0.754, 1.0)
		var x := tail - a * 1900.0 - u * 260.0
		if x < -60.0 or x > size.x: continue
		var big := roundf((4.0 + 18.0 * u) * (0.5 + a) / P) * P
		front.draw_rect(Rect2((Vector2(x, y + 6.0 - 46.0 * u * (0.5 + a) - big * 0.5) / P).floor() * P, Vector2(big * 1.6, big)), Color(Color8(255, 206, 146) * dusk(), 0.42 * (1.0 - u)))
	for i in 5:                                                      # posts going by
		var x := roundf((size.x * 1.3 - fposmod(time * 1500.0 + i * 620.0, 3100.0)) / P) * P
		front.draw_rect(Rect2(x - 4, y + 12.0, 8, 90), Color8(70, 42, 78))
		front.draw_rect(Rect2(x - 6, y + 8.0, 12, 8), Color8(84, 240, 226))
	var low := size.y - 150.0 + (y - size.y * 0.8) * 1.4             # and the nearest dune, in the shade
	tile(front, DUNES, low, time * 1250.0, Color(0.42, 0.26, 0.5) * dusk())
	SunRun.falcon(front, falcon_at(), time, 4.0 if time < 11.0 else 2.0 * roundf(lerpf(2.0, 1.0, smoothstep(11.0, 13.0, time))))

func word(at: Vector2, s: String, fs: int, c: Color) -> void:
	over.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0, 0.1, 0.6 * c.a))
	over.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func draw_words() -> void:
	var u := time - LIGHTS - 1.6
	var a := clampf(u / 0.6, 0.0, 1.0) * clampf((4.4 - u) / 0.5, 0.0, 1.0)
	if a <= 0.0: return
	var at := Vector2(size.x * 0.5, size.y * 0.3)
	var half := roundf((FONT.get_string_size("SOLHARA", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x * 0.5 + 30.0) * (1.0 - pow(1.0 - clampf(u / 0.9, 0.0, 1.0), 3.0)))
	for k in 3: over.draw_rect(Rect2(at.x - half - k * 8, at.y - 62.0 - k * 6, half * 2.0 + k * 16, 112 + k * 12), Color(0.09, 0.04, 0.2, 0.28 * a))
	for l: Array in [["SOLHARA", 60, 0.0, Color(1.0, 0.96, 0.86)], ["UAE, TERRA", 20, 36.0, TURQ]]: word(Vector2(at.x - FONT.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x / 2.0, at.y + l[2]), l[0], l[1], Color(l[3], a))
	for y: float in [-56.0, 12.0]: over.draw_rect(Rect2(at.x - half, roundf(at.y + y), half * 2.0, 2), Color(TURQ, 0.85 * a))

# ---------------------------------------------------------------- the level
func into_the_level() -> void:
	landed = true
	for n: CanvasItem in [sky, back, train, front, over, cover]: n.visible = false
	sky.set_process(false)
	for s: AudioStreamPlayer in [hum, wind]: s.create_tween().tween_property(s, "volume_db", -60.0, 3.0)
	station.cover_color = WHITE
	station.arrive(false)
	station.arrived.connect(look_round, CONNECT_ONE_SHOT)

func look_round() -> void:
	if done: return
	var home := station.global_position
	var tower := get_tree().get_first_node_in_group("sun_run") as Node2D
	film = create_tween()
	film.tween_interval(0.5)
	film.tween_property(station, "cam_zoom", 0.55, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_at", tower.global_position + Vector2(-260, -820), 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.tween_interval(1.8)
	film.tween_property(station, "cam_at", home + Vector2(0, -240), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_zoom", 0.85, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.tween_callback(finish.bind(false))

func finish(skipped: bool) -> void:
	if done: return
	done = true
	seen = true
	visible = false
	set_process(false)
	sky.set_process(false)
	if film: film.kill()
	for s: AudioStreamPlayer in [hum, wind]:
		if s: s.stop()
	if player == null or station == null:
		player = get_tree().get_first_node_in_group("player") as Player
		station = get_tree().get_first_node_in_group("train_station") as TrainStation
	if skipped:
		var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
		if narrator: narrator.clear()
		if station.arrived.is_connected(look_round): station.arrived.disconnect(look_round)
		station.settle()
	station.hand_over()
	if skipped and player.camera: player.camera.offset = Vector2.ZERO
