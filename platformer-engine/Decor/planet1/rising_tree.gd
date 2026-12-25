@warning_ignore("missing_tool")      # (SwayTree draws itself in the editor; this one must not run there: it hides and moves itself)
class_name RisingTree extends SwayTree
## A massive tree asleep under the ground. rise() pushes it up out of the earth; once it is up it can be climbed:
## each layer of its branches is a ledge you can jump up through and stand on. Put the node where its roots
## end up (on top of the risen ground).

## Already standing (it starts this way when the puzzle that raises it has been solved).
@export var risen := false
## Seconds it takes to come up.
@export var rise_seconds := 4.5

var ledges: Array[CollisionShape2D] = []
var base_y := 0.0

func _ready() -> void:
	super._ready()
	base_y = position.y
	build_ledges()
	if not risen:
		position.y = base_y + size.y * pixel_scale + 16    # right down under the ground
		visible = false
		for l in ledges: l.disabled = true

## One ledge per layer of branches: rows where the branches are widest, at least 30 rows apart.
func build_ledges() -> void:
	if texture == null: return
	var img := texture.get_image()
	if img.is_compressed(): img.decompress()
	var spans: Array = []                                  # per row: [lo, hi] or null
	for y in size.y:
		var lo := size.x
		var hi := -1
		for x in size.x:
			if img.get_pixel(x, y).a > 0.5: lo = mini(lo, x); hi = maxi(hi, x)
		if hi >= lo: spans.append([lo, hi])
		else: spans.append(null)
	var s := float(pixel_scale)
	var last := 1 << 20
	for y in range(size.y - 34, 6, -1):                     # from just above the roots, upwards
		var sp = spans[y]
		if sp == null: continue
		var w: int = sp[1] - sp[0]
		if w < 26 or last - y < 30: continue
		var widest := true
		for k in range(-4, 5):
			var o = spans[clampi(y + k, 0, size.y - 1)]
			if o != null and o[1] - o[0] > w: widest = false
		if not widest: continue
		last = y
		var body := StaticBody2D.new()
		body.collision_layer = 255
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w * s * 0.85, 6)
		shape.shape = rect
		shape.one_way_collision = true
		body.position = Vector2(((sp[0] + sp[1] + 1) / 2.0 - trunk_x) * s, -(size.y - y) * s + 3)
		add_child(body, false, Node.INTERNAL_MODE_FRONT)
		body.add_child(shape)
		ledges.append(shape)

func rise() -> void:
	if risen: return
	visible = true
	var t := create_tween()
	t.tween_property(self, "position:y", base_y, rise_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		risen = true
		for l in ledges: l.disabled = false)

## The ledges' heights, top first (for checking the climb).
func ledge_positions() -> Array:
	var out := []
	for l in ledges: out.append((l.get_parent() as Node2D).global_position)
	return out
