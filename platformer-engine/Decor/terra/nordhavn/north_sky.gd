class_name NorthSky extends Node2D
## What is behind Nordhavn: stars, the northern lights, the far side of the city with its wind farm,
## Stockholm's old town under its towers, the container port across the frozen bay, and a little snow in the air. In the level it goes along with the
## camera; the arrival film gives it its own view (`film`, `box`).

const SKY := preload("res://Assets/earth/nordhavn/sky.png")
const FAR := preload("res://Assets/earth/nordhavn/far.png")
const TOWN := preload("res://Assets/earth/nordhavn/town.png")
const PORT := preload("res://Assets/earth/nordhavn/port.png")
const P := 2.0

@export var ground := -240.0             # the camera's height down on the quay (world y)

var film := false
var box := Vector2(1152, 648)
const LIFT := 0.055                      # the town stands this much of the picture higher in the level than in the film: seen from the lowest quay, too, the bay is in front of it
const MOST := 450.0                      # however high the cadet gets, the town and its ships stay in the picture
var high := 0.0                          # how far the camera is above the quay (below it: less than 0), eased and never more than MOST
var was_x := INF
var slide := 0.0
var power := 1.0                         # of the northern lights
var surge := 0.0                         # a burst of them (1 .. 0)
var snow := 1.0                          # how much is in the air
var gale := 0.0                          # and how hard it blows
var sink := 0.0                          # the town, this far under the picture (the film brings it up)
var clock := 0.0
var view := Rect2()
var lights: ColorRect
var bands: ColorRect
var land: Node2D
var air: Node2D
var line: FreightLine                      # and the freight trains
var traffic: HarbourTraffic                 # who passes by, out on the bay

func _ready() -> void:
	process_priority = 100              # (after the camera, or it all trembles a frame behind)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_to_group("north_sky")
	add_to_group("city_sky_self")
	if not film: bands = CityDay.sky_rect(self)
	lights = ColorRect.new()
	lights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://Decor/terra/nordhavn/aurora.gdshader")
	lights.material = m
	add_child(lights)
	land = Node2D.new()
	land.draw.connect(draw_land)
	add_child(land)
	if not film:
		traffic = HarbourTraffic.new()
		traffic.add_to_group("city_near")                    # (lit as the ARRO Nord is)
		add_child(traffic)
		line = FreightLine.new()
		line.traffic = traffic
		line.add_to_group("city_near")
		add_child(line)
	air = Node2D.new()
	air.draw.connect(draw_air)
	air.add_to_group("city_sky_self")
	if not film:
		air.z_as_relative = false
		air.z_index = 7
		var wind := AudioStreamPlayer.new()
		wind.stream = Sfx.looped("wind")
		wind.volume_db = -40.0
		wind.bus = Sfx.nature_bus()
		add_child(wind)
		wind.play()
	add_child(air)

func _process(delta: float) -> void:
	clock += delta
	surge = move_toward(surge, 0.0, delta / 14.0)
	if film: view = Rect2(Vector2.ZERO, box)
	else:
		view = CityDay.pin(self)
		follow(delta)
		slide = view.position.x
	lights.position = view.position
	lights.size = Vector2(view.size.x, view.size.y * 0.9)
	var m := lights.material as ShaderMaterial
	m.set_shader_parameter("size", lights.size)
	m.set_shader_parameter("power", power * (1.0 + 0.9 * minf(surge * 3.0, 1.0)) * (1.0 if film else maxf(CityDay.mixed([0.0, 0.25, 1.0, 0.2]), surge * 0.6)))
	m.set_shader_parameter("slide", slide * 0.00004)
	queue_redraw()
	land.queue_redraw()
	air.queue_redraw()

## A hop does not move the bay, a climb does: it follows the camera with some delay, the sooner the further it is behind.
func follow(delta: float) -> void:
	var up := ground - view.get_center().y
	var to := MOST * (1.0 - exp(-up / MOST)) if up > 0.0 else maxf(up, -MOST)
	if absf(view.position.x - was_x) > 700.0: high = to           # (put down somewhere else)
	was_x = view.position.x
	high = lerpf(high, to, 1.0 - exp(-delta * (2.2 + maxf(absf(to - high) - 90.0, 0.0) / 25.0)))

