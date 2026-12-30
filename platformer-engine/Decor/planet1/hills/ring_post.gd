class_name RingPost extends Node2D
## A gallows of logs with a ring on it, and the first lesson: how the hook and a ring go together. The node stands on the ground.
@export var tall := 440.0
@export var arm := 90.0
var player: Player
var paper: Node2D
var ring: HookRing
var flown := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for n in get_children(): if n is HookRing: ring = n
	paper = Node2D.new()
	paper.material = GroveKit.light()
	paper.z_index = 5
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.draw.connect(lesson)
	add_child(paper)

func _process(_delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	paper.queue_redraw()

func _draw() -> void:
	var y := 0.0
	while y < tall:
		draw_rect(Rect2(-9, -y - 10, 18, 10), HillsKit.INK)
		draw_rect(Rect2(-7, -y - 10, 14, 10), HillsKit.WOOD if int(y / 10.0) % 5 else HillsKit.WOOD.darkened(0.2))
		draw_rect(Rect2(-7, -y - 10, 4, 10), HillsKit.WOOD.lightened(0.18))
		y += 10.0
	var a := arm + 16.0 * signf(arm)
	draw_rect(Rect2(minf(0.0, a) - 12, -tall - 2, absf(a) + 24, 18), HillsKit.INK)
	draw_rect(Rect2(minf(0.0, a) - 10, -tall, absf(a) + 20, 14), HillsKit.WOOD)
	draw_rect(Rect2(minf(0.0, a) - 10, -tall, absf(a) + 20, 4), HillsKit.WOOD.lightened(0.18))
	for i in 9:                                       # the brace
		var p := Vector2(signf(arm) * i * 7.0, -tall + 70 - i * 7.0)
		draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), HillsKit.INK)
		draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), HillsKit.WOOD.darkened(0.1))

func lesson() -> void:
	if player == null or ring == null: return
	var power := player.get_node_or_null("SuitPower")
	if power == null: return
	var d := player.global_position.distance_to(ring.global_position)
	if d > 620.0: return
	var at := ring.position + Vector2(0, -34)
	if Suits.worn != "hook":
		GroveKit.text(paper, "%s - INTO THE HOOK SUIT" % "Z" if Suits.packed == "hook" else "THIS TAKES A HOOK SUIT", at, HillsKit.AMBER, 20)
	elif power.hung: GroveKit.text(paper, "HOLD A DIRECTION, AND LET GO OF C", at, GroveKit.GLOW, 20)
	else: GroveKit.text(paper, "C - PULL YOURSELF TO THE RING. HOLD C TO HANG", at, Color.WHITE, 20)
