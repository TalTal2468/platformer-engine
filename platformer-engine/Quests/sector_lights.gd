class_name SectorLights extends QuestThing
## LIGHTS TO STEER BY: three harbour lights that ASTRA-4 set up over the treetops. Such a light looks white only along one line;
## red on one side of it, green on the other. Where two of them are white at once their lines cross, and there, down in the leaves,
## hangs a box. The cadet looks for the three places from the seed (LongFlight), and lets a line down with F. The node stands where the seed rests.

@export var flight: NodePath
## [where it burns, which way its white line goes]. The lines cross at BOXES.
const LAMPS := [[Vector2(-140, -112), Vector2(3340, -259)], [Vector2(1950, -50), Vector2(810, -550)], [Vector2(3640, -120), Vector2(-880, -480)]]
const WHITE := 50.0                    ## how far to either side of its line a light is still white
const BOXES := {"Box1": [Vector2(2322, -303), 0, 1], "Box2": [Vector2(3200, -371), 0, 2], "Box3": [Vector2(2760, -600), 1, 2]}
const SAID := {
	"Box1": "A tin. \"Hale here. If you can read these lights, you're one of us. Take the chocolate.\"",
	"Box2": "A tin. \"Vex. I wanted to look for ore. Hale has me hanging a box in a tree. The view's all right.\"",
	"Box3": "A tin. \"Okonjo. Put one out for everybody who comes after. That's how my mother did it, on the quay.\"",
}
const TINT := {0: Color(1.0, 0.98, 0.9), -1: Color(1.0, 0.34, 0.3), 1: Color(0.36, 0.95, 0.5)}
var title := "LIGHTS TO STEER BY"
var hint := "Where two of the lights are white, their lines cross. Let the line down there."
var room: LongFlight
var layer: CanvasLayer
var board: Control
var line_t := 9.0
var got := false
var film_on := false
var down_was := true

func _ready() -> void:
	super()
	room = get_node(flight) as LongFlight
	layer = CanvasLayer.new()
	layer.layer = 6
	layer.visible = false
	add_child(layer)
	board = Control.new()
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(draw_board)
	layer.add_child(board)

func awake() -> float: return 7600.0
func gone() -> bool: return BOXES.keys().all(func(k: String) -> bool: return Quests.has(quest, k))
func near() -> bool: return false
func pointed() -> bool: return false
func advice() -> String: return "TWO WHITE LIGHTS, THEN F" if room.flying else "TAKE THE SEED"

## What a light looks like from there: 0 white, -1 red, 1 green.
static func seen(i: int, from: Vector2) -> int:
	var off: float = (LAMPS[i][1] as Vector2).normalized().cross(from - LAMPS[i][0])
	return 0 if absf(off) < WHITE else (-1 if off < 0.0 else 1)

func aloft() -> bool: return room.flying and room.threads > 0 and not player.is_dead

func live(delta: float) -> void:
	line_t += delta
	var down := Input.is_action_pressed("interact")
	var there := wanted() and room.inside() and not film_on
	layer.visible = there
	if there:
		board.queue_redraw()
		if not Quests.flags.has("lights_film") and player.is_on_floor() and player.can_move and room.to_local(player.global_position).x < 60.0 and not room.flying: film()
		elif down and not down_was and aloft() and player.can_move and line_t > 1.1: let_down()
	down_was = down

func film() -> void:
	Quests.flag("lights_film")
	film_on = true
	var z := player.camera.zoom.x
	var at := func(i: int) -> Vector2: return to_global(LAMPS[i][0])
	SmallFilm.play(self, [[at.call(0) + Vector2(60, -30), z * 1.5, 2.2], [at.call(1) + Vector2(0, -60), z * 1.2, 2.6], [at.call(2) + Vector2(0, -60), z * 1.2, 2.2]],
		[[0.7, func() -> void: MiningState.say(self, "A harbour light. On a tree.")], [3.2, func() -> void: MiningState.say(self, "And another one, right out there. They change colour with where you stand.")]], func() -> void: film_on = false)

func let_down() -> void:
	line_t = 0.0
	got = false
	for k: String in BOXES:
		var b: Array = BOXES[k]
		if Quests.has(quest, k) or seen(b[1], room.at) != 0 or seen(b[2], room.at) != 0 or room.at.distance_to(b[0]) > 190.0: continue
		got = true
		Quests.collect(quest, k)
		GroveKit.chime(self, -14.0, 1.1)
		MiningState.say(self, SAID[k], true)
		return
	Sfx.play_part(self, "leaves", -20.0, 0.0, 0.5, 1.3)
	var whites := 0
	for i in 3: if seen(i, room.at) == 0: whites += 1
	MiningState.say(self, "Nothing but leaves." if whites < 2 else "There's nothing left to find here. I've been.", true)

