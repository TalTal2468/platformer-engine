class_name GorgeNook extends HillNook
## Two places in the gorge nobody has to find. SNOWMAN: somebody from ASTRA-4 had time for one. EAR: a bowl the builders cut into the
## rock, right where every sound in the hall comes together.
@export var ear := false
@export var glove := false             ## (up on the ridges, in the den)

func _process(delta: float) -> void:
	var was := said
	kind = Kind.CHAIR                                # (the hills' own door is not here)
	super(delta)
	if ear and said > was: if Crew.record("echo", "A bowl cut into the rock, as wide as my arms, high up in a hall full of fog. Put your head in it and you hear *the whole gorge*: every drop, every stone, and your own steps from a minute ago. They sat here and *listened*. For what, it doesn't say. The bowl points up the mountain."):
		Field.notice.emit("COPIED FOR IVO'S ARCHIVE")

func b(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)
func ball(at: Vector2, r: int, c: Color, low: Color, ink: Color) -> void:
	for pass_ in 2: for k in range(-r, r + 1):
		var w := roundf(sqrt(maxf(r * r - k * k, 0.0))) * 2.0 + (4.0 if pass_ == 0 else 0.0)
		if pass_ == 0: b(at.x - w, at.y + k * 2 - 2, w * 2.0, 6, ink)
		else: b(at.x - w, at.y + k * 2, w * 2.0, 2, c if k < r * 0.35 else low)

func _draw() -> void:
	var ink := Color8(44, 52, 74)
	if ear:
		for k in 4: b(-44 + k * 6, -8 - k * 8, 88 - k * 12, 8, Color8(104, 128, 164).darkened(k * 0.05))
		b(-46, -8, 92, 2, ink)
		ball(Vector2(0, -62), 16, Color8(134, 158, 192), Color8(100, 122, 158), ink)
		ball(Vector2(0, -62), 12, Color8(52, 64, 92), Color8(66, 82, 116), Color8(84, 104, 138))
		for i in 3:
			var u := fposmod(clock * 0.4 + i / 3.0, 1.0)
			var r := 22.0 * (1.0 - u)
			for k in 20: draw_rect(Rect2((Vector2(0, -62) + Vector2.from_angle(TAU * k / 20.0) * r).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.45, 1.0, 0.86, u))
		return
	if glove:
		for q: Array in [[-14, -12, 26, 12], [-18, -20, 6, 10], [-10, -20, 6, 10], [-2, -20, 6, 10], [8, -16, 10, 6]]: b(q[0] - 2, q[1] - 2, q[2] + 4, q[3] + 4, ink)
		for q: Array in [[-14, -12, 26, 12], [-18, -20, 6, 10], [-10, -20, 6, 10], [-2, -20, 6, 10], [8, -16, 10, 6]]: b(q[0], q[1], q[2], q[3], Color8(232, 122, 58))
		b(-14, -4, 26, 4, Color8(250, 226, 190)); b(-4, -10, 4, 4, ink); b(-16, -16, 2, 2, ink); b(0, -14, 2, 2, ink)
		return
	ball(Vector2(0, -20), 11, Color8(246, 251, 255), Color8(196, 216, 236), ink)
	ball(Vector2(0, -52), 8, Color8(246, 251, 255), Color8(196, 216, 236), ink)
	b(-18, -76, 36, 12, ink); b(-16, -74, 32, 10, Color8(232, 122, 58)); b(-12, -78, 24, 4, ink); b(-10, -76, 20, 4, Color8(250, 176, 110))      # a climbing helmet
	b(-10, -56, 20, 8, ink); b(-8, -54, 16, 4, Color8(255, 206, 110))                         # and a visor of amber glass
	for s: float in [-1.0, 1.0]: for k in 7: b(s * (18 + k * 3) - 1, -30 - k * 3, 4, 4, Color8(96, 70, 54))
	b(40, -56, 10, 10, ink); b(42, -54, 6, 6, Color8(124, 132, 148))                              # in its hand a mug
	for y: float in [-28, -18]: b(-2, y, 4, 4, ink)
