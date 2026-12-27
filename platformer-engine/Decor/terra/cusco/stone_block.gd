@tool
class_name StoneBlock extends StaticBody2D
## A piece of Alto Cusco's stone: this node is its top left corner. Blocks that touch grow together: only the sides that
## are left open get an edge, and the open tops get grass.

const WALL := preload("res://Assets/earth/cusco/stone.png")
const CLIFF := preload("res://Assets/earth/cusco/cliff.png")
const TURF := preload("res://Assets/earth/cusco/turf.png")

@export var size := Vector2(300, 300):
	set(v): size = v; queue_redraw()
@export var rock := false:                # the mountain itself, not fitted stone
	set(v): rock = v; queue_redraw()
@export var back := false:                # only behind: dark, and nothing to stand on
	set(v): back = v; queue_redraw()
@export var carved := false              # gold along the top, lit niches down the front
@export var cover := false                # in front of a hidden place: opens once the cadet is in there
@export var found := ""                   # what to say then

var player: Player
var told := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_to_group("stone_block")
	set_process(cover and not Engine.is_editor_hint())
	z_index = 5 if cover else (-8 if back else -3)
	if back or cover or Engine.is_editor_hint(): return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size / 2.0
	add_child(shape)

func area() -> Rect2: return Rect2(global_position, size)

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var inside := area().grow(-6.0).has_point(player.global_position + Vector2(0, -25))
	modulate.a = move_toward(modulate.a, 0.0 if inside else 1.0, delta * 3.5)
	if inside and not told and found != "":
		told = true
		Field.notice.emit(found)

## What is left of a side (from..to along it) once the blocks beyond it are taken off.
func open(from: float, to: float, across: bool, line: float) -> Array[Vector2]:
	var left: Array[Vector2] = [Vector2(from, to)]
	for b in get_tree().get_nodes_in_group("stone_block"):
		if b == self or b.back != back or b.get_parent() != get_parent(): continue
		var r := (b as StoneBlock).area()
		var lo := r.position.y if across else r.position.x
		var hi := r.end.y if across else r.end.x
		var near := r.position.x if across else r.position.y
		var far := r.end.x if across else r.end.y
		if line < near or line > far: continue
		var next: Array[Vector2] = []
		for s in left:
			if hi <= s.x or lo >= s.y:
				next.append(s)
				continue
			if lo > s.x: next.append(Vector2(s.x, lo))
			if hi < s.y: next.append(Vector2(hi, s.y))
		left = next
	return left

func _draw() -> void:
	var tex: Texture2D = CLIFF if rock else WALL
	var o := global_position
	var tone := Color(0.42, 0.4, 0.52) if back else Color.WHITE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size / 2.0), Rect2(o / 2.0, size / 2.0), tone)
	draw_set_transform(Vector2.ZERO)
	if back:
		for s in open(o.x, o.x + size.x, false, o.y - 1.0): for i in 5: draw_rect(Rect2(s.x - o.x, 0, s.y - s.x, 40 - i * 8), Color(0.05, 0.03, 0.1, 0.13))
		return
	if carved: carve()
	elif rock: glyphs(o)
	var e := o + size
	var ink := Color8(52, 40, 58)
	for s in open(o.y, e.y, true, o.x - 1.0): side(s.x - o.y, s.y - s.x, 0.0, 1.0, Color(1.0, 0.95, 0.82, 0.3), ink)
	for s in open(o.y, e.y, true, e.x + 1.0): side(s.x - o.y, s.y - s.x, size.x, -1.0, Color(0.1, 0.06, 0.18, 0.32), ink)
	for s in open(o.x, e.x, false, e.y + 1.0):
		for i in 4: draw_rect(Rect2(s.x - o.x, size.y - 10.0 * (i + 1), s.y - s.x, 10.0 * (i + 1)), Color(0.1, 0.06, 0.18, 0.12))
		draw_rect(Rect2(s.x - o.x, size.y - 4, s.y - s.x, 4), ink)
		for i in int((s.y - s.x) / 46.0):                       # roots and creepers hanging from it
			var h := 8.0 + 10.0 * floorf(3.0 * fposmod((s.x + i * 46.0) * 0.0137, 1.0))
			var x := s.x - o.x + 8.0 + i * 46.0 + 2.0 * floorf(9.0 * fposmod((s.x + i) * 0.377, 1.0))
			draw_rect(Rect2(x, size.y, 2, h), Color8(76, 122, 72))
			draw_rect(Rect2(x - 2, size.y + h * 0.4, 2, 4), Color8(126, 164, 84))
			draw_rect(Rect2(x + 2, size.y + h * 0.7, 2, 4), Color8(44, 78, 62))
	for s in open(o.x, e.x, false, o.y - 1.0):
		var from := s.x - o.x
		var w := s.y - s.x
		if not rock:                                              # the capstones
			draw_rect(Rect2(from, 0, w, 12), Color8(122, 112, 146))
			draw_rect(Rect2(from, 0, w, 2), Color8(168, 156, 184))
			draw_rect(Rect2(from, 10, w, 4), Color8(44, 38, 62))
			for x in range(int(ceilf(s.x / 44.0)) * 44, int(s.y), 44): draw_rect(Rect2(x - o.x, 0, 2, 12), Color8(70, 62, 88))
			for x in range(int(ceilf(s.x / 88.0)) * 88 + 14, int(s.y) - 20, 88):              # lamps let into them
				draw_rect(Rect2(x - o.x - 6, 14, 28, 12), Color(1.0, 0.8, 0.4, 0.1))
				draw_rect(Rect2(x - o.x, 14, 16, 4), Color8(255, 212, 108))
				draw_rect(Rect2(x - o.x, 14, 16, 2), Color8(255, 246, 196))
		draw_set_transform(Vector2(from, -12), 0.0, Vector2(2, 2))
		draw_texture_rect_region(TURF, Rect2(0, 0, w / 2.0, 14), Rect2(s.x / 2.0, 0, w / 2.0, 14))
		draw_set_transform(Vector2.ZERO)

