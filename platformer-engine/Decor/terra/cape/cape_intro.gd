class_name CapeIntro extends CanvasLayer
## The way to Cape Meridian, seen from beside the bullet train; about 45 seconds, once a sitting:
##   night - out of Retrania between the towers, and where the line goes down to the sea, down with it and under;
##   deep  - the glass tube on the floor of the Pacific, whales going the other way;
##   dawn  - up out of the sea into the morning, along the causeway, as a rocket goes up beside it;
##   level - into the station; the cadet gets off, and the camera pulls back for the coast, the smoke still in the sky.
## After that, coming here is only the last part. Escape skips.

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const FAR := preload("res://Assets/earth/cape/far.png")
const PADS := preload("res://Assets/earth/cape/pads.png")
const CLOUDS := preload("res://Assets/earth/cape/clouds.png")
const WHALE := preload("res://Assets/earth/cape/whale.png")
const RAIL := preload("res://Assets/earth/city/rail.png")
const TOWERS := [["far", 0.667, -0.5, 0.05], ["mid", 0.667, -0.85, 0.14], ["near", 1.0, -1.7, 0.4]]      # as over Retrania: picture, size, top, speed
const NIGHT_END := 7.6
const DEEP_END := 18.2
const DIVE := 4.5                         # the nose reaches the top of the slope
const STEEP := 0.2                        # and how steep that is
const CREST := 260.0                      # over what length it gets that steep (art px)
const DAWN_END := 34.4
const IGNITE := 6.9                       # into the dawn
const PEACH := Color8(236, 158, 136)
const SPEED := 330.0                      # art px a second

static var seen := false

@export var lines: Array[VoiceLine] = []
const LINE_AT := [0.9, 8.8, 19.4, 41.0]

var time := -1.0
var size := Vector2(1152, 648)
var done := false
var landed := false                       # in the level now
var said := 0
var player: Player
var station: TrainStation
var sky: Node2D
var city: Node2D
var sea: ColorRect
var back: Node2D
var rocket: RocketLaunch
var mid: Node2D
var train: BeachTrain
var front: Node2D
var cover: ColorRect
var skip_hint: Label
var towers: Array[Dictionary] = []
var cam := 0.0                            # how far the camera has tilted up (px)
var shake := Vector2.ZERO
var rumble: AudioStreamPlayer
var hum: AudioStreamPlayer
var film: Tween
var drops: Array[Dictionary] = []

func _ready() -> void:
	layer = 7
	sky = painter(draw_sky)
	city = Node2D.new()
	add_child(city)
	build_towers()
	sea = ColorRect.new()
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://Decor/terra/cape/sea.gdshader")
	sea.material = m
	add_child(sea)
	back = painter(draw_back)
	rocket = RocketLaunch.new()
	rocket.every = 0.0
	rocket.volume = -80.0
	add_child(rocket)
	rocket.remove_from_group("rocket_launch")
	mid = painter(draw_mid)
	train = BeachTrain.new()
	train.cars = 9
	train.track = func(x: float) -> float: return line_down(run_at(train.position.x + x * px())) - line_down(run_at(train.position.x)) if time < NIGHT_END else 0.0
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

func build_towers() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var neon := ShaderMaterial.new()
	neon.shader = preload("res://Decor/terra/neon.gdshader")
	for l: Array in TOWERS:
		var row := {"k": l[1], "top": l[2], "speed": l[3], "pics": []}
		for q: Array in [["", null, 1.0], ["_glow", add, 4.0], ["_neon", neon, 1.0]]:
			var s := Sprite2D.new()
			s.texture = load("res://Assets/earth/city/%s%s.png" % [l[0], q[0]])
			s.material = q[1]
			s.centered = false
			s.region_enabled = true
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if q[2] > 1.0 else CanvasItem.TEXTURE_FILTER_NEAREST
			city.add_child(s)
			row.pics.append([s, q[2]])
		towers.append(row)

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
	player.freeze_player()
	player.player_visuals.visible = false
	train.cadet = station.face()
	Letterbox.set_on(self, true)
	hum = Sfx.engine(self)

func px() -> float: return maxf(2.0, roundf(size.y / 250.0))
func far_px() -> float: return maxf(1.0, px() - 1.0)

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
	Sfx.engine_to(hum, 0.42 if time < DEEP_END else 0.3, delta, -24.0)
	if time >= DAWN_END:
		into_the_level()
		return
	fades()
	city.visible = time < NIGHT_END
	sea.visible = time >= DEEP_END
	rocket.visible = sea.visible
	if city.visible: place_city()
	place_train(delta)
	if sea.visible: dawn(delta)
	for n: Node2D in [sky, back, mid, front]: n.queue_redraw()

