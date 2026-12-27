class_name DroneView extends CanvasLayer
## What the drone sees, laid over the world: the marks of a sweep or a scan, the arrow to what it has found, Iris's
## card on whatever is nearest, and Ojos's hints. On its own layer, so the dark of a cave or the deep doesn't swallow it.

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
var drone: PetDrone
var paper: Node2D
var marks: Array = []             # [node, where on it, kind, name, tip], as in FieldGuide
var marks_left := 0.0
var ring := 9.0                   # the pulse going out, seconds since it began
var ring_at := Vector2.ZERO
var ring_reach := 0.0
var clock := 0.0
var card_left := false            # Ojos's card is on the left just now, out of the way of what he points at

func _ready() -> void:
	layer = 6
	paper = Node2D.new()
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.draw.connect(paint)
	add_child(paper)

func show_marks(list: Array, seconds: float, at: Vector2, reach: float) -> void:
	marks = list
	marks_left = seconds
	ring = 0.0
	ring_at = at
	ring_reach = reach

func _process(delta: float) -> void:
	clock += delta
	ring += delta
	marks_left -= delta
	visible = drone != null and is_instance_valid(drone) and drone.visible and not Letterbox.busy(self)
	if visible: paper.queue_redraw()

func word(at: Vector2, s: String, fs: int, c: Color) -> void:
	paper.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0.05, 0.75 * c.a))
	paper.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func arrow(at: Vector2, dir: Vector2, c: Color) -> void:
	for big: float in [3.0, 2.0]:
		for side: float in [-1.0, 1.0]:
			for i in 6: paper.draw_rect(Rect2((at - dir * i * 2.0 + dir.orthogonal() * side * i * 1.7).round() - Vector2(big, big), Vector2(big, big) * 2.0), c if big == 2.0 else Color(0.05, 0.09, 0.16, c.a))

