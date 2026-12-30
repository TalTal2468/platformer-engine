class_name CityDay extends Node
## Day and night over a city of Terra. One clock for all of them, and it goes on from city to city; it stands still while
## a film runs, and a first arrival by film finds the hour that city's pictures were painted at. It colours the sky (a
## rect from sky_rect()), the light on everything that is not the cadet (daylight.gdshader), the neon and the water.
## Others ask amount(k) how much it is that time now, and sun_at() and moon_at().

enum {DAY, DUSK, NIGHT, DAWN}
enum City {RETRANIA, CAPE, CUSCO, NORDHAVN, SOLHARA}

const LONG := 240.0                                       # seconds from day to day
const KEYS := [[0.0, DAY], [82.0, DAY], [100.0, DUSK], [114.0, DUSK], [132.0, NIGHT], [202.0, NIGHT], [220.0, DAWN], [229.0, DAWN], [LONG, DAY]]
const HOME := [138.0, 224.0, 104.0, 138.0, 102.0]        # when the pictures of each city were painted
const CLOUDS := preload("res://Assets/earth/day_clouds.png")

## The sky from its top down to the land; by city, by time.
const SKIES := [
	["2563b0 3a80c6 5a9cd4 7db6de a0cbe4 c4dde8 e6ebe6", "1c1b52 38246c 672f80 a23f80 d85f74 f59268 ffcc80", "09081c 0e0c26 171232 261741 3c1e50 542863 6b2b6b", "20285e 3b3f80 6a5698 a26fa0 dc8c98 f6b294 ffdca8"],
	["1f6ec2 3389d4 52a4e0 76bce8 9cd2ee c0e4f0 e2f2ee", "152352 27396e 57508c 9a5f8c dc7a7a f8a470 ffd890", "050a20 081330 0d1d42 142a54 1f3a66 2c4a74 3f5e80", "111538 23295d 4e417d 975586 d57077 f69c6e feca8b"],
	["1a56ac 2a70c2 4690d4 6aaee0 92c8e8 badeec dfeeea", "0c102f 121c4c 1c2f6f 354e94 6763a3 bd7f9c f1ae8c", "040616 070b24 0b1334 111e46 1b2c58 2a3a66 3c4a72", "18245a 2a3f7c 4e5f9c 8a7cac cc94a4 f4b698 ffe0a8"],
	["3a74ac 5290be 72a8cc 94bed6 b4cfda d2dcd8 f0e2c8", "14204c 24366a 474f86 80668e bc7c86 e69c78 fcca88", "070c22 0a1634 0e2647 143e5c 1e4d68 2c5c76 3c677f", "16264e 28406a 4c5f86 847898 c08e98 eab090 fed89e"],
	["2468b4 3c84c6 609ed0 88b6d6 b0c8d2 d2d2c0 ecd8ac", "161037 2a1852 532469 92326e d15162 f98e57 fec977", "070818 0a0f28 101a3c 1a2850 2a365e 42426a 5e5072", "26285e 46407e 785698 b0709a e08c8c f8b080 ffdca0"],
]
## The light: curve, colour, r, g, b - on what is far away, then on what is near; by city, by time.
const LIGHT := [
	[[[0.44, 0.9, 1.12, 1.32, 1.22], [0.82, 1.0, 1.24, 0.96, 0.94], [1, 1, 1, 1, 1], [0.76, 0.9, 1.2, 1.06, 1.04]], [[0.58, 0.9, 1.14, 1.24, 1.14], [0.86, 1.0, 1.22, 1.0, 0.94], [1, 1, 1, 1, 1], [0.8, 0.95, 1.2, 1.08, 1.02]]],
	[[[0.8, 0.95, 1.06, 1.5, 1.2], [0.96, 1.0, 1.04, 0.96, 1.0], [1.15, 0.9, 0.5, 0.62, 0.92], [1, 1, 1, 1, 1]], [[0.74, 0.92, 1.16, 1.24, 1.14], [0.98, 1.0, 1.06, 0.96, 0.96], [1.06, 0.95, 0.68, 0.76, 0.98], [1, 1, 1, 1, 1]]],
	[[[0.72, 0.95, 1.16, 1.36, 1.14], [1, 1, 1, 1, 1], [1.1, 0.9, 0.54, 0.64, 0.86], [0.88, 1.0, 1.2, 1.08, 0.98]], [[0.74, 1.0, 1.3, 1.32, 1.02], [1, 1, 1, 1, 1], [1.05, 0.95, 0.72, 0.8, 0.98], [0.88, 1.0, 1.2, 1.1, 0.98]]],
	[[[0.58, 0.9, 1.18, 1.18, 1.06], [0.86, 1.0, 1.26, 0.98, 0.94], [1, 1, 1, 1, 1], [0.78, 0.95, 1.24, 1.06, 1.0]], [[0.74, 0.95, 1.2, 1.16, 1.04], [0.9, 1.0, 1.2, 1.0, 0.94], [1, 1, 1, 1, 1], [0.84, 1.0, 1.2, 1.06, 0.98]]],
	[[[0.72, 0.9, 1.2, 1.5, 1.18], [1, 1, 1, 1, 1], [1.06, 0.8, 0.44, 0.58, 0.86], [0.9, 1.0, 1.1, 1.08, 1.04]], [[0.76, 0.95, 1.16, 1.24, 1.26], [1, 1, 1, 1, 1], [1.05, 0.85, 0.62, 0.72, 0.98], [0.9, 1.0, 1.1, 1.08, 1.04]]],
]
## Clouds: dark and coloured in the pictures, white by day.
const CLOUD_LIGHT := [[0.24, 0.3, 1.02, 1.05, 1.1], [0.8, 0.9, 1.1, 0.92, 0.95], [1.0, 0.35, 0.34, 0.42, 0.66], [1.0, 1.0, 1.0, 1.0, 1.0]]
const BRIGHT := [0.46, 0.78, 0.78, 0.54, 0.78]
const PALE := [0.08, 0.2, 0.2, 0.12, 0.2]
## What does not get what its depth would say, with all that is in it: 1 near, 2 near and with
## windows, 3 cloud, 4 near and with pale windows.
const APART := [{}, {"Coast/Clouds": 3, "Coast/Pads": 1, "Coast/Near": 1}, {}, {"Street": 4, "Ship": 2}, {"Street": 2, "Shore": 1}]
const LAMPS := [0.0, 0.9, 1.0, 0.55]
const NEON := [0.3, 0.9, 1.0, 0.7]
const GLOW := [0.0, 0.7, 1.0, 0.45]
const SEA := [["8cc8dc", "1c5c94"], ["d87a78", "1c2350"], ["2c4a70", "070f28"], ["db7873", "21244f"]]
const GLINT := ["ffffff", "ffd08c", "c8dcff", "ffdc99"]

