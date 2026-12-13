class_name DistantSlides extends Node2D
## Far-off avalanches: now and then a plume of snow breaks loose on the mountains behind and pours down their faces.

@export var span := Vector2(800, 380)      # where on the layer (its art) slides can start
var slides: Array[Vector4] = []            # x, y, age, length
var timer := 2.0
## Summit plumes: snow streaming off the highest tops in the jet stream (layer positions).
@export var plumes: Array[Vector2] = []
@export var slides_on := true
var clock := 0.0

func _process(delta: float) -> void:
	clock += delta
	timer -= delta
	if timer <= 0.0 and slides_on:
		timer = randf_range(5.0, 11.0)
		slides.append(Vector4(randf_range(0, span.x), randf_range(span.y * 0.15, span.y * 0.4), 0.0, randf_range(4.0, 7.0)))
	for i in range(slides.size() - 1, -1, -1):
		slides[i].z += delta
		if slides[i].z > slides[i].w: slides.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for s in slides:
		var u := s.z / s.w
		var a := clampf(u * 5.0, 0.0, 1.0) * clampf((1.0 - u) * 3.0, 0.0, 1.0)
		for k in 8:
			var f := float(k) / 7.0
			var d := u * 160.0 * (1.0 - f * 0.6)
			var at := Vector2(s.x - d * 0.55, s.y + d)
			Pix.disc(self, at.round(), 6.0 + 14.0 * u * (1.0 - f * 0.5), Color(0.94, 0.96, 1.0, 0.55 * a * (1.0 - f * 0.5)))
	for p in plumes:
		for k in 14:
			var d := fposmod(clock * 46.0 + k * 26.0, 360.0)
			var a := 0.5 * (1.0 - d / 360.0)
			var at := p + Vector2(-d, d * 0.12 + sin(clock * 1.3 + k) * 6.0 * d / 360.0)
			Pix.disc(self, at, 6.0 + d * 0.06, Color(0.95, 0.97, 1.0, a))