func fades() -> void:
	var c := Color(0, 0, 0, clampf(1.0 - time / 0.8, 0.0, 1.0))
	var out := absf(time - NIGHT_END)
	if out < 0.3: c = Color(0.02, 0.09, 0.2, 1.0 - out / 0.3)
	var up := time - DEEP_END
	if up > -0.7 and up < 0.9: c = Color(PEACH.lerp(Color.WHITE, 0.5), clampf(1.0 + up / 0.7, 0.0, 1.0) if up < 0.0 else 1.0 - up / 0.9)
	if time > DAWN_END - 0.8: c = Color(PEACH, (time - (DAWN_END - 0.8)) / 0.8)
	cover.color = c

func place_city() -> void:
	for i in towers.size():
		var row := towers[i]
		var k: float = maxf(roundf(px() * row.k), 1.0)
		var slide := floorf((520.0 * i + 300.0 + time * SPEED * px() * row.speed) / k)
		for q: Array in row.pics:
			var s: Sprite2D = q[0]
			s.position = Vector2(-60, floorf((size.y * row.top / px() - follow() * [0.12, 0.25, 0.5][i])) * px())
			s.scale = Vector2(k, k) * q[1]
			s.region_rect = Rect2(slide / q[1], 0, (size.x + 120.0) / k / q[1], s.texture.get_height())

## The line down to the sea: how far down it is, this far past the top of the slope (art px).
func line_down(s: float) -> float: return 0.0 if s <= 0.0 else (STEEP * s * s / (2.0 * CREST) if s < CREST else STEEP * (s - CREST / 2.0))
## How far past the top the line is at this place in the picture.
func run_at(x: float) -> float: return (time - DIVE) * SPEED + (x - size.x * 0.5) / px() - 315.0
## The camera goes down with it, but not as far.
func follow() -> float: return line_down((time - DIVE) * SPEED - 315.0) * 0.6
func rail_at(x: float) -> float: return size.y * 0.74 + roundf(line_down(run_at(x)) - follow()) * px()
## The sea: behind the line, and in front of it, where at last it closes over the picture.
func sea_behind() -> float: return roundf((size.y * 1.03 / px() - follow() * 0.8)) * px()
func sea_front() -> float: return roundf(lerpf(size.y * 1.3 - follow() * 1.3 * px(), -30.0, smoothstep(NIGHT_END - 1.0, NIGHT_END - 0.1, time)) / px()) * px()

## The cadet's window in the middle of the picture, more or less.
func place_train(delta: float) -> void:
	var p := px()
	train.scale = Vector2(p, p)
	var x := size.x * 0.5 + 315.0 * p
	var y := size.y * 0.74
	train.rotation = 0.0
	train.shade = Color.WHITE
	if time < NIGHT_END:
		x = lerpf(-40.0 * p, x, 1.0 - pow(1.0 - clampf((time - 0.5) / 3.6, 0.0, 1.0), 2.2)) + sin(time * 0.7) * 6.0 * p
		y = size.y * 0.74 + (line_down(run_at(x)) - follow()) * p
		train.shade = Color(0.78, 0.72, 0.98)
	elif time < DEEP_END:
		y = size.y * 0.7
		x += lerpf(-30.0, 30.0, (time - NIGHT_END) / (DEEP_END - NIGHT_END)) * p
		train.shade = Color(0.6, 0.8, 0.95)
	else:
		var u := time - DEEP_END
		y = size.y * 0.84 + cam * 1.5
		x += (minf(u, 9.0) * 14.0 - 60.0) * p
		train.shade = Color(0.86, 0.74, 0.84)
	train.position = (Vector2(x, y) / p).round() * p + shake + Vector2(0, p if sin(time * 23.0) > 0.93 else 0.0)
	shake = shake.move_toward(Vector2.ZERO, delta * 60.0)

