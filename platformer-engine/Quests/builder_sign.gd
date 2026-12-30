class_name BuilderSign extends QuestConsole
## THREE OLD SIGNS: a stone the builders left under one of the cities. Its marks are hard to see, each stone in its own
## way, and the cadet has to find and count them: then they set the number. SUN: cut so shallow that they only
## show while the sun is low, and on that side. WATER: on the underside of the quay; the lamp shows them in the water. SAND:
## buried, and the wind through two shutters uncovers a part at a time.

enum Kind {SUN, WATER, SAND}
@export var kind := Kind.SUN
@export var marks: PackedInt32Array = []

const STONE := preload("res://Quests/old_sign.gdshader")
const W := 200
const H := 62
const TEAL := Color(0.45, 0.95, 0.85)
## Where the marks are on the stone.
const PLACES := [
	[Vector2i(36, 18), Vector2i(68, 42), Vector2i(122, 14), Vector2i(150, 45), Vector2i(180, 24)],
	[Vector2i(24, 22), Vector2i(58, 46), Vector2i(94, 15), Vector2i(134, 42), Vector2i(178, 26)],
	[Vector2i(20, 20), Vector2i(46, 44), Vector2i(74, 17), Vector2i(98, 43), Vector2i(120, 15), Vector2i(152, 42), Vector2i(182, 20)]]
const BOLTS := [Vector2i(40, 10), Vector2i(78, 34), Vector2i(112, 52), Vector2i(152, 14), Vector2i(192, 48), Vector2i(8, 48)]
const HOW := ["The marks are cut so shallow that nobody has seen them for a thousand years. *When* could you see them?", "They're on the underside, where nobody can stand. But the lamp and the water are here. Theirs are square, the bolts are ours.", "It's full of sand again as soon as you stop digging. The wind could do it for you. Mind that you don't count one twice."]
const KEYS_SAY := ["HOLD D  LET TIME PASS", "A / D  MOVE THE LAMP", "A / D  SHUTTERS"]
const WORDS := ["NOTHING", "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN", "ELEVEN", "TWELVE"]

var stone: ColorRect
var paper: ShaderMaterial
var group := 0                       # which number is being set
var told: Array[int] = []
var wrong := 0.0
var age := 0.0
var lamp := 0.12
var drip := 3.0
var open := [false, false]
var wind := Vector2.ZERO

func _ready() -> void:
	super()
	wide = Vector2(860, 570)
	how = HOW[kind].replace("*", "")

func about() -> String: return HOW[kind].replace("*", "")
func advice() -> String: return ["WAIT FOR A LOW SUN, ON BOTH SIDES", "LOOK INTO THE WATER, NOT AT THE STONE", "OPEN ONE SHUTTER, THEN THE OTHER, THEN BOTH"][kind]

func begin() -> void:
	group = 0
	told.clear()
	for m in marks: told.append(0)
	wrong = 0.0
	age = 0.0
	won_line = " AND ".join(Array(marks).map(func(m: int) -> String: return WORDS[m])) + ". That's one for Illari."
	paper = ShaderMaterial.new()
	paper.shader = STONE
	paper.set_shader_parameter("map", carve())
	paper.set_shader_parameter("kind", int(kind))
	stone = ColorRect.new()
	stone.position = Vector2(30, 132)
	stone.size = Vector2(W, H) * 4.0
	stone.material = paper
	stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(stone)
	tell()

