@tool
class_name TrunkGate extends StaticBody2D
## A trunk as wide as a house, standing right across the way. There is a hollow through its foot, and roots grow over that until
## the puzzle before it is solved. The node stands on the ground, in the middle of the trunk.

@export var needs: NodePath             ## a GrovePuzzle; empty: always open
@export var wide := 240.0
@export var tall := 3000.0
@export var gap := 150.0
@export var wood := false               ## the inside of a tree, not its bark
const DEPTH := 60.0
const BOUGHS := preload("res://Assets/Planet1/tree_huge.png")

var open := 0.0
var solved := false
var puzzle: GrovePuzzle
var roots: CollisionShape2D
var front: Node2D
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = 1
	box(Rect2(-wide / 2.0, -tall, wide, tall - gap))
	roots = box(Rect2(-wide / 2.0 + 20.0, -gap, wide - 40.0, gap))
	if Engine.is_editor_hint(): return
	puzzle = get_node_or_null(needs) as GrovePuzzle if not needs.is_empty() else null
	if puzzle == null or puzzle.solved: free_way(true)
	front = Node2D.new()
	front.material = GroveKit.light()
	front.draw.connect(draw_light)
	add_child(front)

func box(r: Rect2) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	add_child(c, false, Node.INTERNAL_MODE_FRONT)
	return c

func free_way(now := false) -> void:
	solved = true
	if now:
		open = 1.0
		roots.disabled = true
		return
	Sfx.play_part(self, "tree_fall", -16.0, 0.4, 2.0, 0.8)

func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	clock += delta
	if puzzle and puzzle.solved and not solved: free_way()
	if solved and open < 1.0:
		open = minf(open + delta / 1.3, 1.0)
		if open >= 0.6: roots.set_deferred("disabled", true)
		queue_redraw()
	if open < 1.0: front.queue_redraw()

func _draw() -> void:
	var tex: Texture2D = GroveGround.FILLS[GroveGround.Look.WOOD if wood else GroveGround.Look.BARK]
	var o := global_position / 2.0
	var ink := Color8(24, 10, 8) if wood else Color8(76, 42, 42)
	var w := wide / 2.0
	draw_texture_rect_region(tex, Rect2(-w, -tall, wide, tall - gap), Rect2(Vector2(o.x - w / 2.0, o.y - tall / 2.0), Vector2(w, (tall - gap) / 2.0)))
	# the hollow, darker further in
	draw_texture_rect_region(tex, Rect2(-w, -gap, wide, gap + 6), Rect2(Vector2(o.x - w / 2.0, o.y - gap / 2.0), Vector2(w, gap / 2.0 + 3)), Color(0.42, 0.42, 0.46))
	for i in 5: draw_rect(Rect2(-w + 16 + i * 14, -gap + i * 6, wide - 32 - i * 28, gap - i * 6 + 4), Color(0.01, 0.02, 0.05, 0.16))
	draw_rect(Rect2(-w, -tall, snappedf(wide * 0.2, 2.0), tall - gap), Color(0.23, 0.13, 0.12, 0.3))        # flat tones: dark on the left, light on the right, like every trunk here
	draw_rect(Rect2(snappedf(w - wide * 0.36, 2.0), -tall, snappedf(wide * 0.36, 2.0), tall - gap), Color(0.72, 0.4, 0.36, 0.28))
	for s: float in [-1.0, 1.0]:                                     # uneven edges, and feet that spread
		var y := -tall
		while y < 0.0:
			var k := 4.0 + 2.0 * floorf(4.0 * fposmod(sin(y * 0.21 + s + o.x) * 43.7, 1.0))
			if y < -gap: draw_rect(Rect2(s * w - (k if s > 0.0 else 0.0), y, k, 16), ink)
			var foot := 76.0 * exp(y / 40.0)
			if y > -gap - 40.0:
				var fx := s * w - (0.0 if s > 0.0 else foot)
				draw_rect(Rect2(snappedf(fx, 2.0), y, snappedf(foot, 2.0), 16), ink)
				draw_texture_rect_region(tex, Rect2(snappedf(fx + (0.0 if s > 0.0 else 4.0), 2.0), y, maxf(snappedf(foot - 4.0, 2.0), 0.0), 16), Rect2(o.x + s * w / 2.0, o.y + y / 2.0, maxf(foot / 2.0 - 2.0, 0.0), 8))
			y += 8.0 if y > -gap - 48.0 else 16.0
	# the rim of the hollow
	for i in 24:
		var u := (i + 0.5) / 24.0 * 2.0 - 1.0
		var h := 10.0 + 26.0 * pow(absf(u), 3.0)
		draw_rect(Rect2(snappedf(u * w - 6.0, 2.0), -gap - 2, 12, h + 2), ink)
		draw_rect(Rect2(snappedf(u * w - 6.0, 2.0), -gap - 8, 12, h + 2), Color8(150, 92, 50) if wood else Color8(148, 78, 78))
	for k in 9:                                                    # a few boughs of its own, higher up
		var right := k % 2 == 0
		draw_set_transform(Vector2((w - 6.0) * (1.0 if right else -1.0), -420.0 - k * 170.0 - 40.0 * (k % 3)), 0.0, Vector2(1 if right else -1, 1))
		if not wood: draw_texture_rect_region(BOUGHS, Rect2(0, 0, 100, 92), Rect2(74, 88, 50, 46))
	draw_set_transform(Vector2.ZERO)
	if open < 1.0:                                                  # the roots across it
		var n := int(wide / 16.0)
		for i in n:
			var x := -w + 14.0 + i * (wide - 28.0) / (n - 1)
			var l := (gap + 4.0) * (1.0 - smoothstep(0.0, 1.0, clampf(open * 1.5 - (i % 4) * 0.12, 0.0, 1.0)))
			var from_top := i % 2 == 0
			var y := 0.0
			while y < l:
				var xx := snappedf(x + 7.0 * sin(y * 0.055 + i * 1.9), 2.0)
				var yy := -gap + y if from_top else 4.0 - y - 8.0
				draw_rect(Rect2(xx - 6, yy, 14, 8), ink)
				draw_rect(Rect2(xx - 4, yy, 8, 8), Color8(112, 66, 38) if wood else Color8(110, 58, 54))
				draw_rect(Rect2(xx - 4, yy, 2, 8), Color8(196, 132, 74) if wood else Color8(176, 104, 92))
				y += 8.0

func draw_light() -> void:                                       # a bud in the middle, waiting
	var a := (0.55 + 0.25 * sin(clock * 2.0)) * (1.0 - open)
	var c := GroveKit.SAP if wood else GroveKit.GLOW
	for r: Array in [[18, 0.12], [12, 0.25], [6, 0.9]]: front.draw_rect(Rect2(-r[0], -gap / 2.0 - r[0], r[0] * 2, r[0] * 2), Color(c, a * r[1]))
