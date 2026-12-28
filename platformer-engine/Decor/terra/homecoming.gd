class_name Homecoming extends CanvasLayer
## Back to Retrania by bullet train; about 30 seconds, once a sitting:
##   the wall - by night along the Great Wall, a thousand paper lanterns going up from it;
##   the city - out of the tunnel among the tops of the towers, the city's dragon of light winding round them, and down
##              to the train running along over the shops;
##   level    - in over Upgrade Street: the train stops at the lift, and the cadet rides down.
## After that, coming home is only the lift. Escape skips. RetraniaIntro calls it.

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const KARST := preload("res://Assets/earth/city/karst.png")
const WALL := preload("res://Assets/earth/city/wall.png")
const RAIL := preload("res://Assets/earth/city/rail.png")
const P := 2.0                            # screen px of an art px
const WALL_END := 10.6
const CITY_END := 21.6
const FLASH := Color(0.93, 0.74, 0.95)
const CYAN := Color(0.4, 0.92, 1.0)

static var seen := false

@export var lines: Array[VoiceLine] = []
const LINE_AT := [1.4, 12.2, 22.6]

var time := -1.0
var size := Vector2(1152, 648)
var done := true
var landed := false
var said := 0
var player: Player
var station: TrainStation
var rail: BulletRail
var back: Node2D
var train: BeachTrain
var front: Node2D
var words: Node2D
var cover: ColorRect
var skip_hint: Label
var town: Node2D
var air: ColorRect
var dragon: HoloDragon
var line: Node2D
var rows: Array[Dictionary] = []
var burst := false
var hum: AudioStreamPlayer
var film: Tween
var hidden: Array[CanvasItem] = []

func _ready() -> void:
	layer = 7
	back = painter(self, draw_wall)
	train = BeachTrain.new()
	train.cars = 9
	add_child(train)
	front = painter(self, draw_near)
	build_town()
	move_child(train, -1)                                          # (in front of either)
	move_child(front, -1)
	words = painter(self, draw_words)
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

func painter(to: Node, f: Callable) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	n.draw.connect(f)
	to.add_child(n)
	return n

func play() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	station = get_tree().get_first_node_in_group("train_station") as TrainStation
	if player == null or station == null: return
	if seen:                                       # been away before: only the lift
		station.arrive(true)
		return
	seen = true
	done = false
	time = 0.0
	visible = true
	set_process(true)
	for q in ["City", "SkyRoad", "BulletRail", "Street", "AeroPort", "Props"]:      # the level needn't be drawn behind all this
		var it := get_parent().get_node_or_null(q) as CanvasItem
		if it and it.visible: hidden.append(it)
	for it in hidden: it.visible = false
	player.freeze_player()
	player.player_visuals.visible = false
	train.cadet = station.face()
	station.busy = true
	Letterbox.set_on(self, true)
	hum = Sfx.engine(self)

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
	Sfx.engine_to(hum, 0.32 if time < WALL_END else 0.46, delta, -24.0)
	if time >= CITY_END:
		into_the_level()
		return
	var c := Color(0, 0, 0, clampf(1.0 - time / 1.0, 0.0, 1.0))
	if time > WALL_END - 0.7: c.a = clampf(1.0 - absf(time - WALL_END + 0.1) / 0.6, 0.0, 1.0)
	if time > CITY_END - 0.7: c = Color(FLASH, clampf((time - CITY_END + 0.7) / 0.6, 0.0, 1.0))
	if not burst and time > WALL_END:        # out of the tunnel
		burst = true
		Sfx.play_part(self, "train_passing", -17.0, 7.0, 6.0, 1.1)
	cover.color = c
	var out := time < WALL_END
	for n: CanvasItem in [back, front]: n.visible = out
	town.visible = not out
	train.scale = Vector2(P, P)
	train.shade = Color(0.78, 0.74, 0.98) if out else Color(0.92, 0.84, 1.0)
	train.position = (Vector2(size.x * 0.5 + 640.0 + (lerpf(-260.0, 120.0, time / WALL_END) if out else 30.0 * sin(time * 0.6)), line_y() + (0.0 if out else up())) / P).round() * P + Vector2(0, P if sin(time * 23.0) > 0.93 else 0.0)
	if out:
		back.queue_redraw()
		front.queue_redraw()
	else: show_town()
	words.queue_redraw()


