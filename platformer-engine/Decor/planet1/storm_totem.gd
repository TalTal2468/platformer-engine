class_name StormTotem extends Node2D
## The totem on the far side of the storm canyon. It blazes while the storm rages: it is what keeps it going. A
## small company mark is stamped on its base. Coming up to it, the player remarks on the mark (a subtitle);
## pressing F at it shuts it down, and the storm with it (StormCanyon.calm).

@export var canyon: NodePath
@export_multiline var seen_line := "A company mark, stamped on the base? So this belongs to someone. Some company I've never heard of."
@export_multiline var off_line := "It went dead... and so did the storm."
@export var speaker := "CADET"

const REACH := 70.0
const SEE := 220.0
const MARK := Color8(232, 138, 56)       # the company's orange: nothing like the builders' cyan
const PLATE := Color8(60, 66, 66)

var totem: Totem
var prompt: WallSign
var player: Player
var seen := false
var done := false
var key_was_down := false
var flash := 0.0
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	totem = Totem.new()
	totem.index = 0
	totem.show_behind_parent = true           # the company plate goes on top of it
	add_child(totem, false, Node.INTERNAL_MODE_FRONT)
	prompt = WallSign.new()
	prompt.modulate.a = 0.0
	prompt.accent = Totem.COLORS[0]
	prompt.z_index = 7
	prompt.z_as_relative = false
	prompt.top_level = true
	add_child(prompt, false, Node.INTERNAL_MODE_FRONT)
	player = get_tree().get_first_node_in_group("player") as Player

func storm() -> StormCanyon:
	return get_node_or_null(canyon) as StormCanyon

func _process(delta: float) -> void:
	clock += delta
	flash = move_toward(flash, 0.0, delta * 1.5)
	var c := storm()
	totem.lit = c != null and (c.raging or c.rising)
	if player == null: return
	var d := (player.global_position + Vector2(0, -24)).distance_to(global_position + Vector2(0, -50))
	if not seen and d < SEE:
		seen = true
		say(seen_line)
	var can := not done and totem.lit and d < REACH
	var down := InputMap.has_action("interact") and Input.is_action_pressed("interact")
	if can and down and not key_was_down: shut_down()
	key_was_down = down
	if can and prompt.text != "F - SHUT DOWN": prompt.text = "F - SHUT DOWN"
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if can else 0.0, delta * 6.0)
	prompt.global_position = global_position + Vector2(-64, -170)
	queue_redraw()

func shut_down() -> void:
	done = true
	flash = 1.0
	storm().calm()
	say(off_line)

func say(text: String) -> void:
	var narrator := get_tree().get_first_node_in_group("narrator") as Narrator
	if narrator == null or text == "": return
	var line := VoiceLine.new()
	line.speaker = speaker
	line.text = text
	narrator.say(line)

## The company mark on the base: a small stamped plate with a ringed triangle, and the burst of light when it dies.
func _draw() -> void:
	var at := Vector2(-9, -26)
	draw_rect(Rect2(at, Vector2(18, 14)), PLATE)
	draw_rect(Rect2(at, Vector2(18, 14)), Color8(34, 38, 38), false, 1.0)
	var c := at + Vector2(9, 7)
	draw_arc(c, 5.0, 0.0, TAU, 12, MARK, 1.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 2), c + Vector2(-3, 2)]), MARK)
	if flash > 0.0:
		draw_circle(Vector2(0, -60), 30.0 + (1.0 - flash) * 90.0, Color(Totem.COLORS[0], flash * 0.5))
