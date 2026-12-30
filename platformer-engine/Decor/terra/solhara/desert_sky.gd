class_name DesertSky extends Node2D
@warning_ignore_start("integer_division")
## What is behind Solhara: the sun, bare mountains, the city with its lights on, and dunes. In the
## level it goes along with the camera; the arrival film gives it its own view (`film`, `box`) and moves the rest.

const SKY := preload("res://Assets/earth/solhara/sky.png")
const FAR := preload("res://Assets/earth/solhara/far.png")
const TOWN := preload("res://Assets/earth/solhara/town.png")
const OFF := preload("res://Assets/earth/solhara/town_off.png")           # with nobody home yet
const LIT := preload("res://Assets/earth/solhara/town_lit.png")
const DUNES := preload("res://Assets/earth/solhara/dunes.png")
const CARAVAN := preload("res://Assets/earth/solhara/caravan.png")
const P := 2.0
const FOOT := Color8(150, 74, 88)

@export var ground := -240.0             # the camera's height down in the street (world y)

var film := false
var box := Vector2(1152, 648)
var high := 0.0
var slide := 0.0
var sun := 0.34                          # how far it is down (0 over the mountains .. 1 gone)
var lamps := 1.0                         # how much of the city has its lights on, from the left
var city := 1.0                          # is it there at all; under 1 it is a mirage
var surge := 0.0                         # the sun tower lighting everything up (1 .. 0)
var clock := 0.0
var view := Rect2()
var land: Node2D
var sand: Node2D                         # the dunes in front: near enough to have the light of what is near
var glow: Node2D
var bands: ColorRect
var crest := PackedFloat32Array()        # how high the dunes in front are, column by column

func _ready() -> void:
	process_priority = 100              # (after the camera, or it all trembles a frame behind)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_to_group("desert_sky")
	add_to_group("city_sky_self")
	if not film: bands = CityDay.sky_rect(self)
	land = Node2D.new()
	land.draw.connect(draw_land)
	add_child(land)
	sand = Node2D.new()
	sand.draw.connect(draw_sand)
	sand.add_to_group("city_near")
	glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	glow.draw.connect(draw_glow)
	add_child(sand)
	add_child(glow)
	if film: return
	find_crest()
	var wind := AudioStreamPlayer.new()
	wind.stream = Sfx.looped("wind")
	wind.volume_db = -34.0
	wind.bus = Sfx.nature_bus()
	add_child(wind)
	wind.play()

func _process(delta: float) -> void:
	clock += delta
	surge = move_toward(surge, 0.0, delta / 9.0)
	if film: view = Rect2(Vector2.ZERO, box)
	else:
		view = CityDay.pin(self)
		high = maxf(ground - view.get_center().y, 0.0)
		slide = view.position.x
		sun = 1.0 - clampf((hills() - sun_at().y) / 330.0, 0.0, 1.0)
	queue_redraw()
	land.queue_redraw()
	sand.queue_redraw()
	glow.queue_redraw()

func hills() -> float: return roundf((view.position.y + view.size.y * 0.76 + high * 0.04) / P) * P
func shore() -> float: return roundf((view.position.y + view.size.y * 0.84 + high * 0.1) / P) * P

func _draw() -> void:
	var at := view.position
	var foot := hills()
	var top := roundf(foot - SKY.get_height() * P)
	if film: sky_bands(top, foot)
	else:
		CityDay.fit(bands, view, top, foot)
		CityDay.draw_moon(self, view, foot, P)
		CityDay.draw_clouds(self, view, foot - 260.0, P, slide, 0.5)
	var night := 1.0 if film else CityDay.stars() * 1.6
	for i in 90:
		var a := fposmod(i * 0.61803, 1.0)
		var v := fposmod(i * 0.754877, 1.0)
		var q := (Vector2(at.x + a * view.size.x, at.y + view.size.y * 0.42 * pow(v, 1.4)) / P).floor() * P
		draw_rect(Rect2(q, Vector2(P, P)), Color(1.0, 0.92, 0.86, (0.4 + 0.35 * sin(clock * (0.8 + a) + i * 2.0)) * (1.0 - v) * (0.3 + 0.7 * sun) * minf(night, 1.0)))
	var c := sun_at()
	if c.y < foot + 220.0: for k in 4 if film or CityDay.amount(CityDay.DAY) < 0.6 else 2: Pix.disc(self, c, 86.0 + k * 34.0, Color(1.0, 0.72, 0.42, 0.09), P * 2.0)
	var r := 72.0
	var noon := 0.0 if film else CityDay.amount(CityDay.DAY)                 # small and white, high up
	if noon > 0.0: r = roundf(lerpf(72.0, 48.0, noon) / 4.0) * 4.0
	if c.y > foot + r: r = 0.0
	for y in range(-int(r), int(r), 4):                                # the sun, in bars toward its foot
		var gap := clampf(float(y) / r, 0.0, 1.0)
		if noon < 0.5 and y > 8 and (y / 4) % 5 < int(gap * 4.0): continue
		var h := roundf(sqrt(r * r - y * y) / P) * P
		draw_rect(Rect2(roundf(c.x / P) * P - h, roundf(c.y / P) * P + y, h * 2.0, 4), Color8(255, 236, 170).lerp(Color8(255, 128, 110), (y + r) / (2.0 * r)).lerp(Color8(255, 250, 220), noon))
	for i in 7:                                                        # long thin clouds in front of it
		var x := fposmod(i * 431.0 - slide * 0.02 + clock * 3.0, view.size.x + 700.0) - 350.0
		var y := foot - 330.0 + i * 34.0
		for k in 3: draw_rect(Rect2((Vector2(at.x + x + k * 50.0, y + k * 6.0) / P).floor() * P, Vector2(300.0 - k * 70.0, 4)), (Color8(255, 150, 120, 110) if i % 2 else Color8(120, 46, 110, 130)) if film else (Color(CityDay.tint(Color(1, 1, 1), Color8(255, 150, 120), Color8(60, 64, 110), Color8(255, 190, 170)), 0.43) if i % 2 else Color(CityDay.tint(Color(0.86, 0.92, 0.96), Color8(120, 46, 110), Color8(30, 34, 74), Color8(170, 100, 140)), 0.5)))

