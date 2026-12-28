class_name DiveTank extends Node2D
## ARRO's training tank, sunk into the deck: this node is its top left corner. Under water the suit's air runs, as on
## TRITUS (so the Suit Works' upgrades can be tried here); run out, and the tank lifts the cadet to the surface. F at the
## board starts a dive: eight rings against the clock. The first finish pays, and so does the first fast one.

const ART := preload("res://Assets/earth/cape/tank.png")
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const SIZE := Vector2(1000, 780)
const TOP := 12.0                        # the water, below the deck
const AIR := 22.0
const PAR := 11.0
const PRIZE := 15
const FAST := 20
const RINGS := [Vector2(180, 150), Vector2(330, 330), Vector2(170, 560), Vector2(420, 690), Vector2(640, 640), Vector2(860, 480), Vector2(660, 330), Vector2(840, 130)]
const WATER := Color(0.16, 0.5, 0.66)

@export var board := Vector2(-110, 0)    # where the start board stands

var player: Player
var air := AIR
var lifting := false
var next := -1                           # the ring to go through; under 0: no dive on
var run := 0.0
var best := 0.0
var clock := 0.0
var key_down := true
var last := Vector2.ZERO
var over: Node2D
var prompt: WallSign
var told := false

func _ready() -> void:
	add_to_group("suit_reserve")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -3
	player = get_tree().get_first_node_in_group("player") as Player
	var water := SwimWater.new()
	water.size = SIZE - Vector2(28, 28)
	water.position = Vector2(14, TOP)
	add_child(water)
	over = Node2D.new()                      # the water in front of the cadet, the rings, the air
	over.z_as_relative = false
	over.z_index = 5
	over.draw.connect(draw_over)
	over.name = "Fast"                       # (what GameState remembers the bonus by)
	add_child(over)
	prompt = WallSign.new()
	prompt.text = "F - START THE DIVE"
	prompt.accent = Color(0.4, 0.9, 1.0)
	prompt.position = board + Vector2(-96, -168)
	prompt.z_as_relative = false
	prompt.z_index = 5
	prompt.modulate.a = 0.0
	add_child(prompt)

func wet() -> bool:
	if player == null or not player.in_water: return false
	return Rect2(global_position, SIZE).has_point(player.global_position + Vector2(0, -25))

## Air from the cadet's own kit (see Field).
func suit_refill(share: float) -> bool:
	if not wet(): return false
	air = minf(air + AIR * share, AIR)
	return true

func start() -> void:
	next = 0
	run = 0.0
	Sfx.play_part(self, "start_chime", -12.0)
	Field.notice.emit("THROUGH ALL EIGHT RINGS   /   %d SECONDS FOR THE BONUS" % int(PAR))

func _process(delta: float) -> void:
	clock += delta
	if player == null: return
	var me := player.global_position + Vector2(0, -25) - global_position
	var near := player.can_move and next < 0 and (player.global_position - global_position).distance_to(board) < 90.0
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	var down := Input.is_action_pressed("interact")
	if near and down and not key_down: start()
	key_down = down
	if wet() and me.y > TOP + 40.0:
		if not lifting: air = maxf(air - delta * Field.drain(), 0.0)
		if air <= 0.0 and not lifting:
			lifting = true
			next = -1
			Field.notice.emit("OUT OF AIR   /   THE TANK LIFTS YOU UP")
	else:
		air = minf(air + AIR * 0.7 * Field.refill() * delta, AIR)
		lifting = false
	if next >= 0: dive(delta, me)
	last = me
	over.queue_redraw()
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if lifting and wet(): player.velocity.y = -340.0

func dive(delta: float, me: Vector2) -> void:
	run += delta
	var c: Vector2 = RINGS[next]
	if Geometry2D.get_closest_point_to_segment(c, last, me).distance_to(c) < 46.0:
		Puff.burst(self, c, Vector2(20, 20), 18, Color(0.7, 1.0, 1.0), 0.6, Vector2(60, 180), 180.0, -60.0, Vector2(3, 6), 0.8)
		Sfx.play(self, preload("res://Assets/Sounds/drone_scan.wav"), -18.0)
		next += 1
		if next >= RINGS.size(): done()
	elif run > 90.0 or not Rect2(Vector2(-500, -400), SIZE + Vector2(1000, 800)).has_point(me):
		next = -1
		Field.notice.emit("DIVE OVER   /   TRY AGAIN AT THE BOARD")