static var hour := -1.0

@export var city := City.RETRANIA
@export var water: NodePath

var lights: Array[ShaderMaterial] = []                   # far, near, near with windows, cloud, near with pale windows
var neons: Array[CanvasItem] = []
var glows: Array[CanvasItem] = []
var sea: ShaderMaterial
var shown := -1.0

## How much it is that time of day now; all four make 1.
static func amount(k: int) -> float:
	var h := maxf(hour, 0.0)
	for i in KEYS.size() - 1:
		if h > KEYS[i + 1][0]: continue
		var u := smoothstep(KEYS[i][0], KEYS[i + 1][0], h)
		return (1.0 - u if KEYS[i][1] == k else 0.0) + (u if KEYS[i + 1][1] == k else 0.0)
	return 1.0 if k == DAY else 0.0

static func mixed(values: Array) -> float: return values[0] * amount(0) + values[1] * amount(1) + values[2] * amount(2) + values[3] * amount(3)
static func tint(day: Color, dusk: Color, night: Color, dawn: Color) -> Color: return day * amount(0) + dusk * amount(1) + night * amount(2) + dawn * amount(3)
static func stars() -> float: return mixed([0.0, 0.45, 1.0, 0.3])

## Where they are, over the land's edge at `foot`: up on the left, down on the right.
static func arc(from: float, last: float, view: Rect2, foot: float, high: float) -> Vector2:
	var u := fposmod(hour - from, LONG) / last
	if u > 1.0: return Vector2(view.position.x + view.size.x * 0.5, foot + 4000.0)
	return Vector2(view.position.x + view.size.x * (0.2 + 0.6 * u), foot + 60.0 - (view.size.y * high + 60.0) * sin(PI * u))
