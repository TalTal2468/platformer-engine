class_name CapeSky extends Node2D
## The sky over the Atlantic. In the level it goes along with the camera, its horizon at this node's height, at the hour
## CityDay has; the arrival film paints it at dawn on its own canvas.

const SKY := preload("res://Assets/earth/cape/sky.png")
const TOP := Color8(16, 20, 54)

var bands: ColorRect

var view := Rect2()
var home := Vector2.ZERO

func _ready() -> void:
	process_priority = 100              # (after the camera)
	home = position
	add_to_group("city_sky_self")
	bands = CityDay.sky_rect(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var waves := AudioStreamPlayer.new()
	waves.stream = Sfx.looped("waves_ambience")
	waves.volume_db = -24.0
	waves.bus = Sfx.nature_bus()
	add_child(waves)
	waves.play()

func _process(_delta: float) -> void:
	view = CityDay.pin(self, home, 2.0, false)
	queue_redraw()

func _draw() -> void:
	if view.size.x < 1.0: return
	CityDay.fit(bands, view, -SKY.get_height() * 2.0, 0.0)
	if CityDay.stars() > 0.02: stars(self, view, 0.0, 2.0, Time.get_ticks_msec() / 1000.0, CityDay.stars())
	CityDay.draw_moon(self, view, 0.0, 2.0)
	CityDay.draw_sun(self, view, 0.0, 2.0, 21.0)

## view: what of it to cover; horizon: y; p: how big an art pixel is
static func paint(c: CanvasItem, view: Rect2, horizon: float, p: float, t: float) -> void:
	var tall := SKY.get_height() * p
	var top := roundf(horizon - tall)
	if view.position.y < top:                                 # over the bands it goes on into the dark, step by step
		var step := 14.0 * p
		var y := top
		var i := 0
		while y > view.position.y:
			y -= step
			i += 1
			c.draw_rect(Rect2(view.position.x, y, view.size.x, step + 1.0), TOP.lerp(Color8(8, 10, 24), minf(i / 26.0, 1.0)))
	c.draw_set_transform(Vector2(view.position.x, top), 0.0, Vector2(p, p))
	c.draw_texture_rect(SKY, Rect2(0, 0, ceilf(view.size.x / p), SKY.get_height()), true)
	c.draw_set_transform(Vector2.ZERO)
	stars(c, view, horizon, p, t, 0.0)
	var sun := (Vector2(view.position.x + view.size.x * 0.3, horizon - 84.0 * p) / p).floor() * p
	for i in 3: Pix.disc(c, sun, (46.0 - i * 9.0) * p + roundf(sin(t * 0.8 + i)) * p, Color(1.0, 0.7, 0.45, 0.13), p)
	Pix.disc(c, sun, 21.0 * p, Color(1.0, 0.8, 0.54), p)
	Pix.disc(c, sun, 18.0 * p, Color(1.0, 0.93, 0.74), p)

## Going out towards the light; when it is quite night, all the way down.
static func stars(c: CanvasItem, view: Rect2, horizon: float, p: float, t: float, night: float) -> void:
	var tall := SKY.get_height() * p
	for i in 90:
		var u := fposmod(i * 0.61803, 1.0)
		var y := horizon - tall * (0.5 + 1.6 * fposmod(i * 0.754877, 1.0))
		var a := clampf((horizon - tall * lerpf(0.55, 0.1, night) - y) / (tall * 0.6), 0.0, 1.0) * (1.0 if night <= 0.0 else clampf(night * 2.0, 0.0, 1.0)) * (0.55 + 0.45 * sin(t * (1.0 + u * 2.0) + i))
		if a > 0.03: c.draw_rect(Rect2((Vector2(view.position.x + u * view.size.x, y) / p).floor() * p, Vector2(p, p)), Color(1.0, 0.95, 0.95, a * 0.8))
