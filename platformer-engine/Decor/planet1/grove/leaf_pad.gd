class_name LeafPad extends AnimatableBody2D
## A leaf as big as a table. A gust from its side lays it flat, to stand on; the other wind stands it on edge. With `travel` it is
## a seed's parachute instead: always there, drifting that way with a wind to the right and back with one to the left.

enum Side {RIGHT, LEFT, BOTH}
@export var side := Side.RIGHT
@export var wide := 170.0
@export var travel := Vector2.ZERO
@export var pace := 170.0
@export var stem := 1100.0              ## how far down it grows from

var flat := 1.0
var gone := 0.0                  # how far along its travel (px)
var home := Vector2.ZERO
var shiver := 0.0
var clock := 0.0
var shape: CollisionShape2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	home = position
	shape = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(wide - 14.0, 14)
	shape.shape = s
	shape.position = Vector2(0, 7)
	shape.one_way_collision = true
	add_child(shape)

func holds(wind: float) -> bool: return side == Side.BOTH or travel != Vector2.ZERO or (wind > 0.0) == (side == Side.RIGHT)

func blow(wind: float, delta: float, warn: bool) -> void:
	clock += delta
	shiver = move_toward(shiver, 1.0 if warn and holds(wind) and not holds(-wind) else 0.0, delta * 5.0)
	flat = move_toward(flat, 1.0 if holds(wind) else 0.0, delta * 5.0)
	shape.disabled = flat < 0.5
	if travel != Vector2.ZERO:
		gone = clampf(gone + wind * pace * delta, 0.0, travel.length())
		position = home + travel.normalized() * gone
	queue_redraw()

func _draw() -> void:
	if travel != Vector2.ZERO:                                  # a tuft of white threads, a seed under it, and a mat of threads to stand on
		for k in 15:
			var a := -PI * (0.08 + 0.84 * k / 14.0)
			for q in range(3, 11): draw_rect(Rect2((Vector2(0, 40) + Vector2(cos(a) * 1.25, sin(a) * 0.46) * q * 7.0 + Vector2(sin(clock * 2.0 + k) * q * 0.2, 0)).snapped(Vector2(2, 2)), Vector2(4, 4) if q == 10 else Vector2(2, 2)), Color(0.96, 1.0, 0.96, 0.95 if q > 7 else 0.6))
		for i in int(wide / 6.0): draw_rect(Rect2(-wide / 2.0 + i * 6.0, 0 + (i % 3) * 2, 6, 6), Color(0.94, 1.0, 0.95) if i % 2 else Color(0.76, 0.9, 0.86))
		draw_rect(Rect2(-6, 40, 12, 26), Color8(120, 72, 42))
		draw_rect(Rect2(-6, 40, 4, 26), Color8(196, 134, 78))
		return
	var gold := side != Side.LEFT
	var pal := [Color8(96, 84, 26), Color8(178, 150, 44), Color8(232, 206, 88), Color8(255, 246, 170)] if gold else [Color8(48, 74, 84), Color8(106, 142, 148), Color8(172, 206, 204), Color8(236, 252, 248)]
	var tilt := (1.0 - flat) * 1.35 * (1.0 if gold else -1.0) + shiver * 0.1 * sin(clock * 40.0) + 0.02 * sin(clock * 2.0 + position.x)
	draw_set_transform(Vector2(0, 8), tilt, Vector2.ONE)
	var n := int(wide / 6.0)
	for i in n:
		var u := (i + 0.5) / n * 2.0 - 1.0
		var h := snappedf(22.0 * pow(1.0 - u * u, 0.6) * (1.0 + 0.1 * (i % 2)), 2.0)
		var x := -wide / 2.0 + i * 6.0
		var y := -8.0 + 7.0 * u * u
		draw_rect(Rect2(x, y - 2, 6, h + 4), pal[0])
		draw_rect(Rect2(x, y, 6, h), pal[1])
		draw_rect(Rect2(x, y, 6, h * 0.5), pal[2])
		draw_rect(Rect2(x, y, 6, 2), pal[3])
		if i % 4 == 1: draw_rect(Rect2(x + 2, y + 2, 2, h - 2), pal[1])
	draw_rect(Rect2(-wide / 2.0 - 16, -1, 24, 4), pal[0])
	draw_set_transform(Vector2.ZERO)
	stalk(self, 18.0, stem, clock + position.x)

## A stem from y0 down to y1, thicker the lower, leaning a little in the wind.
static func stalk(on: CanvasItem, y0: float, y1: float, t: float) -> void:
	var y := y0
	while y < y1:
		var x := snappedf((4.0 * sin(y * 0.012 + t * 0.4) + 3.0 * GroveView.breeze) * clampf(1.0 - y / y1, 0.0, 1.0) * 2.0, 2.0)
		var w := 4.0 + 2.0 * floorf(3.0 * y / maxf(y1, 1.0))
		on.draw_rect(Rect2(x - w / 2.0 - 2, y, w + 4, 16), Color8(0, 66, 44))
		on.draw_rect(Rect2(x - w / 2.0, y, w, 16), Color8(40, 148, 110))
		on.draw_rect(Rect2(x - w / 2.0, y, 2, 16), Color8(74, 190, 144))
		if int(y / 16.0) % 9 == 5: on.draw_rect(Rect2(x + w / 2.0, y, 12, 6), Color8(25, 152, 124))
		y += 16.0