static func sun_at(view: Rect2, foot: float) -> Vector2: return arc(214.0, 146.0, view, foot, 0.62)
static func moon_at(view: Rect2, foot: float) -> Vector2: return arc(84.0, 142.0, view, foot, 0.62)

static func draw_sun(c: CanvasItem, view: Rect2, foot: float, p: float, r := 19.0) -> void:
	var at := (sun_at(view, foot) / p).floor() * p
	if at.y > foot + r * p: return
	var low := clampf(1.0 - (foot - at.y) / (view.size.y * 0.4), 0.0, 1.0)
	for i in 3: Pix.disc(c, at, (r * (2.3 - i * 0.45)) * p, Color(1.0, 0.95 - 0.25 * low, 0.8 - 0.35 * low, 0.12), p)
	Pix.disc(c, at, r * p, Color8(255, 236, 170).lerp(Color8(255, 190, 120), low), p)
	Pix.disc(c, at, (r - 3.0) * p, Color8(255, 252, 226).lerp(Color8(255, 226, 170), low), p)

static func draw_moon(c: CanvasItem, view: Rect2, foot: float, p: float) -> void:
	var at := moon_at(view, foot)
	if at.y > foot + 40.0: return
	paint_moon(c, at, minf(p, 2.0), Color(0.72, 0.84, 1.0), Color8(240, 241, 236))

## The moon itself, painted once: lit from the upper left, its seas and craters, and a halo that thins out in dots.
const MOON_R := 19
static var moon: ImageTexture
static var halo: ImageTexture
static func paint_moon(c: CanvasItem, at: Vector2, p: float, air: Color, tone: Color) -> void:
	if moon == null: make_moon()
	var spot := (at / p).floor() * p
	c.draw_texture_rect(halo, Rect2(spot - halo.get_size() * p / 2.0, halo.get_size() * p), false, air)
	c.draw_texture_rect(moon, Rect2(spot - moon.get_size() * p / 2.0, moon.get_size() * p), false, tone)

static func make_moon() -> void:
	const DOTS: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	const SEAS := [[-6, -5, 6.2], [-1, -8, 4.0], [-9, 2, 4.4], [4, -4, 3.4], [6, 6, 3.0]]
	const HOLES := [[8, -9, 2.4], [2, 5, 2.6], [-4, 10, 2.8], [11, 1, 2.0], [-12, -4, 1.8], [7, 12, 1.8], [-1, 14, 1.4], [13, -4, 1.2]]
	var face := Image.create(MOON_R * 2, MOON_R * 2, false, Image.FORMAT_RGBA8)
	for y in MOON_R * 2: for x in MOON_R * 2:
		var q := Vector2(x - MOON_R + 0.5, y - MOON_R + 0.5)
		if q.length() > MOON_R - 0.1: continue
		var dot: float = (DOTS[y % 4 * 4 + x % 4] + 0.5) / 16.0
		var lit: float = 1.0 - 0.34 * floorf(clampf((q.dot(Vector2(0.62, 0.78)) / MOON_R - 0.18) * 2.6, 0.0, 1.99) + dot) / 2.0
		for s: Array in SEAS: if q.distance_to(Vector2(s[0], s[1])) < s[2] + (dot - 0.5) * 1.4: lit = minf(lit, 0.84) * 0.97
		for h: Array in HOLES:
			var to := q - Vector2(h[0], h[1])
			if to.length() < h[2]: lit = lit * (0.84 if to.dot(Vector2(0.6, 0.8)) < 0.0 else 0.95)
			elif to.length() < h[2] + 1.0 and to.dot(Vector2(0.6, 0.8)) > 0.0: lit = minf(lit * 1.1, 1.0)
		face.set_pixel(x, y, Color(lit, lit * (0.97 + 0.03 * lit), lerpf(1.0, lit, 0.75) * minf(lit + 0.12, 1.0)))
	moon = ImageTexture.create_from_image(face)
	var r := MOON_R * 3
	var ring := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2: for x in r * 2:
		var u := 1.0 - (Vector2(x - r + 0.5, y - r + 0.5).length() - MOON_R) / float(r - MOON_R)
		if u > 0.0 and u < 1.02: ring.set_pixel(x, y, Color(1, 1, 1, floorf(u * u * 7.0 + (DOTS[y % 4 * 4 + x % 4] + 0.5) / 16.0) / 7.0 * 0.26))
	halo = ImageTexture.create_from_image(ring)

