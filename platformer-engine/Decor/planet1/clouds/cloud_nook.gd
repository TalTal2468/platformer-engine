class_name CloudNook extends HillNook
## Two places above the clouds nobody has to find. TABLET: under the stone that moves the cloud, where one only gets when it is all the way
## down; it goes into Ivo's archive. ANGELS: four people lay down in the snow here.
@export var angels := false
@export var up := Vector2.ZERO               ## a rope from here up to there (from the node; none: zero)
var rope: WallSign
var pulled := true

func _process(delta: float) -> void:
	var was := said
	kind = Kind.CHAIR
	super(delta)
	if not angels and said > was: if Crew.record("cloud", "Under the stone that moves the clouds, where you only get when they're *all the way down*: a row of seven mountains cut into the wall. Round each lies a ring for the cloud, every one at a different height. I counted the marks under them. They didn't *watch* the weather here. They *set* it, one mountain at a time, for years. And the seventh ring isn't finished."):
		Field.notice.emit("COPIED FOR IVO'S ARCHIVE")
	if up == Vector2.ZERO or player == null: return
	if rope == null: rope = MiningState.prompt(self, "F - UP THE ROPE", NodePath(), GroveKit.GLOW)
	var near := player.can_move and player.is_on_floor() and player.global_position.distance_to(to_global(Vector2(up.x + 80.0, 0))) < 60.0
	var down := Input.is_action_pressed("interact")
	if near and down and not pulled: player.global_position = to_global(up)
	pulled = down
	rope.modulate.a = move_toward(rope.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	rope.global_position = (to_global(Vector2(up.x + 80.0, 0)) + Vector2(-70, -110)).round()

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	if angels:
		for i in 4:
			var x := -150.0 + i * 100.0 + (14.0 if i == 2 else 0.0)
			var s := Color8(168, 192, 224)
			b(x - 6, -4, 12, 6, s); b(x - 30, -2, 60, 4, s); b(x - 36, -6, 12, 4, s); b(x + 24, -6 - (6 if i == 2 else 0), 12, 4, s); b(x - 18, 2, 10, 4, s); b(x + 8, 2, 10, 4, s)
		b(196, -30, 8, 32, HillsKit.INK); b(198, -28, 4, 30, Color8(150, 108, 80)); b(200, -30, 26, 14, HillsKit.INK); b(202, -28, 22, 10, Color8(232, 122, 58))
		return
	var ink := Color8(40, 48, 72)
	b(-124, -132, 248, 96, ink); b(-120, -128, 240, 88, Color8(112, 132, 166)); b(-120, -128, 240, 4, Color8(158, 176, 206))
	for i in 7:
		var x := -100.0 + i * 33.0
		for k in 7: b(x - k * 2, -110 + k * 8, 2 + k * 4, 8, Color8(76, 92, 126))
		var y: float = -100.0 + [30, 12, 38, 20, 6, 26, 34][i]
		var lit := 0.55 + 0.35 * sin(clock * 1.4 + i)
		b(x - 14, y, 28 if i < 6 else 12, 4, Color(0.45, 1.0, 0.86, lit))
		for k in [5, 2, 7, 4, 1, 3, 6][i]: b(x - 12 + k * 4, -48, 2, 6, ink)
	if up != Vector2.ZERO: for k in 13: b(up.x + 80.0 + roundf(sin(k * 0.6 + clock) * 1.2) * 2.0, -k * 38.0 - 34.0, 4, 38, Color8(232, 122, 58) if k % 2 else Color8(250, 214, 170))
	if up != Vector2.ZERO:                                             # it hangs from an iron arm up on the edge
		b(up.x + 16, up.y - 34, 12, 40, Color8(44, 40, 52)); b(up.x + 18, up.y - 32, 8, 38, Color8(150, 104, 80)); b(up.x + 16, up.y - 40, 74, 10, Color8(44, 40, 52)); b(up.x + 18, up.y - 38, 70, 6, Color8(196, 144, 104))