# ---------------------------------------------------------------- the sky, and Retrania's night
func draw_sky() -> void:
	var p := px()
	if time < NIGHT_END:
		for i in 18: sky.draw_rect(Rect2(0, size.y * i / 18.0, size.x, size.y / 18.0 + 1.0), Color(0.05, 0.035, 0.14).lerp(Color(0.5, 0.2, 0.48), i / 17.0))
		return
	if time < DEEP_END: return
	var h := horizon()
	CapeSky.paint(sky, Rect2(Vector2.ZERO, size), h, p, time)
	var q := far_px()
	var u := time - DEEP_END
	tile(sky, CLOUDS, h - 210.0 * q + cam * 0.15, q, u * 7.0)
	tile(sky, FAR, h - 228.0 * q, q, 300.0 + u * 9.0)

func tile(on: Node2D, tex: Texture2D, y: float, k: float, slide: float) -> void:
	var w := tex.get_width() * k
	var x := -fposmod(floorf(slide) * k, w)
	while x < size.x:
		on.draw_texture_rect(tex, Rect2(x, roundf(y), w, tex.get_height() * k), false)
		x += w

# ---------------------------------------------------------------- the deep
func deep() -> float: return clampf((time - NIGHT_END) / (DEEP_END - NIGHT_END), 0.0, 1.0)

func draw_back() -> void:
	if time < NIGHT_END: return
	if time >= DEEP_END:
		draw_coast()
		return
	var p := px()
	var u := time - NIGHT_END
	var rise := smoothstep(0.72, 1.0, deep())
	for i in 24:
		var k := i / 23.0
		back.draw_rect(Rect2(0, floorf(size.y * i / 24.0), size.x, size.y / 24.0 + 1.0), Color8(26, 84, 128).lerp(Color8(6, 20, 50), pow(k, 0.7)).lerp(Color8(190, 226, 214).lerp(Color8(44, 122, 150), k), rise))
	for i in 6:                                              # what light gets down here
		var x := fposmod(size.x * (0.2 * i + 0.1) - u * 40.0, size.x * 1.3) - size.x * 0.1
		for k in 20: back.draw_rect(Rect2(floorf((x - k * 7.0 * p) / p) * p, k * size.y * 0.035, (26.0 + k * 1.5) * p, size.y * 0.035 + 1.0), Color(0.6, 0.95, 1.0, (0.06 + 0.08 * rise) * (1.0 - k / 20.0)))
	for q: Array in [[1.55, 0.3, 1.7, 8.0, 0.55], [0.7, 0.17, 3.4, 9.5, 0.75]]:     # whales, going the other way
		var x := size.x * (1.12 - (u - float(q[2])) / float(q[3]) * 1.9)
		draw_whale(Vector2(x, size.y * float(q[1]) + sin(u * 0.7 + float(q[0])) * 8.0 * p), p * float(q[0]), Color(1, 1, 1).lerp(Color8(40, 100, 146), 1.0 - float(q[4]) * (0.75 + 0.5 * rise)))
	for s in 4:                                              # shoals
		var c := Vector2(fposmod(size.x * (0.35 * s + 0.6) - u * (70.0 + s * 22.0), size.x * 1.5) - size.x * 0.2, size.y * (0.2 + 0.09 * s))
		for i in 26:
			var at := c + Vector2(sin(i * 2.4) * 46.0 + sin(u * 1.6 + i) * 4.0, cos(i * 1.7) * 13.0 + sin(u * 2.1 + i * 0.6) * 3.0) * p
			back.draw_rect(Rect2((at / p).floor() * p, Vector2(3.0 * p, p)), Color(0.62, 0.86, 0.94, 0.75))
			back.draw_rect(Rect2((at / p).floor() * p + Vector2(3.0 * p, -p), Vector2(p, 3.0 * p)), Color(0.4, 0.66, 0.8, 0.75))
	for l: Array in [[0.18, 0.66, Color8(20, 62, 98)], [0.45, 0.76, Color8(12, 40, 72)]]:      # the sea floor
		var slide := floorf(u * SPEED * float(l[0]))
		var w := 4.0 * p
		for i in int(size.x / w) + 2:
			var a := (floorf(slide / 4.0) + i) * 0.052 / float(l[0]) * 0.2
			var h := (sin(a) * 15.0 + sin(a * 2.7 + 1.0) * 9.0 + sin(a * 7.3) * 3.0 + (16.0 * maxf(sin(a * 0.6), 0.0)))
			var y := roundf(size.y * float(l[1]) / p - h) * p
			back.draw_rect(Rect2(i * w - fposmod(slide, 4.0) * p, y, w, size.y - y), (l[2] as Color).lerp(Color8(60, 140, 160), rise * 0.6))
			back.draw_rect(Rect2(i * w - fposmod(slide, 4.0) * p, y, w, p), (l[2] as Color).lightened(0.22).lerp(Color8(120, 200, 206), rise * 0.6))

