class_name GroveView extends CanvasLayer
## What lies behind the grown wood: a painted view for each of its seven areas, four or five layers deep, with something alive in
## each. Drawn in screen pixels, straight from where the camera is, so it moves the same way whether one walks, climbs or falls.
## Only the view one is in is drawn (two while they change over). The films use paint() too, with a camera of their own.

enum Area {WAY, FLOOR, TRUNKS, BREAK, HOLLOW, CANOPY, HEART}
const DIR := "res://Assets/Planet1/grove/"
const W1 := preload(DIR + "way1.png")
const W2 := preload(DIR + "way2.png")
const F1 := preload(DIR + "floor1.png")
const F2 := preload(DIR + "floor2.png")
const F3 := preload(DIR + "floor3.png")
const T1 := preload(DIR + "trunks1.png")
const T2 := preload(DIR + "trunks2.png")
const T3 := preload(DIR + "trunks3.png")
const B1 := preload(DIR + "break1.png")
const B2 := preload(DIR + "break2.png")
const CLOUDS := preload(DIR + "clouds.png")
const MIST := preload(DIR + "mist.png")
const H1 := preload(DIR + "hollow1.png")
const H1V := preload(DIR + "hollow1v.png")
const H2 := preload(DIR + "hollow2.png")
const H2V := preload(DIR + "hollow2v.png")
const C1 := preload(DIR + "canopy1.png")
const C2 := preload(DIR + "canopy2.png")
const C3 := preload(DIR + "canopy3.png")
const C4 := preload(DIR + "canopy4.png")
const R1 := preload(DIR + "heart1.png")
const R2 := preload(DIR + "heart2.png")
const R2V := preload(DIR + "heart2v.png")
const OLD := preload(DIR + "oldest.png")
const OLDV := preload(DIR + "oldest_v.png")

## The hours outside, round and round: day, dusk, night, dawn. [when, sky above, sky below, what it does to colours]
const HOURS := [[0.0, Color(0.32, 0.62, 0.8), Color(0.76, 0.91, 0.92), Color(1, 1, 1)], [0.28, Color(0.32, 0.62, 0.8), Color(0.8, 0.9, 0.86), Color(1, 1, 1)],
	[0.4, Color(0.36, 0.28, 0.5), Color(1.0, 0.62, 0.38), Color(1.0, 0.76, 0.62)], [0.52, Color(0.06, 0.08, 0.2), Color(0.16, 0.22, 0.4), Color(0.42, 0.5, 0.76)],
	[0.78, Color(0.05, 0.07, 0.18), Color(0.13, 0.19, 0.36), Color(0.4, 0.48, 0.74)], [0.9, Color(0.5, 0.52, 0.76), Color(0.99, 0.79, 0.67), Color(0.92, 0.82, 0.86)], [1.0, Color(0.32, 0.62, 0.8), Color(0.76, 0.91, 0.92), Color(1, 1, 1)]]
const DAY_LONG := 460.0

static var breeze := 0.3               # the wind outside, -1 .. 1, and how far it has carried things
static var gone := 0.0

@export var tint: NodePath
## The height (world) the camera is at when one stands on each area's ground.
@export var eyes: PackedFloat32Array = [-240, 160, -240, -1040, -1040, -2440, -1440]
@export var tree_x := 28000.0

var grove: Grove
var art: Node2D
var share := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var clock := 0.0
var hour := 0.02
var awake := 0.0                       # the hollow's veins: 0 dead .. 1 all alight
var heart := 0.0                       # ... and the oldest tree's
var way_out := 0.0                     # how near the end of the tunnel (0..1)

func _ready() -> void:
	layer = -100
	process_priority = 100               # after the camera has moved
	grove = get_parent() as Grove
	art = Node2D.new()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.draw.connect(draw_all)
	add_child(art)

func light() -> Color: return at_hour(3)

func at_hour(what: int) -> Color:
	for i in range(1, HOURS.size()):
		if hour <= HOURS[i][0]: return (HOURS[i - 1][what] as Color).lerp(HOURS[i][what], (hour - HOURS[i - 1][0]) / (HOURS[i][0] - HOURS[i - 1][0]))
	return HOURS[0][what]

