class_name BeachTrain extends Node2D
## The bullet train close up: a driving nose at each end and carriages between, going right. This node: under the nose
## tip, on the rail. Drawn in art pixels; scale the node. Used at the stations and in the film.

const ART := preload("res://Assets/earth/cape/train.png")
const LONG := 230.0
const HIGH := 50.0
const DOOR := 111.0                      # the middle of a carriage's door, from its back end

var cars := 3
var shade := Color.WHITE
var lit := 1.0                           # its lights inside
var door := 0.0                          # 0 shut .. 1 open: the doors of the carriage in the middle
var cadet: Texture2D                     # who sits at its window
var body := Rect2()                      # what of that picture is the cadet
var track := Callable()                  # how far down the rail is at x (both art px, from this node); none: it is level
var clock := 0.0

func _ready() -> void: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

## The middle of that open door, from this node (art px).
static func door_x() -> float: return -2.0 * LONG + DOOR

func _draw() -> void:
	var warm := Color8(255, 222, 164).lerp(Color8(120, 116, 150), 1.0 - lit)
	var glow := shade.lerp(Color.WHITE, 0.75)           # (it is lit in there, whatever it is like outside)
	for i in cars:
		var x := -(i + 1) * LONG
		var lie := Transform2D.IDENTITY                        # each carriage lies on its own bit of the rail
		if track.is_valid():
			var a: float = track.call(x + 24.0)
			var b: float = track.call(x + LONG - 24.0)
			var turn := atan2(b - a, LONG - 48.0)
			lie = Transform2D(turn, Vector2(x + LONG / 2.0, (a + b) / 2.0)) * Transform2D(0.0, Vector2(-x - LONG / 2.0, 0))
		draw_set_transform_matrix(lie)
		if i == cars - 1 and i > 1:                            # the other engine, facing back
			draw_set_transform_matrix(lie * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(-(2 * i + 1) * LONG, 0)))
		var engine := i == 0 or (i == cars - 1 and i > 1)
		draw_rect(Rect2(x + 5, -HIGH + 10, 128.0 if engine else 218.0, 20), warm * glow)
		draw_rect(Rect2(x + 5, -HIGH + 11, 128.0 if engine else 218.0, 2), Color8(255, 250, 226) * glow)
		for k in 7:                                              # seats
			if k == 3 or (engine and k > 3): continue
			draw_rect(Rect2(x + 17 + k * 30, -HIGH + 20, 6, 9), Color8(196, 96, 84) * glow)
		if i == 1 and cadet:                                     # the cadet, looking out
			if body.size.y < 1.0: body = Rect2(cadet.get_image().get_used_rect())
			var k := 23.0 / body.size.y
			var up := 0.62
			draw_texture_rect_region(cadet, Rect2(x + 145.0 - body.size.x * k / 2.0, -HIGH + 12.0 + (0.5 if sin(clock * 9.0) > 0.6 else 0.0), body.size.x * k, body.size.y * k * up), Rect2(body.position, Vector2(body.size.x, body.size.y * up)), glow)
		draw_texture_rect_region(ART, Rect2(x, -HIGH, LONG, HIGH), Rect2((0.0 if engine else LONG), 0, LONG, HIGH), shade)
		if engine and i > 0:
			draw_rect(Rect2(x + LONG - 18, -HIGH + 31, 9, 3), Color(1.0, 0.25, 0.28))
			draw_rect(Rect2(x + LONG - 18, -HIGH + 31, 9, 1), Color(1.0, 0.7, 0.66))
			draw_set_transform(Vector2.ZERO)
		if i == 1 and door > 0.0:
			var w := roundf(11.0 * door)
			var dx := x + DOOR + 3.0
			draw_rect(Rect2(dx - w, -HIGH + 10, w * 2.0, 32), Color8(255, 226, 170) * glow)
			draw_rect(Rect2(dx - w, -HIGH + 10, w * 2.0, 3), Color8(255, 250, 226) * glow)
			draw_rect(Rect2(dx - w, -HIGH + 34, w * 2.0, 8), Color8(214, 170, 130) * glow)
