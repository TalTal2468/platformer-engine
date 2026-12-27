class_name CuscoIntro extends CanvasLayer
@warning_ignore_start("confusable_local_declaration", "standalone_ternary")
## The way up to Alto Cusco, with a condor; about 45 seconds, once a sitting:
##   lines - straight down on the desert and its old drawings, a condor over the clouds, the train a thread far below;
##   gorge - down beside it, along the wall of the canyon, bird and train side by side;
##   cloud - the bird goes up through the cloud, and out over it: the snows, and the city's name;
##   level - it comes down on the Sun Gate and rings the bell, and the camera follows the whole climb back down to the
##           square, where the train is coming in.
## After that, coming here is only the last part. Escape skips.

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const NAZCA := preload("res://Assets/earth/cusco/nazca.png")
const ABOVE := preload("res://Assets/earth/cusco/above.png")
const CANYON := preload("res://Assets/earth/cusco/canyon.png")
const OVER := preload("res://Assets/earth/cusco/over.png")               # three clouds, from above
const LINES_END := 10.4
const GORGE_END := 21.6
const CLOUD_END := 33.0
const WHITE := Color8(196, 164, 206)
const LINE_AT := [1.2, 11.6, 24.6, 42.6]
const P := 2.0

static var seen := false

@export var lines: Array[VoiceLine] = []

var time := -1.0
var size := Vector2(1152, 648)
var done := false
var landed := false                       # in the level now
var said := 0
var player: Player
var station: TrainStation
var climb: SunClimb
var back: Node2D
var train: BeachTrain
var front: Node2D
var cover: ColorRect
var skip_hint: Label
var wind: AudioStreamPlayer
var hum: AudioStreamPlayer
var film: Tween
var bird: Node2D                          # the condor, in the level
var bird_at := Vector2.ZERO
var bird_sits := false
var flap := 0.0

func _ready() -> void:
	layer = 7
	back = painter(draw_back)
	train = BeachTrain.new()
	train.cars = 7
	train.scale = Vector2(P, P)
	add_child(train)
	front = painter(draw_front)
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
	climb = get_node_or_null("../SunClimb") as SunClimb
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
	player.freeze_player()
	player.player_visuals.visible = false
	train.cadet = station.face()
	Letterbox.set_on(self, true)
	hum = Sfx.engine(self)
	wind = AudioStreamPlayer.new()
	wind.stream = Sfx.looped("wind")
	wind.volume_db = -40.0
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
	if landed:
		if bird: bird.queue_redraw()
		return
	Sfx.engine_to(hum, 0.34 if time > LINES_END and time < GORGE_END else 0.0, delta, -26.0)
	wind.volume_db = move_toward(wind.volume_db, -24.0 if time > GORGE_END else -27.0, delta * 12.0)
	if time >= CLOUD_END:
		into_the_level()
		return
	fades()
	place_train()
	back.queue_redraw()
	front.queue_redraw()

func fades() -> void:
	var c := Color(0, 0, 0, clampf(1.0 - time / 1.0, 0.0, 1.0))
	var out := absf(time - LINES_END)
	if out < 0.45: c = Color(0.16, 0.1, 0.1, 1.0 - out / 0.45)
	if time > GORGE_END - 1.4: c = Color(WHITE, clampf((time - (GORGE_END - 1.4)) / 1.1, 0.0, 1.0) * clampf((GORGE_END + 1.0 - time) / 0.9, 0.0, 1.0))
	if time > CLOUD_END - 0.9: c = Color(WHITE, (time - (CLOUD_END - 0.9)) / 0.9)
	cover.color = c

func place_train() -> void:
	train.visible = time >= LINES_END and time < GORGE_END
	if not train.visible: return
	var u := time - LINES_END
	train.position = (Vector2(size.x * 0.5 + 620.0 + 40.0 * sin(u * 0.5) + u * 16.0, ledge() + lift()) / P).round() * P + Vector2(0, P if sin(time * 23.0) > 0.93 else 0.0)

func ledge() -> float: return size.y * 0.55
func lift() -> float: return 1100.0 * pow(clampf((time - (GORGE_END - 2.2)) / 2.2, 0.0, 1.0), 2.0)      # up and away from it

