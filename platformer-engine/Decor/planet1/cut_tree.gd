@tool
class_name CutTree extends SwayTree
## How a tree you can fell looks: one of the forest's own trees, swaying like the rest. When tree_collectable.gd tips
## its FallPivot over, this follows: the tree breaks at the cut, comes down on its branches in a burst of leaves, and
## its logs fly to the cadet. The stump stays. Looks only: the felling, the wood and the timing all stay over there.

## Pictures to pick from (each tree picks by where it stands).
@export var looks: Array[Texture2D] = []
## Height of the cut above the ground, in art pixels.
@export var cut_height := 13

const PARTS := preload("res://Assets/Planet1/plank_parts.png")
const LANDED := PI * 0.5

var pivot: Node2D
var top: Node2D                 # everything above the cut
var cut_left := 0.0             # the trunk's edges at the cut, in world pixels from its middle
var cut_right := 0.0
var way := 0.0                  # which way it falls: -1 left, 1 right
var down := false
var on_ground := true           # false: it fell out over a drop
var logs_out := false

func _ready() -> void:
	super._ready()
	pivot = get_node_or_null("../FallPivot") as Node2D
	if not looks.is_empty():
		var n := posmod(int(global_position.x / 60.0), looks.size())
		texture = looks[n]
		flip = posmod(int(global_position.x / 120.0), 2) == 1
	var img := texture.get_image()
	if img.is_compressed(): img.decompress()
	var lo := size.x
	var hi := 0
	for x in range(maxi(int(trunk_x) - 9, 0), mini(int(trunk_x) + 9, size.x)):
		if img.get_pixel(x, size.y - cut_height).a > 0.5:
			lo = mini(lo, x)
			hi = maxi(hi, x)
	cut_left = (lo - trunk_x) * pixel_scale
	cut_right = (hi + 1 - trunk_x) * pixel_scale
	if flip:
		var was := cut_left
		cut_left = -cut_right
		cut_right = -was
	top = Node2D.new()
	top.draw.connect(draw_top)
	add_child(top, false, Node.INTERNAL_MODE_FRONT)

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or pivot == null: return
	var lean := pivot.rotation
	if lean == 0.0 and way == 0.0:
		super._process(delta)
		return
	if way == 0.0:
		way = -signf(lean)      # it leans back a little first, then goes the other way
		shift_top = 0.0
		Sfx.play_part(self, "leaves", -12.0, 0.0, 0.8, 0.95)
		Sfx.play_part(self, "tree_fall", -6.0)
		chips()
		var mid := global_position + Vector2(way * size.y * pixel_scale * 0.5, -20)
		var q := PhysicsRayQueryParameters2D.create(mid, mid + Vector2(0, 90))
		on_ground = not get_world_2d().direct_space_state.intersect_ray(q).is_empty()
	# hinged on the trunk's edge, on the side it falls to; it sinks off the stump as it comes down
	var hinge := Vector2(cut_right if way > 0.0 else cut_left, -cut_height * pixel_scale)
	var k := smoothstep(0.9, LANDED, absf(lean))
	# it comes to rest on its branches, so not quite flat
	top.rotation = lean * (0.93 if on_ground else 1.0)
	top.position = hinge + Vector2(way * 8.0, cut_height * pixel_scale * 0.75) * k
	if absf(lean) >= LANDED and not down:
		down = true
		leaves()
	if pivot.modulate.a < 1.0:
		if not logs_out:
			logs_out = true
			fly_logs()
		top.modulate.a = pivot.modulate.a
		if pivot.modulate.a <= 0.0:      # gone: only the stump is left, and that never moves
			top.visible = false
			set_process(false)
	top.queue_redraw()
	queue_redraw()

func redraw_lean() -> void:
	top.queue_redraw()
	queue_redraw()

func draw_top() -> void:
	var from := Vector2.ZERO
	if way != 0.0: from = Vector2(-(cut_right if way > 0.0 else cut_left), cut_height * pixel_scale)
	else: top.position = Vector2.ZERO
	draw_rows(top, 0, size.y - cut_height, from, shift_top)
	if way != 0.0:
		# the sawn end
		top.draw_rect(Rect2(from + Vector2(cut_left, -cut_height * pixel_scale - 2), Vector2(cut_right - cut_left, 2)), Color8(222, 178, 120))
	else:
		# a woodcutter's mark, so the trees you can fell stand out from the rest of the forest
		var y := -cut_height * pixel_scale
		top.draw_rect(Rect2(-4, y - 10, 8, 10), Color8(222, 178, 120))
		top.draw_rect(Rect2(-4, y - 2, 8, 2), Color8(190, 140, 92))
		top.draw_rect(Rect2(-2, y - 8, 4, 4), Color8(227, 111, 47))

func _draw() -> void:
	draw_rows(self, size.y - cut_height, size.y, Vector2.ZERO, 0.0)
	var y := -cut_height * pixel_scale
	if way != 0.0:
		draw_rect(Rect2(cut_left, y - 2, cut_right - cut_left, 4), Color8(222, 178, 120))
		draw_rect(Rect2(cut_left + 4, y, cut_right - cut_left - 8, 2), Color8(190, 140, 92))

func burst(amount: int, a: Color, b: Color, speed: float, fall: float, time: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = time
	p.explosiveness = 0.92
	p.direction = Vector2(0, -1)
	p.spread = 65.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, fall)
	p.scale_amount_min = pixel_scale
	p.scale_amount_max = pixel_scale * 2.0
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	p.color_initial_ramp = g
	p.z_index = 4
	p.finished.connect(p.queue_free)
	add_child(p, false, Node.INTERNAL_MODE_BACK)
	return p

func chips() -> void:
	var p := burst(14, Color8(222, 178, 120), Color8(148, 78, 78), 150.0, 420.0, 0.7)
	p.position = Vector2(0, -cut_height * pixel_scale)
	p.emitting = true

func leaves() -> void:
	var p := burst(46, Color8(40, 148, 110), Color8(0, 92, 59), 130.0, 150.0, 1.3)
	var reach := size.y * pixel_scale * 0.36
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(reach, 14)
	p.position = Vector2(way * size.y * pixel_scale * 0.55, -16)
	p.emitting = true

## One log for each piece of wood, hopping out of the fallen trunk and off to the cadet's pack.
func fly_logs() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var count := pivot.get_child_count()
	for i in count:
		var l := Sprite2D.new()
		l.texture = PARTS
		l.region_enabled = true
		l.region_rect = Rect2(8 * 16, 0, 16, 16)
		l.scale = Vector2(pixel_scale, pixel_scale)
		l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		l.z_index = 5
		add_child(l, false, Node.INTERNAL_MODE_BACK)
		l.global_position = global_position + Vector2(way * (30.0 + i * 34.0), -14.0)
		var from := l.global_position
		var t := l.create_tween()
		t.tween_interval(i * 0.07)
		t.tween_method(func(u: float) -> void:
			var to := player.global_position if is_instance_valid(player) else from
			l.global_position = from.lerp(to, u * u) + Vector2(0, -70.0 * sin(u * PI))
			l.rotation = snappedf(u * TAU * -way, PI / 8.0), 0.0, 1.0, 0.55)
		t.tween_callback(l.queue_free)
