class_name CanyonView extends Node2D
## The view down the storm canyon, behind everything in it: three painted layers (far, mid, near) that slide a
## little against each other as you cross (parallax), with mist drifting along the valley, birds wheeling in the
## gap and slow shafts of evening light; the far mountains (the level's backdrop) show through the open far end.
## Over the two real walls: their granite, ledged and jagged.
## The node sits at 0,0; `origin` is the paintings' top-left in the world (they are 1 art px = 2 world px).

## The painted cliffs, far to near: each a short stretch of the canyon.
@export var layers: Array[Texture2D] = []
## The low wooded hill behind the far end (tiles sideways), kept level with the backdrop's far forest so it always
## hides that forest and the lake below it; the mountains stand above it.
@export var hill: Texture2D
@export var face_left: Texture2D
@export var face_right: Texture2D
@export var origin := Vector2.ZERO
## The canyon, wall to wall, rim to floor (world px).
@export var canyon := Rect2()
## How far each layer slides per px the camera is off the canyon's middle (far to near).
@export var slides := PackedFloat32Array([0.14, 0.11, 0.08, 0.05, 0.025, 0.0])
## How far (world px) each layer (far to near) sits below the real rims: the near cliffs a little under the ground
## you stand on, each one behind lower again, so the canyon steps down and away like stairs.
@export var drops := PackedFloat32Array([304.0, 248.0, 192.0, 136.0, 88.0, 40.0])
## How far (world px) each face texture reaches out past its wall's edge into the canyon.
@export var margin := 20.0
## Where the right wall's granite clears away while the cadet is inside (the orrery's hidden door and rooms).
@export var clear_when_in: Array[Rect2] = []

const MIST := Color(0.86, 0.92, 0.94)

var player: Player
var faces: Node2D
var clock := 0.0
var bottom_color := Color(0, 0, 0, 0)
var right_alpha := 1.0
var forest: Node2D           # the level's far forest (backdrop): the hill keeps level with it

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player = get_tree().get_first_node_in_group("player") as Player
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if owner: forest = owner.get_node_or_null("Backdrop/ForestNear/Art") as Node2D
	if owner:
		for n in ["Backdrop/ForestNear", "Backdrop/Lake"]:
			var c := owner.get_node_or_null(n) as CanvasItem
			if c: sinks_under.append(c)
	faces = Node2D.new()
	faces.z_index = 2            # over the terrain
	faces.z_as_relative = false
	faces.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	faces.draw.connect(draw_faces)
	add_child(faces)

func view() -> Rect2:
	return get_canvas_transform().affine_inverse() * get_viewport_rect()

func _process(delta: float) -> void:
	clock += delta
	var inside := false
	if player:
		for r in clear_when_in:
			if r.grow(6.0).has_point(player.global_position + Vector2(0, -25)): inside = true
	# near the canyon the far forest and lake fade away behind the hill, and the hill settles lower: the mountains stand clear
	var out := maxf(canyon.position.x - view().get_center().x, view().get_center().x - canyon.end.x)
	sink = smoothstep(0.0, 1.0, 1.0 - clampf(out / SINK_RAMP, 0.0, 1.0))
	for c in sinks_under: c.modulate.a = 1.0 - sink
	var was := right_alpha
	right_alpha = move_toward(right_alpha, 0.0 if inside else 1.0, delta / 0.35)
	if view().grow(64.0).intersects(Rect2(canyon.position - Vector2(HILL_RAMP, 900), canyon.size + Vector2(2.0 * HILL_RAMP, 900))):
		queue_redraw()
		if right_alpha != was: faces.queue_redraw()

func shift(k: float) -> Vector2:
	var off := (view().get_center().x - canyon.get_center().x) * k
	return Vector2(roundf(off / 2.0) * 2.0, 0)

## A painted layer, slid by its parallax but cut off at the canyon's two walls (it never shows outside the canyon).
func layer(tex: Texture2D, k: float, down: float) -> void:
	if tex == null: return
	var at := origin + shift(k) + Vector2(0, down)
	var x0 := maxf(at.x, canyon.position.x)
	var x1 := minf(at.x + tex.get_width() * 2.0, canyon.end.x)
	if x1 <= x0: return
	draw_texture_rect_region(tex, Rect2(x0, at.y, x1 - x0, tex.get_height() * 2.0), Rect2((x0 - at.x) / 2.0, 0, (x1 - x0) / 2.0, tex.get_height()))