## In slices, so its whole body takes the stroke.
func draw_whale(at: Vector2, k: float, tint: Color) -> void:
	var w := 10.0
	for i in 23:
		var u := i / 22.0
		var bend := sin(time * 1.5 - u * 2.4) * (1.0 - u) * (1.0 - u) * 11.0
		back.draw_texture_rect_region(WHALE, Rect2(roundf(at.x + i * w * k), roundf(at.y + bend * k), ceilf(w * k), 84.0 * k), Rect2(i * w, 0, w, 84), tint)

const RIB := 96.0
func ribs() -> Array:                                    # where the tube's rings are now (screen x)
	var p := px()
	var out := []
	var x := -fposmod(time * SPEED, RIB) * p
	while x < size.x + RIB * p:
		out.append(x)
		x += RIB * p
	return out

func draw_mid() -> void:
	var p := px()
	if time < NIGHT_END:                                 # the viaduct
		var sea_y := sea_behind()                       # the sea at night, with the city in it
		if sea_y < size.y:
			for i in 8: mid.draw_rect(Rect2(0, sea_y + i * i * 2.0 * p, size.x, size.y), Color8(74, 44, 112).lerp(Color8(14, 24, 62), i / 7.0))
			mid.draw_rect(Rect2(0, sea_y, size.x, p), Color8(214, 120, 176))
			for i in 60:
				var u := fposmod(i * 0.618, 1.0)
				var wx := fposmod(i * 211.0 - time * lerpf(90.0, 420.0, u) * p, size.x + 160.0) - 80.0
				mid.draw_rect(Rect2((Vector2(wx, sea_y + (4.0 + u * u * 80.0) * p) / p).floor() * p, Vector2(8.0 + 30.0 * u, 1.0) * p), [Color(1.0, 0.5, 0.75, 0.5), Color(0.45, 0.9, 1.0, 0.45), Color(1.0, 0.8, 0.5, 0.45)][i % 3])
		var step := 8.0                                  # in slices, so it can curve
		var from := fposmod(time * SPEED, step)
		for i in int(size.x / (step * p)) + 2:
			var x := (i * step - from) * p
			mid.draw_texture_rect_region(RAIL, Rect2(x, rail_at(x + step * p * 0.5) - p, step * p, RAIL.get_height() * p), Rect2(fposmod(floorf(time * SPEED / step) * step + i * step, RAIL.get_width()), 0, step, RAIL.get_height()))
	elif time < DEEP_END:
		var y := size.y * 0.7
		mid.draw_rect(Rect2(0, y - 68.0 * p, size.x, 86.0 * p), Color(0.45, 0.85, 1.0, 0.1))
		for x: float in ribs():
			for k in 3: mid.draw_rect(Rect2(x + (k + 1) * 3.0 * p, y - (62.0 - k * 3.0) * p, 3.0 * p, 5.0 * p), Color8(40, 74, 108))
			mid.draw_rect(Rect2(x + 12.0 * p, y - 58.0 * p, 3.0 * p, 62.0 * p), Color8(30, 58, 92))
			mid.draw_rect(Rect2(x + 40.0 * p, y + 14.0 * p, 10.0 * p, size.y), Color8(16, 34, 60))      # what it stands on
		mid.draw_rect(Rect2(0, y, size.x, 5.0 * p), Color8(56, 82, 116))
		mid.draw_rect(Rect2(0, y, size.x, p), Color8(150, 190, 214))
	else:                                                # the causeway
		var y := size.y * 0.84 + cam * 1.5
		var w := 74.0 * p
		var x := -fposmod((time - DEEP_END) * SPEED * p, w)
		while x < size.x:
			mid.draw_rect(Rect2(x + 30.0 * p, y + 8.0 * p, 11.0 * p, size.y), Color8(40, 42, 76))
			mid.draw_rect(Rect2(x + 30.0 * p, y + 8.0 * p, 3.0 * p, size.y), Color8(120, 104, 150))
			x += w
		mid.draw_rect(Rect2(0, y, size.x, 10.0 * p), Color8(56, 62, 100))
		mid.draw_rect(Rect2(0, y, size.x, 2.0 * p), Color8(110, 230, 226))
		mid.draw_rect(Rect2(0, y + 8.0 * p, size.x, 2.0 * p), Color8(28, 28, 54))

