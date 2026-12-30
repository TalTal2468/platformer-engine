class_name GroveNook extends Node2D
## Three places nobody has to find. CAMP: where someone from ASTRA-4 slept. TWELFTH: a young tree, in a wood that comes in elevens
## and is all one age. SEAT: a seat and a window the builders cut high up in the hollow tree. Found once: a secret. F: a closer look.

enum Kind {CAMP, TWELFTH, SEAT}
@export var kind := Kind.CAMP
@export var reach := 120.0
@export_multiline var words: Array[String] = []
const ART := "res://Assets/Planet1/"
const PICS := {"pod": preload(ART + "secret_pod.png"), "flag": preload(ART + "secret_flag.png"), "lantern": preload(ART + "lore_lantern.png"), "crate": preload(ART + "lore_crate.png"), "tablet": preload(ART + "lore_tablet.png"), "tree": preload(ART + "tree.png"), "stump": preload(ART + "stump.png")}
var player: Player
var prompt: WallSign
var before := true
var clock := 0.0
var shine: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	prompt = MiningState.prompt(self, "F - LOOK CLOSER", NodePath(), GroveKit.GLOW)
	shine = Node2D.new()
	shine.material = GroveKit.light()
	shine.z_index = 1
	shine.draw.connect(draw_shine)
	add_child(shine)

func _process(delta: float) -> void:
	if player == null: player = get_tree().get_first_node_in_group("player") as Player
	if player == null or absf(player.global_position.x - global_position.x) > 1300.0: return
	clock += delta
	if kind == Kind.TWELFTH: modulate.a = move_toward(modulate.a, 1.0 if player.global_position.x > 1610.0 or player.global_position.y < -430.0 else 0.0, delta * 3.0)      # not from inside the cave
	var d := player.global_position - global_position
	var near := player.can_move and absf(d.x) < reach and absf(d.y) < 90.0
	var found: bool = GameState.grove.get("seen", {}).has(String(name))
	if near and not found and player.is_on_floor():
		GroveKit.keep("seen", String(name))
		Quests.secret(self)
		GameState.add_coins(6)
		GroveKit.chime(self, -14.0, 1.2)
		Puff.burst(self, Vector2(0, -40), Vector2(60, 30), 20, GroveKit.PALE, 1.0, Vector2(20, 90), 180.0, -20.0, Vector2(2, 4), 0.85)
	var down := Input.is_action_pressed("interact")
	if near and down and not before: for w in words: MiningState.say(self, w)
	before = down
	prompt.modulate.a = move_toward(prompt.modulate.a, 1.0 if near else 0.0, delta * 6.0)
	prompt.global_position = (global_position + Vector2(-80, -170 if kind != Kind.TWELFTH else -210)).round()
	queue_redraw()
	shine.queue_redraw()

func pic(id: String, at: Vector2, k := 2.0, flip := false) -> void:
	var s: Vector2 = PICS[id].get_size() * k
	draw_texture_rect(PICS[id], Rect2(at.x - s.x / 2.0 + (s.x if flip else 0.0), at.y - s.y + 4.0, -s.x if flip else s.x, s.y), false)