func draw_back() -> void:
	if time < LINES_END: draw_lines()
	elif time < GORGE_END: draw_gorge()
	else:
		var u := time - GORGE_END
		var high := lerpf(1500.0, 3300.0, smoothstep(0.0, 7.0, u))
		AndesSky.paint(back, Rect2(Vector2.ZERO, size), P, time, high, 900.0 + u * 330.0, u > 4.0)

## Straight down on the desert, from so high that it hardly moves: the clouds between are what goes by.
func draw_lines() -> void:
	var cam := Vector2(80.0 + time * 62.0, 60.0 + time * 16.0)
	var w := NAZCA.get_width() * P
	var x := -fposmod(floorf(cam.x / P) * P, w)
	while x < size.x:
		back.draw_texture_rect(NAZCA, Rect2(x, -floorf(cam.y / P) * P, w, NAZCA.get_height() * P), false)
		x += w
	var line := roundf((560.0 - cam.y) / P) * P                       # the bullet line, and the train on it
	back.draw_rect(Rect2(0, line, size.x, 2), Color8(236, 226, 214))
	var nose := roundf((size.x * 0.3 + time * 26.0) / P) * P
	for i in 7:
		back.draw_rect(Rect2(nose - 14 - i * 16, line - 2, 14, 4), Color8(228, 222, 240))
		back.draw_rect(Rect2(nose - 12 - i * 16, line - 2, 10, 2), Color8(255, 226, 150))
	puffs(back, 1.35, P, Color(0.1, 0.04, 0.14, 0.26), Vector2(-150, 190), 5, 700.0)          # the lower clouds' shadows, far off from them
	for i in 5: back.draw_rect(Rect2(0, size.y * (0.1 + i * 0.2), size.x, size.y), Color(0.42, 0.34, 0.6, 0.05))           # the air in between
	back.draw_rect(Rect2(Vector2.ZERO, size), Color(0.42, 0.34, 0.6, 0.2))
	puffs(back, 1.35, P, Color(0.86, 0.84, 1.0, 0.9), Vector2.ZERO, 5, 700.0)
	puffs(back, 3.6, 4.0, Color.WHITE, Vector2(300, -90), 2, 1900.0)
	var at := Vector2(size.x * (0.4 + 0.07 * sin(time * 0.5)) + time * 12.0, size.y * (0.4 + 0.08 * sin(time * 0.7 + 1.0)))
	var turn := 0.1 * sin(time * 0.7 + 2.2)
	var f := 1 if fposmod(time, 4.2) > 3.4 and fposmod(time * 3.0, 1.0) > 0.5 else 0
	top_view(at, f, turn, P, Color.WHITE)
	puffs(back, 11.0, 6.0, Color(1, 1, 1, 0.9), Vector2(2300, 330), 1, 5200.0)                 # and now and then one over it

## Clouds from above: how fast against the ground, how big, and where from.
func puffs(on: Node2D, fast: float, k: float, tint: Color, off: Vector2, many: int, apart: float) -> void:
	for i in many:
		var x := fposmod(i * apart + off.x - time * 62.0 * fast + 240.0 * k, many * apart) - 240.0 * k
		if x > size.x: continue
		var y: float = off.y + size.y * [0.08, 0.62, 0.3, 0.74, 0.44][i % 5] - 75.0 * k * 0.5 - time * 16.0 * minf(fast, 4.0) * 0.3
		on.draw_texture_rect_region(OVER, Rect2((Vector2(x, y) / k).floor() * k, Vector2(240, 150) * k), Rect2((i % 3) * 240, 0, 240, 150), tint)

func top_view(at: Vector2, f: int, turn: float, k: float, tint: Color) -> void:
	back.draw_set_transform(at.round(), turn, Vector2(k, k))
	back.draw_texture_rect_region(ABOVE, Rect2(-48, -75, 90, 150), Rect2(f * 90, 0, 90, 150), tint)
	back.draw_set_transform(Vector2.ZERO)

