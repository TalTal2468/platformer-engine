class_name SaltGate extends QuestThing
## THE SALT IN ITS BONES: the builders' stone gate at the end of ARCADIA's lake. It listens for one beat, that of the spring
## the fish hatched by: F held is a long one, F tapped a short one. Then it opens on the deep salt water they made for it.
## The node stands before the gate, where the cadet can still dive.

@export var fish: NodePath
const LONG_FROM := 0.55
const SIZE := Vector2i(100, 130)                          # of the picture, in art pixels
const AT := Vector2(28128, 178)                          # its top left (world)
const HOLE := Rect2(16, 24, 68, 106)
static var made := {}
var got: Array[int] = []
var held := 0.0
var wrong := 0.0
var misses := 0
var open := 0.0
var quiet := 0.0
var hole: Node2D
var layer: CanvasLayer
var view: Control
var motes := []
var title := "THE STONE GATE"
var hint := "It listens. Wide is long, narrow is short."

func advice() -> String: return "HOLD F: A LONG ONE" if Saltplate.PATTERN[mini(got.size(), 5)] == 1 else "TAP F: A SHORT ONE"
func gone() -> bool: return Quests.flags.has("salt_gate")
func wanted() -> bool: return Quests.active(quest) and Quests.flags.has("salt_spring") and not gone()
func pointed() -> bool: return open <= 0.0
func awake() -> float: return 2000.0
func the_fish() -> Saltplate: return get_node_or_null(fish) as Saltplate

func _ready() -> void:
	super()
	open = 1.0 if gone() else 0.0
	hole = Node2D.new()                                   # behind the fish; the frame is in front of it
	hole.z_as_relative = false
	hole.z_index = 1
	hole.draw.connect(draw_hole)
	add_child(hole)

func live(delta: float) -> void:
	wrong = move_toward(wrong, 0.0, delta)
	hole.queue_redraw()
	if open > 0.0 and randf() < delta * 5.0: motes.append([Vector2(randf_range(20, 80), 128), randf_range(8, 22), 0.0])
	for m: Array in motes:
		m[0].y -= m[1] * delta
		m[2] += delta
	motes = motes.filter(func(m: Array) -> bool: return m[2] < 4.5)
	if not busy or layer == null: return
	player.velocity = Vector2.ZERO
	var size := get_viewport_rect().size
	view.position = Vector2((size.x - view.size.x) / 2.0, size.y - view.size.y - 26.0).round()
	view.queue_redraw()
	if Input.is_action_pressed("interact"):
		if quiet > 0.0 or wrong > 0.0: return
		if held == 0.0: Sfx.play(self, SaltSpring.note(true), -12.0)
		held += delta
		return
	quiet = 0.0
	if held <= 0.0: return
	got.append(1 if held > LONG_FROM else 0)
	held = 0.0
	var i := got.size() - 1
	if got[i] != Saltplate.PATTERN[i]:
		got = []
		wrong = 0.9
		misses += 1
		Sfx.play_part(self, "stones_falling", -16.0, 0.2, 0.5, 0.8)
		the_fish().goal = Vector2(27300, 360)
		return
	the_fish().goal = Vector2(27420 + got.size() * 70, 340)
	if got.size() == Saltplate.PATTERN.size(): opens()

func use() -> void:
	hold(true)
	got = []
	held = 0.0
	quiet = 1.0                                           # (until F is let go)
	var f := the_fish()
	f.phase = Saltplate.LISTENS
	f.goal = Vector2(27420, 350)
	layer = CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	view = Control.new()
	view.size = Vector2(700, 128)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.draw.connect(draw_view)
	layer.add_child(view)

func dropped() -> void:
	if layer: layer.queue_free()
	layer = null
	if not gone() and the_fish(): the_fish().phase = Saltplate.ROAMS

func _unhandled_input(event: InputEvent) -> void:
	if not busy or layer == null or not event.is_action_pressed("ui_cancel"): return
	get_viewport().set_input_as_handled()
	dropped()
	hold(false)
	key_was_down = true

