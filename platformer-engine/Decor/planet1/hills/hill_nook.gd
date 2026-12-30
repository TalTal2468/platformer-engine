class_name HillNook extends Node2D
## Two places nobody has to find. NICHE: a small door the builders cut, with a mountain in it and a smaller one, lit, inside that:
## it goes into Ivo's archive. CHAIR: where somebody from ASTRA-4 sat and looked at the view.
enum Kind {NICHE, CHAIR}
@export var kind := Kind.NICHE
@export var words: Array[String] = []
var player: Player
var prompt: WallSign
var before := true
var said := 0
var found := false
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt = MiningState.prompt(self, "F - LOOK CLOSER", NodePath(), GroveKit.GLOW)

func _process(delta: float) -> void:
	clock += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var near := player.can_move and player.global_position.distance_to(global_position) < 90.0
	if near and not found:
		found = true
		Quests.secret(self)
	var down := Input.is_action_pressed("interact")
	if near and down and not before and not words.is_empty():
		MiningState.say(self, words[said % words.size()], true)
		said += 1
		if kind == Kind.NICHE: if Crew.record("hill", "A door cut into the rock, no higher than my knee. Inside stands a mountain made of stone, and it is *this* mountain. There is a hole in its side. In the hole stands a smaller one, and that one is lit.".replace("*", "")):
			Field.notice.emit("COPIED FOR IVO'S ARCHIVE")
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-80, -170)).round()
	if absf(player.global_position.x - global_position.x) < 1300.0: queue_redraw()

func _draw() -> void:
	if kind == Kind.NICHE:
		HillsKit.picture(self, Rect2(96, 64, 48, 64), Vector2(0, 2))
		for r: float in [16.0, 30.0]: draw_rect(Rect2(-r, -34 - r, r * 2, r * 2), Color(0.45, 1.0, 0.86, 0.1 + 0.05 * sin(clock * 1.7)))
	else:
		HillsKit.picture(self, Rect2(40, 62, 48, 42), Vector2(0, 2))
		HillsKit.camp(self, HillsKit.FLAGS[int(clock * 6.0) % 3], Vector2(-86, 2))