## The stone: r its own bumps and cracks, g their marks, b grain, a (0) the quay's bolts.
func carve() -> ImageTexture:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var soft := FastNoiseLite.new()
	soft.seed = 7 + kind
	soft.frequency = 0.035
	var crack := FastNoiseLite.new()
	crack.seed = 40 + kind
	crack.noise_type = FastNoiseLite.TYPE_CELLULAR
	crack.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	crack.frequency = 0.022
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + kind
	for y in H: for x in W:
		var r := 0.5 + soft.get_noise_2d(x, y * 1.6) * 0.3
		if crack.get_noise_2d(x, y) < -0.93: r -= 0.3
		var g := 0.5 + signf(roundf(soft.get_noise_2d(x * 5.0 + 90.0, y * 8.0) * 2.6)) * 0.22                    # patches, a few specks
		if rng.randf() < 0.05: g += rng.randf_range(-0.5, 0.5)
		img.set_pixel(x, y, Color(r, 0.0, clampf(g, 0.0, 1.0), 1.0))
	for k in 34:                                                   # round holes the weather made
		var p := Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, H - 5))
		if PLACES[kind].any(func(q: Vector2i) -> bool: return Vector2(q - p).length() < 11.0): continue
		var big := rng.randf_range(1.0, 2.7)
		for y in range(-3, 4): for x in range(-3, 4): if Vector2(x, y).length() <= big: dent(img, p + Vector2i(x, y), -0.26)
	for p: Vector2i in PLACES[kind]:
		for y in range(-4, 5): for x in range(-4, 5):
			var ring := maxi(absi(x), absi(y))
			if ring >= 3 or ring == 0:
				var c := img.get_pixelv(p + Vector2i(x, y))
				c.g = 1.0
				img.set_pixelv(p + Vector2i(x, y), c)
	if kind == Kind.WATER: for p: Vector2i in BOLTS:
		for y in range(-2, 3): for x in range(-2, 3): if absi(x) + absi(y) < 4 and p.x + x >= 0 and p.x + x < W:
			var c := img.get_pixelv(p + Vector2i(x, y))
			c.a = 0.0
			img.set_pixelv(p + Vector2i(x, y), c)
	return ImageTexture.create_from_image(img)

func dent(img: Image, p: Vector2i, by: float) -> void:
	if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H: return
	var c := img.get_pixelv(p)
	c.r = clampf(c.r + by, 0.0, 1.0)
	img.set_pixelv(p, c)

## The way of the sun over the city: 0 where it rises .. 1 where it goes down; past 1 it's night.
static func sun() -> float: return fposmod(CityDay.hour - 214.0, CityDay.LONG) / 146.0
## How low it stands (0 .. 1), and on which side (-1 left, 1 right).
static func lowness() -> float:
	var u := sun()
	return 0.0 if u > 1.0 else smoothstep(0.2, 0.09, minf(u, 1.0 - u))

func run(delta: float) -> void:
	wrong = maxf(wrong - delta, 0.0)
	var go := AstraBeacon.pressed(KEY_D, KEY_RIGHT) - AstraBeacon.pressed(KEY_A, KEY_LEFT)
	match kind:
		Kind.SUN: if go > 0.0: CityDay.hour = fposmod(CityDay.hour + delta * 22.0, CityDay.LONG)
		Kind.WATER:
			lamp = clampf(lamp + go * delta * 0.22, 0.03, 0.97)
			drip -= delta
			if drip <= 0.0:
				drip = 5.5
				paper.set_shader_parameter("drop_at", fposmod(age * 0.37, 1.0))
				Sfx.play(self, ShipSfx.blip(1200.0), -30.0)

func live(delta: float) -> void:
	super(delta)
	if not busy or layer == null: return
	age += delta
	wind = wind.move_toward(Vector2(float(open[0]), float(open[1])), delta * 0.9)
	tell()

func tell() -> void:
	paper.set_shader_parameter("clock", age)
	paper.set_shader_parameter("found", clampf(float(paper.get_shader_parameter("found") if paper.get_shader_parameter("found") != null else 0.0) + 0.02, 0.0, 1.0) if won else 0.0)
	paper.set_shader_parameter("low", lowness())
	paper.set_shader_parameter("side", -1.0 if sun() < 0.5 else 1.0)
	paper.set_shader_parameter("night", clampf(minf(sun() - 1.0, 1.644 - sun()) * 14.0, 0.0, 1.0))
	paper.set_shader_parameter("lamp", lamp)
	paper.set_shader_parameter("rough", clampf((drip - 3.0) / 2.5, 0.0, 1.0))
	paper.set_shader_parameter("open", wind)