## Fair-weather clouds, at a time of day when one sees them.
static func draw_clouds(c: CanvasItem, view: Rect2, y: float, p: float, slide: float, strong := 1.0) -> void:
	var a := mixed([1.0, 0.75, 0.0, 0.8])
	if a < 0.02: return
	var t := Time.get_ticks_msec() / 1000.0
	var tone := tint(Color.WHITE, Color(0.98, 0.62, 0.58), Color(0.3, 0.34, 0.5), Color(1.0, 0.8, 0.76))
	AndesSky.row(c, CLOUDS, view, y, p, slide * 0.02 + t * 4.0 + 5000.0, Color(tone, a))
	if strong >= 1.0: AndesSky.row(c, CLOUDS, view, y - 130.0, p, slide * 0.012 + t * 2.5 + 900.0, Color(tone, a * 0.8))

## What the camera shows, in `n`'s own terms, for a backdrop that goes along with it. The view always starts on a whole art pixel
## and `n` itself is moved by what is left over: so everything snapped to pixels keeps still on the screen, and doesn't tremble
## against the view as it slides. Call it from _process, with process_priority 100 (after the camera). home: where `n` belongs.
static func pin(n: Node2D, home := Vector2.ZERO, p := 2.0, upright := true) -> Rect2:
	n.position = home
	var inv := n.get_global_transform_with_canvas().affine_inverse()
	var view := Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * n.get_viewport_rect().size)
	var at := (view.position / p).floor() * p
	if not upright: at.y = view.position.y                    # (up and down it belongs to the world)
	n.position = home + view.position - at
	view.position = at
	return view

## A rect behind n for the sky's bands; fit() lays it over the view, the bands from top to foot (all in n's own terms).
static func sky_rect(n: Node) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = preload("res://Decor/terra/city_sky.gdshader")
	r.material = m
	r.add_to_group("city_sky")
	n.add_child(r)
	return r

static func fit(r: ColorRect, view: Rect2, top: float, foot: float, p := 2.0) -> void:
	r.position = view.position
	r.size = view.size
	var m := r.material as ShaderMaterial
	m.set_shader_parameter("size", view.size)
	m.set_shader_parameter("top", top - view.position.y)
	m.set_shader_parameter("foot", foot - view.position.y)
	m.set_shader_parameter("px", p)

func _ready() -> void:
	Crew.visit(city)
	for i in 5:
		var m := ShaderMaterial.new()
		m.shader = preload("res://Decor/terra/daylight.gdshader")
		m.set_shader_parameter("seek", 0.0 if i == 3 else 1.0)
		if i % 4 == 0:
			m.set_shader_parameter("bright", BRIGHT[city] if i == 0 else 0.72)
			m.set_shader_parameter("pale", PALE[city] if i == 0 else 0.1)
		lights.append(m)
	if hour < 0.0: hour = HOME[city]
	var sound := CitySound.new()
	sound.city = city
	add_child(sound)
	dress.call_deferred(get_parent(), 0, -1)
	begin.call_deferred()

