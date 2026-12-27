class_name NordIntro extends CanvasLayer
## The way to Nordhavn, in one long shot; about 40 seconds, once a sitting:
##   storm  - the train in a blizzard over the frozen sea, as black as it gets; only the harbour's light, coming round,
##            shows what is out there: a container ship three times as long as the picture, going in beside it;
##   lights - the storm blows out; the picture tilts up, and the northern lights unfold over all of it;
##   town   - and down again: in between the lit houses;
##   level  - into the station; the camera goes out over the harbour to the lighthouse, and back.
## After that, coming here is only the last part. Escape skips.

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const SHIP := preload("res://Assets/earth/nordhavn/ship.png")
const LIGHT := preload("res://Assets/earth/nordhavn/light.png")
const NEAR := preload("res://Assets/earth/nordhavn/near.png")
const RAIL := preload("res://Assets/earth/city/rail.png")
const P := 2.0
const STORM_END := 11.0                   # it starts to clear
const TILT_END := 13.6
const DOWN_AT := 18.8
const DOWN_END := 21.4
const TOWN_END := 25.6
const WHITE := Color8(206, 224, 244)
const MINT := Color(0.45, 1.0, 0.82)

static var seen := false

@export var lines: Array[VoiceLine] = []
const LINE_AT := [1.4, 12.4, 27.0, 34.0]

var time := -1.0
var size := Vector2(1152, 648)
var done := false
var landed := false
var said := 0
var up := 0.0                             # how far the picture is tilted up (px)
var player: Player
var station: TrainStation
var sky: NorthSky
var back: Node2D
var train: BeachTrain
var front: Node2D
var glow: Node2D
var over: Node2D
var cover: ColorRect
var skip_hint: Label
var hum: AudioStreamPlayer
var wind: AudioStreamPlayer
var film: Tween
var dark: ShaderMaterial

func _ready() -> void:
	layer = 7
	sky = NorthSky.new()
	sky.film = true
	add_child(sky)
	sky.remove_from_group("north_sky")
	dark = ShaderMaterial.new()
	dark.shader = preload("res://Decor/terra/nordhavn/beam.gdshader")
	back = painter(draw_back)
	back.material = dark
	train = BeachTrain.new()
	train.cars = 9
	train.material = dark
	train.scale = Vector2(P, P)
	add_child(train)
	front = painter(draw_front)
	front.material = dark
	glow = painter(draw_glow)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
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
	wind.volume_db = -30.0
	add_child(wind)
	wind.play()

func _unhandled_input(event: InputEvent) -> void:
	if time >= 0.0 and not done and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish(true)

func storm() -> float: return 1.0 - smoothstep(STORM_END - 1.2, TILT_END - 0.4, time)
func in_town() -> bool: return time > (TILT_END + DOWN_AT) * 0.5

func _process(delta: float) -> void:
	if done: return
	time += delta
	size = get_viewport().get_visible_rect().size
	if said < lines.size() and said < LINE_AT.size() and time >= LINE_AT[said]:
		var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
		if narrator: narrator.say(lines[said])
		said += 1
	if landed: return
	Sfx.engine_to(hum, 0.34, delta, -25.0)
	wind.volume_db = move_toward(wind.volume_db, lerpf(-34.0, -21.0, storm()), delta * 5.0)
	if time >= TOWN_END:
		into_the_level()
		return
	var c := Color(0, 0, 0, clampf(1.0 - time / 1.2, 0.0, 1.0))
	if time > TOWN_END - 0.8: c = Color(WHITE, clampf((time - TOWN_END + 0.8) / 0.7, 0.0, 1.0))
	cover.color = c
	up = 980.0 * (smoothstep(STORM_END - 0.2, TILT_END, time) - smoothstep(DOWN_AT, DOWN_END, time))
	var s := storm()
	sky.box = size
	sky.high = up * 0.9
	sky.sink = 900.0 * (1.0 - smoothstep(DOWN_AT, DOWN_END, time))
	sky.slide = 300.0 + time * 260.0
	sky.gale = s
	sky.snow = 1.0 - 0.4 * s
	sky.power = 1.25 * smoothstep(STORM_END, TILT_END + 1.8, time) + 0.12
	sky.modulate = Color(0.34, 0.42, 0.58).lerp(Color.WHITE, 1.0 - s)
	dark.set_shader_parameter("size", size)
	dark.set_shader_parameter("lamp", lamp())
	dark.set_shader_parameter("angle", beam())
	dark.set_shader_parameter("dark", lerpf(1.0, 0.27, s))
	train.position = (Vector2(size.x * 0.5 + 640.0 + 40.0 * sin(time * 0.5), rail_y()) / P).round() * P + Vector2(0, P if sin(time * 23.0) > 0.93 else 0.0)
	for n: Node2D in [back, front, glow, over]: n.queue_redraw()

