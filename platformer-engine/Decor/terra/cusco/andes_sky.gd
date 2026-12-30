class_name AndesSky extends Node2D
## What is behind Alto Cusco: stars and the moon, the last light on the snows, the green shoulders with their terraces, the city up the slope,
## and - the higher one gets - a sea of cloud filling the valley. In the level it goes along with the camera; the arrival
## film paints the same view on its own canvas.

const SKY := preload("res://Assets/earth/cusco/sky.png")
const PEAKS := preload("res://Assets/earth/cusco/peaks.png")
const HILLS := preload("res://Assets/earth/cusco/hills.png")
const CITY := preload("res://Assets/earth/cusco/city.png")
const CLOUDS := preload("res://Assets/earth/cusco/clouds.png")
const TOP := Color8(12, 16, 46)
const MIST := Color8(88, 84, 150)

@export var ground := -240.0             # the camera's height down in the plaza (world y)

var bands: ColorRect
var view := Rect2()
var ore := OreLine.new()                 # the ore train, across the valley
var parts: Array[Node2D] = []            # the land in layers, each lit on its own

func _ready() -> void:
	process_priority = 100              # (after the camera)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_to_group("city_sky_self")
	bands = CityDay.sky_rect(self)
	for i in range(1, 4):
		var n := Node2D.new()
		n.draw.connect(layer.bind(n, i))
		if i == 3: n.add_to_group("city_cloud")
		add_child(n)
		parts.append(n)
	var wind := AudioStreamPlayer.new()
	wind.stream = Sfx.looped("wind")
	wind.volume_db = -30.0
	wind.bus = Sfx.nature_bus()
	add_child(wind)
	wind.play()

func _process(delta: float) -> void:
	if ore.step(delta) and not Letterbox.cutscene(self):         # it blows its horn out there, and the mountains give it back
		for i in 2: get_tree().create_timer(0.1 + i * 1.3, false).timeout.connect(func() -> void: Sfx.play_part(self, "diesel_horn", -30.0 - i * 8.0, 0.0, 0.0, 0.72, CitySound.far_bus()))
	view = CityDay.pin(self)
	queue_redraw()
	for n in parts: n.queue_redraw()

func _draw() -> void: layer(self, 0)

func layer(on: Node2D, part: int) -> void:
	if view.size.x < 1.0: return
	paint(on, view, 2.0, Time.get_ticks_msec() / 1000.0, maxf(ground - view.get_center().y, 0.0), view.position.x, true, 2, part, bands)
	if part == 1: ore.paint(on, view, maxf(ground - view.get_center().y, 0.0), view.position.x)

## view: what of it to cover; p: how big an art pixel is; high: how far up (px); slide: how far along (px); part: only this layer, at the hour it is, over its
## own bands (0 sky .. 3 the cloud in the valley); -1: all of it at the blue hour
static func paint(c: CanvasItem, view: Rect2, p: float, t: float, high: float, slide: float, city := true, birds := 0, part := -1, own: ColorRect = null) -> void:
	var tall := view.size.y
	var at := view.position
	var foot := at.y + tall * 0.66 + high * 0.03                # the bottom of the sky's bands
	var top := roundf(foot - SKY.get_height() * p)
	if part == 0:
		CityDay.fit(own, view, top, foot, p)
		CityDay.draw_sun(c, view, at.y + tall * 0.7, p)
	if part <= 0: heavens(c, view, p, t, high, top, foot, part == 0)
	if part == -1 or part == 1:
		row(c, PEAKS, view, at.y + tall * 1.06 + high * 0.012, p, slide * 0.03)
		fog(c, view, at.y + tall * 0.95 + high * 0.012, p, slide * 0.045 + t * 5.0, 1.0)
	if part <= 0 and birds > 0 and part == -1: far_birds(c, view, p, t, high, birds)
	if part == -1 or part == 2:
		if part == 2: far_birds(c, view, p, t, high, birds)
		row(c, HILLS, view, at.y + tall * 1.28 + high * 0.055, p, slide * 0.08)
		if city: row(c, CITY, view, at.y + tall * 1.2 + high * 0.16, p, slide * 0.2)
		if city and part == 2: Neighbours.paint(c, view, roundf(at.y + tall * 1.2 + high * 0.16 - CITY.get_height() * p), floorf(slide * 0.2 / p), p, t)
	if part == -1 or part == 3:
		var up := 1.0 - smoothstep(700.0, 2000.0, high)                    # the cloud below: it comes up from under the picture
		if up < 1.0:
			fog(c, view, at.y + tall * (1.06 + 0.5 * up) + (2700.0 - high) * 0.05, p, slide * 0.3 + t * 9.0, 1.0)
			fog(c, view, at.y + tall * (1.2 + 0.5 * up) + (2700.0 - high) * 0.09, p, slide * 0.45 + t * 14.0 + 700.0, 1.0)

