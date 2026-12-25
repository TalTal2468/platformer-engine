class_name PlankLook extends Node2D
## How a bridge plank looks: a piece of timber trestle that joins up with the planks and ground around it.
## Looks only: the block's shape, where it may go and what it costs are plank_block.tscn's and
## bridge_builder.gd's business. Planks too far from solid ground get a little ARRO hover clamp to hold them up.
## The see-through one under the mouse uses this too, so it shows how the plank will join on.

const PARTS := preload("res://Assets/Planet1/plank_parts.png")
const CELL := 32.0
const PX := 2.0                 # one art pixel
enum { DECK = 0, CUT_END = 3, BRACE, POST, BEAM, CLAMP, LOG, TOP_BEAM }

static var placed := {}         # cell -> PlankLook, every plank standing in the level

var cell := Vector2i.ZERO
var ghost := false              # the one under the mouse
var ready_to_draw := false
var left := false               # a plank, or the ground, right beside it
var right := false
var above := false
var below := false
var lip_left := false           # it is the ground: the boards reach out onto it
var lip_right := false
var clamped := false
var drop := 0.0                 # how high above its place it still is, while it falls in
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock = randf() * 6.0
	set_process(false)
	settle.call_deferred()      # the builder moves the plank to its place (or makes it the ghost) right after adding it

func settle() -> void:
	if not is_inside_tree(): return
	ghost = (get_parent() as CollisionObject2D).collision_layer == 0
	ready_to_draw = true
	set_process(true)
	cell = cell_at(global_position)
	if ghost:
		look_around()
		return
	placed[cell] = self
	refresh_all()
	drop = 10.0
	var t := create_tween()
	t.tween_property(self, "drop", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(landed)

func _exit_tree() -> void:
	if placed.get(cell) == self: placed.erase(cell)

func _process(delta: float) -> void:
	if ghost:
		var now := cell_at(global_position)
		if now == cell or not is_visible_in_tree(): return
		cell = now
		look_around()
	elif drop > 0.0:
		queue_redraw()
	elif clamped:
		# the hover glow pulses, in slow pixel-art steps
		var before := int(clock * 6.0)
		clock += delta
		if int(clock * 6.0) != before: queue_redraw()

static func cell_at(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).floor())

## What is next to it.
func look_around() -> void:
	lip_left = not placed.has(cell + Vector2i.LEFT) and beside(-1.0)
	lip_right = not placed.has(cell + Vector2i.RIGHT) and beside(1.0)
	left = lip_left or placed.has(cell + Vector2i.LEFT)
	right = lip_right or placed.has(cell + Vector2i.RIGHT)
	above = placed.has(cell + Vector2i.UP)
	below = placed.has(cell + Vector2i.DOWN) or ground(Vector2(0.0, CELL * 0.5 + 6.0))
	if ghost: clamped = not (left or right or below)
	queue_redraw()

## Is the bank close enough on this side for the boards to reach out onto it?
func beside(side: float) -> bool:
	for reach: float in [6.0, 14.0, 22.0]:
		if ground(Vector2(side * (CELL * 0.5 + reach), 6.0)): return true
	return false

## Solid ground (not another plank) at this offset?
func ground(offset: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position + offset
	q.collision_mask = 0xFFFFFFFF
	for hit in get_world_2d().direct_space_state.intersect_point(q, 8):
		var body := hit.collider as StaticBody2D
		if body == null or body.has_node("Look") or body.get_parent().name == &"FallPivot": continue   # a plank, or a tree
		return true
	return false

## Every plank looks around again, then the ones far from the ground get a hover clamp: every third along.
static func refresh_all() -> void:
	var far := {}               # cell -> steps to the nearest ground
	var queue: Array[Vector2i] = []
	for c: Vector2i in placed:
		var p: PlankLook = placed[c]
		p.look_around()
		if p.lip_left or p.lip_right or (p.below and not placed.has(c + Vector2i.DOWN)):
			far[c] = 0
			queue.append(c)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if placed.has(c + d) and not far.has(c + d):
				far[c + d] = far[c] + 1
				queue.append(c + d)
	for c: Vector2i in placed:
		var p: PlankLook = placed[c]
		if far.has(c): p.clamped = far[c] % 3 == 2 and not p.below
		else: p.clamped = not p.below and (not p.left or posmod(c.x, 3) == 0)

## It hits its place: a knock and a puff of sawdust.
func landed() -> void:
	queue_redraw()
	Sfx.play(self, Sfx.knock(), -9.0)
	var dust := CPUParticles2D.new()
	dust.one_shot = true
	dust.amount = 10
	dust.lifetime = 0.45
	dust.explosiveness = 1.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(14, 2)
	dust.position = Vector2(0, -12)
	dust.direction = Vector2(0, -1)
	dust.spread = 70.0
	dust.initial_velocity_min = 25.0
	dust.initial_velocity_max = 70.0
	dust.gravity = Vector2(0, 260)
	dust.scale_amount_min = PX
	dust.scale_amount_max = PX
	var wood := Gradient.new()
	wood.set_color(0, Color8(222, 178, 120))
	wood.set_color(1, Color8(176, 104, 92))
	dust.color_initial_ramp = wood
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.emitting = true

func part(n: int, at := Vector2.ZERO, mirror := false, from := 0, width := 16) -> void:
	var r := Rect2(Vector2(-CELL * 0.5, -CELL * 0.5 - snappedf(drop, PX)) + at, Vector2(width * PX, CELL))
	if mirror: r.size.x = -r.size.x
	draw_texture_rect_region(PARTS, r, Rect2(n * 16 + from, 0, width, 16))

func _draw() -> void:
	if not ready_to_draw: return
	if clamped:
		var beat := 0.7 + 0.3 * sin(floorf(clock * 6.0) / 6.0 * 3.0)
		var y := CELL * 0.5 + 10.0 - snappedf(drop, PX)
		for i in 4:                 # a stepped little cone of light
			var w := 24.0 - i * 4.0
			draw_rect(Rect2(-w * 0.5, y + i * 4.0, w, 4.0), Color(0.36, 0.86, 1.0, (0.62 - i * 0.15) * beat))
		part(CLAMP, Vector2(0, CELL - PX))
	# the frame: braces lean the other way in every other plank, so a row of them makes a trestle
	part(BRACE, Vector2.ZERO, posmod(cell.x, 2) == 1)
	part(BEAM)
	if not right: part(POST)
	if not left: part(POST, Vector2.ZERO, true)
	if above:
		part(TOP_BEAM)
		return
	part(DECK + posmod(cell.x * 7 + cell.y * 3, 3))
	if lip_left: part(DECK, Vector2(-8 * PX, 0), false, 8, 8)
	elif not left: part(CUT_END, Vector2.ZERO, true)
	if lip_right: part(DECK, Vector2(16 * PX, 0), false, 0, 8)
	elif not right: part(CUT_END)
	if ghost:
		# corner marks round the cell
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var at := c * 20.0
			draw_rect(Rect2(at - Vector2(8 if c.x > 0 else 0, 1), Vector2(8, 2)), Color.WHITE)
			draw_rect(Rect2(at - Vector2(1, 8 if c.y > 0 else 0), Vector2(2, 8)), Color.WHITE)
