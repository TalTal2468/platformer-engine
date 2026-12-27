class_name DrownedWorks extends Node2D
## The drowned works, under the mooring's pool: where the builders hid the four pieces they took out of their boat.
##   lens - RingVault, core - CoreValves, screw - JetRun, voice - MarkSafe (each a child of this node).
## It keeps what has been found (`parts`: 0 not yet, 1 with the cadet, 2 fitted). Child of SeaLab.

const HALL := Rect2(24200, 3640, 1040, 260)
const VAULT := Rect2(23440, 3640, 700, 260)
const DROP := Rect2(24310, 3900, 100, 540)
const REACTOR := Rect2(23440, 3980, 870, 320)
const SAFE := Rect2(24410, 3980, 830, 160)
const RUN := Rect2(24410, 4220, 830, 220)
const POOL := Rect2(24760, 3320, 200, 320)
const WATER := 3340.0
const HIDDEN := Rect2(22800, 4110, 330, 190)               # behind a current: a secret
const WINDOWS := [[24270, 24720], [25000, 25200]]
const MARKS := {"SHELL": 4, "RAY": 2, "EYE": 5}
const NAMES := {"screw": "THE SCREW", "core": "THE CORE", "voice": "THE VOICE", "lens": "THE LENS"}
const LINES := {
	"screw": "A screw, for driving something through water. Something a lot bigger than me.",
	"core": "It's warm. After all this time it's still holding its charge.",
	"voice": "A bell that sings by itself. That would carry for miles down here.",
	"lens": "A lens. Put a light behind this and it'd burn a hole in the dark."}
const ART := preload("res://Assets/Planet2/sub.png")
## Each piece's own picture in it, for showing it by itself.
const PIECES := {"core": Rect2(112 + 42, 19, 16, 16), "voice": Rect2(224 + 53, 2, 18, 14), "lens": Rect2(336 + 96, 21, 14, 22), "screw": Rect2(448 + 4, 14, 12, 34)}
const TONE := 0.9

var parts := {"screw": 0, "core": 0, "voice": 0, "lens": 0}
var ocean: Ocean
var lab: SeaLab
var awake := false
var told := false
var clock := 0.0
var step := 0.0
var veil: Node2D
var hud: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lab = LabArt.lab_of(self)
	var pane := LabWindow.new()
	pane.area = Rect2(HALL.position, Vector2(HALL.size.x, 200))
	pane.ground = 420.0
	pane.towers = false
	for w: Array in WINDOWS: pane.holes.append(Rect2(w[0], 3684, w[1] - w[0], 122))
	add_child(pane)
	LabArt.piece(self, func(on: Node2D) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 91
		LabArt.wall(on, HALL, WINDOWS, 3684, 3806, 3900, rng, TONE)
		for r: Rect2 in [VAULT, REACTOR, SAFE, RUN, DROP, POOL, Rect2(24140, 3770, 60, 130)]: LabArt.plates(on, r, rng, TONE * 0.72))
	LabArt.piece(self, func(on: Node2D) -> void:
		for r: Rect2 in [VAULT, REACTOR, SAFE, RUN, HALL]:
			LabArt.growth(on, r.position.x, r.end.x, r.end.y, 0.8)
			for k in int(r.size.x / 230.0): LabArt.rib(on, r.position.x + 110.0 + k * 230.0, r.position.y, r.end.y, TONE * 0.8)
		for k in 9: LabArt.box(on, Rect2(24310, 3920 + k * 58, 100, 4), LabArt.shade_of(LabArt.SHADE, TONE)))
	LabArt.decks(self, solids(), TONE)
	LabArt.solid(self, solids())
	for q: Array in [[24480.0, 3700.0, 0.32], [25100.0, 3700.0, 0.24], [23900.0, 3690.0, 0.3], [23560.0, 3690.0, 0.22], [23830.0, 4060.0, 0.3], [24140.0, 4040.0, 0.2], [24800.0, 4010.0, 0.34], [24700.0, 4260.0, 0.24], [25160.0, 4300.0, 0.3], [24860.0, 3480.0, 0.3]]:
		var l := TimeOfDay.glow_light(Color(0.5, 0.85, 0.9), 320.0)
		l.position = Vector2(q[0], q[1])
		l.energy = q[2]
		add_child(l)
	var sea := SwimWater.new()
	sea.size = Vector2(1890, 1110)
	add_child(sea)
	sea.global_position = Vector2(23440, WATER)
	var more := SwimWater.new()
	more.size = Vector2(700, 700)
	add_child(more)
	more.global_position = Vector2(22740, 3700)
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	veil = Node2D.new()
	veil.z_index = 5
	veil.z_as_relative = false
	veil.material = m
	veil.draw.connect(draw_veil)
	add_child(veil)
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	hud = Node2D.new()
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud.draw.connect(draw_hud)
	layer.add_child(hud)

static func solids() -> Array[Rect2]:
	return [Rect2(23380, 3530, 1380, 110), Rect2(24960, 3530, 370, 110), Rect2(24140, 3640, 60, 130), Rect2(23380, 3640, 60, 550), Rect2(23380, 4260, 60, 240), Rect2(25240, 3640, 90, 860),
		Rect2(23440, 3900, 870, 80), Rect2(24410, 3900, 830, 80), Rect2(23440, 4300, 870, 200), Rect2(24410, 4140, 830, 80), Rect2(24310, 4440, 930, 60),
		Rect2(22740, 4040, 390, 70), Rect2(23130, 4040, 250, 150), Rect2(22740, 4110, 60, 190), Rect2(22740, 4300, 390, 60), Rect2(23130, 4260, 250, 100)]

