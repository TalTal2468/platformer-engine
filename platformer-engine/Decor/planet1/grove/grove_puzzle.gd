class_name GrovePuzzle extends Node2D
## A room's puzzle in the grown wood. Once solved it stays solved, on later visits too. The TrunkGate after it looks at `solved`.

signal done
@export var title := "THE CAPS"
@export_multiline var goal := ""
## What the cadet says on first coming near, and, later, when it isn't going well.
@export_multiline var first_line := ""
@export var hints: Array[String] = []
@export var room := Rect2(-600, -700, 1200, 900)       ## around the node: where the cadet is working on this one

var solved := false
var player: Player
var clock := 0.0
var fails := 0
var told := -1
var prompt: WallSign
var prompt_at := Vector2.ZERO
var prompt_on := false
var down_before := true
var glow: Node2D
var near_zoom := 0.0                    # how the camera was before widen()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	process_physics_priority = 10
	prompt = MiningState.prompt(self, "F - ", NodePath(), GroveKit.GLOW)
	glow = Node2D.new()
	glow.material = GroveKit.light()
	glow.z_index = 3
	glow.draw.connect(draw_glow)
	add_child(glow, false, Node.INTERNAL_MODE_BACK)
	player = get_tree().get_first_node_in_group("player") as Player
	set_up()
	if GroveKit.solved(name):
		solved = true
		restore()

func set_up() -> void: pass
func restore() -> void: pass
func work(_delta: float) -> void: pass
func draw_glow() -> void: pass
func inside() -> bool: return player != null and Rect2(room.position + global_position, room.size).has_point(player.global_position)
func parts(kind: Variant) -> Array: return get_children().filter(func(n: Node) -> bool: return is_instance_of(n, kind))

func _physics_process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
		return
	if absf(player.global_position.x - global_position.x - room.get_center().x) > room.size.x / 2.0 + 1500.0: return
	clock += delta
	prompt_on = false
	if told < 0 and inside() and player.can_move:
		told = 0
		if first_line != "" and not solved and not GameState.grove.get("seen", {}).has(name):
			GroveKit.keep("seen", name)
			MiningState.say(self, first_line)
	work(delta)
	down_before = Input.is_action_pressed("interact")
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if prompt_on else 0.0, delta * 8.0)
	prompt.global_position = (prompt_at - Vector2(prompt_wide() / 2.0, 0)).round()
	glow.queue_redraw()
	queue_redraw()

## The camera takes in more while `on`, and goes back after.
func widen(on: bool, zoom: float, delta: float) -> void:
	if on and near_zoom == 0.0: near_zoom = player.base_zoom
	if near_zoom == 0.0: return
	player.base_zoom = move_toward(player.base_zoom, zoom if on else near_zoom, delta * 0.25)
	if not on and is_equal_approx(player.base_zoom, near_zoom): near_zoom = 0.0

func prompt_wide() -> float: return PixelUI.font().get_string_size(prompt.text, HORIZONTAL_ALIGNMENT_LEFT, -1, prompt.font_size).x + 20.0

## Shows a key prompt at a place this frame. True when it was just pressed.
func ask(words: String, at: Vector2) -> bool:
	if not player.can_move or player.is_dead: return false
	prompt_on = true
	prompt_at = at
	if prompt.text != "F - " + words: prompt.text = "F - " + words
	return Input.is_action_pressed("interact") and not down_before

## It went wrong once more: every third time the next hint.
func failed() -> void:
	fails += 1
	if fails % 3 == 0 and told < hints.size():
		MiningState.say(self, hints[told])
		told += 1

func finish() -> void:
	if solved: return
	solved = true
	GroveKit.keep("solved", name)
	Quests.solved(self, title)
	GroveKit.chime(self, -9.0)
	Puff.burst(self, to_local(player.global_position + Vector2(0, -30)), Vector2(30, 30), 26, GroveKit.GLOW, 0.8, Vector2(40, 150), 180.0, 0.0, Vector2(2, 4), 0.85)
	done.emit()

## For Ojos: what this is and what comes next (see PuzzleEye).
func eye() -> Dictionary: return {}