## Along the wall of the canyon.
func draw_gorge() -> void:
	var u := time - LINES_END
	var view := Rect2(Vector2.ZERO, size)
	AndesSky.paint(back, view, P, time, 600.0, 200.0 + u * 90.0, false)
	var far := size.y * 0.98 + lift() * 0.5
	AndesSky.row(back, CANYON, view, far + 250.0, P, 500.0 + u * 230.0, Color(0.62, 0.62, 0.86))                # the wall behind that
	for i in 6: back.draw_rect(Rect2(0, far - 340.0 + i * 70.0, size.x, size.y), Color(0.3, 0.28, 0.52, 0.08))
	var top := ledge() - 250.0 * P + lift()
	AndesSky.row(back, CANYON, view, top + CANYON.get_height() * P, P, u * 620.0)
	for i in 7: back.draw_rect(Rect2(0, size.y * (0.74 + i * 0.04) + lift(), size.x, size.y), Color(0.36, 0.33, 0.58, 0.09))     # mist at the bottom

func draw_front() -> void:
	if time < LINES_END: return
	if time < GORGE_END:
		var u := time - LINES_END
		var up := lift()
		for i in 5:                                                    # posts along the line, going by
			var x := size.x * 1.2 - fposmod(u * 620.0 + i * 420.0, 2100.0)
			front.draw_rect(Rect2(roundf(x / P) * P, ledge() - 136.0 + up, 8, 138), Color8(84, 78, 92))
			front.draw_rect(Rect2(roundf(x / P) * P, ledge() - 136.0 + up, 2, 138), Color8(200, 188, 174))
			front.draw_rect(Rect2(roundf(x / P) * P - 20, ledge() - 136.0 + up, 48, 4), Color8(84, 78, 92))
		var climbs := clampf((u - 8.4) / 2.8, 0.0, 1.0)
		var at := Vector2(size.x * lerpf(-0.2, 0.42, 1.0 - pow(1.0 - clampf(u / 4.0, 0.0, 1.0), 2.0)) + 46.0 * sin(u * 0.8), size.y * (0.66 + 0.07 * sin(u * 0.9)) - climbs * climbs * size.y * 0.5)
		if u > 3.2 and u < 8.4: at.y -= 150.0 * sin(PI * (u - 3.2) / 5.2)            # over by the cadet's window, and back
		var f := int(u * 8.0) % 6 if (u < 1.4 or fposmod(u, 4.4) > 3.3 or climbs > 0.0) else 6
		AndesSky.fog(front, Rect2(Vector2.ZERO, size), size.y * 0.97 + up * 0.8, P, 300.0 + u * 480.0, 0.85)       # the cloud lies under it all, a long way down
		Condor.frame(front, f, at, 3.0, false, Color.WHITE, -0.12 * cos(u * 0.9) - climbs * 0.42)
		AndesSky.fog(front, Rect2(Vector2.ZERO, size), size.y * 1.08 + up * 1.2, P, u * 900.0, 1.0)
		return
	var u := time - GORGE_END
	var y := lerpf(size.y * 1.05, size.y * 0.46, 1.0 - pow(1.0 - clampf((u - 0.4) / 3.6, 0.0, 1.0), 2.4)) + 14.0 * sin(u * 1.1)
	var x := size.x * (0.34 + 0.05 * sin(u * 0.6)) + maxf(u - 8.0, 0.0) * 90.0
	Condor.frame(front, int(u * 8.0) % 6 if u < 4.2 or (u > 7.4 and u < 8.3) else 6, Vector2(x, y), 3.0, false, Color.WHITE, -0.3 * (1.0 - clampf(u / 4.0, 0.0, 1.0)) + 0.05 * sin(u * 1.4))
	var thick := 1.0 - smoothstep(1.0, 4.4, u)                         # the cloud it comes up through
	for i in 5: AndesSky.fog(front, Rect2(Vector2.ZERO, size), size.y * (0.5 + 0.34 * i) + u * u * 60.0, P, i * 430.0 + u * (380.0 + i * 90.0), clampf(thick * 1.3, 0.0, 1.0)) if thick > 0.0 else null
	words(u)