static func r(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(x, y, w, h), col)
const INK := Color8(40, 26, 26)

func draw_board() -> void:                                          # what the cadet sees of the three
	var o := Vector2(roundf(board.get_viewport_rect().size.x / 2.0) - 150.0, 18)
	r(board, o.x, o.y, 300, 78, Color(0.04, 0.08, 0.11, 0.86))
	r(board, o.x, o.y, 300, 3, Color(0.45, 0.95, 0.85))
	var whites := 0
	for i in 3:
		var s := seen(i, room.at)
		if s == 0: whites += 1
		var x := o.x + 18 + i * 66
		var c: Color = TINT[s]
		r(board, x, o.y + 14, 48, 36, Color(c, 0.18))
		r(board, x + 14, o.y + 18, 20, 28, INK); r(board, x + 16, o.y + 20, 16, 24, c.darkened(0.25)); r(board, x + 18, o.y + 22, 12, 20, c); r(board, x + 20, o.y + 24, 4, 8, c.lightened(0.6))
		board.draw_string(PixelUI.font(), Vector2(x + (9 if s else 6), o.y + 68), ["RED", "WHITE", "GREEN"][s + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, c)
	var n := 0
	for k: String in BOXES:
		var have: bool = Quests.has(quest, k)
		r(board, o.x + 222, o.y + 14 + n * 18, 20, 14, INK if have else Color(1, 1, 1, 0.14))
		if have: r(board, o.x + 224, o.y + 16 + n * 18, 16, 10, Color8(176, 100, 66)); r(board, o.x + 224, o.y + 16 + n * 18, 16, 3, Color8(228, 200, 150))
		n += 1
	board.draw_string(PixelUI.font(), Vector2(o.x + 252, o.y + 42), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PixelUI.GOLD if whites >= 2 and aloft() else Color(1, 1, 1, 0.3))

func _draw() -> void:
	var lit := Quests.active(quest) or Quests.done(quest)
	var from := room.at if room.flying else room.to_local(player.global_position) if player else Vector2.ZERO
	for i in 3:
		var at: Vector2 = LAMPS[i][0]
		if player and absf(to_local(player.global_position).x - at.x) > 1500.0: continue
		var foot := 0.0 if i == 0 else at.y + 70.0
		r(self, at.x - 4, at.y, 8, foot - at.y + 4, INK); r(self, at.x - 2, at.y, 4, foot - at.y + 4, Color8(124, 132, 148))
		if i == 0:
			for s: float in [-1.0, 1.0]: for k in 8: r(self, at.x + s * k * 3 - 2, -28 + k * 4, 4, 4, INK)
			for k in 3: r(self, at.x - 8, at.y + 30 + k * 22, 16, 3, INK)
		r(self, at.x - 14, at.y - 4, 28, 8, INK); r(self, at.x - 12, at.y - 2, 24, 4, Color8(176, 100, 66))
		r(self, at.x - 12, at.y - 32, 24, 28, INK); r(self, at.x - 10, at.y - 30, 20, 26, Color8(58, 66, 82))
		r(self, at.x - 16, at.y - 38, 32, 6, INK); r(self, at.x - 14, at.y - 36, 28, 3, Color8(228, 226, 218)); r(self, at.x - 3, at.y - 44, 6, 6, INK)
		var c: Color = TINT[seen(i, from)] if lit else Color8(90, 98, 112)
		r(self, at.x - 8, at.y - 28, 16, 22, c); r(self, at.x - 6, at.y - 26, 4, 12, c.lightened(0.6))
		r(self, at.x - 1, at.y - 30, 2, 26, INK)
		if lit: draw_texture_rect(LabArt.HALO, Rect2(at.x - 70, at.y - 88, 140, 140), false, Color(c, 0.75 + 0.1 * sin(clock * 3.0 + i)))
	if line_t < 1.1 and room.flying:                                   # the line, down into the leaves and up again
		var p := room.at + Vector2(38, 4)
		var deep := 150.0 * sin(PI * minf(line_t / 1.1, 1.0))
		for y in range(0, int(deep), 6): r(self, p.x + roundf(sin(y * 0.05 + clock * 6.0)) * 2.0, p.y + y, 2, 6, Color8(228, 226, 218))
		if got and line_t > 0.55:
			r(self, p.x - 15, p.y + deep - 2, 32, 24, INK); r(self, p.x - 13, p.y + deep, 28, 20, Color8(176, 100, 66)); r(self, p.x - 13, p.y + deep, 28, 5, Color8(208, 136, 96)); r(self, p.x - 3, p.y + deep + 6, 8, 8, Color8(228, 200, 150))
		else: r(self, p.x - 3, p.y + deep, 8, 6, INK)
