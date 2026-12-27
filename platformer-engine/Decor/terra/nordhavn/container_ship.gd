@tool
class_name ContainerShip extends StaticBody2D
## The ARRO Nord, unloading at the quay. This node: the top left of its picture. Its deck, the roof of its bridge and the
## stacks of containers on it are there to stand on.

const ART := preload("res://Assets/earth/nordhavn/ship.png")
const DECK := 600.0                        # from the top of the picture
const HULL := Rect2(8, DECK, 2076, 240)
## bays of containers: x, how many across, how many high (art px and boxes; as nord.gd draws them)
const STACKS := [[224, 1, 2], [280, 1, 4], [340, 2, 6], [456, 3, 3], [628, 2, 8], [744, 3, 4], [916, 1, 2]]
const ROOFS := [Rect2(132, 164, 308, 12), Rect2(52, 338, 88, 12)]

var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -2
	if Engine.is_editor_hint(): return
	solid(HULL, false)
	for r: Rect2 in ROOFS: solid(r, true)
	for s: Array in STACKS: solid(Rect2(s[0] * 2.0, DECK - s[2] * 48.0, s[1] * 112.0 - 2.0, 12), true)

func solid(r: Rect2, one_way: bool) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center()
	shape.one_way_collision = one_way
	add_child(shape)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(ART, Rect2(0, 0, 2120, 840), false)
	for i in 12:                                              # warm air from the funnel
		var u := fposmod(clock * 0.12 + i / 12.0, 1.0)
		var s := roundf(5.0 + 14.0 * u) * 2.0
		draw_rect(Rect2((Vector2(96.0 - u * 150.0 + 10.0 * sin(u * 9.0 + i), 330.0 - u * 200.0 - s) / 2.0).floor() * 2.0, Vector2(s, s)), Color(0.62, 0.72, 0.86, 0.16 * (1.0 - u)))
	var w := roundf(absf(cos(clock * 1.7)) * 13.0) * 2.0 + 4.0      # the radar goes round
	draw_rect(Rect2(224 - w / 2.0, 100, w, 6), Color8(214, 226, 244))
	for i in 24:                                              # a light runs along the hull
		var on := clampf(1.0 - fposmod(clock * 9.0 - i, 24.0) / 7.0, 0.0, 1.0)
		if on > 0.0: draw_rect(Rect2(44 + i * 84, 624, 60, 6), Color(0.8, 1.0, 1.0, 0.8 * on))
