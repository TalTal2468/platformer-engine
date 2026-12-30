class_name SnowStake extends Node2D
## A measuring stake for the snow over the gap. From each one sees two of the fields. All three, and Astrid knows enough.
@export var number := 0
var player: Player
var prompt: WallSign
var before := true
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt = MiningState.prompt(self, "F - MEASURE THE SNOW", NodePath(), GroveKit.GLOW)
func read() -> bool: return Quests.flags.has("gap_snow%d" % number)
func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var near := player.can_move and not read() and player.is_on_floor() and player.global_position.distance_to(global_position) < 90.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before:
		Quests.flag("gap_snow%d" % number)
		var n := range(3).filter(func(i: int) -> bool: return Quests.flags.has("gap_snow%d" % i)).size()
		Field.notice.emit("THE SNOW OVER THE GAP   /   %d OF 3 STAKES READ" % n)
		if n == 3: Quests.flag("gap_snow")
		Sfx.play(self, ShipSfx.blip(760.0), -18.0)
		MiningState.say(self, ["Two fields from here. One's deep, one's nearly bare. Written down.", "From up here I can see the hollows, too. Written down.", "Seen from below, that snow hangs over us like a wave. Written down."][number], true)
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-110, -190)).round()
	queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(-6, -112, 12, 114), HillsKit.INK)
	for k in 8: draw_rect(Rect2(-4, -110 + k * 14, 8, 14), Color8(222, 82, 66) if k % 2 else Color8(244, 240, 230))
	draw_rect(Rect2(-14, -122, 28, 14), HillsKit.INK)
	draw_rect(Rect2(-12, -120, 24, 10), Color(0.45, 0.98, 0.86) if read() else HillsKit.AMBER)
	for q: Array in [[-18, -6, 36, 8], [-12, -10, 24, 4]]: draw_rect(Rect2(q[0], q[1], q[2], q[3]), Color8(232, 243, 251))
