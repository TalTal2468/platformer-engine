class_name HarbourLight extends Node2D
## Nordhavn's harbour tower (this node: its foot) and the run to it. Its beam swings over the port, and the hover pallets it has
## touched hold for a moment. F at the bell post on the quay starts the clock; F at the lamp stops it, and turns the whole
## harbour's light on for a while: the beam stands still and all the pallets stay.

const ART := preload("res://Assets/earth/nordhavn/light.png")
const FONT := preload("res://Assets/Fonts/arro_pixel.fnt")
const PAR := 30.0
const PRIZE := 20
const FAST := 30
const LAMP := Vector2(0, -904)              # from its foot
const GALLERY := -848.0
const TURN := 8.0                           # there and back (s)
const WIDE := 0.075                         # half the beam (radians)

@export var post := Vector2(-2230, -60)     # the bell post on the quay, from here

var player: Player
var over: Node2D
var rays: Node2D
var prompts: Array[WallSign] = []
var clock := 0.0
var swing := 0.0
var glory := 0.0                            # the harbour lit up: this long still (s)
var running := false
var run := 0.0
var best := 0.0
var key_down := true

func _ready() -> void:
	add_to_group("harbour_light")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -5
	var deck := StaticBody2D.new()                       # the gallery
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(180, 14)
	shape.shape = rect
	shape.position = Vector2(0, GALLERY + 7)
	shape.one_way_collision = true
	deck.add_child(shape)
	add_child(deck)
	rays = Node2D.new()
	rays.z_as_relative = false
	rays.z_index = 4
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	rays.material = m
	rays.draw.connect(draw_rays)
	add_child(rays)
	over = Node2D.new()
	over.name = "Fast"                                    # (what GameState remembers the bonus by)
	over.z_as_relative = false
	over.z_index = 6
	over.draw.connect(draw_over)
	add_child(over)
	for q: Array in [["F - RACE TO THE LIGHT", post + Vector2(-112, -176)], ["F - ALL LIGHTS ON", Vector2(-92, GALLERY - 176)]]:
		var s := WallSign.new()
		s.text = q[0]
		s.accent = Color(0.45, 0.95, 0.9)
		s.position = q[1]
		s.z_as_relative = false
		s.z_index = 5
		s.modulate.a = 0.0
		add_child(s)
		prompts.append(s)

## Which way the beam points now (it swings over the harbour, to the left).
func angle() -> float: return PI - deg_to_rad(32.0 + 22.0 * sin(swing * TAU / TURN))

func touches(p: Vector2) -> bool:
	if glory > 0.0: return true
	var d := p - (global_position + LAMP)
	return absf(angle_difference(d.angle(), angle())) < WIDE

func _process(delta: float) -> void:
	clock += delta
	glory = maxf(glory - delta, 0.0)
	if glory <= 0.0: swing += delta
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null: return
	var me := player.global_position - global_position
	var spots: Array[bool] = [player.can_move and not TraderStop.at_counter and me.distance_to(post) < 90.0, player.can_move and me.distance_to(Vector2(0, GALLERY)) < 90.0 and glory <= 0.0]
	for i in 2: prompts[i].modulate.a = move_toward(prompts[i].modulate.a, 1.0 if spots[i] and not (i == 0 and running and run < 3.0) else 0.0, delta * 6.0)
	var down := Input.is_action_pressed("interact")
	if down and not key_down:
		if spots[0]: start()
		elif spots[1]: light_up()
	key_down = down
	if running and player.can_move:
		run += delta
		if run > 300.0:
			running = false
			Field.notice.emit("THE CLOCK RAN OUT   /   START AGAIN ON THE QUAY")
	queue_redraw()
	rays.queue_redraw()
	over.queue_redraw()

func start() -> void:
	running = true
	run = 0.0
	Sfx.play_part(self, "start_chime", -12.0)
	Field.notice.emit("PALLETS HOLD WHERE THE BEAM HAS BEEN   /   %d SECONDS FOR THE BONUS" % int(PAR))

