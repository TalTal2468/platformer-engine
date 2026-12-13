class_name NightSky extends Node2D
## Stars and the moon, over the sky gradient (put it on the sky's layer, after the gradient). They come out as
## the TimeOfDay turns to night, and a few stars show at dawn and dusk.

const MOON := Color(0.93, 0.95, 0.88)
const MOON_DARK := Color(0.78, 0.8, 0.74)

var stars: Array[Vector3] = []     # x, y (0..1 of the screen), brightness
var clock := 0.0

func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 150:
		stars.append(Vector3(r.randf(), pow(r.randf(), 1.4) * 0.72, r.randf_range(0.35, 1.0)))

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var t := get_tree().get_first_node_in_group("time_of_day") as TimeOfDay
	if t == null: return
	var night := t.amount(TimeOfDay.NIGHT)
	var a := maxf(night, (t.amount(TimeOfDay.DAWN) + t.amount(TimeOfDay.DUSK)) * 0.25)
	if a <= 0.01: return
	var size := get_viewport_rect().size
	var px := maxf(2.0, roundf(size.y / 360.0))          # one art pixel on screen
	for s in stars:
		var tw := 0.6 + 0.4 * sin(clock * (1.5 + s.z * 2.0) + s.x * 40.0)
		var c := Color(0.95, 0.97, 1.0, a * s.z * tw)
		var p := Vector2(roundf(s.x * size.x / px) * px, roundf(s.y * size.y / px) * px)
		draw_rect(Rect2(p, Vector2(px, px)), c)
		if s.z > 0.92:                                    # the brightest have a little cross
			draw_rect(Rect2(p + Vector2(-px, 0), Vector2(px * 3, px)), Color(c, c.a * 0.45))
			draw_rect(Rect2(p + Vector2(0, -px), Vector2(px, px * 3)), Color(c, c.a * 0.45))
	# the moon: a pixel disc with darker seas, rising as night comes
	if night <= 0.01: return
	var centre := Vector2(size.x * 0.78, size.y * (0.3 - 0.14 * night))
	var rad := 11
	for y in range(-rad, rad + 1):
		for x in range(-rad, rad + 1):
			var d := Vector2(x, y).length()
			if d > rad + 0.3: continue
			var c := MOON
			if (x - 3) * (x - 3) + (y + 2) * (y + 2) < 10 or (x + 4) * (x + 4) + (y - 4) * (y - 4) < 6 or (x + 1) * (x + 1) + (y + 6) * (y + 6) < 3: c = MOON_DARK
			if d > rad - 1.2: c = MOON_DARK
			draw_rect(Rect2(centre + Vector2(x, y) * px, Vector2(px, px)), Color(c, night))
	for i in 3:                                           # its glow
		draw_circle(centre, (rad + 6 + i * 7) * px, Color(MOON, 0.05 * night))