func sky_bands(top: float, foot: float) -> void:
	var at := view.position
	if at.y < top: draw_rect(Rect2(at, Vector2(view.size.x, top - at.y + 1.0)), Color8(22, 16, 54))
	draw_rect(Rect2(at.x, foot - 1.0, view.size.x, maxf(view.end.y - foot + 1.0, 0.0)), FOOT)
	draw_set_transform(Vector2(at.x, top), 0.0, Vector2(P, P))
	draw_texture_rect(SKY, Rect2(0, 0, ceilf(view.size.x / P), SKY.get_height()), true)
	draw_set_transform(Vector2.ZERO)

func sun_at() -> Vector2: return CityDay.sun_at(view, hills()) if not film else Vector2(view.position.x + view.size.x * 0.68 - slide * 0.004, hills() - 330.0 + 320.0 * sun)

func draw_land() -> void:
	var at := view.position
	var foot := hills()
	AndesSky.row(land, FAR, view, foot, P, slide * 0.05)
	if foot < view.end.y: land.draw_rect(Rect2(at.x, foot - 2.0, view.size.x, view.end.y - foot + 2.0), FOOT)
	var y := shore()
	if city >= 1.0:
		AndesSky.row(land, TOWN if lamps >= 1.0 else OFF, view, y, P, slide * 0.12)
		if lamps > 0.0:
			if lamps >= 1.0: AndesSky.row(land, LIT, view, y, P, slide * 0.12, bright())
			else: sweep(y)
		if surge > 0.0: AndesSky.row(land, LIT, view, y, P, slide * 0.12, Color(1.5, 1.4, 1.2, minf(surge * 2.0, 1.0)))
	elif city > 0.0: mirage(y)
	var near := roundf((view.position.y + view.size.y * 1.02 + high * 0.22) / P) * P
	land.draw_rect(Rect2(at.x, y - 2.0, view.size.x, maxf(near - y, 0.0) + 2.0), FOOT)

func draw_sand() -> void:
	var at := view.position
	var near := roundf((at.y + view.size.y * 1.02 + high * 0.22) / P) * P
	if not film: caravan(near)
	AndesSky.row(sand, DUNES, view, near, P, slide * 0.26)
	if near < view.end.y: sand.draw_rect(Rect2(at.x, near - 2.0, view.size.x, view.end.y - near + 2.0), Color8(96, 46, 84))

## A caravan far out, along the top of the dunes: a guide on foot and six camels. Drawn column by column, so that they
## go up and down with the sand.
func caravan(near: float) -> void:
	var wide := DUNES.get_width()
	var round_trip := float(wide)                                  # (in art pixels)
	var lead := fposmod(clock * 4.0 + 120.0, round_trip)
	for i in 7:
		var x0 := fposmod(lead - i * 27.0 - floorf(slide * 0.26 / P), round_trip)
		if x0 > view.size.x / P + 20.0: x0 -= round_trip
		if x0 < -20.0 or x0 > view.size.x / P: continue
		var col := floori(x0)
		var pic := int(clock * 3.2 + i * 1.7) % 4
		var under := col + floori(slide * 0.26 / P)
		var row := 16 if i == 0 else 0
		var mid := crest[posmod(under + (3 if i == 0 else 8), wide)]
		for k in 8 if i == 0 else 20:                             # the body stays nearly level, the legs reach down to the sand
			var high_here := crest[posmod(under + k, wide)]
			var body := near - roundf(lerpf(mid, high_here, 0.3)) * P - 32.0
			var x := view.position.x + (col + k) * P
			sand.draw_texture_rect_region(CARAVAN, Rect2(x, body, P, 22), Rect2(pic * 20 + k, row, 1, 11))
			sand.draw_texture_rect_region(CARAVAN, Rect2(x, body + 22.0, P, maxf(near - high_here * P + 2.0 - body - 22.0, 2.0)), Rect2(pic * 20 + k, row + 11, 1, 5))