## Lines in the mountain that were there before the city: stepped crosses, faintly alight, with channels between them.
func glyphs(o: Vector2) -> void:
	if minf(size.x, size.y) < 170.0: return
	var step := Vector2(460, 400)
	var dim := Color(0.28, 0.72, 0.76, 0.32)
	var lit := Color(0.55, 0.98, 0.94, 0.7)
	for j in range(floori(o.y / step.y), ceili((o.y + size.y) / step.y)):
		for i in range(floori(o.x / step.x), ceili((o.x + minf(size.x, 2400.0)) / step.x)):
			var n := absi(i * 7 + j * 13)
			if n % 5 in [1, 3]: continue
			var c := Vector2(i * step.x + 150.0 + (n % 4) * 40.0, j * step.y + 170.0 + (n % 3) * 40.0) - o
			if not Rect2(Vector2.ZERO, size).grow(-84.0).has_point(c): continue
			for q: Array in [[60, 20], [40, 40], [20, 60]]:                      # a chakana: three bars across three
				for s: float in [-1.0, 1.0]:
					draw_rect(Rect2(c.x + s * float(q[0]) - 2, c.y - float(q[1]), 4, float(q[1]) * 2.0), dim)
					draw_rect(Rect2(c.x - float(q[1]), c.y + s * float(q[0]) - 2, float(q[1]) * 2.0, 4), dim)
			for s: float in [-1.0, 1.0]:
				draw_rect(Rect2(c.x + s * 12 - 2, c.y - 12, 4, 24), lit)
				draw_rect(Rect2(c.x - 12, c.y + s * 12 - 2, 24, 4), lit)
			draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), lit)
			for k in 3: draw_rect(Rect2(c - Vector2(24, 24) - Vector2(14, 14) * k, Vector2(48, 48) + Vector2(28, 28) * k), Color(0.3, 0.9, 0.9, 0.03))
			var out := minf(size.x - 40.0 - c.x, 180.0)                             # a channel going off to the side
			if out > 90.0:
				draw_rect(Rect2(c.x + 62, c.y - 2, out - 62.0, 4), dim)
				draw_rect(Rect2(c.x + out - 4, c.y - 2, 4, 44), dim)
				draw_rect(Rect2(c.x + out - 8, c.y + 42, 12, 8), lit)

## The old masons' work: a gold stepped band, and niches that narrow upwards, lit from inside.
func carve() -> void:
	draw_rect(Rect2(4, 26, size.x - 8, 34), Color8(96, 60, 52))
	for x in range(8, int(size.x) - 20, 24):
		for k in 3: draw_rect(Rect2(x + k * 4, 52 - k * 8, 20 - k * 8, 8), [Color8(150, 92, 40), Color8(220, 156, 58), Color8(255, 212, 108)][k])
	for y: float in [22.0, 60.0]: draw_rect(Rect2(4, y, size.x - 8, 4), Color8(220, 156, 58))
	var n := maxi(int(size.x / 130.0), 1)
	for j in int((size.y - 120.0) / 170.0):
		for i in n:
			var x := roundf(size.x * (i + 0.5) / n / 2.0) * 2.0
			var y := 110.0 + j * 170.0
			for k in 10: draw_rect(Rect2(x - 20 - k, y + k * 8, 40 + k * 2, 8), Color8(222, 210, 192))
			for k in 8: draw_rect(Rect2(x - 13 - k, y + 8 + k * 8, 26 + k * 2, 8), Color8(48, 150, 160).lerp(Color8(170, 246, 236), k / 7.0) if (i + j) % 3 else Color8(58, 44, 66))
			draw_rect(Rect2(x - 32, y + 80, 64, 6), Color8(134, 124, 130))

## A rough side: chips of light or shade, and a dark line down it.
func side(from: float, long: float, x: float, dir: float, tint: Color, ink: Color) -> void:
	var y := from
	while y < from + long:
		var h := minf(8.0, from + long - y)
		var w := 6.0 + 2.0 * floorf(7.0 * fposmod((y + global_position.y + global_position.x) * 0.0731, 1.0))
		draw_rect(Rect2(x if dir > 0.0 else x - w, y, w, h), tint)
		y += 8.0
	draw_rect(Rect2(x if dir > 0.0 else x - 4.0, from, 4, long), ink)
