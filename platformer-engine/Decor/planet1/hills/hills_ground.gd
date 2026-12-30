@tool
class_name HillsGround extends GroveGround
## The ground of the foothills. Grass goes from the wood's green to the mountain's straw the further one walks; below it lie stones of a
## hand's size, and only the big cliffs show the great blocks (`great`), with the small stones thinning out towards them.
@export var great := false
@export var far_off := false                 ## seen through the haze
@export var wet := Vector2.ZERO               ## from here to here (world x) it lies under water: gravel, no grass
const STONE := preload("res://Assets/Planet1/hills/stone.png")
const FAR := preload("res://Assets/Planet1/hills/stone_far.png")
const EARTH := preload("res://Assets/Planet1/hills/earth.png")
const TURF := preload("res://Assets/Planet1/hills/turf.png")
const ROAD := Vector2(-600, 19500)            # where the colours begin and end

static func dice(a: float, b: float) -> float: return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)

## Which of the four greens grows at world x: mixed in patches, so that nobody sees a line.
static func green(x: float) -> int:
	var u := clampf((x - ROAD.x) / (ROAD.y - ROAD.x), 0.0, 1.0) * 3.0
	return clampi(int(floorf(u + 0.5 + (dice(floorf(x / 64.0), 3.0) - 0.5) * 0.45)), 0, 3)

func _draw() -> void:
	if points.size() < 3: return
	var fill: Texture2D = EARTH if look == Look.SOIL else FILLS[look] if great else FAR if far_off else STONE
	fill_with(points, fill, Color(0.42, 0.46, 0.55) if bare else Color.WHITE)
	if far_off: facets()
	if look == Look.ROCK and great and not bare: crown()
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if absf(b.x - a.x) * 1.2 >= absf(b.y - a.y): along(a, b, b.x > a.x)
		else: side(a, b)

func fill_with(p: PackedVector2Array, t: Texture2D, c: Color) -> void:
	var uv := PackedVector2Array()
	for q in p: uv.append((q + global_position) / (t.get_size() * 2.0))
	draw_colored_polygon(p, c, uv, t)

## Great flat planes of light and shade, as on ARCADIA's own mountains.
func facets() -> void:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points: box = box.expand(p)
	for k in 13:
		var a := box.position + Vector2(dice(k, 1.0), dice(k, 2.0) * 0.8) * box.size
		var s := 240.0 + 360.0 * dice(k, 4.0)
		for part in Geometry2D.intersect_polygons(PackedVector2Array([a, a + Vector2(s * 0.35, s), a + Vector2(-s * 0.55, s)]), points): if part.size() > 2: draw_colored_polygon(part, Color(0.36, 0.5, 0.5, 0.16) if k % 2 else Color(0.93, 0.98, 0.9, 0.13))

func crown_art() -> Texture2D: return STONE
## Small stones under the grass of a great cliff, going down in teeth.
func crown() -> void:
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if b.x <= a.x or absf(b.y - a.y) > b.x - a.x: continue
		var x := a.x
		while x < b.x:
			var w := minf(16.0, b.x - x)
			var y := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
			var g := x + global_position.x
			var h := 60.0 + 46.0 * sin(g * 0.013) + 30.0 * dice(floorf(g / 48.0), 7.0) + 14.0 * dice(floorf(g / 16.0), 9.0)
			while h > 8.0 and not (Geometry2D.is_point_in_polygon(Vector2(x + 1, y + h), points) and Geometry2D.is_point_in_polygon(Vector2(x + w - 1, y + h), points)): h -= 12.0
			if h > 8.0: draw_texture_rect_region(crown_art(), Rect2(x, y, w, h), Rect2(fposmod(g / 2.0, 128.0), fposmod((y + global_position.y) / 2.0, 128.0), w / 2.0, h / 2.0))
			x += w

func along(a: Vector2, b: Vector2, up: bool) -> void:
	if not up or bare or look == Look.WOOD:
		super(a, b, up)
		return
	var x := a.x
	while x < b.x:
		var w := minf(4.0 if absf(a.y - b.y) > 2.0 else 16.0, b.x - x)
		var y := snappedf(lerpf(a.y, b.y, (x + w / 2.0 - a.x) / (b.x - a.x)), 2.0)
		var g := x + global_position.x
		if g > wet.x and g < wet.y:
			draw_rect(Rect2(x, y, w, 8), Color8(196, 178, 140))
			draw_rect(Rect2(x, y + 8, w, 4), Color8(150, 132, 104))
			for k in int(w / 8.0): if dice(g + k * 8.0, 2.0) > 0.45: draw_rect(Rect2(x + k * 8, y + 2 * int(dice(g + k, 5.0) * 3.0), 6, 4), Color8(128, 120, 112) if dice(g, k) > 0.5 else Color8(222, 208, 176))
			x += w
			continue
		draw_texture_rect_region(TURF, Rect2(x, y - 18, w, 68), Rect2(fposmod(g / 2.0, 128.0), green(g) * 34, w / 2.0, 34))
		x += w