func key(code: Key) -> void:
	var go := way(code)
	if go.y != 0: turn(-go.y)
	elif code == KEY_F or code == KEY_ENTER: put()
	elif kind == Kind.SAND and go.x != 0: shutter(0 if go.x < 0 else 1)

func shutter(i: int) -> void:
	open[i] = not open[i]
	Sfx.play_part(self, "sand", -20.0, 0.0, 0.5)

func turn(by: int) -> void:
	told[group] = posmod(told[group] + by, 13)
	blip(480.0 + told[group] * 40.0)

func put() -> void:
	if group < marks.size() - 1:
		group += 1
		blip(880.0)
	elif told == Array(marks): win()
	else:
		wrong = 2.6
		group = 0
		blip(220.0)

func click(at: Vector2) -> void:
	for g in marks.size():
		var r := dial(g)
		if r.grow(4).has_point(at):
			group = g
			turn(1 if at.y < r.get_center().y else -1)
	if Rect2(650, 396, 180, 64).has_point(at): put()
	if kind == Kind.SAND: for i in 2: if shut(i).has_point(at): shutter(i)

func dial(g: int) -> Rect2: return Rect2(430 - marks.size() * 120 + g * 240 + 80, 392, 80, 72)
func shut(i: int) -> Rect2: return Rect2(110 + i * 460, 66, 180, 60)

func paint() -> void:
	match kind:
		Kind.SUN: sky()
		Kind.WATER: quay()
		Kind.SAND: shutters()
	view.draw_rect(Rect2(26, 56, 808, 328), Color(0.32, 0.66, 0.6, 0.6), false, 3.0)
	for g in marks.size():
		var r := dial(g)
		var on := g == group and not won
		box(r, Color(0.1, 0.18, 0.2) if on else Color(0.05, 0.09, 0.12))
		view.draw_rect(r, PixelUI.GOOD if won else (PixelUI.GOLD if on else EDGE), false, 3.0)
		var s := str(told[g])
		write(Vector2(r.get_center().x - PixelUI.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 2.0, r.end.y - 21), s, 40, PixelUI.TEXT)
		if on: for k in 3:
			box(Rect2(r.end.x + 14 + k * 4, r.position.y + 22 - k * 4, 20 - k * 8, 4), PixelUI.GOLD)
			box(Rect2(r.end.x + 14 + k * 4, r.end.y - 26 + k * 4, 20 - k * 8, 4), PixelUI.GOLD)
		if marks.size() > 1: write(Vector2(r.position.x - 86, r.end.y - 28), ["LEFT", "RIGHT"][g], 20, PixelUI.TEXT_DIM)
	if won: return
	if wrong > 0.0: write(Vector2(640, 434), "THAT ISN'T IT", 20, PixelUI.BAD)
	write(Vector2(230, view.size.y - 16), KEYS_SAY[kind], 20, PixelUI.TEAL)
	write(Vector2(570, view.size.y - 16), "W / S  NUMBER     F  SET IT", 20, PixelUI.TEAL)

func px(x: float, y: float, w: float, h: float, c: Color) -> void: box(Rect2(30 + x * 4.0, 60 + y * 4.0, w * 4.0, h * 4.0), c)

