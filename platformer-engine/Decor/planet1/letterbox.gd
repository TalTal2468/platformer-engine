class_name Letterbox extends CanvasLayer
## Black cinema bars that slide in at the top and bottom of the screen for a cutscene, and back out after.
## Use Letterbox.set_on(any_node, true / false); one is made in the level the first time it's asked for.

const SHARE := 0.1          # of the screen's height, each bar

var amount := 0.0
var target := 0.0
var top: ColorRect
var bottom: ColorRect

static func set_on(node: Node, on: bool) -> void:
	var lb := node.get_tree().get_first_node_in_group("letterbox") as Letterbox
	if lb == null:
		if not on: return
		lb = Letterbox.new()
		var player := node.get_tree().get_first_node_in_group("player")
		var home := player.get_parent() if player else node.get_tree().root
		home.add_child(lb)
	lb.target = 1.0 if on else 0.0

static func showing(node: Node) -> bool:
	var lb := node.get_tree().get_first_node_in_group("letterbox") as Letterbox
	return lb != null and lb.target > 0.0

## A cutscene is on screen: these bars are up, or the tutorial's ending is playing.
static func cutscene(node: Node) -> bool:
	if showing(node): return true
	for c in node.get_tree().get_nodes_in_group("cutscene"):
		if c.get("visible"): return true
	return false

## The player isn't in control: a cutscene, or a screen like the M-7 rig's is open.
static func busy(node: Node) -> bool:
	var player := node.get_tree().get_first_node_in_group("player") as Player
	return cutscene(node) or (player != null and not player.can_move)

func _ready() -> void:
	add_to_group("letterbox")
	layer = 9                # under the subtitles (10), over the world and its HUDs' glows
	for i in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		if i == 0: top = r
		else: bottom = r

func _process(delta: float) -> void:
	amount = move_toward(amount, target, delta * 1.6)
	var s := get_viewport().get_visible_rect().size
	var h := roundf(s.y * SHARE * smoothstep(0.0, 1.0, amount))
	top.position = Vector2.ZERO
	top.size = Vector2(s.x, h)
	bottom.position = Vector2(0, s.y - h)
	bottom.size = Vector2(s.x, h)
	visible = h > 0.0
