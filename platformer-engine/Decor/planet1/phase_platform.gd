class_name PhasePlatform extends AnimatableBody2D
## A platform of the builders that answers to the time of day (TimeOfDay). Stand on it from above (one-way).
##   sun   - a stone slab that rises into place by day (its node's position) and sinks to rest_y at night;
##   moon  - a slab of light, only there at night (a faint outline of it shows the rest of the time);
##   fixed - a floating stone that is always there.

@export_enum("sun", "moon", "fixed") var kind := "sun"
@export var texture: Texture2D
## Sun slabs: where they lie when it isn't day (world y of their centre).
@export var rest_y := 0.0
## Moon slabs: their width (px).
@export var width := 80.0

const MOONLIGHT := Color(0.66, 1.0, 1.0)

var day_y := 0.0
var shape: CollisionShape2D
var size := Vector2.ZERO
var light: PointLight2D
var shown := 0.0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sync_to_physics = true
	collision_layer = 255
	collision_mask = 0
	day_y = global_position.y
	size = Vector2(width, 14) if kind == "moon" or texture == null else texture.get_size() * 2.0
	shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size.x - 6.0, 8.0)
	shape.shape = rect
	shape.one_way_collision = true
	shape.position = Vector2(0, -size.y / 2.0 + 4.0)
	add_child(shape, false, Node.INTERNAL_MODE_FRONT)
	if kind == "moon":
		light = TimeOfDay.glow_light(MOONLIGHT, 110.0)
		add_child(light, false, Node.INTERNAL_MODE_FRONT)

func time() -> TimeOfDay:
	return get_tree().get_first_node_in_group("time_of_day") as TimeOfDay

func _physics_process(delta: float) -> void:
	clock += delta
	var t := time()
	match kind:
		"sun":
			var k := t.amount(TimeOfDay.DAY) if t else 1.0
			global_position.y = roundf(lerpf(rest_y, day_y, ease(k, -1.8)))
		"moon":
			shown = t.amount(TimeOfDay.NIGHT) if t else 0.0
			shape.disabled = shown < 0.75
			light.energy = shown * 0.9
			queue_redraw()

func _draw() -> void:
	if kind != "moon":
		draw_texture_rect(texture, Rect2(-size / 2.0, size), false)
		return
	var r := Rect2(-size / 2.0, size)
	if shown > 0.02:
		var flick := 0.9 + 0.1 * sin(clock * 5.0)
		draw_rect(r, Color(MOONLIGHT, 0.32 * shown * flick))
		draw_rect(Rect2(r.position, Vector2(size.x, 4)), Color(1, 1, 1, 0.85 * shown))
		draw_rect(r, Color(MOONLIGHT, 0.9 * shown), false, 2.0)
		for i in int(size.x / 16.0):                    # glyph marks in it
			var gx := r.position.x + 8.0 + i * 16.0
			draw_rect(Rect2(gx, r.position.y + 6, 4, 2), Color(1, 1, 1, 0.55 * shown))
			if i % 2 == 0: draw_rect(Rect2(gx + 1, r.position.y + 9, 2, 3), Color(1, 1, 1, 0.45 * shown))
	# a dotted outline, always faintly there: something is here, at some time
	var hint := 0.22 * (1.0 - shown)
	if hint > 0.01:
		var x := r.position.x
		while x < r.end.x:
			draw_rect(Rect2(x, r.position.y, 4, 2), Color(MOONLIGHT, hint))
			draw_rect(Rect2(x, r.end.y - 2, 4, 2), Color(MOONLIGHT, hint))
			x += 10.0