# ---------------------------------------------------------------- dawn
func horizon() -> float: return roundf(size.y * 0.55 + cam) + shake.y
func pad_x() -> float: return size.x * (0.9 - 0.034 * (time - DEEP_END)) + shake.x

func dawn(delta: float) -> void:
	var u := time - DEEP_END
	var q := far_px()
	var h := horizon()
	sea.position = Vector2(0, h)
	sea.size = Vector2(size.x, maxf(size.y * 1.2 - h, 4.0))
	var m := sea.material as ShaderMaterial
	m.set_shader_parameter("size", sea.size)
	m.set_shader_parameter("px", px())
	m.set_shader_parameter("slide", u * 260.0)
	rocket.scale = Vector2(q, q)
	rocket.position = Vector2(roundf(pad_x()), h - 4.0 * q)
	if u >= IGNITE and rocket.t < 0.0:
		rocket.ignite()
		rumble = AudioStreamPlayer.new()
		rumble.stream = Sfx.file("rocket_rumble")
		rumble.volume_db = -40.0
		rumble.pitch_scale = 0.8
		add_child(rumble)
		rumble.play()
		rumble.create_tween().tween_property(rumble, "volume_db", -17.0, 2.2)
	if rocket.t > 0.3 and rocket.t < 7.0:
		var k := 2.2 * minf(rocket.t / RocketLaunch.HOLD, 1.0) * clampf((7.0 - rocket.t) / 3.0, 0.0, 1.0)
		shake = Vector2(randf_range(-k, k), randf_range(-k, k)).round()
	# up a little for the countdown, then after it
	var want := size.y * 0.12 * smoothstep(4.4, 6.7, u)
	if rocket.t > 0.0: want = maxf(want, (-RocketLaunch.at(rocket.t).y + 100.0) * q - size.y * 0.55 + size.y * 0.46)
	cam = lerpf(cam, want, 1.0 - exp(-delta * 4.0))

func draw_coast() -> void:
	var q := far_px()
	var h := horizon() + 10.0 * q
	var x := pad_x() - 800.0 * q
	back.draw_texture_rect(PADS, Rect2(roundf(x), h - 306.0 * q, 1600.0 * q, PADS.get_height() * q), false)
	back.draw_texture_rect(PADS, Rect2(roundf(x + 1600.0 * q), h - 306.0 * q, 1600.0 * q, PADS.get_height() * q), false)
	if rocket.t > 0.0 and rocket.t < 12.0:                 # its light on the water
		var k := minf(rocket.t * 1.4, 1.0) * clampf((12.0 - rocket.t) / 6.0, 0.0, 1.0)
		for i in 16: back.draw_rect(Rect2(roundf((pad_x() - (20.0 - i * 0.6 + 6.0 * sin(time * 9.0 + i * 2.0)) * q) / q) * q, h + (4.0 + i * 5.0) * q, (40.0 - i * 1.2) * q, 2.0 * q), Color(1.0, 0.86, 0.55, 0.75 * k * (1.0 - i / 18.0)))