## The sun on its way over the ridge.
func sky() -> void:
	var top := CityDay.tint(Color("2a70c2"), Color("354e94"), Color("0b1334"), Color("4e5f9c"))
	var foot := CityDay.tint(Color("badeec"), Color("f1ae8c"), Color("1b2c58"), Color("f4b698"))
	for i in 6: px(0, i * 3, W, 3, top.lerp(foot, i / 5.0))
	if CityDay.stars() > 0.2: for i in 30: px(fposmod(i * 47.3, W), fposmod(i * 5.7, 12), 1, 1, Color(1, 1, 1, CityDay.stars() * (0.4 + 0.4 * sin(age * 2.0 + i))))
	var u := sun()
	if u <= 1.0:
		var at := Vector2(8.0 + 184.0 * u, 15.0 - 11.0 * sin(PI * u)).round()
		for y in range(-3, 4):
			var half := [1.0, 2.0, 3.0, 3.0, 3.0, 2.0, 1.0][y + 3] as float
			px(at.x - half - 2, at.y + y, half * 2.0 + 5.0, 1, Color(1.0, 0.86, 0.5, 0.25))
			if at.y + y < 18: px(at.x - half, at.y + y, half * 2.0 + 1.0, 1, Color8(255, 246, 206) if absf(y) < 2 else Color8(255, 220, 140))
	var land := CityDay.tint(Color8(74, 92, 130), Color8(66, 50, 88), Color8(14, 18, 40), Color8(74, 66, 104))
	for x in range(0, W, 2):
		var h := 2.0 + roundf(2.0 + 2.0 * sin(x * 0.09) + 1.5 * sin(x * 0.23 + 1.0))
		px(x, 18.0 - h, 2, h, land)
		px(x, 18.0 - h, 2, 1, land.lightened(0.2))

## The underside of the quay, from the side: beams, ice, and the lamp on its wire.
func quay() -> void:
	px(0, 0, W, 18, Color8(20, 24, 46))
	px(0, 0, W, 6, Color8(58, 66, 104))
	px(0, 5, W, 1, Color8(92, 104, 150))
	for i in 9:
		px(4 + i * 24, 6, 5, 4, Color8(44, 50, 84))
		px(4 + i * 24, 9, 5, 1, Color8(30, 34, 62))
	for i in 25:
		var h := 2.0 + fposmod(i * 2.7, 4.0)
		px(i * 8 + fposmod(i * 3.1, 5.0), 6, 1, h, Color8(178, 214, 240, 190))
	px(0, 6, W, 1, Color8(34, 38, 68))
	var x := roundf(lamp * W)
	px(0, 11, W, 1, Color8(70, 76, 112))
	for k in 4: px(x - 6 - k * 5, 15, 13 + k * 10, 3, Color(1.0, 0.86, 0.55, 0.1))
	px(x - 1, 11, 2, 2, Color8(150, 158, 196))
	px(x - 3, 12, 7, 2, Color8(222, 162, 70))
	px(x - 2, 14, 5, 2, Color8(255, 246, 206))

## The wall over it, and the two shutters.
func brick(x: float, y: float, c: Color) -> void: px(maxf(x, 0.0), y, minf(x + 17.0, W) - maxf(x, 0.0), minf(4.0, 18.0 - y), c)

func shutters() -> void:
	px(0, 0, W, 18, Color8(92, 58, 70))
	for y in 4: for i in 12: if i * 18 - (y % 2) * 9 < W: brick(i * 18.0 - (y % 2) * 9.0, y * 5.0, Color8(112, 72, 80) if (i + y) % 3 else Color8(122, 80, 84))
	for i in 2:
		var x := 20.0 + i * 115.0
		var o := wind[i]
		px(x - 1, 1, 47, 16, Color8(52, 32, 48))
		px(x, 2, 45, 14, Color8(66, 40, 54).lerp(Color8(255, 206, 140), o))
		for k in 5: px(x, 2.0 + k * 3.0, 45, maxf(roundf(2.0 - o * 1.4), 1.0), Color8(176, 112, 70) if o < 0.5 else Color8(140, 84, 62))
		px(x + 22, 2, 1, 14, Color8(120, 70, 56))
		if o > 0.1: for k in 5: px(x + fposmod(age * 60.0 + k * 19.0, 45.0), 3.0 + k * 3.0, 4, 1, Color(1, 0.95, 0.8, o * 0.8))
		write(Vector2(30 + (x - 8 if i == 0 else x + 48) * 4.0 - (4.0 if i == 0 else 0.0), 104), ["A", "D"][i], 20, PixelUI.GOLD)