## A height in the picture (0 top, 1 bottom), in the level.
func level(part: float, rate: float) -> float: return view.position.y + roundf((view.size.y * (part - (0.0 if film else LIFT)) + high * rate + sink * (1.0 if rate == 0.14 else 0.0)) / P) * P

func _draw() -> void:
	var at := view.position
	var foot := level(0.74, 0.03)
	var top := roundf(foot - SKY.get_height() * P)
	var night := 1.0 if film else CityDay.stars()
	if not film:
		CityDay.fit(bands, view, top, foot)
		CityDay.draw_sun(self, view, foot, P, 16.0)
		CityDay.draw_moon(self, view, foot, P)
		CityDay.draw_clouds(self, view, foot - 190.0, P, slide, 0.8)
	else:
		sky_bands(top, foot)
	if night > 0.03: for i in 130:
		var a := fposmod(i * 0.61803, 1.0)
		var y := at.y + view.size.y * 0.6 * pow(fposmod(i * 0.754877, 1.0), 1.2)
		var on := (0.45 + 0.4 * sin(clock * (0.8 + a) + i * 2.0)) * night
		var q := (Vector2(at.x + a * view.size.x, y) / P).floor() * P
		draw_rect(Rect2(q, Vector2(P, P)), Color(0.86, 0.95, 1.0, on))
		if i % 19 == 0: for d: Vector2 in [Vector2(-P, 0), Vector2(P, 0), Vector2(0, -P), Vector2(0, P)]: draw_rect(Rect2(q + d, Vector2(P, P)), Color(0.7, 0.9, 1.0, on * 0.5))

func sky_bands(top: float, foot: float) -> void:
	var at := view.position
	if at.y < top: draw_rect(Rect2(at, Vector2(view.size.x, top - at.y + 1.0)), Color8(7, 12, 34))
	draw_rect(Rect2(at.x, foot - 1.0, view.size.x, maxf(view.end.y - foot + 1.0, 0.0)), Color8(62, 104, 128))
	draw_set_transform(Vector2(at.x, top), 0.0, Vector2(P, P))
	draw_texture_rect(SKY, Rect2(0, 0, ceilf(view.size.x / P), SKY.get_height()), true)
	draw_set_transform(Vector2.ZERO)

func shore() -> float: return level(0.85, 0.14)