# ---------------------------------------------------------------- in front of the train
func draw_front() -> void:
	var p := px()
	if time < NIGHT_END:
		for i in 9:                                         # lamps going by
			var x := size.x * 1.3 - fposmod(time * SPEED * p * 1.9 + i * size.x * 0.34, size.x * 3.06)
			front.draw_rect(Rect2(x, size.y * 0.12, 5.0 * p, size.y), Color(0.05, 0.04, 0.12, 0.85))
			front.draw_rect(Rect2(x - 40.0 * p, size.y * 0.3, 90.0 * p, p), Color(1.0, 0.5, 0.8, 0.3))
		draw_dive()
	elif time < DEEP_END:
		var y := size.y * 0.7
		var rise := smoothstep(0.72, 1.0, deep())
		front.draw_rect(Rect2(0, y - 68.0 * p, size.x, 86.0 * p), Color(0.5, 0.9, 1.0, 0.1))
		for q: Array in [[-68.0, 2.0, 0.9], [-60.0, 1.0, 0.45], [-52.0, 3.0, 0.16], [10.0, 1.0, 0.3], [16.0, 2.0, 0.7]]: front.draw_rect(Rect2(0, y + float(q[0]) * p, size.x, float(q[1]) * p), Color(0.75, 0.97, 1.0, float(q[2])))
		for x: float in ribs():
			front.draw_rect(Rect2(x - 3.0 * p, y - 72.0 * p, 7.0 * p, 94.0 * p), Color8(34, 62, 96))
			front.draw_rect(Rect2(x - 3.0 * p, y - 72.0 * p, 2.0 * p, 94.0 * p), Color8(120, 176, 206))
			front.draw_rect(Rect2(x - 1.0 * p, y - 66.0 * p, 4.0 * p, 5.0 * p), Color8(255, 236, 190))
			for k in 3: front.draw_rect(Rect2(x - (8.0 + k * 9.0) * p, y - (68.0 + k * 3.0) * p, (18.0 + k * 18.0) * p, (9.0 + k * 6.0) * p), Color(1.0, 0.92, 0.7, 0.06))
		for i in 40:                                        # bits in the water, and bubbles once it climbs
			var s := 0.6 + fposmod(i * 0.37, 1.0)
			var at := Vector2(fposmod(i * 173.0 - time * SPEED * p * 0.8 * s, size.x), fposmod(i * 91.0 - time * (6.0 + 260.0 * rise) * s, size.y))
			front.draw_rect(Rect2((at / p).floor() * p, Vector2(p, p) * (1.0 + roundf(rise * s))), Color(0.8, 1.0, 1.0, 0.25 + 0.5 * rise))
	else: draw_spray()
	draw_route()
	draw_words()

## It goes in: the sea in front of it, and what its nose throws up.
func draw_dive() -> void:
	var y := sea_front()
	if y > size.y: return
	var p := px()
	for i in 6: front.draw_rect(Rect2(0, y + i * 14.0 * p, size.x, size.y + 60.0), Color(Color8(24, 74, 128).lerp(Color8(6, 26, 60), i / 5.0), 0.42))
	for i in int(size.x / (6.0 * p)) + 1:
		var h := roundf(2.0 * sin(i * 0.35 + time * 7.0) + 1.5 * sin(i * 0.13 - time * 4.0))
		front.draw_rect(Rect2(i * 6.0 * p, y + (h - 2.0) * p, 6.0 * p, 2.0 * p), Color8(170, 220, 240))
		front.draw_rect(Rect2(i * 6.0 * p, y + h * p, 6.0 * p, 4.0 * p), Color8(70, 140, 186))
	var wet := size.x + 400.0                            # where the line goes under
	for i in 60:
		if rail_at(i * size.x / 50.0) - 30.0 * p > y:
			wet = i * size.x / 50.0
			break
	if wet > train.position.x: return
	for i in 90:
		var s := fposmod(i * 0.618, 1.0)
		var t := fposmod(time * (1.1 + s) + i * 0.173, 1.0)
		var at := Vector2(wet + (s - 0.35) * 150.0 * p * (0.3 + t), y - (120.0 * t - 150.0 * t * t) * p * (0.4 + fposmod(i * 0.377, 1.0)))
		front.draw_rect(Rect2((at / p).floor() * p, Vector2(p, p) * (1.0 + roundf(s * 2.0))), Color(0.85, 0.96, 1.0, 0.95 * (1.0 - t)))

## The water it brings up with it, off its nose and back.
func draw_spray() -> void:
	var p := px()
	var u := time - DEEP_END
	if u > 3.2: return
	for i in 130:
		var s := fposmod(i * 0.618, 1.0)
		var t := fposmod(u * (0.9 + s) + i * 0.173, 1.0)
		var x := size.x * (1.1 - 1.25 * fposmod(i * 0.377 + t * 0.35, 1.0))
		var y := size.y * 0.62 - (90.0 * t - 150.0 * t * t) * p * (0.4 + s) + cam
		front.draw_rect(Rect2((Vector2(x, y) / p).floor() * p, Vector2(p, p) * (1.0 + roundf(s * 1.6))), Color(1.0, 0.95, 0.9, 0.9 * (1.0 - u / 3.2) * (1.0 - t)))