func line_y() -> float: return roundf(size.y * 0.79 / P) * P

# ---------------------------------------------------------------- the wall
func bands(on: Node2D, box: Vector2, a: Color, b: Color, n: int) -> void:
	for i in n: on.draw_rect(Rect2(0, floorf(box.y * i / n), box.x, ceilf(box.y / n) + 1.0), a.lerp(b, float(i) / (n - 1)))

func draw_wall() -> void:
	bands(back, Vector2(size.x, size.y * 0.8), Color(0.04, 0.035, 0.13), Color(0.5, 0.2, 0.48), 22)
	for i in 120:
		var on := 0.4 + 0.4 * sin(time * (0.8 + fposmod(i * 0.618, 1.0)) + i * 2.0)
		back.draw_rect(Rect2((Vector2(fposmod(i * 0.61803, 1.0) * size.x, size.y * 0.5 * pow(fposmod(i * 0.754877, 1.0), 1.3)) / P).floor() * P, Vector2(P, P)), Color(0.9, 0.9, 1.0, on))
	var moon := (Vector2(size.x * 0.7, size.y * 0.24) / P).floor() * P
	for i in 3: Pix.disc(back, moon, (52.0 - i * 6.0) * P, Color(1.0, 0.8, 0.7, 0.05), P)
	Pix.disc(back, moon, 36.0 * P, Color8(255, 232, 196), P)
	for q: Array in [[-10, -8, 8], [9, 5, 11], [-6, 15, 5], [16, -14, 5], [-20, 6, 4]]: Pix.disc(back, moon + Vector2(q[0], q[1]) * P, float(q[2]) * P, Color8(236, 204, 176), P)
	AndesSky.row(back, KARST, Rect2(Vector2.ZERO, size), size.y * 0.8, P, time * 34.0)
	lanterns(0, 60, 0.6, 0.35)
	AndesSky.row(back, WALL, Rect2(Vector2.ZERO, size), size.y * 0.93, P, 260.0 + time * 105.0)
	lanterns(1, 46, 1.0, 0.8)
	var w := RAIL.get_width() * P
	var x := -fposmod(floorf(time * 760.0 / P) * P, w)
	while x < size.x:
		back.draw_texture_rect(RAIL, Rect2(x, line_y() - P, w, RAIL.get_height() * P), false)
		x += w

## Paper lanterns, going up from the wall for those who are out there.
func lanterns(lay: int, n: int, big: float, slide: float, on: Node2D = back) -> void:
	for i in n:
		var a := fposmod(i * 0.61803 + lay * 0.37, 1.0)
		var u := fposmod(i * 0.754877 + time * (0.026 + 0.02 * a) * big, 1.0)                     # how far up
		var x := fposmod(a * 1.3 * size.x - time * 60.0 * slide + 22.0 * sin(time * 0.6 + i), size.x * 1.2) - size.x * 0.1
		var at := (Vector2(x, size.y * (0.86 - 0.95 * u)) / P).floor() * P
		var s := roundf(lerpf(5.0, 2.0, u) * big * (0.8 + 0.5 * a)) * P
		var lit := (0.8 + 0.2 * sin(time * 5.0 + i * 3.0)) * clampf(u * 8.0, 0.0, 1.0)
		on.draw_rect(Rect2(at - Vector2(s, s) * 1.5, Vector2(s * 4.0, s * 4.4)), Color(1.0, 0.5, 0.2, 0.1 * lit))
		on.draw_rect(Rect2(at - Vector2(s, s) * 0.5, Vector2(s * 2.0, s * 2.4)), Color(1.0, 0.5, 0.2, 0.14 * lit))
		on.draw_rect(Rect2(at, Vector2(s, s * 1.4)), Color8(236, 96, 60))
		on.draw_rect(Rect2(at + Vector2(0, s * 0.7), Vector2(s, s * 0.7)), Color8(255, 190, 96))
		on.draw_rect(Rect2(at + Vector2(0, s * 1.4 - P), Vector2(s, P)), Color8(255, 246, 196))

