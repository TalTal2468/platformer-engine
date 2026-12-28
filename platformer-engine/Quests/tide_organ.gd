class_name TideOrgan extends QuestConsole
@warning_ignore_start("integer_division")
## THE TIDE ORGAN: the three jellies' songs (SingingJelly.SONGS), one after another, on four pipes: W, A, S and D. The suit has
## kept the songs; the order is what has to be worked out, from the line over the pipes and how deep each jelly lives.

const KEPT := [1, 2, 0]             # how the notes lie in the suit: not in order
const DEEP := ["70 M DOWN", "135 M DOWN", "25 M DOWN"]
var at := 0
var lit := [0.0, 0.0, 0.0, 0.0]
var wrong := 0.0
var tide := 0.0

func _ready() -> void:
	super()
	wide = Vector2(820, 540)
	won_line = "THE WATER ANSWERS, FROM VERY FAR DOWN. SOMEWHERE OUTSIDE, ALL OF THEM HAVE STARTED TO SING."

static func whole() -> Array: return SingingJelly.SONGS[0] + SingingJelly.SONGS[1] + SingingJelly.SONGS[2]
func about() -> String: return "Three songs, one organ. What floats highest sings first."
func advice() -> String: return "PLAY THE SONG FROM %s FIRST, THEN GO DEEPER" % DEEP[2]

func begin() -> void:
	at = 0
	wrong = 0.0

func key(code: Key) -> void:
	var i := [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT].find(way(code))
	if i >= 0: sound(i)

func click(p: Vector2) -> void:
	for i in 4: if pipe(i).has_point(p): sound([1, 0, 2, 3][i])

func sound(i: int) -> void:
	lit[i] = 1.0
	Sfx.play(self, SingingJelly.note(i), -8.0)
	Sfx.play(self, ShipSfx.tone("organ%d" % i, 1.3, func(s: float) -> float:
		var f: float = [261.6, 196.0, 146.8, 220.0][i]
		return (sin(TAU * f * s) + 0.5 * sin(TAU * f * 2.0 * s) + 0.3 * sin(TAU * f * 3.0 * s) + 0.5 * sin(TAU * f * 0.5 * s)) * minf(s * 14.0, 1.0) * exp(-maxf(s - 0.4, 0.0) * 4.0)), -12.0)
	var song := whole()
	if i == song[at]:
		at += 1
		if at == song.size():
			win()
			Sfx.play(self, Hillback.hum(), -8.0)
	else:
		at = at / 4 * 4
		if i == song[at] and at == 0: at = 1
		wrong = 1.0
		Sfx.play(self, TritusSfx.sound("wrong"), -20.0)

func run(delta: float) -> void:
	for i in 4: lit[i] = move_toward(lit[i], 0.0, delta * 1.8)
	wrong = move_toward(wrong, 0.0, delta * 2.0)
func live(delta: float) -> void:
	super(delta)
	tide = move_toward(tide, at / 12.0, delta * 0.5)

func pipe(i: int) -> Rect2: return Rect2(62 + i * 92, 118, 72, 250)
func paint() -> void:
	write(Vector2(62, 88), "WHAT FLOATS HIGHEST SINGS FIRST", 20, PixelUI.GOLD)
	for i in 4:                                             # the pipes stand in the order A W S D, as the keys lie
		var n: int = [1, 0, 2, 3][i]
		var r := pipe(i)
		var c: Color = SingingJelly.NOTE[n]
		var a: float = lit[n] if not won else 0.5 + 0.5 * sin(clock * 3.0 - i)
		var high := [190.0, 246.0, 220.0, 204.0][i] as float
		var top := r.end.y - high
		box(Rect2(r.position.x, top, 72, high), Color8(20, 44, 58))
		box(Rect2(r.position.x + 4, top + 4, 64, high - 4), Color8(70, 110, 116))
		box(Rect2(r.position.x + 4, top + 4, 10, high - 4), Color8(134, 176, 172))
		box(Rect2(r.position.x + 54, top + 4, 14, high - 4), Color8(44, 74, 86))
		box(Rect2(r.position.x + 18, top + 18, 34, high - 78), Color8(12, 26, 38))
		var level := (high - 78.0) * (0.25 + 0.5 * tide + 0.2 * a) + sin(clock * 2.0 + i) * 3.0
		box(Rect2(r.position.x + 18, top + 18 + (high - 78.0 - level), 34, level), c.darkened(0.45).lerp(c, a))
		box(Rect2(r.position.x + 18, top + 18 + (high - 78.0 - level), 34, 4), c.lightened(0.3))
		for k in 4: if a > 0.05: box(Rect2(r.position.x + 24 + (k * 9) % 22, top + 60.0 - fposmod(clock * 70.0 + k * 31.0, 70.0), 4, 4), Color(c, a))
		QuestLook.key(view, Vector2(r.position.x + 25, r.end.y - 38), SingingJelly.KEYS[n])
	for i in 12:                                            # what has been played
		var p := Vector2(62 + i * 29 + i / 4 * 12, 390)
		var on := i < at
		box(Rect2(p, Vector2(20, 14)), Color8(24, 44, 56))
		box(Rect2(p + Vector2(2, 2), Vector2(16, 10)), (SingingJelly.NOTE[whole()[i]] as Color) if on else (Color(PixelUI.BAD, 0.7) if wrong > 0.0 else Color8(44, 66, 78)))
	box(Rect2(448, 70, 2, 330), PixelUI.BORDER_DIM)
	write(Vector2(470, 88), "KEPT BY YOUR SUIT", 20, PixelUI.TEAL)
	for row in 3:
		var j: int = KEPT[row]
		var y := 112.0 + row * 98.0
		box(Rect2(470, y, 322, 84), Color(1, 1, 1, 0.04))
		var tex := preload("res://Assets/Planet2/jelly.png")
		view.draw_texture_rect_region(tex, Rect2(482, y + 18, 56, 40), Rect2([0, 1, 2, 1][int(clock * 2.0 + row) % 4] * 28, 0, 28, 20), SingingJelly.TINTS[j])
		write(Vector2(552, y + 28), DEEP[row], 20, PixelUI.TEXT)
		for k in 4: arrow(Vector2(566 + k * 40, y + 56), SingingJelly.SONGS[j][k])

func arrow(at_p: Vector2, i: int) -> void:
	var c: Color = SingingJelly.NOTE[i]
	box(Rect2(at_p - Vector2(15, 15), Vector2(30, 30)), c.darkened(0.7))
	for k in 5:
		var w := 2.0 + k * 4.0
		match i:
			0: box(Rect2(at_p + Vector2(-w / 2.0, -9 + k * 3), Vector2(w, 3)), c)
			2: box(Rect2(at_p + Vector2(-w / 2.0, 6 - k * 3), Vector2(w, 3)), c)
			1: box(Rect2(at_p + Vector2(-9 + k * 3, -w / 2.0), Vector2(3, w)), c)
			3: box(Rect2(at_p + Vector2(6 - k * 3, -w / 2.0), Vector2(3, w)), c)