func light_up() -> void:
	glory = 16.0
	Sfx.play_part(self, "start_chime", -8.0, 0.0, 0.0, 0.7)
	var sky := get_tree().get_first_node_in_group("north_sky") as NorthSky
	if sky: sky.surge = 1.0
	for i in 7: Puff.burst(self, global_position + Vector2(-900 + i * 190, -900 - 60 * (i % 3)), Vector2(20, 10), 18, [Color(0.4, 1.0, 0.7), Color(0.45, 0.9, 1.0), Color(0.75, 0.5, 1.0)][i % 3], 2.0, Vector2(60, 220), 180.0, 60.0, Vector2(3, 6), 0.9)
	if not running:
		Field.notice.emit("ALL LIGHTS ON")
		return
	running = false
	best = run if best <= 0.0 else minf(best, run)
	var pay := 0
	if GameState.take(self): pay += PRIZE
	Quests.solved(self, "THE HARBOUR RUN")
	if run <= PAR and GameState.take(over): pay += FAST
	if pay > 0: GameState.add_coins(pay)
	Field.notice.emit("%.1f SECONDS   /   %s" % [run, "+%d COINS" % pay if pay > 0 else ("INSIDE THE BONUS TIME" if run <= PAR else "BONUS UNDER %d" % int(PAR))])

func word(on: Node2D, at: Vector2, s: String, c: Color) -> void:
	on.draw_string(FONT, at.round() + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0, 0, 0.05, 0.6))
	on.draw_string(FONT, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c)

func _draw() -> void:
	draw_texture_rect(ART, Rect2(-150, -1000, 300, 1000), false)
	# the bell post, and the board by it
	var p := post
	draw_rect(Rect2(p.x - 6, p.y - 120, 12, 120), Color8(44, 60, 96))
	draw_rect(Rect2(p.x - 6, p.y - 120, 4, 120), Color8(150, 180, 212))
	draw_rect(Rect2(p.x - 34, p.y - 128, 68, 10), Color8(44, 60, 96))
	draw_rect(Rect2(p.x - 36, p.y - 134, 72, 6), Color8(214, 230, 248))
	var sway := 2.0 * roundf(sin(clock * 9.0) * 3.0 * clampf(1.0 - run, 0.0, 1.0)) if running else 0.0
	for q: Array in [[8, -118, 6, 196], [14, -112, 12, 220], [20, -100, 12, 220], [28, -88, 6, 248]]: draw_rect(Rect2(p.x + 22 - float(q[0]) / 2.0 + sway, p.y + float(q[1]), q[0], q[2]), Color8(q[3], 160, 70))
	draw_rect(Rect2(p.x + 20 + sway, p.y - 82, 6, 6), Color8(120, 78, 50))
	draw_rect(Rect2(p.x + 56, p.y - 106, 178, 68), Color8(20, 30, 56))
	draw_rect(Rect2(p.x + 56, p.y - 106, 178, 4), Color(0.45, 0.95, 0.9))
	draw_rect(Rect2(p.x + 54, p.y - 112, 182, 6), Color8(214, 230, 248))
	for x: float in [70.0, 212.0]: draw_rect(Rect2(p.x + x, p.y - 38, 8, 38), Color8(44, 60, 96))
	word(self, p + Vector2(68, -78), "HARBOUR RUN", Color(0.85, 1.0, 1.0))
	word(self, p + Vector2(68, -52), "BEST %.1f" % best if best > 0.0 else "BONUS %d S" % int(PAR), Color(0.5, 0.95, 0.85))

func draw_rays() -> void:
	var on := 1.4 if glory > 0.0 else 1.0
	for k in 4: Pix.disc(rays, LAMP, 26.0 + k * 22.0 + 2.0 * roundf(sin(clock * 3.0 + k)), Color(1.0, 0.85, 0.55, 0.1 * on), 2.0)
	var fans: Array[float] = [angle()]
	if glory > 0.0: for i in 6: fans.append(clock * 0.5 + i * TAU / 6.0)
	for f in fans:
		for k in 3:
			var a := WIDE * (1.0 - k * 0.3)
			var far := 3300.0
			rays.draw_polygon(PackedVector2Array([LAMP, LAMP + Vector2.from_angle(f - a) * far, LAMP + Vector2.from_angle(f + a) * far]), PackedColorArray([Color(1.0, 0.92, 0.66, 0.2 * on), Color(0.7, 0.95, 1.0, 0.02), Color(0.7, 0.95, 1.0, 0.02)]))

func draw_over() -> void:
	if running: word(over, player.global_position - global_position + Vector2(-24, -84), "%.1f" % run, Color(0.9, 1.0, 1.0) if run <= PAR else Color(1.0, 0.6, 0.5))