## The light in the world itself, area by area.
func mood(a: int) -> Color:
	match a:
		Area.WAY: return Color(0.66, 0.66, 0.74).lerp(Color(0.9, 0.96, 0.96), way_out)
		Area.FLOOR: return Color(0.93, 0.97, 1.0)
		Area.TRUNKS: return Color(0.86, 0.98, 0.95)
		Area.HOLLOW: return Color(0.9, 0.84, 0.84).lerp(Color(1.0, 0.95, 0.84), awake)
		Area.HEART: return Color(0.86, 0.95, 0.96).lerp(Color(1.0, 0.98, 0.9), heart)
	return light()

func _process(delta: float) -> void:
	clock += delta
	gone += breeze * delta * 420.0
	hour = fposmod(hour + delta / DAY_LONG, 1.0)
	if grove == null: return
	var c := Color(0, 0, 0, 0)
	var sum := 0.0
	for i in share.size():
		share[i] = move_toward(share[i], 1.0 if i == grove.area else 0.0, delta / 0.9)
		sum += share[i]
	for i in share.size(): if share[i] > 0.0: c += mood(i) * (share[i] / maxf(sum, 0.01))
	var t := get_node_or_null(tint) as CanvasModulate
	if t: t.color = Color(c.r, c.g, c.b)
	art.queue_redraw()

func draw_all() -> void:
	if grove == null or grove.film_on: return
	var size := art.get_viewport_rect().size
	var eye := get_viewport().get_canvas_transform().affine_inverse() * (size / 2.0)
	var first := true
	for i in share.size():                                    # the one going out whole, the one coming in over it
		if share[i] > 0.0 and i != grove.area:
			paint(art, i, eye - Vector2(0, eyes[i]), size, 1.0)
			first = false
	if share[grove.area] > 0.0 or first: paint(art, grove.area, eye - Vector2(0, eyes[grove.area]), size, 1.0 if first else share[grove.area])

## One layer: a picture repeated sideways (and, wrapped, up and down). `base` is where its top is from the middle of the screen.
func lay(on: CanvasItem, tex: Texture2D, eye: Vector2, size: Vector2, fx: float, fy: float, base: float, c: Color, wrap := false, drift := 0.0) -> void:
	var w := tex.get_width() * 2.0
	var h := tex.get_height() * 2.0
	var y := size.y / 2.0 + base - eye.y * fy
	if wrap: y = -fposmod(-y, h)
	y = roundf(y)
	while y < size.y:
		var x := roundf(-fposmod(eye.x * fx + drift, w))
		while x < size.x:
			on.draw_texture_rect(tex, Rect2(x, y, w, h), false, c)
			x += w
		if not wrap: break
		y += h

func sky(on: CanvasItem, size: Vector2, top: Color, low: Color, a: float) -> void:
	var n := 14
	for i in n: on.draw_rect(Rect2(0, floorf(size.y * i / n), size.x, floorf(size.y * (i + 1) / n) - floorf(size.y * i / n)), Color(top.lerp(low, float(i) / (n - 1)), a))