## The hill: level with the far forest, sliding like a far layer, plain hill colour below it. It runs on past both walls,
## sinking and fading toward its ends, so it rises out of the far forest well before you reach the canyon.
const HILL_RAMP := 2600.0
## How far (world px from either wall) the far forest starts fading as you come to the canyon, and how far the hill
## settles once it has.
const SINK_RAMP := 1400.0
const HILL_SINK := 90.0
var sink := 0.0
var sinks_under: Array[CanvasItem] = []
func draw_hill() -> void:
	if hill == null or forest == null: return
	var v := view()
	var x0 := maxf(canyon.position.x - HILL_RAMP, floorf(v.position.x / 8.0) * 8.0)
	var x1 := minf(canyon.end.x + HILL_RAMP, v.end.x + 8.0)
	if x1 <= x0: return
	var y := roundf((forest.global_position.y - 24.0 + sink * HILL_SINK) / 2.0) * 2.0      # its lowest dip just over the forest's treetops
	var h := hill.get_height() * 2.0
	if bottom_color.a == 0.0: bottom_color = hill.get_image().get_pixel(0, hill.get_height() - 1)
	var slide_x := roundf(v.get_center().x * 0.7 / 2.0) * 2.0
	var x := x0
	while x < x1:
		var out := maxf(canyon.position.x - x, x - canyon.end.x)          # how far outside the canyon (<= 0: inside)
		var k := smoothstep(0.0, 1.0, 1.0 - clampf(out / HILL_RAMP, 0.0, 1.0))
		var drop := roundf((1.0 - k) * 110.0 / 2.0) * 2.0
		var a := clampf(k / 0.3, 0.0, 1.0)
		var top := y + drop
		draw_texture_rect_region(hill, Rect2(x, top, 8.0, h), Rect2((x - slide_x) / 2.0, 0, 4.0, hill.get_height()), Color(1, 1, 1, a))
		if v.end.y > top + h - 2.0: draw_rect(Rect2(x, top + h - 2.0, 8.0, v.end.y - (top + h - 2.0)), Color(bottom_color, a))
		x += 8.0

func day() -> float:
	var t := get_tree().get_first_node_in_group("time_of_day") as TimeOfDay
	return 1.0 - t.amount(TimeOfDay.NIGHT) if t else 1.0

func _draw() -> void:
	draw_hill()
	var n := layers.size()
	for i in n:
		layer(layers[i], slides[i], drops[i])
		if i == 0: birds(shift(slides[0]))
		if i == 1: mist(0, shift(slides[1]))
		if i == n - 3: mist(1, shift(slides[i]))
	mist(2, Vector2.ZERO)
	rays()

## Long low banks of mist drifting along the valley floor at three depths: soft, stepped in art pixels.
func mist(depth: int, at: Vector2) -> void:
	var y: float = [canyon.position.y + 300.0, canyon.position.y + 470.0, canyon.end.y - 150.0][depth]
	var thick: float = [34.0, 56.0, 90.0][depth]
	var speed: float = [6.0, 11.0, 18.0][depth]
	var alpha: float = [0.22, 0.16, 0.10][depth]
	var span := canyon.size.x + 640.0
	for b in 3:
		var x0 := canyon.position.x - 320.0 + fposmod(clock * speed + b * span / 3.0 + depth * 400.0, span)
		var w := 700.0 + b * 160.0
		var x := 0.0
		while x < w:
			var k := sin(x / w * PI)
			var h := thick * k * (0.7 + 0.3 * sin(x * 0.013 + clock * 0.4 + b))
			var top := roundf((y - h * 0.5) / 2.0) * 2.0
			draw_rect(Rect2(at + Vector2(roundf((x0 + x) / 2.0) * 2.0 - span * float(x0 + x > canyon.end.x + 320.0), top), Vector2(8, roundf(h / 2.0) * 2.0 + 2.0)), Color(MIST, alpha * k))
			x += 8.0

## A few big birds wheeling high in the gap, flapping now and then.
func birds(at: Vector2) -> void:
	var c := canyon.get_center() + at + Vector2(0, -canyon.size.y * 0.32)
	for i in 4:
		var t := clock * (0.09 + i * 0.013) + i * 1.7
		var p := c + Vector2(cos(t) * (120.0 + i * 50.0), sin(t * 1.3) * 26.0 + i * 18.0)
		p = (p / 2.0).round() * 2.0
		var flap := sin(clock * 5.0 + i) > 0.6
		var wing := Vector2(0, -2) if flap else Vector2(0, 2)
		var col := Color(0.2, 0.22, 0.28, 0.7)
		draw_rect(Rect2(p, Vector2(2, 2)), col)
		draw_rect(Rect2(p + Vector2(-4, 0) + wing * 0.5, Vector2(4, 2)), col)
		draw_rect(Rect2(p + Vector2(2, 0) + wing * 0.5, Vector2(4, 2)), col)

## Slow shafts of the low sun slanting down from the upper right, gone at night.
func rays() -> void:
	var d := day()
	if d <= 0.05: return
	for i in 5:
		var x := canyon.position.x + canyon.size.x * (0.18 + i * 0.17)
		var a := (0.035 + 0.02 * sin(clock * 0.3 + i * 1.9)) * d
		var top := canyon.position.y
		var bot := canyon.end.y - 60.0
		var w := 60.0 + 30.0 * (i % 2)
		var lean := -0.55 * (bot - top)
		draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + w, top), Vector2(x + w + lean, bot), Vector2(x + lean, bot)]), Color(1.0, 0.93, 0.78, a))

## The granite over the two real walls' faces: from just under the rims (their grass stays) down to the floor.
func draw_faces() -> void:
	var top := canyon.position.y + 26.0
	var h := canyon.end.y - top
	if face_left:
		var w := face_left.get_width() * 2.0
		faces.draw_texture_rect_region(face_left, Rect2(canyon.position.x - w + margin, top, w, h), Rect2(0, 13, face_left.get_width(), h / 2.0))
	if face_right and right_alpha > 0.0:
		var w := face_right.get_width() * 2.0
		faces.draw_texture_rect_region(face_right, Rect2(canyon.end.x - margin, top, w, h), Rect2(0, 13, face_right.get_width(), h / 2.0), Color(1, 1, 1, right_alpha))
