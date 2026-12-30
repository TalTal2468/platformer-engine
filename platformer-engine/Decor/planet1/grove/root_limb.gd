class_name RootLimb extends AnimatableBody2D
## A branch that a bowl's root pulls up and down. It can be stood on. (See RootScale, which moves it.)

@export var wide := 190.0
@export var side := -1.0                ## where its trunk is: -1 left, 1 right
var mark := 0.0                         # where it should be, from its node's place
var right := 0.0                        # how right it is (0..1)
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(wide, 18)
	c.shape = s
	c.position = Vector2(0, 9)
	c.one_way_collision = true
	add_child(c)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var w := wide / 2.0
	for k in 2: GroveKit.bough(self, Vector2(side * (w - 40.0 - k * 60.0), -62 + k * 8), side > 0.0)
	var n := int((wide + 60.0) / 8.0)
	for i in n:                                              # thick at the trunk, thin at the tip
		var u := float(i) / n
		var x := (-w - 60.0 + i * 8.0) if side < 0.0 else (w + 60.0 - i * 8.0 - 8.0)
		var t := 26.0 - 14.0 * u
		draw_rect(Rect2(x, 0, 8, t + 2), Color8(62, 34, 34))
		draw_texture_rect_region(GroveGround.FILLS[1], Rect2(x, 2, 8, t - 2), Rect2(x / 2.0, i % 5, 4, t / 2.0))
		draw_texture_rect_region(GroveGround.TOPS[0], Rect2(x, -14, 8, 40), Rect2(fposmod(position.x + x, 256.0) / 2.0, 0, 4, 20))