func r1(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func motes(on: CanvasItem, eye: Vector2, size: Vector2, n: int, c: Color, up: float, f := 0.5) -> void:
	for i in n:
		var k := r1(i + 1.0)
		var x := fposmod(r1(i * 2.3) * 4000.0 - eye.x * f * (0.5 + k) + 30.0 * sin(clock * 0.4 + i), size.x + 40.0) - 20.0
		var y := fposmod(r1(i * 5.1) * 3000.0 - eye.y * f * (0.5 + k) - clock * up * (0.4 + k), size.y + 40.0) - 20.0
		var s := 2.0 if k < 0.5 else 4.0
		var a := 0.35 + 0.65 * absf(sin(clock * (0.5 + k) + i * 1.7))
		on.draw_rect(Rect2(roundf(x) - s, roundf(y) - s, s * 3.0, s * 3.0), Color(c, c.a * a * 0.16))
		on.draw_rect(Rect2(roundf(x), roundf(y), s, s), Color(c, c.a * a))

func shaft(on: CanvasItem, x: float, wide: float, lean: float, size: Vector2, c: Color) -> void:       # light coming down, stepped at its edges
	for k in 3:
		var w := wide * (1.0 - k * 0.28)
		on.draw_colored_polygon(PackedVector2Array([Vector2(x - w / 2.0, 0), Vector2(x + w / 2.0, 0), Vector2(x + lean + w * 0.8, size.y), Vector2(x + lean - w * 0.8, size.y)]), c)

func paint(on: CanvasItem, a: int, eye: Vector2, size: Vector2, al: float) -> void:
	var full := Rect2(Vector2.ZERO, size)
	var white := Color(1, 1, 1, al)
	match a:
		Area.WAY:
			on.draw_rect(full, Color(0.09, 0.075, 0.12, al))
			# the way out: a spot of green light that grows
			var g := smoothstep(0.0, 1.0, way_out)
			var at := Vector2(size.x * (0.86 - 0.24 * g), size.y * 0.5)
			for k in 4:
				var r := (26.0 + 96.0 * g) * (2.2 - k * 0.4)
				for y in range(int(-r), int(r), 8):
					var half := snappedf(sqrt(maxf(r * r - y * y, 0.0)) * 0.72, 4.0)
					on.draw_rect(Rect2(roundf(at.x) - half, roundf(at.y) + y, half * 2.0, 8), Color([Color(0.13, 0.2, 0.22), Color(0.2, 0.38, 0.36), Color(0.38, 0.64, 0.56), Color(0.76, 0.92, 0.8)][k], al))
			lay(on, W1, eye, size, 0.16, 0.12, -330, white)
			lay(on, W2, eye, size, 0.34, 0.2, -330, Color(0.8, 0.8, 0.9, al))
			for i in 9:                                            # drops from the roof
				var u := fposmod(clock * 0.5 + r1(i) * 7.0, 2.4)
				if u < 1.0: on.draw_rect(Rect2(roundf(fposmod(r1(i * 3.0) * 3000.0 - eye.x * 0.4, size.x)), roundf(100.0 + 520.0 * u * u), 2, 10), Color(0.6, 0.86, 0.9, al * 0.7))
		Area.FLOOR:
			sky(on, size, Color(0.45, 0.74, 0.78), Color(0.8, 0.91, 0.86), al)
			lay(on, F1, eye, size, 0.10, 0.06, -630, white)
			lay(on, F2, eye, size, 0.2, 0.12, -632, white)
			for i in 3: shaft(on, fposmod(r1(i + 4.0) * 1900.0 - eye.x * 0.24, size.x + 500.0) - 160.0, 70.0 + 40.0 * r1(i), 170.0, size, Color(1.0, 1.0, 0.84, al * 0.05))
			lay(on, F3, eye, size, 0.36, 0.22, -646, white)
			motes(on, eye, size, 14, Color(0.9, 1.0, 0.86, al * 0.8), 10.0, 0.6)
		Area.TRUNKS:
			var up := clampf(-eye.y / 1000.0, -0.3, 1.0)                    # lighter the higher one has climbed
			sky(on, size, Color(0.5, 0.77, 0.79).lerp(Color(0.86, 0.95, 0.86), up), Color(0.42, 0.68, 0.68).lerp(Color(0.66, 0.86, 0.82), up), al)
			lay(on, T1, eye, size, 0.08, 0.16, 0, white, true)
			for i in 4: shaft(on, fposmod(r1(i + 4.0) * 1900.0 - eye.x * 0.12, size.x + 500.0) - 160.0, 70.0 + 50.0 * r1(i), 190.0, size, Color(0.95, 1.0, 0.76, al * (0.035 + 0.02 * sin(clock * 0.35 + i * 2.0)) * (0.7 + up)))
			lay(on, T2, eye, size, 0.17, 0.3, 0, white, true)
			for i in 3: shaft(on, fposmod(r1(i + 9.0) * 1900.0 - eye.x * 0.25, size.x + 500.0) - 160.0, 110.0, 220.0, size, Color(0.95, 1.0, 0.76, al * (0.04 + 0.02 * sin(clock * 0.3 + i)) * (0.7 + up)))
			lay(on, T3, eye, size, 0.32, 0.5, 0, white, true)
			for k in 2: lay(on, MIST, eye, size, 0.3, 0.55, 300.0 + k * 50.0, Color(0.7, 0.88, 0.86, al * 0.7), false, clock * (9.0 - k * 16.0))       # the mist of the floor, left behind
			on.draw_rect(Rect2(0, size.y / 2.0 + 620.0 - eye.y * 0.55, size.x, 900), Color(0.62, 0.8, 0.78, al * 0.9))
			motes(on, eye, size, 22, Color(0.9, 1.0, 0.7, al * 0.8), -12.0, 0.5)
		Area.BREAK:
			var t := light()
			var c := Color(t.r, t.g, t.b, al)
			sky(on, size, at_hour(1), at_hour(2), al)
			stars(on, size, al)
			lay(on, CLOUDS, eye, size, 0.03, 0.04, -320, c, false, clock * 3.0)
			lay(on, B1, eye, size, 0.07, 0.12, -360, c)
			falls(on, eye, size, 0.07, 0.12, -96.0, 768.0 * 2.0, [240.0, 760.0, 1250.0], 14.0, c)
			lay(on, MIST, eye, size, 0.1, 0.16, 60, Color(c, al * 0.45), false, clock * 6.0)
			birds(on, eye, size, c)
			lay(on, B2, eye, size, 0.16, 0.26, -290, c)
			falls(on, eye, size, 0.16, 0.26, -44.0, 1024.0 * 2.0, [230.0, 1720.0], 24.0, c)
			for k in 3: lay(on, MIST, eye, size, 0.2 + k * 0.08, 0.3 + k * 0.06, 170.0 + k * 46.0, Color(c, al * 0.62), false, clock * (10.0 + k * 7.0) * (1.0 if k % 2 else -1.0))
			on.draw_rect(Rect2(0, size.y / 2.0 + 480.0 - eye.y * 0.42, size.x, 1200), Color(0.8 * t.r, 0.92 * t.g, 0.93 * t.b, al * 0.92))
		Area.HOLLOW:
			on.draw_rect(full, Color(0.24, 0.13, 0.12, al))
			var warm := Color(1, 1, 1, al).lerp(Color(1.35, 1.2, 0.95, al), awake)
			lay(on, H1, eye, size, 0.12, 0.12, 0, warm, true)
			veins(on, H1V, eye, size, 0.12, al * 0.85)
			for k in 3: on.draw_rect(Rect2(0, 0, size.x, size.y), Color(1.0, 0.62, 0.22, al * 0.035 * awake))
			lay(on, H2, eye, size, 0.27, 0.27, 0, warm, true)
			veins(on, H2V, eye, size, 0.27, al)
			for i in 12:                                           # sap dripping, slowly
				var u := fposmod(clock * 0.22 + r1(i + 3.0) * 5.0, 1.6)
				var x := roundf(fposmod(r1(i * 3.7) * 4000.0 - eye.x * 0.3, size.x))
				if u < 1.0: on.draw_rect(Rect2(x - 2, roundf(size.y * u * u * 1.1) - 8, 4, 10), Color(1.0, 0.76, 0.34, al)); on.draw_rect(Rect2(x - 2, roundf(size.y * u * u * 1.1) - 6, 2, 4), Color(1.0, 0.96, 0.8, al))
			motes(on, eye, size, 14 + int(26 * awake), Color(1.0, 0.82, 0.44, al * (0.5 + 0.5 * awake)), 11.0, 0.4)
		Area.CANOPY:
			var t := light()
			var c := Color(t.r, t.g, t.b, al)
			sky(on, size, at_hour(1), at_hour(2), al)
			stars(on, size, al)
			sun(on, size, eye, al)
			lay(on, CLOUDS, eye, size, 0.02, 0.03, -300, c, false, -gone * 0.02 + clock * 2.0)
			lay(on, C1, eye, size, 0.05, 0.05, -400, c)
			lay(on, MIST, eye, size, 0.07, 0.07, -90, Color(c, al * 0.4), false, clock * 5.0)
			for q: Array in [[C2, 0.11, 0.1, -110.0, 3.0, 0.6], [C3, 0.2, 0.17, -40.0, 5.0, 0.8], [C4, 0.34, 0.27, 60.0, 8.0, 1.0]]:
				var sway: float = q[4] * (sin(clock * q[5]) + breeze * 2.0)                    # the treetops lean with the wind
				lay(on, q[0], eye, size, q[1], q[2], q[3] + 2.0 * sin(clock * q[5] * 1.3), c, false, -sway)
			on.draw_rect(Rect2(0, size.y / 2.0 + 60.0 + 716.0 - eye.y * 0.27, size.x, 900), Color(0.0, 0.29 * t.g, 0.19 * t.b, al))
			for i in 18:                                           # leaves in the air
				var k := r1(i + 40.0)
				var x := fposmod(k * 5000.0 + gone * (0.7 + k) - eye.x * 0.5, size.x + 60.0) - 30.0
				var y := fposmod(r1(i * 7.0) * 3000.0 + clock * (20.0 + 30.0 * k) - eye.y * 0.5, size.y + 40.0) - 20.0
				on.draw_rect(Rect2(roundf(x), roundf(y + 12.0 * sin(clock * 2.0 + i)), 6 if sin(clock * 5.0 + i) > 0.0 else 4, 4 if sin(clock * 5.0 + i) > 0.0 else 6), Color(Color(0.86, 0.84, 0.4) if i % 3 else Color(0.62, 0.8, 0.44), al) * c)
		Area.HEART:
			var up := clampf(-eye.y / 900.0, 0.0, 1.0)
			var c := Color(1, 1, 1, al).lerp(Color(1.2, 1.16, 1.0, al), heart)
			on.draw_rect(full, Color(0.17, 0.25, 0.27, al))
			lay(on, R1, eye, size, 0.12, 0.3, -940, c)
			for i in 3: shaft(on, size.x * (0.3 + 0.22 * i) - fposmod(eye.x * 0.05, 120.0), 170.0, -120.0 + 90.0 * i, size, Color(0.9, 1.0, 0.8, al * (0.035 + 0.025 * up + 0.05 * heart + 0.012 * sin(clock * 0.4 + i))))
			lay(on, R2, eye, size, 0.24, 0.42, -900, c)
			if heart > 0.0: lay(on, R2V, eye, size, 0.24, 0.42, -900, Color(1, 1, 1, al * heart * (0.8 + 0.2 * sin(clock * 2.0))))
			oldest(on, Vector2(size.x / 2.0 + (tree_x - eye.x) * 0.72, size.y / 2.0 + 226.0 - eye.y * 0.78), al, heart, c)
			motes(on, eye, size, 20 + int(34 * heart), Color(0.86, 1.0, 0.7, al).lerp(Color(1.0, 0.9, 0.5, al), heart), 12.0, 0.6)

## The oldest tree, its foot at `foot`; its light has climbed `lit` of the way up.
func oldest(on: CanvasItem, foot: Vector2, al: float, lit: float, c: Color, big := 2.0) -> void:
	var s := Vector2(900, 760) * big
	var at := (foot - Vector2(s.x / 2.0, s.y)).round()
	on.draw_texture_rect(OLD, Rect2(at, s), false, c)
	if lit <= 0.0:
		on.draw_texture_rect_region(OLDV, Rect2(at + Vector2(405, 425) * big, Vector2(90, 135) * big), Rect2(405, 425, 90, 135), Color(1, 1, 1, al * (0.1 + 0.07 * sin(clock * 1.3))))
		return
	var h := 760.0 * lit
	on.draw_texture_rect_region(OLDV, Rect2(at + Vector2(0, (760.0 - h) * big), Vector2(s.x, h * big)), Rect2(0, 760.0 - h, 900, h), Color(1, 1, 1, al * (0.85 + 0.15 * sin(clock * 2.4))))

func veins(on: CanvasItem, tex: Texture2D, eye: Vector2, size: Vector2, f: float, al: float) -> void:
	if awake <= 0.0:
		lay(on, tex, eye, size, f, f, 0, Color(0.42, 0.24, 0.2, al * 0.6), true)
		return
	lay(on, tex, eye, size, f, f, 0, Color(1, 1, 1, al * awake * (0.72 + 0.28 * sin(clock * 1.7 + f * 20.0))), true)

func stars(on: CanvasItem, size: Vector2, al: float) -> void:
	var n := clampf((0.62 - light().r) / 0.2, 0.0, 1.0)
	if n <= 0.0: return
	for i in 90: on.draw_rect(Rect2(roundf(r1(i + 0.5) * size.x), roundf(r1(i * 3.3) * size.y * 0.6), 2, 2), Color(0.9, 0.95, 1.0, al * n * (0.4 + 0.6 * absf(sin(clock * 0.8 + i)))))

func sun(on: CanvasItem, size: Vector2, eye: Vector2, al: float) -> void:
	var at := Vector2(size.x * 0.68 - fposmod(eye.x, 60000.0) * 0.004, 0)
	var disc := func(y: float, r: float, c: Color) -> void:
		for q: Array in [[1.9, 0.10], [1.45, 0.16], [1.0, 1.0]]:
			var rr: float = r * q[0]
			for k in range(int(-rr), int(rr), 4):
				var half := snappedf(sqrt(maxf(rr * rr - k * k, 0.0)), 4.0)
				on.draw_rect(Rect2(roundf(at.x) - half, roundf(y) + k, half * 2.0, 4), Color(c, c.a * al * q[1]))
	if hour < 0.5 or hour > 0.86: disc.call(size.y * (0.12 + 0.5 * smoothstep(0.2, 0.46, hour)) if hour < 0.6 else size.y * (0.62 - 3.6 * (hour - 0.86)), 34.0, Color(1.0, 0.95, 0.76).lerp(Color(1.0, 0.66, 0.36), smoothstep(0.26, 0.42, hour) if hour < 0.6 else 0.7))
	if hour > 0.44 and hour < 0.88: disc.call(size.y * (0.7 - 0.56 * smoothstep(0.44, 0.58, hour) + 0.6 * smoothstep(0.8, 0.88, hour)), 22.0, Color(0.88, 0.93, 1.0))

func falls(on: CanvasItem, eye: Vector2, size: Vector2, fx: float, fy: float, base: float, w: float, xs: Array, wide: float, c: Color) -> void:
	var y := roundf(size.y / 2.0 + base - eye.y * fy)
	for x0: float in xs:
		var x := roundf(fposmod(x0 - eye.x * fx, w))
		if x > size.x: continue
		on.draw_rect(Rect2(x, y, wide, 420), Color(0.86, 0.96, 0.97, 0.75) * c)
		for i in int(wide / 4.0):
			var k := r1(i + x0)
			var q := fposmod(clock * (90.0 + 50.0 * k) + k * 300.0, 60.0)
			for j in 7: on.draw_rect(Rect2(x + i * 4.0, y + j * 60.0 + roundf(q), 2, 26), Color(1, 1, 1, 0.8) * c)

func birds(on: CanvasItem, eye: Vector2, size: Vector2, c: Color) -> void:
	for i in 7:
		var k := r1(i + 70.0)
		var x := fposmod(k * 2600.0 + clock * (26.0 + 14.0 * k) - eye.x * 0.1, size.x + 200.0) - 100.0
		var y := size.y * (0.4 + 0.22 * r1(i * 9.0)) + 16.0 * sin(clock * 0.5 + i) - eye.y * 0.14
		var f := sin(clock * (5.0 + k * 2.0) + i) if fposmod(clock * 0.3 + k, 1.0) < 0.6 else 0.3
		for s: float in [-1.0, 1.0]:
			on.draw_rect(Rect2(roundf(x + s * 4.0) - 2, roundf(y - f * 2.0), 5, 2), Color(0.16, 0.24, 0.3, 0.9) * c)
			on.draw_rect(Rect2(roundf(x + s * 8.0) - 2, roundf(y - f * 6.0), 5, 2), Color(0.16, 0.24, 0.3, 0.9) * c)