## The sky, its stars and the moon.
static func heavens(c: CanvasItem, view: Rect2, p: float, t: float, high: float, top: float, foot: float, now: bool) -> void:
	var tall := view.size.y
	var at := view.position
	var night := CityDay.stars() * 1.6 if now else 1.0
	if not now: heavens_bands(c, view, p, top, foot)
	if night > 0.03: for i in 110:                              # stars
		var a := fposmod(i * 0.61803, 1.0)
		var y := at.y + tall * 0.62 * pow(fposmod(i * 0.754877, 1.0), 1.25)
		var on := 0.45 + 0.4 * sin(t * (0.8 + a) + i * 2.0)
		var q := (Vector2(at.x + a * view.size.x, y) / p).floor() * p
		c.draw_rect(Rect2(q, Vector2(p, p)), Color(0.86, 0.9, 1.0, on * minf(night, 1.0)))
		if i % 17 == 0: for d: Vector2 in [Vector2(-p, 0), Vector2(p, 0), Vector2(0, -p), Vector2(0, p)]: c.draw_rect(Rect2(q + d, Vector2(p, p)), Color(0.7, 0.8, 1.0, on * 0.5 * minf(night, 1.0)))
	var moon := ((CityDay.moon_at(view, at.y + tall * 0.75) if now else Vector2(at.x + view.size.x * 0.24, at.y + tall * 0.2 + high * 0.01)) / p).floor() * p
	if moon.y > view.end.y: return
	Pix.disc(c, moon, 26.0 * p, Color(0.6, 0.7, 1.0, 0.07), p)
	Pix.disc(c, moon, 17.0 * p, Color8(58, 66, 118), p)              # its dark side, with the bases' lights on it
	for x in range(-17, 18):
		var h := floorf(sqrt(maxf(290.0 - x * x, 0.0)))
		if x > 2: continue
		for y in range(-int(h), int(h) + 1):
			if Vector2(x - 8.0, y).length() > 17.5: c.draw_rect(Rect2(moon + Vector2(x, y) * p, Vector2(p, p)), Color8(246, 236, 222) if (x * 7 + y * 3) % 11 else Color8(206, 200, 214))
	for q: Vector2 in [Vector2(6, -4), Vector2(9, 1), Vector2(4, 5), Vector2(11, -6), Vector2(2, 9)]: c.draw_rect(Rect2(moon + q * p, Vector2(p, p)), Color8(255, 214, 134))

static func heavens_bands(c: CanvasItem, view: Rect2, p: float, top: float, foot: float) -> void:
	var at := view.position
	if at.y < top: c.draw_rect(Rect2(at, Vector2(view.size.x, top - at.y + 1.0)), TOP)
	c.draw_rect(Rect2(at.x, foot - 1.0, view.size.x, maxf(view.end.y - foot + 1.0, 0.0)), Color8(246, 178, 138))
	c.draw_set_transform(Vector2(at.x, top), 0.0, Vector2(p, p))
	c.draw_texture_rect(SKY, Rect2(0, 0, ceilf(view.size.x / p), SKY.get_height()), true)
	c.draw_set_transform(Vector2.ZERO)

## Condors, a long way off.
static func far_birds(c: CanvasItem, view: Rect2, p: float, t: float, high: float, birds: int) -> void:
	var tall := view.size.y
	var at := view.position
	for i in birds:
		var a := t * (0.16 + i * 0.03) + i * 2.4
		var q := Vector2(at.x + view.size.x * (0.5 + 0.55 * sin(a)), at.y + tall * (0.2 + 0.07 * i + 0.05 * sin(a * 2.3)) + high * 0.02)
		var beat := roundf(2.0 * sin(t * 6.0 + i)) if sin(a * 5.0) > 0.5 else 1.0
		q = (q / p).floor() * p
		for s: float in [-1.0, 1.0]:
			c.draw_rect(Rect2(q + Vector2(s * 3.0 - 1.0, -maxf(beat, 0.0)) * p, Vector2(3, 1) * p), Color8(20, 22, 50))
			c.draw_rect(Rect2(q + Vector2(s * 6.0 - 1.0, -beat) * p, Vector2(4, 1) * p), Color8(20, 22, 50))
		c.draw_rect(Rect2(q + Vector2(-2, 0) * p, Vector2(5, 1) * p), Color8(20, 22, 50))

## One picture side by side across the view, its bottom at y.
static func row(c: CanvasItem, tex: Texture2D, view: Rect2, y: float, p: float, slide: float, tint := Color.WHITE) -> void:
	var h := tex.get_height()
	var top := roundf(y - h * p)
	if top > view.end.y: return
	c.draw_set_transform(Vector2(view.position.x, top), 0.0, Vector2(p, p))
	c.draw_texture_rect_region(tex, Rect2(0, 0, ceilf(view.size.x / p), h), Rect2(floorf(slide / p), 0, ceilf(view.size.x / p), h), tint)
	c.draw_set_transform(Vector2.ZERO)

## A bank of cloud, and what is under it.
static func fog(c: CanvasItem, view: Rect2, y: float, p: float, slide: float, a: float) -> void:
	row(c, CLOUDS, view, y, p, slide, Color(1, 1, 1, a))
	if y < view.end.y: c.draw_rect(Rect2(view.position.x, roundf(y), view.size.x, view.end.y - y + 2.0), Color(MIST, a))