func find_crest() -> void:
	var im := DUNES.get_image()
	if im.is_compressed(): im.decompress()
	var raw := PackedFloat32Array()
	for x in im.get_width():
		var y := 0
		while y < im.get_height() - 1 and im.get_pixel(x, y).a < 0.5: y += 1
		raw.append(im.get_height() - y)
	for x in raw.size():                                           # (a little smoother than the sand is)
		var s := 0.0
		for k in range(-4, 5): s += raw[posmod(x + k, raw.size())]
		crest.append(roundf(s / 9.0))

func bright() -> Color: return Color(1.0 / modulate.r, 1.0 / modulate.g, 1.0 / modulate.b)      # (the dark is not for them)

## The lights going on, house by house, from the left.
func sweep(y: float) -> void:
	var w := TOWN.get_width() * P
	var from := -fposmod(floorf(slide * 0.12 / P) * P, w)
	for t in 2:
		for i in 80:
			var x := from + t * w + i * 40.0
			if x > view.size.x or x < -40.0: continue
			var on := clampf((lamps * 1.25 - x / view.size.x) * 6.0 + 0.9 * sin(i * 12.9), 0.0, 1.0)
			if on > 0.0: land.draw_texture_rect_region(LIT, Rect2(view.position.x + x, y - LIT.get_height() * P, 40, LIT.get_height() * P), Rect2(i * 20, 0, 20, LIT.get_height()), Color(bright(), on))

## The city as the heat shows it: in slices that swim, and once more upside down under it.
func mirage(y: float) -> void:
	var w := TOWN.get_width()
	var from := fposmod(floorf(slide * 0.12 / P), float(w))
	var wide := view.size.x / P
	var tone := Color(1.0, 0.72, 0.62, city)
	var lift := 70.0
	for j in range(0, 540, 6):
		var up := 540.0 - j
		var sway := roundf(sin(clock * 2.6 + j * 0.09) * (1.0 - city) * 9.0 + sin(clock * 5.0 + j * 0.31) * (1.0 - city) * 4.0) * P
		for t in 2: land.draw_texture_rect_region(OFF, Rect2(view.position.x + sway + (t * w - from) * P, y - up * P - lift * (1.0 - city), w * P, 6 * P), Rect2(0, j, w, 6), tone)
	for j in range(300, 540, 6):
		var down := 540.0 - j
		var sway := roundf(sin(clock * 3.4 + j * 0.13) * 8.0) * P
		for t in 2: land.draw_texture_rect_region(OFF, Rect2(view.position.x + sway + (t * w - from) * P, y + down * P * 0.5 - lift * (1.0 - city), w * P, 3 * P), Rect2(0, j, w, 6), Color(tone, city * 0.35 * (1.0 - city)))
	if wide > 0.0: for i in 6: land.draw_rect(Rect2(view.position.x, y - 40.0 + i * 8.0 + 2.0 * roundf(sin(clock * 3.0 + i)), view.size.x, 4), Color(1.0, 0.86, 0.7, 0.3 * (1.0 - city)))

func draw_glow() -> void:
	if lamps <= 0.3 or city < 1.0: return
	glow.self_modulate.a = 1.0 if film else CityDay.mixed([0.0, 1.0, 1.0, 0.4])
	var y := shore()
	for i in 5:                                                        # lights sweeping up from among the towers
		var x := fposmod(i * 640.0 + 200.0 - slide * 0.12, 3200.0)
		if x > view.size.x + 300.0: continue
		var foot := Vector2(view.position.x + x, y - 80.0)
		var a := -PI / 2.0 + 0.4 * sin(clock * 0.35 + i * 1.9)
		var c: Color = [Color(0.4, 1.0, 0.95), Color(1.0, 0.8, 0.5), Color(1.0, 0.5, 0.62)][i % 3]
		glow.draw_polygon(PackedVector2Array([foot, foot + Vector2.from_angle(a - 0.035) * 900.0, foot + Vector2.from_angle(a + 0.035) * 900.0]), PackedColorArray([Color(c, 0.24 + 0.3 * surge), Color(c, 0.0), Color(c, 0.0)]))
