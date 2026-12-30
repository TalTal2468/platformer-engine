class_name SteelGate extends StaticBody2D
## A grate ASTRA-4 put into a gap in the rock. It goes up when the puzzle before it is solved. The node stands on the ground.
@export var needs: NodePath
@export var tall := 150.0
@export var wide := 40.0
var shape := CollisionShape2D.new()
var puzzle: GrovePuzzle
var up := 0.0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s := RectangleShape2D.new()
	s.size = Vector2(wide, tall)
	shape.shape = s
	shape.position = Vector2(0, -tall / 2.0)
	add_child(shape)
	puzzle = get_node_or_null(needs) as GrovePuzzle

func _process(delta: float) -> void:
	clock += delta
	if puzzle and puzzle.solved and up < 1.0:
		if up == 0.0 and clock > 0.5: Sfx.play_part(self, "train_screech", -24.0, 0.0, 1.4, 0.8)
		up = 1.0 if clock < 0.5 else minf(up + delta / 1.4, 1.0)
		if up > 0.55: shape.set_deferred("disabled", true)
	queue_redraw()

func _draw() -> void:
	var y := -tall * (1.0 + 0.88 * up)
	for i in 4:
		var x := -wide / 2.0 + 2.0 + i * (wide - 12.0) / 3.0
		draw_rect(Rect2(x, y, 8, tall), HillsKit.INK); draw_rect(Rect2(x + 2, y, 4, tall), HillsKit.STEEL)
	for k in 3:
		draw_rect(Rect2(-wide / 2.0 - 2, y + 14 + k * (tall - 40.0) / 2.0, wide + 4, 12), HillsKit.INK)
		draw_rect(Rect2(-wide / 2.0, y + 16 + k * (tall - 40.0) / 2.0, wide, 8), HillsKit.STEEL.darkened(0.2) if k != 1 else HillsKit.AMBER)