func begin() -> void:
	var w := get_node_or_null(water) as CanvasItem
	if w: sea = w.material as ShaderMaterial
	await get_tree().process_frame                         # (the film has made up its mind by now)
	if not is_inside_tree(): return
	var film := get_node_or_null("../IntroCutscene") as CanvasLayer
	if film and film.visible: hour = HOME[city]
	light()

## Everything in the city gets the light, but for the cadet, what flies with them, and what is there to be picked up.
func dress(n: Node, z: int, kind: int) -> void:
	if n is CanvasLayer or n is Player or n is PetDrone or n is CPUParticles2D or n.is_in_group("city_sky"): return
	var s := n.get_script() as Script
	if s and s.resource_path.get_file() in ["coin.gd", "checkpoint.gd"]: return
	kind = APART[city].get(str(get_parent().get_path_to(n)), kind)
	if n.is_in_group("city_cloud"): kind = 3
	if n.is_in_group("city_near"): kind = 1
	var c := n as CanvasItem
	if c:
		z = z + c.z_index if c.z_as_relative else c.z_index
		if c.is_in_group("city_sky_self"): pass
		elif c.material == null: c.material = lights[kind if kind >= 0 else (0 if z < -20 else 1)]
		elif c.material is CanvasItemMaterial:
			if (c.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD: glows.append(c)
		elif (c.material as ShaderMaterial).shader.resource_path.ends_with("neon.gdshader"): neons.append(c)
	for k in n.get_children(): dress(k, z, kind)

func _process(delta: float) -> void:
	if not Letterbox.cutscene(self): hour = fposmod(hour + delta, LONG)
	if absf(hour - shown) > 0.06: light()

func light() -> void:
	shown = hour
	var w := [amount(0), amount(1), amount(2), amount(3)]
	for f in 5:
		var by: Array = CLOUD_LIGHT if f == 3 else LIGHT[city][mini(f, 1)]
		var v := [0.0, 0.0, 0.0, 0.0, 0.0]
		for k in 4: for i in 5: v[i] += by[k][i] * w[k]
		var m := lights[f]
		m.set_shader_parameter("curve", v[0])
		m.set_shader_parameter("colour", v[1])
		m.set_shader_parameter("gain", Vector3(v[2], v[3], v[4]))
		m.set_shader_parameter("lamps", 1.0 if f == 1 else mixed(LAMPS))         # (near by, what is bright is just bright)
	var stops := PackedVector3Array()
	stops.resize(7)
	for k in 4:
		if w[k] <= 0.0: continue
		var row: PackedStringArray = SKIES[city][k].split(" ")
		for i in 7:
			var c := Color(row[i])
			stops[i] += Vector3(c.r, c.g, c.b) * w[k]
	for r in get_tree().get_nodes_in_group("city_sky"): ((r as CanvasItem).material as ShaderMaterial).set_shader_parameter("stops", stops)
	for n in neons: if is_instance_valid(n): n.self_modulate.a = mixed(NEON)
	for n in glows: if is_instance_valid(n): n.self_modulate.a = mixed(GLOW)
	if sea:
		sea.set_shader_parameter("far_color", tint(Color(SEA[0][0]), Color(SEA[1][0]), Color(SEA[2][0]), Color(SEA[3][0])))
		sea.set_shader_parameter("near_color", tint(Color(SEA[0][1]), Color(SEA[1][1]), Color(SEA[2][1]), Color(SEA[3][1])))
		var g := tint(Color(GLINT[0]), Color(GLINT[1]), Color(GLINT[2]), Color(GLINT[3]))
		sea.set_shader_parameter("glint_color", Vector3(g.r, g.g, g.b))
		var view := Rect2(0, 0, 1, 1)
		var at := sun_at(view, 0.0) if amount(NIGHT) < 0.5 else moon_at(view, 0.0)
		sea.set_shader_parameter("sun_x", at.x)