## What stands there in the city.
func _draw() -> void:
	var on := gone()
	var w := 34.0 + maxi(marks.size(), 2) * 34.0
	var x := -w / 2.0
	if on: for k in 3: box_at(x - 10 - k * 12, -96 - k * 5, w + 20 + k * 24, 96 + k * 5, Color(TEAL, 0.05))
	if kind == Kind.WATER:
		box_at(x - 6, -96, w + 12, 10, Color8(34, 32, 48))
		box_at(x - 4, -94, w + 8, 6, Color8(118, 116, 140))
		box_at(x - 4, -88, w + 8, 2, Color8(62, 60, 80))
		for i in 5: box_at(x + 6 + i * 22, -86, 2, 4 + i * 7 % 6, Color8(178, 214, 240))
		box_at(x - 6, -4, w + 12, 4, Color8(20, 44, 78))                          # the water that stands there
		box_at(x - 2, -4, w + 4, 2, Color8(70, 130, 170))
		for i in 5:
			var a := (0.35 + 0.3 * sin(clock * 2.0 + i * 1.7)) * (1.6 if on else 1.0)
			box_at(roundf((x + 8 + i * 21 + 3.0 * sin(clock + i)) / 2.0) * 2.0, -4, 8, 2, Color(TEAL, a))
		box_at(30, -86, 2, 14, Color8(90, 96, 130))
		box_at(26, -72, 10, 4, Color8(222, 162, 70))
		box_at(28, -68, 6, 4, Color8(255, 246, 206))
		for k in 3: box_at(20 - k * 6, -64 + k * 4, 22 + k * 12, 60 - k * 4, Color(1.0, 0.86, 0.55, 0.05))
		return
	box_at(x - 10, -8, w + 20, 8, Color8(44, 42, 60)); box_at(x - 8, -8, w + 16, 3, Color8(128, 126, 150))
	box_at(x, -80, w, 74, Color8(34, 32, 48)); box_at(x + 6, -86, w - 12, 6, Color8(34, 32, 48))
	box_at(x + 2, -78, w - 4, 70, Color8(88, 86, 108)); box_at(x + 8, -84, w - 16, 6, Color8(118, 116, 140)); box_at(x + 2, -78, 4, 70, Color8(140, 138, 164)); box_at(x + w - 8, -78, 6, 70, Color8(62, 60, 80))
	box_at(x + 8, -72, w - 16, 58, Color8(58, 57, 77)); box_at(x + 8, -72, w - 16, 2, Color8(28, 28, 42))
	for q: Array in [[4, -20, 8], [w - 22, -76, 10], [w - 12, -40, 6], [20, -60, 6], [w - 40, -30, 12], [34, -44, 4]]: box_at(x + float(q[0]), q[1], q[2], 2, Color8(42, 40, 56))
	if on: for g in marks.size():
		var mid := Vector2((g - (marks.size() - 1) / 2.0) * 34.0, -44)
		for i in marks[g]:
			var p := (mid + Vector2.from_angle(-PI / 2.0 + i * TAU / marks[g]) * 12.0).snapped(Vector2(2, 2))
			box_at(p.x - 4, p.y - 4, 8, 8, Color(TEAL, 0.2)); box_at(p.x - 2, p.y - 2, 4, 4, TEAL)
	elif kind == Kind.SAND:                                                        # drifted up over it
		for i in int(w / 4.0) + 12:
			var u := (i + 0.5) / (w / 4.0 + 12.0)
			var h := roundf(sin(u * PI) * (58.0 + 5.0 * sin(u * 9.0 + 1.0)) / 2.0) * 2.0
			box_at(x - 24 + i * 4, -h, 4, h, Color8(216, 140, 98))
			box_at(x - 24 + i * 4, -h, 4, 4, Color8(250, 196, 136))
			if i % 3 == 0 and h > 16: box_at(x - 24 + i * 4, -h * 0.55, 8, 2, Color8(184, 112, 86))
		for i in 4: box_at(x - 20 + fposmod(clock * 50.0 + i * 41.0, w + 40.0), -62 + i * 9, 4, 2, Color8(255, 216, 160, 170))

func box_at(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)