func rail_y() -> float: return roundf((size.y * 0.7 + up) / P) * P
func ice_y() -> float: return roundf((size.y * 0.93 + up * 1.15) / P) * P
func lamp() -> Vector2: return Vector2(roundf(size.x * (0.93 - 0.008 * time)), size.y * 0.27 + up * 0.9)
## The beam goes round and round; from here it swings across, and is gone for a moment.
func beam() -> float: return PI - 0.42 - 0.62 * cos(time * 1.15)

func tile(on: Node2D, tex: Texture2D, y: float, go: float) -> void:
	var w := tex.get_width() * P
	var x := -fposmod(floorf(go / P) * P, w)
	while x < size.x:
		on.draw_texture_rect(tex, Rect2(x, y, w, tex.get_height() * P), false)
		x += w

## The ship, coming in: the train overtakes it, from its bridge to its bow.
func ship_at() -> Vector2:
	return (Vector2(lerpf(260.0, -1290.0, clampf(time / 12.0, 0.0, 1.0)), rail_y() + 92.0 - 820.0) / P).round() * P + Vector2(0, P * roundf(sin(time * 1.3) * 1.4))

func draw_back() -> void:
	if in_town():
		if rail_y() - 460.0 < size.y: tile(back, NEAR, rail_y() + 12.0 - NEAR.get_height() * P, time * 420.0)
		back.draw_rect(Rect2(0, rail_y() + 10.0, size.x, size.y), Color8(66, 82, 128))
	else:
		var at := lamp()
		var y := rail_y() + 74.0                                   # the sea ice, out to where it is lost in the snow
		for i in 8: back.draw_rect(Rect2(0, y + i * i * 4.0, size.x, size.y), Color8(66, 104, 146).lerp(Color8(120, 166, 204), i / 7.0))
		for i in 60:
			var u := fposmod(i * 0.618, 1.0)
			back.draw_rect(Rect2((Vector2(fposmod(i * 311.0 - time * lerpf(240.0, 620.0, u), size.x + 200.0) - 100.0, y + 8.0 + u * u * 190.0) / P).floor() * P, Vector2(20.0 + 60.0 * u, P * (1.0 + roundf(u * 2.0)))), Color8(196, 222, 242) if i % 3 else Color8(44, 78, 120))
		var ship := ship_at()
		back.draw_rect(Rect2(0, y + 10.0, ship.x + 60.0, 26), Color8(12, 26, 58))                       # open water behind it
		back.draw_texture_rect(SHIP, Rect2(ship, Vector2(2120, 840)), false)
		for i in 40:                                              # floes, rolling away along the hull
			var u := fposmod(i * 0.618, 1.0)
			var q := (Vector2(ship.x + fposmod(i * 97.0 - time * 60.0, 2080.0), y + 14.0 + u * 22.0 + 3.0 * sin(time * 3.0 + i)) / P).floor() * P
			back.draw_rect(Rect2(q, Vector2(20.0 + 44.0 * u, 8)), Color8(196, 226, 244))
			back.draw_rect(Rect2(q + Vector2(4, 8), Vector2(12.0 + 44.0 * u, 4)), Color8(86, 140, 190))
		for i in 26:                                              # and what flies up at the bow
			var u := fposmod(time * 1.4 + i * 0.137, 1.0)
			var a := fposmod(i * 0.754, 1.0)
			back.draw_rect(Rect2((Vector2(ship.x + 2010.0 + a * 120.0 * u + u * 50.0, y + 16.0 - (110.0 * u - 140.0 * u * u) * (0.5 + a)) / P).floor() * P, Vector2(P, P) * (2.0 + roundf(2.0 * a))), Color8(214, 236, 250))
		back.draw_texture_rect(LIGHT, Rect2(at.x - 150.0, at.y - 96.0, 300, 1000), false)
	tile(back, RAIL, rail_y() - P, time * 760.0)

func draw_front() -> void:
	var y := ice_y()
	if in_town():
		for i in 4:                                               # lamps going by
			var x := roundf((size.x * 1.3 - fposmod(time * 1100.0 + i * 700.0, 2800.0)) / P) * P
			var top := size.y * 0.3 + up * 1.3
			front.draw_rect(Rect2(x - 5, top, 10, size.y), Color8(16, 20, 42))
			front.draw_rect(Rect2(x - 20, top - 44, 40, 46), Color8(16, 20, 42))
			front.draw_rect(Rect2(x - 14, top - 38, 28, 32), Color8(255, 226, 170))
			front.draw_rect(Rect2(x - 24, top - 52, 48, 10), Color8(206, 222, 244))
		return
	if y > size.y: return
	front.draw_rect(Rect2(0, y, size.x, size.y), Color8(150, 194, 224))
	front.draw_rect(Rect2(0, y, size.x, P), Color8(206, 230, 246))
	for i in 7: front.draw_rect(Rect2(fposmod(i * 353.0 - time * 1300.0, size.x + 400.0) - 200.0, y + 10.0 + i * 5.0, 130, P), Color(0.95, 0.98, 1.0, 0.7))