## Where on the line it is.
func draw_route() -> void:
	var a := clampf((time - 1.6) / 0.6, 0.0, 1.0) * clampf((DEEP_END + 1.0 - time) / 0.6, 0.0, 1.0)
	if a <= 0.0: return
	var w := 420.0
	var at := Vector2(roundf(size.x / 2.0 - w / 2.0), roundf(size.y * 0.1) + 34.0)
	front.draw_rect(Rect2(at - Vector2(26, 24), Vector2(w + 52, 58)), Color(0.03, 0.05, 0.1, 0.72 * a))
	word(at + Vector2(-10, -4), "RETRANIA", 20, Color(1.0, 0.55, 0.8, a))
	word(at + Vector2(w + 10 - FONT.get_string_size("CAPE MERIDIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, -4), "CAPE MERIDIAN", 20, Color(1.0, 0.75, 0.5, a))
	front.draw_rect(Rect2(at + Vector2(0, 12), Vector2(w, 4)), Color(0.3, 0.42, 0.58, a))
	var k := clampf((time - 1.6) / (DEEP_END - 1.6), 0.0, 1.0)
	front.draw_rect(Rect2(at + Vector2(0, 12), Vector2(roundf(w * k), 4)), Color(0.4, 0.9, 1.0, a))
	front.draw_rect(Rect2(at + Vector2(roundf(w * k) - 6, 8), Vector2(12, 12)), Color(1, 1, 1, a))
	var fast := "%d KM/H" % (int(lerpf(320.0, 4200.0, smoothstep(0.0, 0.55, k)) / 10.0) * 10)
	word(at + Vector2(roundf(w / 2.0 - FONT.get_string_size(fast, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x / 2.0), 28), fast, 10, Color(0.7, 0.85, 1.0, a))

func word(at: Vector2, s: String, fs: int, c: Color) -> void:
	front.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0.05, 0.6 * c.a))
	front.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func draw_words() -> void:
	var u := time - DEEP_END
	var a := clampf((u - 0.6) / 0.5, 0.0, 1.0) * clampf((4.0 - u) / 0.4, 0.0, 1.0)
	if a > 0.0:
		var at := Vector2(size.x * 0.33, size.y * 0.32)
		var half := roundf((FONT.get_string_size("CAPE MERIDIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x * 0.5 + 24.0) * (1.0 - pow(1.0 - clampf((u - 0.6) / 0.9, 0.0, 1.0), 3.0)))
		for l: Array in [["CAPE MERIDIAN", 60, 0.0, Color(1.0, 0.98, 0.94)], ["FLORIDA, TERRA", 20, 36.0, Color(1.0, 0.86, 0.6)]]:
			word(Vector2(at.x - FONT.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x / 2.0, at.y + l[2]), l[0], l[1], Color(l[3], a))
		for y: float in [-56.0, 12.0]: front.draw_rect(Rect2(at.x - half, roundf(at.y + y), half * 2.0, 2), Color(1.0, 0.7, 0.42, 0.9 * a))
	var left := IGNITE - u                                   # the count, by the pad
	if left < 3.0 and left > -1.6:
		var s := str(ceili(left)) if left > 0.0 else "LIFTOFF"
		var fs := 60 if left > 0.0 else 30
		var k := 1.0 - fposmod(-left, 1.0) * 0.6 if left > 0.0 else clampf((left + 1.6) / 0.5, 0.0, 1.0)
		word(Vector2(pad_x() - 150.0 * far_px() - FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, horizon() - 90.0 * far_px()), s, fs, Color(1.0, 0.95, 0.85, k))

# ---------------------------------------------------------------- the level
func into_the_level() -> void:
	landed = true
	for n: CanvasItem in [sky, city, sea, back, rocket, mid, train, front, cover]: n.visible = false
	rocket.set_process(false)
	for s: AudioStreamPlayer in [hum, rumble]:
		if s: s.create_tween().tween_property(s, "volume_db", -60.0, 3.0)
	var there := get_tree().get_first_node_in_group("rocket_launch") as RocketLaunch
	if there: there.t = 17.0                                  # its smoke still hangs over the coast
	station.cover_color = PEACH
	station.arrive(false)
	station.arrived.connect(look_round, CONNECT_ONE_SHOT)

func look_round() -> void:
	if done: return
	var home := station.global_position
	film = create_tween()
	film.tween_interval(0.5)
	film.tween_property(station, "cam_zoom", 0.5, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_at", home + Vector2(1250, -450), 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.tween_interval(0.9)
	film.tween_property(station, "cam_at", home + Vector2(0, -240), 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_zoom", 0.85, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.tween_callback(finish.bind(false))

func finish(skipped: bool) -> void:
	if done: return
	done = true
	seen = true
	visible = false
	set_process(false)
	if film: film.kill()
	for s: AudioStreamPlayer in [hum, rumble]:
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