func _draw() -> void:
	match kind:
		Kind.CAMP:
			var wall := PackedVector2Array([Vector2(-156, 6), Vector2(-136, -164), Vector2(136, -184), Vector2(128, -130), Vector2(140, -96), Vector2(126, -50), Vector2(150, 6)])
			var uv := PackedVector2Array()
			for p in wall: uv.append((p + global_position) / (GroveGround.FILLS[2].get_size() * 2.0))
			draw_colored_polygon(wall, Color(0.46, 0.46, 0.5), uv, GroveGround.FILLS[2])          # the back of the hollow
			for x in range(-150, -10, 2):                          # a tent of orange cloth, faded
				var h := snappedf((1.0 - absf(x + 80.0) / 70.0) * 74.0, 2.0)
				draw_rect(Rect2(x, -h - 2, 2, h + 4), Color8(52, 30, 30))
				draw_rect(Rect2(x, -h, 2, h), Color8(206, 122, 66) if x < -92 else Color8(178, 98, 56) if (x / 2) % 9 else Color8(150, 80, 50))
				if absf(x + 74.0) < h * 0.26: draw_rect(Rect2(x, -h * 0.72, 2, h * 0.72), Color8(48, 28, 30))
			pic("crate", Vector2(30, 0))
			pic("lantern", Vector2(76, 0))
			for k in 3: draw_rect(Rect2(108 + k * 10, -8 + (k % 2) * 2, 10, 10), Color8(92, 82, 78))
			for k in 11: draw_rect(Rect2(-6 + k * 6, -104, 2, 12), Color8(206, 122, 66))          # eleven marks on the rock
			draw_rect(Rect2(-10, -100, 40, 2), Color8(206, 122, 66))
		Kind.TWELFTH:
			for x in range(-34, 36, 2):                            # fresh earth
				var h := snappedf(12.0 * sqrt(maxf(1.0 - pow(x / 35.0, 2), 0.0)), 2.0)
				draw_rect(Rect2(x, -h, 2, h + 4), Color8(86, 52, 42) if h > 4.0 else Color8(64, 41, 34))
			var sway := roundf(1.4 * sin(clock * 1.1)) * 2.0
			for y in range(0, 74, 2):                              # a thin green stem, and young leaves on it
				var x := roundf(sway * pow(y / 74.0, 2) / 2.0) * 2.0
				draw_rect(Rect2(x - 4, -y - 12, 8, 2), Color8(0, 92, 59))
				draw_rect(Rect2(x - 2, -y - 12, 4, 2), Color8(58, 176, 130) if y > 30 else Color8(148, 104, 70))
			for q: Array in [[26, -1, 18], [36, 1, 24], [48, -1, 24], [58, 1, 18], [68, -1, 14], [74, 1, 12]]:
				var x := roundf(sway * pow(q[0] / 74.0, 2) / 2.0) * 2.0
				for t in range(0, q[2], 2):
					var h := snappedf(6.0 * sin(PI * (t + 2.0) / (q[2] + 4.0)) + 2.0, 2.0)
					var at := Vector2(x + q[1] * (4 + t) - 1.0, -q[0] - 14.0 - t * 0.4).snapped(Vector2(2, 2))
					draw_rect(Rect2(at.x, at.y - h / 2.0 - 2, 2, h + 4), Color8(0, 92, 59))
					draw_rect(Rect2(at.x, at.y - h / 2.0, 2, h), Color8(120, 210, 120) if t % 6 else Color8(180, 236, 140))
			pic("stump", Vector2(110, 0))
		Kind.SEAT:
			for y in range(-96, 97, 2):                            # a round window; the wood outside, far down
				var w := snappedf(sqrt(96.0 * 96.0 - y * y) * 0.62, 2.0)
				if absf(y) > 78.0: continue
				draw_rect(Rect2(-30 - w - 6, -104 + y, w * 2 + 12, 2), Color8(46, 24, 20))
				var sky := Color8(188, 230, 222) if y < 6 else Color8(120, 186, 170) if y < 30 else Color8(56, 140, 112) if y < 52 else Color8(28, 104, 80)
				draw_rect(Rect2(-30 - w, -104 + y, w * 2, 2), sky)
			for k in 11:                                             # eleven treetops, all as high as each other
				var x := -72 + k * 8
				for t in 5: draw_rect(Rect2(x - t, -112 + t * 4, t * 2 + 2, 4), Color8(0, 92, 59))
			draw_rect(Rect2(34, -30, 62, 30), Color8(46, 24, 20))       # the seat, too small for anyone we know
			draw_rect(Rect2(36, -28, 58, 28), Color8(150, 90, 46))
			draw_rect(Rect2(36, -28, 58, 6), Color8(214, 150, 84))
			draw_rect(Rect2(84, -66, 14, 66), Color8(46, 24, 20))
			draw_rect(Rect2(86, -64, 10, 62), Color8(176, 112, 60))
			for r in 3: for k in 11: draw_rect(Rect2(30 + k * 6, -118 + r * 14, 2, 8), Color8(214, 150, 84))

func draw_shine() -> void:
	match kind:
		Kind.CAMP: for r: Array in [[44, 0.07], [26, 0.12], [8, 0.5]]: shine.draw_rect(Rect2(76 - r[0], -20 - r[0], r[0] * 2, r[0] * 2), Color(1.0, 0.76, 0.4, r[1] * (0.85 + 0.15 * sin(clock * 7.0))))
		Kind.TWELFTH:
			for i in 3: shine.draw_colored_polygon(PackedVector2Array([Vector2(-30 + i * 26, -520), Vector2(6 + i * 26, -520), Vector2(20 + i * 22, 0), Vector2(-46 + i * 22, 0)]), Color(1.0, 0.96, 0.7, 0.07 + 0.02 * sin(clock + i)))
			for i in 9: shine.draw_rect(Rect2(Vector2(-50 + fposmod(i * 37.0 + 8.0 * sin(clock + i), 110.0), -fposmod(clock * 14.0 + i * 31.0, 180.0)).snapped(Vector2(2, 2)), Vector2(4, 4)), Color(GroveKit.PALE, 0.7))
		Kind.SEAT: shine.draw_colored_polygon(PackedVector2Array([Vector2(-80, -150), Vector2(20, -150), Vector2(110, 0), Vector2(-10, 0)]), Color(0.8, 1.0, 0.92, 0.10))
