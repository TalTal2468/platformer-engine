@tool
class_name HarbourIce extends StaticBody2D
## The harbour in winter: ice floes, close together, on water that never lies still. This node is the left end of the top of
## the ice. It is solid all along (the gaps are too narrow to fall in); the floes only look as if they rode the waves, and
## they do it more when a ship goes by (HarbourTraffic.swell).

@export var length := 2000.0
@export var deep := 1200.0
const WATER := [Color8(74, 134, 170), Color8(58, 112, 152), Color8(44, 90, 132), Color8(34, 72, 114), Color8(26, 56, 96), Color8(20, 42, 78), Color8(14, 30, 64)]
var clock := 0.0
var floes := []                    # [x, how wide, a number of its own]
var traffic: HarbourTraffic

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -4
	var x := -20.0
	while x < length:
		var i := floes.size()
		var w := roundf((84.0 + 170.0 * dice(i, 1.0)) / 4.0) * 4.0
		floes.append([x, w, i])
		x += w + 8.0 + roundf(7.0 * dice(i, 2.0)) * 2.0
	if Engine.is_editor_hint(): return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length, 200)
	shape.shape = rect
	shape.position = Vector2(length / 2.0, 100)
	add_child(shape)

static func dice(a: float, b := 0.0) -> float: return SideRoom.dice(a, b)

func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	clock += delta
	if traffic == null: traffic = get_tree().get_first_node_in_group("harbour_traffic") as HarbourTraffic
	queue_redraw()

func swell(x: float) -> float: return traffic.swell(global_position.x + x) if traffic else 0.0
## How high the water stands at x: short waves over long ones.
func wave(x: float, r := 0.0) -> float:
	return sin(x * 0.021 + clock * 1.5 + r * 1.9) * 3.6 + sin(x * 0.053 - clock * 2.6 + r) * 2.8 + sin(x * 0.0083 + clock * 0.8) * 2.0

func _draw() -> void:
	var from := 0.0
	var to := length
	if not Engine.is_editor_hint():                                # only what is seen
		var inv := get_global_transform_with_canvas().affine_inverse()
		var a := (inv * Vector2.ZERO).x
		var b := (inv * get_viewport_rect().size).x
		from = maxf(floorf(a / 16.0) * 16.0 - 16.0, 0.0)
		to = minf(b + 16.0, length)
	if to <= from: return
	var y := 6.0
	for i in WATER.size():
		var h := 14.0 + i * 12.0
		draw_rect(Rect2(from, y, to - from, h if i < WATER.size() - 1 else deep - y), WATER[i])
		y += h
	for r in 8:                                                    # rows of waves, wider apart and slower the deeper
		var base := 16.0 + r * 13.0 + r * r * 1.5
		var x := from
		while x < to:
			var push := 1.0 + 2.2 * swell(x)
			var up := roundf(wave(x * (1.0 - r * 0.06), r) * push * (1.0 - r * 0.07) / 2.0) * 2.0
			var lit := sin(x * 0.037 + clock * (1.1 - r * 0.07) + r * 2.4)
			draw_rect(Rect2(x, base + up + 4.0, 16, 6), Color(0.05, 0.14, 0.3, 0.2 - r * 0.015))
			if lit > -0.2: draw_rect(Rect2(x, base + up, 16, 2 if lit < 0.55 else 4), Color(0.72, 0.92, 1.0, (0.16 + 0.44 * maxf(lit, 0.0)) * (1.0 - r * 0.1)))
			if lit > 0.93 and r < 6: draw_rect(Rect2(x + 4.0, base + up - 2.0, 8, 2), Color(0.95, 1.0, 1.0, 0.8 - r * 0.1))      # a crest breaks
			x += 16.0
	for i in range(int(from / 46.0), int(to / 46.0) + 1):          # light, broken up on the way down
		var on := sin(clock * (1.3 + dice(i, 4.0)) + i * 2.1)
		if on < 0.25: continue
		var at := Vector2(i * 46.0 + dice(i, 5.0) * 30.0 + sin(clock * 0.7 + i) * 8.0, 30.0 + dice(i, 6.0) * 90.0)
		draw_rect(Rect2((at / 2.0).floor() * 2.0, Vector2(6 + 2 * int(dice(i, 7.0) * 5.0), 2)), Color(0.85, 0.98, 1.0, 0.5 * on))
	for q: Array in floes: if q[0] + q[1] > from - 40.0 and q[0] < to: floe(q)
	for i in range(1, floes.size()):                               # the water slaps up between them
		var q: Array = floes[i]
		if q[0] < from - 40.0 or q[0] > to: continue
		var s := swell(q[0])
		var up := maxf(sin(clock * 1.9 + i * 2.7), 0.0) * (3.0 + 9.0 * s)
		if up > 1.4:
			draw_rect(Rect2(q[0] - 8.0, 4.0 - roundf(up / 2.0) * 2.0, 6, 4), Color(0.93, 0.99, 1.0, 0.85))
			if up > 5.0: draw_rect(Rect2(q[0] - 10.0 + 6.0 * dice(i, int(clock)), -4.0 - roundf(up / 2.0) * 2.0, 2, 2), Color(0.93, 0.99, 1.0, 0.8))

