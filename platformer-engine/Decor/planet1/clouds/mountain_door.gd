class_name MountainDoor extends Node2D
## The door in the mountain: two slabs of stone with half a sun on each. When the last light of a day that somebody made last falls on them, they open.
## Behind them it goes on, but not today.
@export var of: NodePath
const INK := Color8(40, 48, 72)
var puzzle: GrovePuzzle
var player: Player
var prompt: WallSign
var open := 0.0
var clock := 0.0
var before := true
var said := 0
var first := true

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt = MiningState.prompt(self, "F - LOOK INSIDE", NodePath(), GroveKit.GLOW)

func _process(delta: float) -> void:
	if puzzle == null: puzzle = get_node_or_null(of) as GrovePuzzle
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if puzzle == null or player == null: return
	clock += delta
	if first and puzzle.solved: open = 1.0
	elif puzzle.solved and open < 1.0:
		if open == 0.0:
			Sfx.play_part(self, "stones_falling", -10.0, 0.2, 3.0, 0.55)
			MiningState.say(self, "It heard the evening come.", true)
		open = minf(open + delta * 0.32, 1.0)
		if int(clock * 20.0) % 3 == 0: Puff.burst(self, Vector2(randf_range(-80, 80), -4), Vector2(20, 4), 3, Color8(214, 228, 244), 0.8, Vector2(10, 60), 90.0, -30.0, Vector2(4, 10), 0.94)
	first = false
	var near := player.can_move and open == 1.0 and player.global_position.distance_to(global_position) < 90.0
	var down := Input.is_action_pressed("interact")
	if near and down and not before:
		MiningState.say(self, ["Steps. They go down, and there's warm air coming up. Something in there is still running.", "Not on my own, and not today. I've got no idea how deep that goes."][said % 2], true)
		said += 1
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-80, -290)).round()
	queue_redraw()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	b(-128, -264, 256, 266, INK); b(-122, -258, 244, 260, Color8(120, 140, 174)); b(-122, -258, 244, 8, Color8(172, 190, 216))
	for i in 8: b(-122, -228 + i * 30, 26, 3, Color8(84, 102, 138)); b(96, -214 + i * 30 if i < 7 else -4, 26, 3, Color8(84, 102, 138))
	b(-92, -228, 184, 230, Color8(14, 18, 34))
	for k in 7: b(-84 + k * 6, -12 - k * 16, 168 - k * 12, 14, Color(1.0, 0.72, 0.4, 0.10 + 0.035 * k + 0.02 * sin(clock * 1.6 + k)))      # steps, and a warm light down there
	var u := roundf(82.0 * smoothstep(0.0, 1.0, open) / 2.0) * 2.0
	for s: float in [-1.0, 1.0]:
		var x := (-92.0 - 0.0) if s < 0.0 else 0.0 + u
		var w := 92.0 - u
		if w < 4.0: continue
		b(x, -228, w, 230, INK); b(x + 2, -226, w - 4, 226, Color8(140, 160, 192)); b(x + 2, -226, w - 4, 4, Color8(186, 202, 224))
		for k in 6: b(x + 2, -190 + k * 34, w - 4, 2, Color8(108, 128, 162))
		var edge := x + w if s < 0.0 else x                                                          # half a sun, on the line of the sea
		for k in range(-10, 1):
			var r := minf(roundf(sqrt(110.0 - k * k)) * 4.0, w - 6.0)
			b(edge - r if s < 0.0 else edge, -110 + k * 4, r, 4, Color(1.0, 0.8, 0.45) if open > 0.0 else Color8(96, 114, 150))
		b(x + 6, -104, w - 12, 4, INK); b(x + 12, -94, w - 24, 4, INK)