func give(what: String) -> void:
	if parts[what] != 0: return
	parts[what] = 1
	Sfx.play(self, Sfx.alien(), -9.0)
	ocean.title(NAMES[what])
	MiningState.say(self, LINES[what], true)
	if parts.values().all(func(n: int) -> bool: return n > 0):
		get_tree().create_timer(5.0, false).timeout.connect(func() -> void: MiningState.say(self, "That's all four. Back up the pool. Let's see if it still remembers how to swim."))

func _process(delta: float) -> void:
	if lab == null or lab.ocean == null or lab.ocean.player == null: return
	ocean = lab.ocean
	var pl := ocean.player
	var p := pl.global_position
	awake = p.x > 22300.0 and p.x < 26000.0 and p.y > 2700.0 and p.y < 4700.0
	visible = p.x > 21600.0 and p.x < 26800.0 and p.y > 2800.0 and p.y < 5200.0
	hud.queue_redraw()
	if not visible: return
	clock += delta
	if awake and p.y > 3680.0 and not told:
		told = true
		MiningState.say(self, "Flooded on purpose. They hid the pieces down here so nobody would ever take that boat out.")
	step += delta
	if step > 1.0 / 30.0:
		step = 0.0
		veil.queue_redraw()

# ---------------------------------------------------------------- drawing for the rooms
func draw_part(on: Node2D, what: String, p: Vector2, t: float) -> void:
	var a := 0.7 + 0.3 * sin(t * 2.2)
	on.draw_texture_rect(LabArt.HALO, Rect2(p - Vector2(56, 56), Vector2(112, 112)), false, Color(LabArt.GLOW, 0.35 * a))
	var r: Rect2 = PIECES[what]
	on.draw_texture_rect_region(ART, Rect2((p - r.size).snapped(Vector2(2, 2)), r.size * 2.0), r)

## A mark, and its strokes.
func draw_mark(on: Node2D, what: String, p: Vector2, t: float) -> void:
	var a := 0.6 + 0.2 * sin(t * 1.3 + p.x)
	draw_glyph(on, what, p, Color(0.95, 0.74, 0.4, a))
	for k in int(MARKS[what]): on.draw_rect(Rect2(p.x + 34.0 + k * 10.0, p.y - 12.0 + (k % 2) * 2.0, 4, 24), Color(0.95, 0.74, 0.4, a))

const GLYPHS := {
	"SHELL": ["...###...", "..#...#..", ".#..#..#.", "#..#.#..#", "#..#..#.#", "#...##..#", ".#.....#.", "..#####.."],
	"RAY": ["....#....", "...###...", "..#.#.#..", ".#..#..#.", "#########", "....#....", "....#....", ".....#..."],
	"EYE": ["..#####..", ".#.....#.", "#...#...#", "#..###..#", "#..###..#", "#...#...#", ".#.....#.", "..#####.."]}

func draw_glyph(on: Node2D, what: String, p: Vector2, c: Color) -> void:
	var rows: Array = GLYPHS[what]
	for y in rows.size(): for x in 9: if (rows[y] as String)[x] == "#": on.draw_rect(Rect2(p + Vector2(x * 4 - 18, y * 4 - 16), Vector2(4, 4)), c)

func draw_veil() -> void:
	for r: Rect2 in [HALL, VAULT, REACTOR, SAFE, RUN, DROP, Rect2(24760, WATER, 200, 3640.0 - WATER), Rect2(24140, 3770, 60, 130), Rect2(23130, 4190, 310, 70), HIDDEN]: veil.draw_rect(r, Color(0.02, 0.15, 0.21, 0.36))
	for k in 25: veil.draw_rect(Rect2(24760.0 + k * 8.0, WATER + roundf(sin(k * 0.6 + clock * 2.4)) * 2.0, 8, 2), Color(0.6, 0.88, 0.9, 0.85))
	for k in 40:                                            # what drifts in it
		var u := fposmod(clock * 0.02 + k * 0.161, 1.0)
		var r: Rect2 = [HALL, VAULT, REACTOR, RUN][k % 4]
		veil.draw_rect(Rect2((r.position + Vector2(fposmod(k * 211.0 + sin(clock * 0.4 + k) * 20.0, r.size.x), u * r.size.y)).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.7, 0.9, 0.9, 0.4 * sin(u * PI)))

## The four pieces, while they are being looked for: a small row under the air.
func draw_hud() -> void:
	if ocean == null or not (awake or lab.at_room == 14) or Letterbox.cutscene(self): return
	if parts.values().all(func(n: int) -> bool: return n == 2): return
	var x := 18.0
	for what: String in ["screw", "core", "voice", "lens"]:
		hud.draw_rect(Rect2(x, 92, 44, 44), PixelUI.BG)
		hud.draw_rect(Rect2(x + 1, 93, 42, 42), LabArt.GLOW if parts[what] == 1 else Color(0.3, 0.4, 0.46), false, 2.0)
		var r: Rect2 = PIECES[what]
		var k := minf(1.0, 34.0 / r.size.y) * (2.0 if r.size.y <= 17.0 else 1.0)
		hud.draw_texture_rect_region(ART, Rect2(Vector2(x + 22, 114) - r.size * k / 2.0, r.size * k), r, Color.WHITE if parts[what] > 0 else Color(0.0, 0.05, 0.08, 0.75))
		if parts[what] == 2: hud.draw_rect(Rect2(x + 34, 126, 6, 6), PixelUI.GOOD)
		x += 50.0
