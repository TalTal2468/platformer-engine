extends Node2D
## Hover-car traffic: little streaks of light crossing the Terra skyline.

@export var count := 16
@export var area := Rect2(-300, -560, 3800, 420)
@export var speed_min := 70.0
@export var speed_max := 190.0

const CAR := preload("res://Assets/earth/car.png")

var cars: Array = []


func _ready() -> void:
	z_index = -6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var colors := [Color(0.6, 0.95, 1.0), Color(1.0, 0.78, 0.5), Color(1.0, 0.58, 0.78)]
	for i in count:
		cars.append({
			"x": rng.randf_range(area.position.x, area.end.x),
			"y": rng.randf_range(area.position.y, area.end.y),
			"v": rng.randf_range(speed_min, speed_max) * (1.0 if rng.randf() < 0.5 else -1.0),
			"c": colors[rng.randi() % colors.size()],
			"len": rng.randf_range(8.0, 22.0),
		})


func _process(delta: float) -> void:
	for car in cars:
		car["x"] += car["v"] * delta
		if car["x"] > area.end.x + 60.0:
			car["x"] = area.position.x - 60.0
		elif car["x"] < area.position.x - 60.0:
			car["x"] = area.end.x + 60.0
	queue_redraw()


func _draw() -> void:
	for car in cars:
		var c: Color = car["c"]
		var dir := signf(car["v"])
		var x: float = car["x"]
		var y: float = car["y"]
		draw_set_transform(Vector2(x, y), 0.0, Vector2(dir, 1.0))
		draw_rect(Rect2(-56, 2, 28, 2), Color(c.r, c.g, c.b, 0.35))
		draw_texture(CAR, Vector2(-30, -12))
	draw_set_transform(Vector2.ZERO)