func draw_near() -> void:
	lanterns(3, 9, 2.6, 5.0, front)
	for i in 5:                                                       # pines going by
		var x := roundf((size.x * 1.4 - fposmod(time * 1250.0 + i * 733.0, size.x * 3.1)) / P) * P
		var h := 96.0 + 30.0 * (i % 3)
		front.draw_rect(Rect2(x - 4, size.y - h, 8, h), Color8(14, 12, 28))
		for k in 7: front.draw_rect(Rect2(x - (12.0 + k * 9.0), size.y - h - 26.0 + k * 24.0, 24.0 + k * 18.0, 14), Color8(14, 14, 32))

# ---------------------------------------------------------------- the city
## One of the level's own rows of buildings, going by: its picture, what glows round it, what shines in it.
func row(what: String, foot: float, deep: float, speed: float) -> void:
	var n := Node2D.new()
	town.add_child(n)
	var neon := ShaderMaterial.new()
	neon.shader = preload("res://Decor/terra/neon.gdshader")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for q: Array in [["", 2.0, null], ["_glow", 8.0, add], ["_neon", 2.0, neon]]:
		var s := Sprite2D.new()
		s.texture = load("res://Assets/earth/city/%s%s.png" % [what, q[0]])
		s.scale = Vector2(q[1], q[1])
		s.centered = false
		s.material = q[2]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if q[1] > 2.0 else CanvasItem.TEXTURE_FILTER_NEAREST
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		n.add_child(s)
	rows.append({"node": n, "foot": foot, "deep": deep, "speed": speed})

func build_town() -> void:
	town = Node2D.new()
	town.visible = false
	add_child(town)
	var sky := ColorRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.material = (get_parent().get_node("Sky/SkyGradient") as ColorRect).material
	sky.size = Vector2(4000, 2400)
	town.add_child(sky)
	air = sky
	town.add_child(RetraniaSky.new())
	row("far", 0.98, 0.42, 26.0)
	row("mid", 1.06, 0.62, 74.0)
	dragon = HoloDragon.new()
	dragon.wide = 430.0
	dragon.high = 120.0
	dragon.speed = 0.13
	row("near", 1.12, 0.8, 170.0)
	town.add_child(dragon)
	row("street", 1.16, 1.0, 430.0)
	line = painter(town, draw_line)

## The picture starts among the tops of the towers and comes down to the train.
func up() -> float: return 860.0 * (1.0 - smoothstep(WALL_END + 1.6, WALL_END + 6.6, time))

func show_town() -> void:
	var t := time - WALL_END
	air.size = size
	for q in rows:
		for s: Sprite2D in q.node.get_children():
			var k := s.scale.x
			var slide := floorf(t * float(q.speed) / P) * P
			var tall := s.texture.get_height() * k
			s.region_rect = Rect2(slide / k, 0, ceilf(size.x / k) + 1.0, s.texture.get_height())
			s.position = Vector2(0, roundf((size.y * float(q.foot) + up() * float(q.deep) - tall) / P) * P)
	dragon.position = Vector2(size.x * (0.62 - 0.012 * t), size.y * 0.3 + (up() - 430.0) * 0.12)
	line.position.y = up()
	line.queue_redraw()

func draw_line() -> void:
	var w := RAIL.get_width() * P
	var x := -fposmod(floorf(time * 760.0 / P) * P, w)
	while x < size.x:
		line.draw_texture_rect(RAIL, Rect2(x, line_y() - P, w, RAIL.get_height() * P), false)
		x += w

