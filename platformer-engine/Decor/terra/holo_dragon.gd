class_name HoloDragon extends Node2D
## A dragon made of light, a hundred metres long, winding for ever round the towers of Retrania: the city's own sign.
## It swims a long figure round this node, behind the near towers' edge and out in front again.

@export var wide := 760.0
@export var high := 210.0
@export var speed := 0.16
@export var color := Color(1.0, 0.72, 0.3)
@export var color_2 := Color(1.0, 0.24, 0.4)

var clock := 0.0
var step := 0.0

func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m

func _process(delta: float) -> void:
	clock += delta
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		queue_redraw()

func at(s: float) -> Vector2:
	var a := clock * speed * TAU - s
	return Vector2(cos(a) * wide, sin(a * 2.0) * high + sin(a * 7.0) * 26.0)

func dot(p: Vector2, r: float, c: Color) -> void:
	draw_rect(Rect2(((p - Vector2(r, r)) / 4.0).floor() * 4.0, Vector2(r, r) * 2.0), c)

func _draw() -> void:
	var n := 92
	for i in range(n, -1, -1):                               # body: scales in rows of light, thinner to the tail
		var u := float(i) / n
		var p := at(u * 2.3)
		var q := at(u * 2.3 + 0.02)
		var way := (p - q).normalized()
		var side := way.orthogonal()
		var r := 30.0 * (1.0 - pow(u, 1.6)) * (0.8 + 0.2 * sin(u * 30.0)) + 3.0
		var c := color.lerp(color_2, 0.5 + 0.5 * sin(u * 14.0 - clock * 4.0))
		var flick := 0.75 + 0.25 * sin(clock * 9.0 + i * 1.3)
		for k in range(-2, 3): dot(p + side * k * r * 0.45, 4.0, Color(c, (0.5 if absi(k) == 2 else 0.24) * flick))
		if i % 3 == 0: for k in 3: dot(p - side * signf(side.y + 0.001) * (r + 6.0 + k * 6.0) - way * k * 6.0, 3.0, Color(color_2, 0.5 - k * 0.12))        # the fin down its back
		if i in [18, 19, 46, 47]: for k in 5: dot(p + side * signf(side.y + 0.001) * (r + k * 9.0) + way * sin(clock * 3.0 + i) * k * 5.0, 4.0, Color(color, 0.5))   # legs
	var h := at(0.0)
	var f := (h - at(0.03)).normalized()
	var s := f.orthogonal() * (1.0 if f.orthogonal().y < 0.0 else -1.0)      # up
	for k in 9:                                              # the head: a long jaw, open, a mane, horns, whiskers
		dot(h + f * k * 8.0 + s * (18.0 - k * 1.3), 8.0 - k * 0.45, Color(color, 0.55))
		if k > 1: dot(h + f * k * 7.0 - s * (10.0 + k * (1.0 + sin(clock * 2.0))), 5.0, Color(color, 0.5))
		dot(h - f * k * 9.0 + s * (24.0 + k * 5.0), 3.5, Color(color_2, 0.6 - k * 0.05))
		dot(h - f * k * 8.0 + s * (6.0 + sin(clock * 5.0 + k) * 5.0) , 5.0, Color(color_2, 0.4 - k * 0.035))
	for k in 16: dot(h + f * (62.0 + k * 3.0) + s * (6.0 + sin(clock * 3.0 - k * 0.5) * k * 1.6) - f * k * 7.0, 2.5, Color(color, 0.6 - k * 0.03))
	dot(h + f * 26.0 + s * 26.0, 5.0, Color(1, 1, 1, 0.95))
	var pearl := at(-0.24)                                   # what it is always after
	for k in 4: draw_circle(pearl, 34.0 - k * 7.0, Color(0.6, 0.95, 1.0, 0.1 + k * 0.06))
	dot(pearl, 10.0, Color(0.9, 1.0, 1.0, 0.9))