func floe(q: Array) -> void:
	var i: int = q[2]
	var w: float = q[1]
	var ride := 1.0 + 2.0 * swell(q[0] + w / 2.0)
	var tip := sin(clock * 1.1 + i * 1.7) * ride                    # it leans a little, one end up, one end down
	var y := roundf(sin(clock * 0.9 + i * 2.3) * 0.7 * ride) * 2.0 + 2.0
	var pieces := maxi(int(w / 42.0), 2)
	var one := w / pieces
	for k in pieces:
		var up := y + roundf(tip * ((k + 0.5) / pieces - 0.5) * 1.3) * 2.0
		var x: float = roundf((q[0] + k * one) / 2.0) * 2.0
		var wide := roundf((q[0] + (k + 1) * one) / 2.0) * 2.0 - x
		var l := 4.0 if k == 0 else 0.0                              # its corners are worn off
		var r := 4.0 if k == pieces - 1 else 0.0
		draw_rect(Rect2(x + l * 2.0, up + 18, wide - l * 2.0 - r * 2.0, 10), Color(0.34, 0.62, 0.76, 0.75))
		draw_rect(Rect2(x + l * 4.0, up + 28, wide - l * 4.0 - r * 4.0, 6), Color(0.24, 0.48, 0.66, 0.55))
		draw_rect(Rect2(x, up + 4, wide, 12), Color8(148, 188, 220))
		draw_rect(Rect2(x + l, up + 16, wide - l - r, 2), Color8(214, 240, 250))
		draw_rect(Rect2(x + l, up, wide - l - r, 4), Color8(226, 240, 252))
		draw_rect(Rect2(x, up + 4, wide, 2), Color8(190, 216, 240))
		if dice(i, k + 9.0) > 0.45:                                  # a crack in it
			var c := x + roundf(dice(i, k + 12.0) * (wide - 14.0) / 2.0) * 2.0 + 4.0
			for n in 4: draw_rect(Rect2(c + 2.0 * (n % 2) * (1.0 if i % 2 == 0 else -1.0), up + 5 + n * 3, 2, 3), Color8(98, 142, 184))
	if i % 3 == 0:                                                  # snow blown together on it
		var s := roundf(minf(w - 30.0, 56.0 + 40.0 * dice(i, 3.0)) / 2.0) * 2.0
		for k in 3: draw_rect(Rect2(q[0] + 14.0 + k * 8.0, y - 2.0 - k * 2.0, maxf(s - k * 18.0, 6.0), 4), Color8(214, 230, 248) if k else Color8(170, 196, 230))
