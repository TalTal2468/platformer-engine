class_name SunClimb extends Node2D
## The city's old race: from the sun stone (this node, in the plaza) up to the bell in the Sun Gate. F at the stone starts
## the clock, the bell stops it. The first ring pays, and so does the first fast one.

const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const GATE := preload("res://Assets/earth/cusco/gate.png")
const PAR := 40.0
const PRIZE := 20
const FAST := 30

@export var gate := Vector2(1700, -2760)  # the foot of the Sun Gate, from here

var player: Player
var prompt: WallSign
var over: Node2D
var running := false
var run := 0.0
var best := 0.0
var swing := 0.0                          # how hard the bell is going
var clock := 0.0
var rested := 0.0
var key_down := true

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -3
	player = get_tree().get_first_node_in_group("player") as Player
	over = Node2D.new()                       # the clock over the cadet
	over.name = "Fast"                        # (what GameState remembers the bonus by)
	over.z_as_relative = false
	over.z_index = 6
	over.draw.connect(draw_over)
	add_child(over)
	prompt = WallSign.new()
	prompt.text = "F - RACE TO THE BELL"
	prompt.accent = Color(1.0, 0.8, 0.35)
	prompt.position = Vector2(-108, -250)
	prompt.z_as_relative = false
	prompt.z_index = 5
	prompt.modulate.a = 0.0
	add_child(prompt)

func bell() -> Vector2: return gate + Vector2(0, -172)

func start() -> void:
	running = true
	run = 0.0
	Sfx.play_part(self, "start_chime", -12.0)
	Field.notice.emit("UP TO THE SUN GATE   /   %d SECONDS FOR THE BONUS" % int(PAR))

func _process(delta: float) -> void:
	clock += delta
	rested -= delta
	swing = move_toward(swing, 0.0, delta * 0.32)
	if player == null: return
	var me := player.global_position - global_position
	var near := player.can_move and me.length() < 90.0
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near and not (running and run < 3.0) else 0.0, delta * 6.0)
	var down := Input.is_action_pressed("interact")
	if near and down and not key_down: start()
	key_down = down
	if running and player.can_move:
		run += delta
		if run > 300.0:
			running = false
			Field.notice.emit("THE CLOCK RAN OUT   /   START AGAIN AT THE SUN STONE")
	if rested <= 0.0 and player.can_move and (me + Vector2(0, -25)).distance_to(bell()) < 62.0: ring()
	queue_redraw()
	over.queue_redraw()

func ring(loud := -7.0) -> void:
	rested = 1.4
	swing = 1.0
	Sfx.play_part(self, "start_chime", loud, 0.0, 0.0, 0.55)
	Puff.burst(self, global_position + bell(), Vector2(30, 24), 30, Color(1.0, 0.85, 0.4), 1.1, Vector2(80, 260), 180.0, 140.0, Vector2(3, 6), 0.9)
	if not running: return
	running = false
	best = run if best <= 0.0 else minf(best, run)
	var pay := 0
	if GameState.take(self): pay += PRIZE
	Quests.solved(self, "THE SUN CLIMB")
	if run <= PAR and GameState.take(over): pay += FAST
	if pay > 0: GameState.add_coins(pay)
	Field.notice.emit("%.1f SECONDS   /   %s" % [run, "+%d COINS" % pay if pay > 0 else ("INSIDE THE BONUS TIME" if run <= PAR else "BONUS UNDER %d" % int(PAR))])
	for i in 5: Puff.burst(self, global_position + gate + Vector2(-240 + i * 120, -60), Vector2(20, 10), 16, [Color8(214, 60, 96), Color8(250, 184, 64), Color8(48, 160, 164), Color8(236, 112, 56), Color8(118, 80, 168)][i], 1.8, Vector2(260, 520), 24.0, 420.0, Vector2(4, 7), 1.0)

func word(on: Node2D, at: Vector2, s: String, c: Color) -> void:
	on.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0, 0, 0.05, 0.6))
	on.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c)

func _draw() -> void:
	# the sun stone: gold rays that run round it
	draw_rect(Rect2(-44, -14, 88, 14), Color8(134, 124, 130))
	draw_rect(Rect2(-44, -14, 88, 4), Color8(222, 210, 192))
	Pix.disc(self, Vector2(0, -74), 62, Color8(84, 78, 92))
	Pix.disc(self, Vector2(-2, -76), 58, Color8(176, 164, 158))
	Pix.disc(self, Vector2(0, -74), 38, Color8(150, 92, 40))
	Pix.disc(self, Vector2(-2, -76), 34, Color8(220, 156, 58))
	Pix.disc(self, Vector2(0, -74), 14, Color8(255, 246, 196))
	for k in 12:
		var d := Vector2.from_angle(k * PI / 6.0 - PI / 2.0)
		var on := (int(clock * 6.0) % 12 == k) if not running else k < int(run * 12.0 / PAR) + 1
		Pix.line(self, Vector2(0, -74) + d * 43.0, Vector2(0, -74) + d * 54.0, Color8(255, 240, 170) if on else Color8(180, 118, 48), 4.0)
	draw_rect(Rect2(66, -106, 154, 68), Color8(46, 32, 54))          # the board
	draw_rect(Rect2(66, -106, 154, 4), Color8(255, 212, 108))
	for x in [80, 198]: draw_rect(Rect2(x, -38, 8, 38), Color8(120, 78, 60))
	word(self, Vector2(78, -78), "SUN CLIMB", Color(1.0, 0.93, 0.78))
	word(self, Vector2(78, -52), "BEST %.1f" % best if best > 0.0 else "BONUS %d S" % int(PAR), Color(1.0, 0.8, 0.45))
	# the gate, and the bell in it
	draw_texture_rect(GATE, Rect2(gate + Vector2(-200, -340), Vector2(400, 340)), false)
	var hang := gate + Vector2(0, -222)
	for i in 22:                                                       # in slices, the lower the further it swings
		var y := i * 4.0
		var x := roundf(swing * sin(clock * 6.5) * y * 0.32 / 2.0) * 2.0
		var w: float = 4.0 if i < 5 else (20.0 + sqrt(float(i - 5)) * 8.0 + (8.0 if i > 18 else 0.0))
		var at := hang + Vector2(x, y)
		if i == 21:
			draw_rect(Rect2(at + Vector2(-8 + x * 0.3, 0), Vector2(16, 10)), Color8(150, 92, 40))
			continue
		draw_rect(Rect2(at + Vector2(-w / 2.0, 0), Vector2(w, 4)), Color8(120, 86, 70) if i < 5 else (Color8(255, 212, 108) if i in [10, 19, 20] else Color8(220, 156, 58)))
		if i >= 5:
			draw_rect(Rect2(at + Vector2(-w / 2.0 + 4, 0), Vector2(6, 4)), Color8(255, 246, 196))
			draw_rect(Rect2(at + Vector2(w / 2.0 - 10, 0), Vector2(10, 4)), Color8(150, 92, 40))
	if swing > 0.0:
		for k in 24: draw_rect(Rect2((bell() + Vector2.from_angle(k * TAU / 24.0) * (50.0 + (1.0 - swing) * 420.0)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(1.0, 0.92, 0.6, swing * 0.7))

func draw_over() -> void:
	if not running: return
	var me := player.global_position - global_position
	word(over, me + Vector2(-24, -84), "%.1f" % run, Color(1.0, 0.95, 0.8) if run <= PAR else Color(1.0, 0.6, 0.5))
