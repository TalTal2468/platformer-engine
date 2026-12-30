class_name HeartTree extends Node2D
## The foot of the oldest tree. Its four lights come on one after the other as the HeartChain moves; when all of them are alight, F opens the heart.
var grove: Grove
var chain: HeartChain
var player: Player
var prompt: WallSign
var before := true
var clock := 0.0
var lit := PackedFloat32Array([0, 0, 0, 0])
var told := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = GroveKit.light()
	grove = owner as Grove
	chain = grove.get_node(grove.locks[0]) as HeartChain
	prompt = MiningState.prompt(self, "F - TOUCH THE HEART", NodePath(), GroveKit.SAP)

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null or absf(player.global_position.x - global_position.x) > 3200.0: return
	for i in 4: lit[i] = move_toward(lit[i], 1.0 if chain.stage > i or grove.finished else 0.0, delta / 1.6)
	var near := player.can_move and player.global_position.distance_to(global_position) < 110.0
	var ready := grove.all_locks() and not grove.finished
	var down := Input.is_action_pressed("interact")
	if near and not told and not ready and not grove.finished:
		told = true
		MiningState.say(self, "Four lights, and all four asleep. It's dry. It wants water, and there's only one root running in, from over there on the right.")
	if near and ready and down and not before:
		grove.film("heart", func() -> void:
			grove.done()
			GameState.add_coins(40)
			GameState.add_style(6)
			Field.notice.emit("HEAT CORE   /   +80 COINS   +12 STYLE")
			MiningState.say(self, "There's a hollow root behind the tree. It feels like it goes all the way back to the falls."))
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near and ready else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-110, -150)).round()
	queue_redraw()

func _draw() -> void:
	var to := to_local(chain.to_global(Vector2(-590, 10)))                       # the one root, along the ground
	GroveKit.cord(self, Vector2(40, 8), to, 0.0, Color8(62, 34, 34), 12.0)
	GroveKit.cord(self, Vector2(40, 8), to, 0.0, Color8(126, 62, 62), 6.0)
	var far := (lit[0] + lit[1] + lit[2] + lit[3]) / 4.0
	if far > 0.0: GroveKit.cord(self, to, Vector2(40, 8), 0.0, Color(GroveKit.SAP.lerp(GroveKit.GLOW, far), 0.7 + 0.3 * sin(clock * 3.0)), 6.0, 0.0, far)
	for i in 4:                                              # four lights at the foot
		var at := Vector2(-54 + i * 36, -30)
		var c: Color = [GroveKit.GLOW, Color(0.6, 0.95, 0.5), GroveKit.SAP, Color(0.95, 0.98, 0.8)][i]
		draw_rect(Rect2(at - Vector2(10, 10), Vector2(20, 20)), Color8(52, 30, 30))
		draw_rect(Rect2(at - Vector2(8, 8), Vector2(16, 16)), Color8(103, 55, 55).lerp(c, lit[i]))
		if lit[i] > 0.0: draw_rect(Rect2(at - Vector2(18, 18), Vector2(36, 36)), Color(c, 0.15 * lit[i]))
	if grove.finished: GroveFilm.draw_core(self, Vector2(0, -92 + 3.0 * sin(clock)), 0.55, 1.6)