func opens() -> void:
	dropped()
	busy = false
	var f := the_fish()
	f.phase = Saltplate.LISTENS
	var middle := AT + Vector2(SIZE)
	var let := func() -> void:
		open = maxf(open, 0.01)
		create_tween().tween_property(self, "open", 1.0, 3.0).set_trans(Tween.TRANS_SINE)
		Sfx.play_part(self, "stones_falling", -6.0, 0.0, 3.0, 0.6)
		if player.camera and player.camera.has_method("shake"): player.camera.shake(0.3)
	SmallFilm.play(self, [[middle + Vector2(-90, 10), 1.6, 1.6], [middle + Vector2(-150, 10), 1.5, 3.0], [middle + Vector2(-330, 20), 1.35, 2.6], [middle + Vector2(-60, 10), 1.6, 5.4]],
		[[1.2, let], [4.6, func() -> void:
			f.phase = Saltplate.LEAVES
			f.goal = Vector2(27960, 320)
			Sfx.play(self, Saltplate.hum(), -6.0)],
		[8.2, func() -> void: f.goal = Vector2(28620, 326)]],
		func() -> void:
			open = 1.0
			f.phase = Saltplate.ROAMS
			f.leg = 1
			f.goal = Saltplate.ROUND[1]
			Quests.flag("salt_gate")
			Wildlife.befriend("saltplate")
			MiningState.say(self, "Salt water. A whole deep sea of it, under the hills. They built it a home. It just couldn't get in any more."))

