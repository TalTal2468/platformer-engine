class_name SunRun extends Node2D
## Solhara's sun tower (this node: its foot in the sand) and the race to it, against the falcon. F at the falcon's perch lets
## it off; whoever is on the deck under the crown first has won. The crown then lights the whole city up for a moment.

const ART := preload("res://Assets/earth/solhara/tower.png")
const BIRD := preload("res://Assets/earth/solhara/falcon.png")
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const PAR := 18.0                           # how long the falcon takes
const PRIZE := 20
const FAST := 30
const DECK := -1020.0                       # from its foot
const CROWN := Vector2(0, -1130)

@export var perch := Vector2(620, 0)        # the falcon's post in the plaza (world)
@export var course: Array[Vector2] = []     # the way it flies (world)

var player: Player
var over: Node2D
var prompt: WallSign
var clock := 0.0
var running := false
var run := 0.0
var best := 0.0
var won := 0                                # how often it was beaten
var glory := 0.0
var fly := 0.0                              # how far along its course the falcon is (0 .. 1)
var home := 0.0                             # on its way back (s)
var length := 0.0
var key_down := true

func _ready() -> void:
	add_to_group("sun_run")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -5
	var deck := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(304, 14)
	shape.shape = rect
	shape.position = Vector2(0, DECK + 7)
	shape.one_way_collision = true
	deck.add_child(shape)
	add_child(deck)
	over = Node2D.new()
	over.name = "Fast"                        # (what GameState remembers the bonus by)
	over.z_as_relative = false
	over.z_index = 6
	over.draw.connect(draw_over)
	add_child(over)
	prompt = WallSign.new()
	prompt.text = "F - RACE THE FALCON"
	prompt.accent = Color(1.0, 0.82, 0.45)
	prompt.position = perch - global_position + Vector2(-104, -186)
	prompt.z_as_relative = false
	prompt.z_index = 5
	prompt.modulate.a = 0.0
	add_child(prompt)
	for i in course.size() - 1: length += course[i].distance_to(course[i + 1])

## Where the falcon is, this far along.
func on_course(u: float) -> Vector2:
	var left := clampf(u, 0.0, 1.0) * length
	for i in course.size() - 1:
		var d := course[i].distance_to(course[i + 1])
		if left <= d: return course[i].lerp(course[i + 1], left / d)
		left -= d
	return course[-1]

func bird() -> Vector2:
	if home > 0.0: return course[-1].lerp(perch + Vector2(0, -104), smoothstep(0.0, 1.0, 1.0 - home / 7.0)) + Vector2(0, -420.0 * sin(PI * home / 7.0))
	return (on_course(fly) + Vector2(0, 8.0 * sin(clock * 3.0))) if fly > 0.0 else perch + Vector2(0, -104)

func _process(delta: float) -> void:
	clock += delta
	glory = maxf(glory - delta, 0.0)
	if home > 0.0:
		home = maxf(home - delta, 0.0)
		if home <= 0.0: fly = 0.0
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var near := player.can_move and not TraderStop.at_counter and player.global_position.distance_to(perch) < 90.0
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near and not (running and run < 3.0) else 0.0, delta * 6.0)
	var down := Input.is_action_pressed("interact")
	if near and down and not key_down: start()
	key_down = down
	if running and player.can_move:
		run += delta
		if fly < 1.0 and run >= PAR: Field.notice.emit("THE FALCON IS THERE   /   GO ON, IT WAITS FOR YOU")
		fly = minf(run / PAR, 1.0)
		if run > 300.0:
			running = false
			home = 7.0
			Field.notice.emit("THE FALCON GOT BORED   /   START AGAIN IN THE PLAZA")
	var me := player.global_position - global_position
	if running and player.can_move and absf(me.x) < 150.0 and absf(me.y - DECK) < 8.0 and player.is_on_floor(): finish()
	queue_redraw()
	over.queue_redraw()

func start() -> void:
	running = true
	run = 0.0
	home = 0.0
	fly = 0.0001
	Sfx.play_part(self, "start_chime", -12.0)
	Field.notice.emit("TO THE SUN TOWER   /   DASH THROUGH THE RINGS")