func word(at: Vector2, s: String, fs: int, c: Color) -> void:
	front.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.05, 0.1, 0.25, 0.6 * c.a))
	front.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func words(u: float) -> void:
	var a := clampf((u - 4.2) / 0.6, 0.0, 1.0) * clampf((9.6 - u) / 0.6, 0.0, 1.0)
	if a <= 0.0: return
	var at := Vector2(size.x * 0.64, size.y * 0.27)
	var half := roundf((FONT.get_string_size("ALTO CUSCO", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x * 0.5 + 24.0) * (1.0 - pow(1.0 - clampf((u - 4.2) / 0.9, 0.0, 1.0), 3.0)))
	for l: Array in [["ALTO CUSCO", 60, 0.0, Color(1.0, 1.0, 0.97)], ["PERU, TERRA", 20, 36.0, Color(1.0, 0.86, 0.5)]]:
		word(Vector2(at.x - FONT.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x / 2.0, at.y + l[2]), l[0], l[1], Color(l[3], a))
	for y: float in [-56.0, 12.0]: front.draw_rect(Rect2(at.x - half, roundf(at.y + y), half * 2.0, 2), Color(1.0, 0.8, 0.36, 0.9 * a))

# ---------------------------------------------------------------- the level
func into_the_level() -> void:
	landed = true
	for n: CanvasItem in [back, train, front]: n.visible = false
	hum.stop()
	wind.create_tween().tween_property(wind, "volume_db", -60.0, 6.0)
	var foot := climb.global_position + climb.gate
	bird = Node2D.new()
	bird.z_index = 6
	bird.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bird.draw.connect(draw_bird)
	get_parent().add_child(bird)
	bird_at = foot + Vector2(-900, -620)
	station.busy = true
	station.cam_at = foot + Vector2(-60, -250)
	station.cam_zoom = 0.95
	station.take_camera(true)
	film = create_tween()
	film.tween_property(cover, "color:a", 0.0, 0.8)
	film.parallel().tween_property(self, "bird_at", foot + Vector2(0, -424), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	film.tween_callback(func() -> void:
		bird_sits = true
		climb.ring(-11.0))
	film.tween_interval(1.5)
	var stops := [[Vector2(2050, -2420), 0.7, 1.3], [Vector2(860, -1960), 0.62, 1.3], [Vector2(1500, -1260), 0.6, 1.2], [Vector2(2300, -760), 0.7, 1.2], [Vector2(900, -300), 0.7, 1.5]]       # back down the way the cadet will go up
	for i in stops.size():
		var s: Array = stops[i]
		film.tween_property(station, "cam_at", s[0], s[2]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if i in [0, 4] else Tween.EASE_IN_OUT)
		film.parallel().tween_property(station, "cam_zoom", s[1], s[2]).set_trans(Tween.TRANS_SINE)
	film.tween_property(station, "cam_at", station.global_position + Vector2(-160, -190), 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_zoom", 0.95, 1.3).set_trans(Tween.TRANS_SINE)
	film.tween_callback(func() -> void:
		station.cover_color = Color(WHITE, 0.0)
		station.arrive(false)
		station.arrived.connect(func() -> void:
			if done: return
			film = create_tween()
			film.tween_property(station, "cam_at", station.global_position + Vector2(0, -240), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			film.parallel().tween_property(station, "cam_zoom", 0.85, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			film.tween_callback(finish.bind(false)), CONNECT_ONE_SHOT))

func draw_bird() -> void:
	flap += get_process_delta_time()
	Condor.frame(bird, 7 if bird_sits else (int(flap * 9.0) % 6 if flap > 1.5 else 6), bird_at, 2.0)

func finish(skipped: bool) -> void:
	if done: return
	done = true
	seen = true
	visible = false
	set_process(false)
	if film: film.kill()
	if bird: bird.queue_free()
	for s: AudioStreamPlayer in [hum, wind]:
		if s: s.stop()
	if player == null or station == null:
		player = get_tree().get_first_node_in_group("player") as Player
		station = get_tree().get_first_node_in_group("train_station") as TrainStation
	if skipped:
		var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
		if narrator: narrator.clear()
		station.settle()
	station.hand_over()
	if skipped and player.camera: player.camera.offset = Vector2.ZERO
