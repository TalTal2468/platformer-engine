class_name RetraniaSky extends Node2D
## The sky over Retrania, behind everything: by night a few stars that get through the glow, the moon, thin cloud lit
## from below, and searchlights swinging over the city; by day the sun and fair clouds. On the sky's own CanvasLayer.

var clock := 0.0
var stars: Array[Vector3] = []
var wisps: Array[Vector3] = []
var bands: ColorRect

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_to_group("city_sky_self")
	bands = CityDay.sky_rect(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 90: stars.append(Vector3(rng.randf(), pow(rng.randf(), 1.5) * 0.5, rng.randf()))
	for i in 16: wisps.append(Vector3(rng.randf(), rng.randf_range(0.05, 0.55), rng.randf_range(0.5, 1.6)))

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var size := get_viewport_rect().size
	var view := Rect2(Vector2.ZERO, size)
	var night := CityDay.stars()
	CityDay.fit(bands, view, 0.0, size.y * 0.92)
	CityDay.draw_sun(self, view, size.y * 0.9, 4.0, 10.0)
	CityDay.draw_clouds(self, view, size.y * 0.5, 2.0, 0.0)
	if night > 0.03: for s in stars: draw_rect(Rect2((Vector2(s.x, s.y) * size / 2.0).floor() * 2.0, Vector2(2, 2)), Color(0.85, 0.9, 1.0, (1.0 - s.y * 1.9) * night * (0.45 + 0.3 * sin(clock * (1.0 + s.z * 2.0) + s.x * 40.0))))
	var moon := (CityDay.moon_at(view, size.y * 0.85) / 4.0).floor() * 4.0
	for i in 5: Pix.disc(self, moon, 96.0 - i * 11.0, Color(0.85, 0.6, 0.95, 0.03), 4.0)
	Pix.disc(self, moon, 38.0, Color(0.98, 0.92, 0.9), 4.0)
	for q: Vector3 in [Vector3(-12, -8, 9), Vector3(10, 10, 12), Vector3(14, -16, 6), Vector3(-16, 16, 6)]: Pix.disc(self, moon + Vector2(q.x, q.y), q.z, Color(0.86, 0.76, 0.84), 4.0)
	for i in 4:                                              # searchlights, from down in the city
		var foot := Vector2(size.x * (0.12 + 0.26 * i), size.y * 0.95)
		var way := Vector2.from_angle(-PI / 2.0 + 0.5 * sin(clock * (0.16 + 0.05 * i) + i * 2.1))
		var side := way.orthogonal()
		for k in 3: draw_colored_polygon(PackedVector2Array([foot - side * 3.0, foot + side * 3.0, foot + way * size.y * 1.2 + side * (22.0 + k * 20.0), foot + way * size.y * 1.2 - side * (22.0 + k * 20.0)]), Color(0.75, 0.7, 1.0, 0.022 * CityDay.mixed([0.0, 0.7, 1.0, 0.3])))
	for w in wisps:
		var x := fposmod(w.x * size.x * 1.4 + clock * 5.0 * w.z, size.x * 1.4) - size.x * 0.2
		for j in 4:
			var l := (90.0 - absf(j - 1.5) * 34.0) * w.z
			draw_rect(Rect2((Vector2(x - l + j * 9.0, w.y * size.y + j * 4.0) / 4.0).floor() * 4.0, Vector2(l * 2.0, 4)), Color(CityDay.tint(Color(1, 1, 1), Color(0.95, 0.5, 0.55), Color(0.72, 0.36, 0.66), Color(0.98, 0.7, 0.7)), 0.1 + 0.14 * w.y))
