@tool
class_name HillsProp extends Node2D
## Small things in the foothills, standing on their node.
enum What {SIGN, FLAG, CRATES, BURROW, FLOWER, BOULDER, CAIRN}
@export var what := What.FLOWER
@export var kind := 0
@export var flip := false
@export_multiline var words := ""              ## what is on a sign
const FROM := [Rect2(0, 0, 32, 40), Rect2(32, 0, 24, 40), Rect2(112, 0, 40, 40), Rect2(152, 20, 40, 20), Rect2(0, 44, 13, 14), Rect2(194, 0, 62, 40), Rect2(144, 68, 32, 44)]
var prompt: WallSign
var player: Player
var before := true

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(words != "" and not Engine.is_editor_hint())
	if is_processing(): prompt = MiningState.prompt(self, "F - READ", NodePath(), HillsKit.AMBER)

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var near := player.can_move and player.global_position.distance_to(global_position) < 64.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before: MiningState.say(self, words, true)
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-50, -130)).round()

func _draw() -> void:
	var r: Rect2 = FROM[what]
	if what == What.FLOWER: r.position.x += kind * 14.0
	if what == What.SIGN: HillsKit.camp(self, HillsKit.SIGN, Vector2(0, 2), Color.WHITE, 1.5)
	elif what == What.FLAG: HillsKit.camp(self, HillsKit.FLAGS[0], Vector2(14, 2))
	elif what == What.CRATES: HillsKit.camp(self, HillsKit.CRATES, Vector2(0, 2))
	else: HillsKit.picture(self, r, Vector2(0, 2), flip)