func finish() -> void:
	running = false
	glory = 9.0
	home = 7.0
	Sfx.play_part(self, "start_chime", -8.0, 0.0, 0.0, 0.8)
	var sky := get_tree().get_first_node_in_group("desert_sky") as DesertSky
	if sky: sky.surge = 1.0
	for i in 9: Puff.burst(self, global_position + CROWN + Vector2(-560 + i * 140, -60 - 90 * (i % 3)), Vector2(8, 8), 26, [Color8(255, 206, 120), Color8(84, 240, 226), Color8(255, 128, 150)][i % 3], 1.8, Vector2(120, 380), 180.0, 160.0, Vector2(3, 6), 0.9)
	best = run if best <= 0.0 else minf(best, run)
	var first := run <= PAR
	won += int(first)
	var pay := 0
	if GameState.take(self): pay += PRIZE
	Quests.solved(self, "THE FALCON RACE")
	if first and GameState.take(over): pay += FAST
	if pay > 0: GameState.add_coins(pay)
	Field.notice.emit("%s %.1f S   /   %s" % ["YOU BEAT IT BY" if first else "IT BEAT YOU BY", absf(PAR - run), "+%d COINS" % pay if pay > 0 else "YOUR TIME %.1f" % run])

func word(on: Node2D, at: Vector2, s: String, c: Color) -> void:
	on.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0, 0, 0.05, 0.6))
	on.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c)

static func falcon(c: CanvasItem, at: Vector2, clock_: float, k: float, left := false, beat := true) -> void:
	var frame := int(clock_ * 9.0) % 4 if beat and fposmod(clock_, 3.0) < 1.7 else 3
	c.draw_set_transform(at.snapped(Vector2(2, 2)), 0.0, Vector2(-k if left else k, k))
	c.draw_texture_rect_region(BIRD, Rect2(-24, -17, 48, 32), Rect2(frame * 48, 0, 48, 32))
	c.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_texture_rect(ART, Rect2(-170, -1280, 340, 1280), false)
	var hot := 1.0 if glory > 0.0 else 0.35 + 0.15 * sin(clock * 2.0)       # the sun it has caught
	for k in 5: Pix.disc(self, CROWN, 30.0 + k * (16.0 + 14.0 * minf(glory, 1.0)), Color(1.0, 0.8, 0.42, 0.05 + 0.07 * hot), 4.0)
	Pix.disc(self, CROWN, 30.0, Color8(255, 176, 84), 2.0)
	Pix.disc(self, CROWN + Vector2(-2, -2), 24.0, Color8(255, 222, 140), 2.0)
	Pix.disc(self, CROWN + Vector2(-6, -6), 12.0, Color8(255, 250, 226), 2.0)
	for i in 10:
		var d := Vector2.from_angle(clock * 0.6 + i * TAU / 10.0)
		Pix.line(self, CROWN + d * 38.0, CROWN + d * (48.0 + 90.0 * minf(glory, 1.0) + 4.0 * sin(clock * 5.0 + i)), Color(1.0, 0.86, 0.5, 0.8), 4.0)
	if glory > 0.0: for k in 4: draw_rect(Rect2(-10 - k * 14, CROWN.y - 2400, 20 + k * 28, 2380), Color(1.0, 0.86, 0.5, 0.1 * minf(glory, 1.0)))
	var p := perch - global_position                                          # the perch, and the board by it
	draw_rect(Rect2(p.x - 5, p.y - 84, 10, 84), Color8(150, 92, 40))
	draw_rect(Rect2(p.x - 5, p.y - 84, 4, 84), Color8(255, 212, 108))
	draw_rect(Rect2(p.x - 26, p.y - 90, 52, 10), Color8(206, 58, 70))
	draw_rect(Rect2(p.x - 26, p.y - 90, 52, 4), Color8(255, 150, 140))
	draw_rect(Rect2(p.x - 20, p.y - 8, 40, 8), Color8(134, 84, 96))
	draw_rect(Rect2(p.x + 56, p.y - 106, 178, 68), Color8(46, 26, 62))
	draw_rect(Rect2(p.x + 56, p.y - 106, 178, 4), Color8(84, 240, 226))
	draw_rect(Rect2(p.x + 54, p.y - 112, 182, 6), Color8(255, 212, 108))
	for x: float in [70.0, 212.0]: draw_rect(Rect2(p.x + x, p.y - 38, 8, 38), Color8(150, 92, 40))
	word(self, p + Vector2(68, -78), "SUN RUN", Color(1.0, 0.93, 0.78))
	word(self, p + Vector2(68, -52), "BEST %.1f" % best if best > 0.0 else "FALCON %d S" % int(PAR), Color(1.0, 0.8, 0.45))

func draw_over() -> void:
	falcon(over, bird() - global_position, clock, 2.0, home > 0.0, fly > 0.0)
	if running: word(over, player.global_position - global_position + Vector2(-24, -84), "%.1f" % run, Color(1.0, 0.95, 0.8) if run <= PAR else Color(1.0, 0.6, 0.5))