func draw_glow() -> void:
	var s := storm()
	if s <= 0.0 and up > 700.0: return
	if in_town():
		for i in 4:
			var x := roundf((size.x * 1.3 - fposmod(time * 1100.0 + i * 700.0, 2800.0)) / P) * P
			for k in 4: glow.draw_rect(Rect2(x - 40.0 - k * 26.0, size.y * 0.3 + up * 1.3 - 66.0 - k * 26.0, 80.0 + k * 52.0, 88.0 + k * 52.0), Color(1.0, 0.8, 0.5, 0.045))
		return
	if s > 0.0:                                                   # what has lamps of its own
		for i in train.cars:
			var x := train.position.x - (i + 1) * 460.0
			if x > size.x or x < -460.0: continue
			for k in 7:
				if k == 3 or (i == 0 and k > 3): continue
				glow.draw_rect(Rect2(x + 16.0 + k * 60.0, train.position.y - 80.0, 44, 38), Color(1.0, 0.78, 0.45, 0.4 * s))
				glow.draw_rect(Rect2(x + 8.0 + k * 60.0, train.position.y - 88.0, 60, 54), Color(1.0, 0.7, 0.4, 0.09 * s))
		var ship := ship_at()
		for i in 7: glow.draw_rect(Rect2(ship.x + 148.0 + i * 38.0, ship.y + 184.0, 34, 34), Color(1.0, 0.82, 0.5, 0.5 * s))
		glow.draw_rect(Rect2(ship.x + 128.0, ship.y + 230.0, 304, 6), Color(0.4, 1.0, 0.95, 0.7 * s))
		for j in 6: for i in 6: if (i * 7 + j * 5) % 4: glow.draw_rect(Rect2(ship.x + 188.0 + i * 30.0, ship.y + 272.0 + j * 52.0, 20, 18), Color(1.0, 0.75, 0.42, 0.42 * s))
		glow.draw_rect(Rect2(ship.x + 40.0, ship.y + 624.0, 2020, 6), Color(0.4, 1.0, 0.95, 0.6 * s))
		for x: float in [440.0, 672.0, 904.0, 1248.0, 1480.0, 1824.0]: glow.draw_rect(Rect2(ship.x + x - 2.0, ship.y + (306.0 if x > 500.0 else 394.0), 10, 6), Color(0.4, 1.0, 0.95, (0.9 if fposmod(time + x * 0.01, 1.4) < 0.8 else 0.3) * s))
	var at := lamp()
	var facing := 0.5 + 0.5 * absf(sin(time * 1.15))
	for k in 5: Pix.disc(glow, at, (20.0 + k * 24.0) * (0.7 + 0.5 * facing), Color(1.0, 0.88, 0.6, 0.12), P)
	for f: Array in [[beam(), 1.0], [beam() + PI, 0.4]]:
		for k in 3:
			var a := 0.18 * (1.0 - k * 0.3)
			var c := Color(1.0, 0.93, 0.72, (0.1 + 0.14 * s) * float(f[1]))
			glow.draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(float(f[0]) - a) * 1900.0, at + Vector2.from_angle(float(f[0]) + a) * 1900.0]), PackedColorArray([c, Color(c, 0.02), Color(c, 0.02)]))

func word(at: Vector2, s: String, fs: int, c: Color) -> void:
	over.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0.05, 0.6 * c.a))
	over.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func draw_words() -> void:
	var u := time - TILT_END - 0.2
	var a := clampf(u / 0.6, 0.0, 1.0) * clampf((4.6 - u) / 0.5, 0.0, 1.0)
	if a <= 0.0: return
	var at := Vector2(size.x * 0.5, size.y * 0.42)
	var half := roundf((FONT.get_string_size("NORDHAVN", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x * 0.5 + 30.0) * (1.0 - pow(1.0 - clampf(u / 0.9, 0.0, 1.0), 3.0)))
	for l: Array in [["NORDHAVN", 60, 0.0, Color(0.94, 1.0, 1.0)], ["SWEDEN, TERRA", 20, 36.0, MINT]]: word(Vector2(at.x - FONT.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x / 2.0, at.y + l[2]), l[0], l[1], Color(l[3], a))
	for y: float in [-56.0, 12.0]: over.draw_rect(Rect2(at.x - half, roundf(at.y + y), half * 2.0, 2), Color(MINT, 0.85 * a))

# ---------------------------------------------------------------- the level
func into_the_level() -> void:
	landed = true
	for n: CanvasItem in [sky, back, train, front, glow, over, cover]: n.visible = false
	sky.set_process(false)
	for s: AudioStreamPlayer in [hum, wind]: s.create_tween().tween_property(s, "volume_db", -60.0, 3.0)
	station.cover_color = WHITE
	station.arrive(false)
	station.arrived.connect(look_round, CONNECT_ONE_SHOT)

func look_round() -> void:
	if done: return
	var home := station.global_position
	var light := get_tree().get_first_node_in_group("harbour_light") as Node2D
	film = create_tween()
	film.tween_interval(0.5)
	film.tween_property(station, "cam_zoom", 0.5, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_at", light.global_position + Vector2(-760, -640), 6.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.tween_interval(2.4)
	film.tween_property(station, "cam_at", home + Vector2(0, -240), 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_zoom", 0.85, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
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