func word(at: Vector2, s: String, fs: int, c: Color) -> void:
	words.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0.05, 0.6 * c.a))
	words.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func draw_words() -> void:
	var u := time - WALL_END - 0.6
	var a := clampf(u / 0.5, 0.0, 1.0) * clampf((4.2 - u) / 0.5, 0.0, 1.0)
	if a <= 0.0: return
	var at := Vector2(size.x * 0.5, size.y * 0.42)
	var half := roundf((FONT.get_string_size("RETRANIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x * 0.5 + 30.0) * (1.0 - pow(1.0 - clampf(u / 0.9, 0.0, 1.0), 3.0)))
	words.draw_rect(Rect2(at.x - half, at.y - 56.0, half * 2.0, 104.0), Color(0.04, 0.02, 0.1, 0.55 * a))
	for l: Array in [["RETRANIA", 60, 0.0, Color(1.0, 0.94, 0.98)], ["CHINA, TERRA", 20, 36.0, Color(1.0, 0.5, 0.75)]]: word(Vector2(at.x - FONT.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x / 2.0, at.y + l[2]), l[0], l[1], Color(l[3], a))
	for y: float in [-56.0, 12.0]: words.draw_rect(Rect2(at.x - half, roundf(at.y + y), half * 2.0, 2), Color(CYAN, 0.8 * a))

# ---------------------------------------------------------------- the level
func into_the_level() -> void:
	landed = true
	bring_back()
	for n: CanvasItem in [back, train, front, town, words, cover]: n.visible = false
	hum.create_tween().tween_property(hum, "volume_db", -60.0, 3.0)
	for r in get_tree().get_nodes_in_group("bullet_rail"): if r is BulletRail and r.loud: rail = r
	var home := station.global_position
	station.cabin = 1.0
	station.cover_color = Color(0, 0, 0, 0)
	player.global_position = home + Vector2(0, TrainStation.LIFT_TOP)
	station.cam_at = home + Vector2(-1500, -520)
	station.cam_zoom = 0.5
	station.take_camera(true)
	var flash := station.make_cover(1.0)
	flash.color = FLASH
	film = create_tween()
	film.tween_property(flash, "color:a", 0.0, 0.5)
	if rail:
		rail.set_process(false)                                        # ours is the only train for now
		rail.runs[1].on = false
		rail.runs[0].on = true
		var stop := home.x - rail.global_position.x + rail.long() * 0.5
		var from := stop - rail.long() * 0.5 - 3144.0                    # out of the picture, however long it is
		pull(from)
		film.parallel().tween_method(pull, from, stop, 4.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		Sfx.play_part(self, "train_passing", -21.0, 10.6, 3.6)
	film.parallel().tween_property(station, "cam_at", home + Vector2(0, -300), 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.parallel().tween_property(station, "cam_zoom", 0.8, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	film.tween_callback(func() -> void:
		flash.get_parent().queue_free()
		Sfx.play(self, preload("res://Assets/Sounds/dock_clamp.wav"), -22.0))
	film.tween_interval(0.5)
	film.tween_callback(func() -> void:
		station.arrived.connect(finish.bind(false), CONNECT_ONE_SHOT)
		station.arrive(false))

func bring_back() -> void:
	for it in hidden: it.visible = true
	hidden.clear()

func pull(x: float) -> void:
	if rail == null: return
	rail.runs[0].x = x
	rail.queue_redraw()
	rail.glow.queue_redraw()

## The train goes on, and the line is the city's again.
func go_on() -> void:
	if rail == null or rail.is_processing(): return
	var from: float = rail.runs[0].x
	var t := create_tween()
	t.tween_method(pull, from, from + 6000.0, 4.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		rail.runs[0].on = false
		rail.set_process(true))

func finish(skipped: bool) -> void:
	if done: return
	done = true
	bring_back()
	visible = false
	set_process(false)
	if film: film.kill()
	if hum: hum.stop()
	if skipped:
		var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
		if narrator: narrator.clear()
		if station.arrived.is_connected(finish.bind(false)): station.arrived.disconnect(finish.bind(false))
		station.settle()
	go_on()
	station.hand_over()
	Letterbox.set_on(self, false)
	if skipped and player.camera: player.camera.offset = Vector2.ZERO