func draw_land() -> void:
	var at := view.position
	var foot := level(0.8, 0.05) + minf(sink, 700.0) * 0.2
	AndesSky.row(land, FAR, view, foot, P, slide * 0.05)
	if foot < view.end.y: land.draw_rect(Rect2(at.x, foot - 2.0, view.size.x, view.end.y - foot + 2.0), Color8(24, 44, 66))
	for i in 9:                                               # the wind farm, along the ridge
		var x := fposmod(i * 367.0 + 70.0 * (i % 3) - slide * 0.05, 3300.0) - 60.0
		if x > view.size.x + 80.0: continue
		mill(((Vector2(at.x + x, foot - 214.0 - 22.0 * (i % 3)) / P).floor()) * P, clock * (0.9 + 0.1 * (i % 4)) + i)
	var y := shore()
	AndesSky.row(land, TOWN, view, y - 64.0, P, slide * 0.13, Color(0.74, 0.8, 0.94) if not film else Color.WHITE)
	land.draw_rect(Rect2(at.x, y - 66.0, view.size.x, 70), Color8(40, 58, 100))
	AndesSky.row(land, PORT, view, y + 6.0, P, slide * 0.2, Color(0.84, 0.88, 0.98) if not film else Color.WHITE)
	if film and y > view.end.y: return
	var end := view.end.y if film else y + view.size.y * (0.15 + LIFT) + 90.0      # the water of the bay, out to the town: always as deep
	for i in 9:
		var k := i / 8.0
		land.draw_rect(Rect2(at.x, floorf(lerpf(y, end, k * k * 0.92)), view.size.x, end - y + 4.0), Color8(38, 74, 112).lerp(Color8(122, 172, 208), k))
	land.draw_rect(Rect2(at.x, y, view.size.x, P), Color8(150, 176, 216))
	for r in 9:                                               # waves, row behind row, never the same twice
		var u := (r + 0.5) / 9.0
		var row := y + 5.0 + (end - y) * u * u
		if row > view.end.y: break
		var wide := roundf(10.0 + 14.0 * u) * P
		var go := slide * lerpf(0.16, 0.8, u)
		var first := floorf(go / wide)
		for k in int(view.size.x / wide) + 2:
			var n := first + k
			var bow := n * wide * 0.016 * (1.4 - u)
			var up := roundf((sin(bow + clock * (0.9 + 0.5 * u) + r * 2.1) * (1.5 + 3.0 * u) + sin(bow * 2.7 - clock * 2.0 + r) * (0.8 + 1.4 * u)) / P) * P
			var lit := sin(n * 1.7 + r * 3.1 + clock * (0.8 + 0.13 * r)) + 0.5 * sin(n * 0.6 - clock * 0.5)
			var spot := Vector2(floorf((at.x + n * wide - go) / P) * P, floorf(row / P) * P + up)
			land.draw_rect(Rect2(spot + Vector2(0, P * 2.0), Vector2(wide, P * (1.0 + roundf(u * 2.0)))), Color8(30, 60, 100, 90))
			if lit > 0.1: land.draw_rect(Rect2(spot, Vector2(wide * clampf(lit, 0.3, 1.0), P)), Color8(170, 212, 238, 80 + int(110.0 * minf(lit, 1.0))))
			if lit > 1.1: land.draw_rect(Rect2(spot - Vector2(0, P), Vector2(roundf(wide * 0.2) * P, P)), Color8(236, 248, 255, 220))      # it breaks
	for i in 60:                                              # the town's lights, dancing in it
		var u := fposmod(i * 0.61803, 1.0)
		var x := fposmod(fposmod(i * 0.754877, 1.0) * 2600.0 - slide * lerpf(0.16, 0.8, u), 2600.0)
		if x > view.size.x: continue
		var lit := 0.5 + 0.5 * sin(clock * (1.4 + u) + i * 2.6)
		var w := roundf((6.0 + 40.0 * u) * (0.4 + 0.6 * lit)) * P * 0.5
		land.draw_rect(Rect2(floorf((at.x + x + sin(clock * 1.2 + i) * 4.0) / P) * P, floorf((y + 6.0 + (end - y) * u * u + 2.0 * sin(clock * 1.7 + i)) / P) * P, w, P), Color(1.0, 0.82, 0.5, 0.6 * (1.0 - u) * lit))
	if traffic: traffic.lay(view, y + roundf((30.0 + high * 0.07) / P) * P)
	if line: line.queue_redraw()

func mill(at: Vector2, turn: float) -> void:
	land.draw_rect(Rect2(at.x - 2, at.y, 4, 150), Color8(96, 124, 158))
	land.draw_rect(Rect2(at.x - 2, at.y, 2, 190), Color8(140, 168, 198))
	for k in 3:
		var d := Vector2.from_angle(turn + k * TAU / 3.0)
		for s in range(2, 23): land.draw_rect(Rect2(((at + d * s * 2.0) / P).floor() * P, Vector2(P, P) * (2.0 if s < 10 else 1.0)), Color8(170, 194, 218))
	land.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Color8(200, 214, 232))
	if fposmod(clock, 2.0) < 1.0: land.draw_rect(Rect2(at - Vector2(2, 8), Vector2(4, 4)), Color(1.0, 0.3, 0.3))

func draw_air() -> void:
	var n := int(70 * snow + 260.0 * gale)
	for i in n:
		var a := fposmod(i * 0.61803, 1.0)
		var b := fposmod(i * 0.754877, 1.0)
		var near := 0.4 + a
		var x := fposmod(b * view.size.x - clock * (24.0 + 1500.0 * gale) * near - slide * near * 0.6 + sin(clock + i) * 14.0, view.size.x)
		var y := fposmod(a * view.size.y * 7.0 + clock * (34.0 + 260.0 * gale) * near - (view.position.y if not film else 0.0) * near, view.size.y)
		var at := ((view.position + Vector2(x, y)) / P).floor() * P
		air.draw_rect(Rect2(at, Vector2(P * (1.0 + floorf(gale * 9.0 * near)), P) * (2.0 if a > 0.82 else 1.0)), Color(0.86, 0.94, 1.0, 0.35 + 0.4 * b))
