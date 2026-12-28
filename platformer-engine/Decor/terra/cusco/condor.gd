class_name Condor extends Node2D
## The condor of the Sun Gate. It sits here until the cadet comes too close, then goes off over the valley.

const ART := preload("res://Assets/earth/cusco/condor.png")
@export var shy := 230.0
var player: Player
var clock := 0.0
var flying := -1.0
var from := Vector2.ZERO

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2
	player = get_tree().get_first_node_in_group("player") as Player
	from = position

func _process(delta: float) -> void:
	clock += delta
	if flying < 0.0:
		if player and player.can_move and player.global_position.distance_to(global_position) < shy: go()
	else:
		flying += delta
		position = from + Vector2(-flying * (150.0 + flying * 130.0), 40.0 * sin(minf(flying * 1.6, PI)) - 70.0 * flying)
		if flying > 6.0: queue_free()
	queue_redraw()

func go() -> void:
	flying = 0.0
	Sfx.play_part(self, "condor_call", -13.0, 0.0, 0.0, 0.85, Sfx.nature_bus())
	Sfx.play_part(self, "leaves", -16.0, 0.0, 1.0, 0.7, Sfx.nature_bus())

func _draw() -> void:
	if flying < 0.0:
		frame(self, 7, Vector2(0, -44 + (0 if fposmod(clock, 5.0) > 0.4 else 2)), 2.0, true)
		return
	frame(self, int(flying * 9.0) % 6 if flying < 2.2 else 6, Vector2(0, -44), 2.0, true)

static func frame(c: CanvasItem, f: int, at: Vector2, k: float, left := false, tint := Color.WHITE, turn := 0.0) -> void:
	c.draw_set_transform(at.round(), turn, Vector2(-k if left else k, k))
	c.draw_texture_rect_region(ART, Rect2(-60, -45, 120, 90), Rect2(f * 120, 0, 120, 90), tint)
	c.draw_set_transform(Vector2.ZERO)