func done() -> void:
	next = -1
	best = run if best <= 0.0 else minf(best, run)
	var pay := 0
	if GameState.take(self): pay += PRIZE
	Quests.solved(self, "THE DIVE TANK")
	if run <= PAR and GameState.take(over): pay += FAST
	if pay > 0: GameState.add_coins(pay)
	Sfx.play_part(self, "start_chime", -8.0, 0.0, 0.0, 1.2)
	Field.notice.emit("%.1f SECONDS   /   %s" % [run, "+%d COINS" % pay if pay > 0 else ("INSIDE THE BONUS TIME" if run <= PAR else "BONUS UNDER %d" % int(PAR))])

func word(on: Node2D, at: Vector2, s: String, fs: int, c: Color) -> void:
	on.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0.05, 0.6 * c.a))
	on.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func _draw() -> void:
	draw_texture_rect(ART, Rect2(Vector2.ZERO, SIZE), false)
	draw_rect(Rect2(14, 0, SIZE.x - 28, TOP), Color8(24, 34, 62))                        # the tank's back wall, over the water
	for x in range(20, int(SIZE.x) - 30, 40): draw_rect(Rect2(x, 2, 24, 4), Color(0.43, 0.9, 0.89))
	# the board
	draw_rect(Rect2(board.x - 74, -130, 148, 92), Color8(24, 30, 58))
	draw_rect(Rect2(board.x - 74, -130, 148, 4), Color(0.4, 0.9, 1.0))
	for s: float in [-1.0, 1.0]: draw_rect(Rect2(board.x + s * 56 - 4, -40, 8, 40), Color8(150, 160, 196))
	word(self, Vector2(board.x - 62, -104), "DIVE TANK", 20, Color(0.9, 0.97, 1.0))
	word(self, Vector2(board.x - 62, -80), "8 RINGS", 20, Color(0.5, 0.85, 1.0))
	word(self, Vector2(board.x - 62, -54), "BEST %.1f" % best if best > 0.0 else "BONUS %d S" % int(PAR), 20, Color(1.0, 0.8, 0.45))

func draw_over() -> void:
	over.draw_rect(Rect2(14, TOP, SIZE.x - 28, SIZE.y - 28 - TOP + 12), Color(WATER, 0.26))
	for i in 5:                                                # light coming down through it
		var x := 90.0 + i * 190.0 + sin(clock * 0.4 + i) * 24.0
		for k in 14: over.draw_rect(Rect2(roundf((x - k * 9.0) / 4.0) * 4.0, TOP + 8 + k * 32, 56 + k * 5, 32), Color(0.8, 1.0, 1.0, 0.05 * (1.0 - k / 14.0)))
	for i in range(0, int(SIZE.x - 28), 8):                      # the surface
		var h := roundf(sin(i * 0.05 + clock * 2.0) + sin(i * 0.023 - clock * 1.4)) * 2.0
		over.draw_rect(Rect2(14 + i, TOP + h, 8, 4), Color(0.85, 1.0, 1.0, 0.85))
	for i in RINGS.size():
		var on := i == next
		if next >= 0 and i < next: continue
		var c: Color = Color(1.0, 0.8, 0.35) if on else Color(0.5, 0.9, 1.0, 0.5 if next >= 0 else 0.28)
		var r := 44.0 + (3.0 * sin(clock * 6.0) if on else 0.0)
		for k in 40: over.draw_rect(Rect2(((RINGS[i] + Vector2.from_angle(k * TAU / 40.0) * r) / 2.0).floor() * 2.0 - Vector2(3, 3), Vector2(6, 6)), c.lightened(0.5) if k % 10 == int(clock * 8.0) % 10 and on else c)
		if next >= 0: word(over, RINGS[i] + Vector2(-5, 7), str(i + 1), 20, c)
	if next >= 0:
		var me := player.global_position - global_position + Vector2(-24, -84)
		word(over, me, "%.1f" % run, 20, Color(1.0, 0.95, 0.8) if run <= PAR else Color(1.0, 0.6, 0.5))
	if wet() and air < AIR - 0.5:                               # the air left, over the cadet
		var at := (player.global_position - global_position + Vector2(-32, -78)).round()
		over.draw_rect(Rect2(at - Vector2(2, 2), Vector2(68, 10)), Color(0.04, 0.07, 0.14, 0.85))
		over.draw_rect(Rect2(at, Vector2(roundf(64.0 * air / AIR), 6)), Color(0.45, 0.9, 1.0) if air > AIR * 0.3 else Color(1.0, 0.45, 0.4))
