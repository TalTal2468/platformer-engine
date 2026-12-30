class_name SunBud extends Node2D
## A bud that opens for a few breaths after the wind turns to its side. Touched while open, it stays open and shines.

@export var side := LeafPad.Side.RIGHT
@export var breaths := 5.0                ## seconds it stays open; 0: as long as the wind is right
@export var stem := 1100.0
var lit := false
var foot: Node2D
var open := 0.0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = GroveKit.light()
	z_index = 4
	foot = Node2D.new()                      # (the stem is in the world's light, the bud shines)
	foot.show_behind_parent = true
	foot.z_index = -5
	foot.draw.connect(func() -> void: LeafPad.stalk(foot, 18.0, stem, position.x * 0.1))
	add_child(foot)

func blow(wind: float, since: float, delta: float) -> void:
	clock += delta
	var right := side == LeafPad.Side.BOTH or (wind > 0.0) == (side == LeafPad.Side.RIGHT)
	open = move_toward(open, 1.0 if lit or (right and (breaths <= 0.0 or since < breaths)) else 0.0, delta * 4.0)
	queue_redraw()

func _draw() -> void:
	var c := Color(1.0, 0.86, 0.4) if side != LeafPad.Side.LEFT else Color(0.78, 0.96, 0.98)
	if open > 0.0: for r: Array in [[44, 0.10], [30, 0.16]]: draw_rect(Rect2(-r[0], -r[0], r[0] * 2, r[0] * 2), Color(c, r[1] * open * (1.0 if not lit else 1.4 + 0.2 * sin(clock * 3.0))))
	for k in 6:                                      # petals: folded up, or spread
		var a := -PI / 2.0 + (k - 2.5) * lerpf(0.14, 0.62, open)
		for q in 7:
			var p := (Vector2(0, 14) + Vector2.from_angle(a) * (4.0 + q * 5.0)).snapped(Vector2(2, 2))
			var s := 10.0 - absf(q - 3.0) * 1.6
			draw_rect(Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), Color8(40, 148, 110).lerp(c, open).darkened(0.25 * (k % 2)))
	draw_rect(Rect2(-6, 4, 12, 12), Color(1, 1, 0.9, 0.3 + 0.7 * open))