func draw_view() -> void:
	var v := view
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.02, 0.06, 0.09, 0.94))
	v.draw_rect(Rect2(Vector2.ZERO, v.size), PixelUI.BAD if wrong > 0.0 else QuestConsole.EDGE, false, 2.0)
	v.draw_string(PixelUI.font(), Vector2(22, 34), "THE STONES GO DARK" if wrong > 0.0 else "THE GATE LISTENS", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.BAD if wrong > 0.0 else PixelUI.GOLD)
	if misses >= 2:                                       # it is not a test of memory
		v.draw_string(PixelUI.font(), Vector2(330, 34), "PLATES", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEXT_DIM)
		Saltplate.row(v, Vector2(420, 18), Saltplate.PATTERN, Color8(120, 206, 226), 18.0)
	var w := Saltplate.row(v, Vector2(22, 56), got, PixelUI.GOLD) if not got.is_empty() else -12.0
	if held > 0.0: v.draw_rect(Rect2(22 + w + 12, 56, 18.0 + 34.0 * minf(held / LONG_FROM, 1.0), 22), Color(PixelUI.GOLD, 0.6 if held < LONG_FROM else 1.0))
	v.draw_string(PixelUI.font(), Vector2(22, 112), "HOLD F  LONG      TAP F  SHORT      ESC  LEAVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.TEAL)

# ---------------------------------------------------------------- how it looks
static func f(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void: im.fill_rect(Rect2i(x, y, w, h), c)
static func dice(a: float, b := 0.0) -> float: return SideRoom.dice(a, b)
const S := [Color8(44, 66, 78), Color8(66, 92, 102), Color8(88, 118, 124), Color8(122, 152, 150)]

static func picture(what: String) -> ImageTexture:
	if made.has(what): return made[what]
	var im := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	if what == "frame":
		for side: int in [0, 82]:                         # two pillars of big blocks
			for k in 9:
				var y := 14 + k * 13
				var c: Color = S[1].lerp(S[2], dice(k, side) * 0.7)
				var x := side + (1 if k % 2 == 1 else 0)
				f(im, x, y, 18 - 2 * (k % 2), 13, S[0]); f(im, x, y, 17 - 2 * (k % 2), 12, c); f(im, x, y, 17 - 2 * (k % 2), 1, S[3]); f(im, x, y, 1, 12, S[3].darkened(0.15))
				for q in 5: f(im, x + 2 + int(dice(q, k + side) * 12.0), y + 2 + int(dice(k + side, q) * 8.0), 2, 1, c.darkened(0.18))
		f(im, 0, 2, 100, 14, S[0]); f(im, 0, 2, 100, 12, S[2]); f(im, 0, 2, 100, 2, S[3]); f(im, 4, 14, 92, 10, S[0]); f(im, 5, 14, 90, 8, S[1]); f(im, 5, 14, 90, 1, S[2])
		for x: int in [24, 50, 74]: f(im, x, 4, 1, 10, S[0])
		for i in 6: f(im, 16 + i * 12, 15, 8, 6, Color8(26, 42, 54))      # six stones that listen
		f(im, 0, 126, 20, 4, S[0]); f(im, 80, 126, 20, 4, S[0])
		for i in 46:                                      # weed on it, as on everything down here
			var x := int(dice(i, 3.0) * 98.0)
			f(im, x, 0 + int(dice(i, 5.0) * 2.0), 3, 3 + int(dice(i, 7.0) * 5.0), [Color8(52, 116, 92), Color8(38, 92, 80), Color8(78, 142, 104)][i % 3])
		for i in 14: f(im, int(dice(i, 11.0) * 14.0) + (84 if i % 2 == 0 else 0), 24 + int(dice(i, 13.0) * 90.0), 2, 5 + int(dice(i, 17.0) * 8.0), Color8(46, 104, 88))
	else:                                                 # the door: rings, and the fish cut in it
		f(im, 0, 0, 68, 106, S[0]); f(im, 1, 0, 66, 105, S[1]); f(im, 1, 0, 1, 105, S[2])
		for k in 6: f(im, 1, 17 + k * 17, 66, 1, S[0]); f(im, 1, 18 + k * 17, 66, 1, S[2].darkened(0.1))
		for i in 60: f(im, 2 + int(dice(i, 2.0) * 62.0), int(dice(i, 4.0) * 104.0), 3, 1, S[1].darkened(0.14))
		for a in 150: for r: int in [24, 28, 31]:
			var p := Vector2(34, 52) + Vector2.from_angle(a * TAU / 150.0) * r
			f(im, int(p.x), int(p.y), 1, 1, Color8(150, 196, 200) if r == 28 else S[3].darkened(0.1))
		var cut := Saltplate.PICTURE.get_image()
		cut.decompress()
		for y in 27: for x in 56:
			var c := cut.get_pixel(int((x + 0.5) * 188.0 / 56.0), int((y + 0.5) * 92.0 / 27.0))
			if c.a > 0.5: im.set_pixel(6 + x, 39 + y, S[0].lerp(Color8(170, 214, 214), clampf(0.35 + c.get_luminance() * 0.9, 0.0, 1.0)))
		f(im, 33, 0, 1, 106, S[0]); f(im, 34, 0, 1, 106, S[2])
	made[what] = ImageTexture.create_from_image(im)
	return made[what]

func draw_hole() -> void:
	var o := AT - global_position
	if open <= 0.0: return
	for i in 27:                                          # far down, and lit from somewhere
		var y := HOLE.position.y + i * 4.0
		if y >= 130.0: break
		var u := i / 26.0
		hole.draw_rect(Rect2(o + Vector2(HOLE.position.x, y) * 2.0, Vector2(HOLE.size.x, 4) * 2.0), Color8(8, 34, 62).lerp(Color8(34, 128, 150), pow(1.0 - absf(u - 0.55) * 1.7, 2.0) if absf(u - 0.55) < 0.58 else 0.0))
	for i in 7: hole.draw_rect(Rect2(o + Vector2(22 + i * 9, 24) * 2.0, Vector2(4 + 4 * (i % 2), 106.0 * 2.0)), Color(0.6, 0.95, 1.0, 0.05 + 0.03 * sin(clock * 0.7 + i)))
	for i in 9: hole.draw_rect(Rect2(o + Vector2(16 + i * 7.6, 130 - 6 - 12 * dice(i, 6.0)) * 2.0, Vector2(8, 18 + 24 * dice(i, 6.0)) * 2.0).intersection(Rect2(o + HOLE.position * 2.0, HOLE.size * 2.0)), Color8(14, 50, 76))
	for m: Array in motes: hole.draw_rect(Rect2((o + (m[0] as Vector2) * 2.0).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(0.9, 1.0, 1.0, 0.7 * sin(minf(m[2] / 4.5, 1.0) * PI)))

func _draw() -> void:
	var o := AT - global_position
	var tint := Color(0.78, 0.92, 1.0)
	var shift := roundf(open * 34.0)
	if open < 1.0:
		var door := picture("door")
		var part := 34.0 - shift
		draw_texture_rect_region(door, Rect2(o + HOLE.position * 2.0, Vector2(part, 106) * 2.0), Rect2(shift, 0, part, 106), tint)
		draw_texture_rect_region(door, Rect2(o + (HOLE.position + Vector2(34.0 + shift, 0)) * 2.0, Vector2(part, 106) * 2.0), Rect2(34, 0, part, 106), tint)
	draw_texture_rect(picture("frame"), Rect2(o, Vector2(SIZE) * 2.0), false, tint)
	for i in 6:
		var on := gone() or open > 0.0 or i < got.size()
		var at := o + Vector2(17 + i * 12, 16) * 2.0
		if on: draw_rect(Rect2(at - Vector2(4, 4), Vector2(20, 16)), Color(0.45, 0.95, 1.0, 0.22 + 0.08 * sin(clock * 2.0 + i)))
		draw_rect(Rect2(at, Vector2(12 if Saltplate.PATTERN[i] == 1 or not on else 4, 8)), Color8(150, 246, 250) if on else (Color(0.9, 0.35, 0.3, wrong) if wrong > 0.0 else Color(0.3, 0.6, 0.7, 0.35 if wanted() and fmod(clock, 1.6) < 0.8 else 0.12)))