func paint() -> void:
	var view := paper.get_viewport_rect().size
	var world := paper.get_viewport().get_canvas_transform()
	var zoom := world.get_scale().x
	if ring < 0.9:                                            # the pulse
		var r := ring_reach * zoom * ring / 0.9
		var c := world * ring_at
		var tint: Color = Field.CARD[drone.model].color if Field.CARD.has(drone.model) else PixelUI.TEAL
		var n := 90
		for i in n:
			var p := c + Vector2.from_angle(i * TAU / n) * r
			if p.x > -8.0 and p.y > -8.0 and p.x < view.x + 8.0 and p.y < view.y + 8.0: paper.draw_rect(Rect2((p / 4.0).floor() * 4.0, Vector2(8, 8)), Color(tint, 0.8 * (1.0 - ring / 0.9)))
	if marks_left > 0.0:
		var a := minf(marks_left, 1.0)
		var named := {}                                        # name -> where it is written already: a row of ore says it once
		var inside := Rect2(Vector2(26, 60), view - Vector2(52, 120))
		for e: Array in marks:
			if not FieldGuide.current(e): continue
			var at := world * FieldGuide.where(e)
			var c := Color(FieldGuide.TINT[e[2]], a)
			if inside.has_point(at):                           # brackets round it, and its name
				var s := 15.0 + 2.0 * sin(clock * 5.0)
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					var k := (at + q * s).round()
					paper.draw_rect(Rect2(k.x - (8.0 if q.x > 0.0 else 0.0), k.y - 1.0, 8, 2), c)
					paper.draw_rect(Rect2(k.x - 1.0, k.y - (8.0 if q.y > 0.0 else 0.0), 2, 8), c)
				var told := false
				for q: Vector2 in named.get(e[3], []): told = told or q.distance_to(at) < 190.0
				if e[3] != "" and not told:
					named[e[3]] = named.get(e[3], []) + [at]
					word(at + Vector2(-FONT.get_string_size(e[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x / 2.0, -22), e[3], 10, c)
			else:                                               # off the screen: an arrow at its edge
				var mid := inside.get_center()
				var d := (at - mid).normalized()
				var edge := mid + d * minf(inside.size.x / 2.0 / maxf(absf(d.x), 0.001), inside.size.y / 2.0 / maxf(absf(d.y), 0.001))
				arrow(edge, d, Color(c, 0.7 * a))
	if drone.model == "finch" and drone.available(drone.target_item):
		var me := world * drone.global_position
		var d := (world * drone.target_item.global_position - me).normalized()
		arrow(me + d * (40.0 + 2.0 * sin(clock * 5.0)), d, Field.CARD.finch.color)
	if drone.model == "ojos": puzzles(world, view)
	if drone.model == "iris" and not drone.nearest.is_empty() and FieldGuide.current(drone.nearest):
		var e := drone.nearest
		var c: Color = FieldGuide.TINT[e[2]]
		var box := Rect2(view.x - 316.0, 156.0, 300, 84)
		paper.draw_rect(box, PixelUI.BG)
		paper.draw_rect(Rect2(box.position, Vector2(3, box.size.y)), c)
		word(box.position + Vector2(14, 24), e[3], 20, c)
		paper.draw_multiline_string(FONT, box.position + Vector2(14, 48), e[4], HORIZONTAL_ALIGNMENT_LEFT, 276, 20, 2, PixelUI.TEXT)
		if marks_left <= 0.0:                                  # a thread to what it means
			var at := world * FieldGuide.where(e)
			for q: float in [-1.0, 1.0]: paper.draw_rect(Rect2(at.x - 1.0 + q * 12.0, at.y - 6.0, 2, 12), Color(c, 0.7))

# ---------------------------------------------------------------- Ojos
func wide(s: String, fs: int) -> float: return FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

## A word with a dark plate behind it, its middle at `at`; kept on the screen.
func plate(at: Vector2, s: String, fs: int, c: Color, view: Vector2) -> void:
	var w := wide(s, fs)
	var p := Vector2(clampf(at.x - w / 2.0, 14.0, maxf(view.x - w - 14.0, 14.0)), clampf(at.y, 30.0, view.y - 14.0)).round()
	paper.draw_rect(Rect2(p.x - 6.0, p.y - fs + 1.0, w + 12.0, fs + 5.0), Color(PixelUI.BG, 0.85 * c.a))
	paper.draw_string(FONT, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func pips(at: Vector2, done: int, of: int, c: Color) -> void:
	for i in of:
		paper.draw_rect(Rect2(at + Vector2(i * 10.0 - 1.0, -1.0), Vector2(8, 8)), Color(0.04, 0.07, 0.12))
		paper.draw_rect(Rect2(at + Vector2(i * 10.0, 0), Vector2(6, 6)), c if i < done else PixelUI.BORDER_DIM)

func puzzles(world: Transform2D, view: Vector2) -> void:
	var green: Color = Field.CARD.ojos.color
	if drone.hinted.is_empty():                                # only the name of what he has seen, over his head
		if drone.puzzle.is_empty(): return
		var near: Dictionary = drone.puzzle[1]
		var me := world * drone.global_position + Vector2(0, -36)
		plate(me, near.title, 10, green, view)
		if near.of > 0 and near.of < 13: pips(me + Vector2(-near.of * 5.0 + 1.0, 8.0), near.done, near.of, green)
		return
	var a := clampf(drone.hint_left, 0.0, 1.0)
	var r: Dictionary = drone.hinted[1]
	var rank := Upgrades.get_level("ojos")
	var steps: Array = r.steps.slice(0, [0, 0, 1, 9][clampi(rank, 0, 3)])
	var gold := Color(PixelUI.GOLD, a)
	var inside := Rect2(Vector2(30, 70), view - Vector2(60, 130))
	var taken: Array[Vector2] = []                             # where a step's words are already
	for s: Array in steps: taken.append(world * (s[0] as Vector2))
	for q: Array in r.pieces:                                  # the pieces, in brackets
		var at := world * (q[0] as Vector2)
		if not inside.grow(20.0).has_point(at): continue
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var p := (at + k * 17.0).round()
			paper.draw_rect(Rect2(p.x - (8.0 if k.x > 0.0 else 0.0), p.y - 1.0, 8, 2), Color(green, 0.8 * a))
			paper.draw_rect(Rect2(p.x - 1.0, p.y - (8.0 if k.y > 0.0 else 0.0), 2, 8), Color(green, 0.8 * a))
		plate(at + Vector2(0, 36), q[1], 10, Color(green, a), view)
	var numbers := {}                                          # where -> the steps to do there
	for i in range(steps.size() - 1, -1, -1):
		var s: Array = steps[i]
		var at := world * (s[0] as Vector2)
		var c := gold if i == 0 else Color(PixelUI.TEXT, 0.75 * a)
		if s.size() > 2 and s[2] != null and (i == 0 or rank > 2):       # a thread to where it has to go
			var to := world * (s[2] as Vector2)
			var n := int(at.distance_to(to) / 14.0)
			for k in n: paper.draw_rect(Rect2((at.lerp(to, (k + fposmod(clock * 1.6, 1.0)) / n)).round() - Vector2(2, 2), Vector2(4, 4)), Color(c, c.a * (0.9 if i == 0 else 0.45)))
			if i == 0: arrow(to + Vector2(0, -10.0 + 3.0 * sin(clock * 6.0)), Vector2.DOWN, c)
		if rank > 2:
			var key := Vector2i(at / 24.0)
			numbers[key] = [at, (str(i + 1) + ("  " + numbers[key][1] if numbers.has(key) else "")), i]
		if i > 0: continue
		if inside.has_point(at): arrow(at + Vector2(0, -26.0 + 3.0 * sin(clock * 6.0)), Vector2.DOWN, c)
		else:
			var mid := inside.get_center()
			var d := (at - mid).normalized()
			at = mid + d * minf(inside.size.x / 2.0 / maxf(absf(d.x), 0.001), inside.size.y / 2.0 / maxf(absf(d.y), 0.001))
			arrow(at, d, c)
			at -= d * 26.0 - Vector2(0, 30)
		plate(at + Vector2(0, -46), s[1], 20, c, view)
	for q: Array in numbers.values(): if inside.has_point(q[0]) and steps.size() > 1:
		plate(q[0] + Vector2(0, 5), q[1], 10, gold if q[2] == 0 else Color(PixelUI.TEXT, a), view)
	var lines := FONT.get_multiline_string_size(r.goal, HORIZONTAL_ALIGNMENT_LEFT, 276, 20).y
	var box := Rect2(view.x - 316.0, 156.0 if Field.support != "iris" else 250.0, 300, 46.0 + lines)      # (under Iris, if she is along; clear of what the narrator says)
	if not steps.is_empty():
		var on := func(b: Rect2) -> bool: return [steps[0][0], steps[0][2] if steps[0].size() > 2 and steps[0][2] != null else steps[0][0]].any(func(q: Vector2) -> bool: return b.grow_individual(110, 20, 110, 70).has_point(world * q))
		var left := Rect2(Vector2(16, 156), box.size)
		if on.call(left if card_left else box) and not on.call(box if card_left else left): card_left = not card_left
		if card_left: box = left
	paper.draw_rect(box, Color(PixelUI.BG, a))
	paper.draw_rect(Rect2(box.position, Vector2(3, box.size.y)), Color(green, a))
	paper.draw_rect(Rect2(box.position + Vector2(0, box.size.y - 2.0), Vector2(box.size.x * clampf(drone.hint_left / Field.stat("ojos", "time"), 0.0, 1.0), 2)), Color(green, 0.6 * a))
	word(box.position + Vector2(14, 24), r.title, 20, Color(green, a))
	if r.of > 0 and r.of < 13: pips(box.position + Vector2(box.size.x - 12.0 - r.of * 10.0, 13), r.done, r.of, Color(green, a))
	paper.draw_multiline_string(FONT, box.position + Vector2(14, 48), r.goal, HORIZONTAL_ALIGNMENT_LEFT, 276, 20, -1, Color(PixelUI.TEXT, a))
