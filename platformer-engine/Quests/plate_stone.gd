class_name PlateStone extends QuestConsole
## Under the hillback: its shell, cut in stone, eleven plates. The five that glow on the living one (Hillback.PATTERN, swimming
## round overhead) have to be lit here. W A S D goes from plate to plate, F lights one or puts it out; or click.

const SEEDS := [Vector2(40, 84), Vector2(82, 92), Vector2(128, 96), Vector2(175, 92), Vector2(219, 84), Vector2(56, 52), Vector2(98, 50), Vector2(146, 50), Vector2(194, 54), Vector2(108, 20), Vector2(150, 20)]
const AT := Vector2(110, 96)
var on := {}
var here := 2
var wait := 0.0

func _ready() -> void:
	super()
	wide = Vector2(740, 500)
	how = "W A S D  GO FROM PLATE TO PLATE     F  LIGHT IT, OR PUT IT OUT"
	won_line = "THE STONE SLIDES BACK INTO THE FLOOR. OVER YOUR HEAD, THE CEILING FILLS WITH STARS."

func about() -> String: return "Five plates on its shell glow. It's right outside, swimming round over the shelf. Go and look."
func advice() -> String:
	for i in 11: if (i in Hillback.PATTERN) != on.has(i): return "%s THE PLATE IN THE %s ROW, NUMBER %d FROM THE LEFT" % ["LIGHT" if i in Hillback.PATTERN else "PUT OUT", ["BOTTOM", "MIDDLE", "TOP"][0 if i < 5 else (1 if i < 9 else 2)], (i if i < 5 else (i - 5 if i < 9 else i - 9)) + 1]
	return ""

func begin() -> void:
	on = {}
	here = 2
	wait = 0.0

func key(code: Key) -> void:
	if wait > 0.0: return
	if code in [KEY_F, KEY_ENTER, KEY_SPACE]:
		flip(here)
		return
	var go := Vector2(way(code))
	if go == Vector2.ZERO: return
	var best := -1
	var far := INF
	for i in 11:
		var d: Vector2 = SEEDS[i] - SEEDS[here]
		if i == here or d.dot(go) < 8.0: continue
		var cost := d.dot(go) + absf(d.dot(go.orthogonal())) * 2.2
		if cost < far:
			far = cost
			best = i
	if best >= 0:
		here = best
		blip(520.0)

func click(p: Vector2) -> void:
	if wait > 0.0: return
	var q := (p - AT) / 2.0
	for i in 11: if (SEEDS[i] as Vector2).distance_to(q) < 21.0:
		here = i
		flip(i)

func flip(i: int) -> void:
	if on.has(i): on.erase(i)
	else: on[i] = true
	blip(700.0 if on.has(i) else 380.0)
	if on.size() < 5: return
	if Hillback.PATTERN.all(func(k: int) -> bool: return on.has(k)): win()
	else: wait = 1.0

func run(delta: float) -> void:
	if wait <= 0.0: return
	wait -= delta
	if wait <= 0.0:
		on = {}
		Sfx.play(self, TritusSfx.sound("wrong"), -18.0)

func paint() -> void:
	write(Vector2(28, 74), "%d OF 5" % on.size(), 20, PixelUI.GOLD if wait <= 0.0 else PixelUI.BAD)
	view.draw_texture_rect_region(Hillback.PICTURE, Rect2(AT, Vector2(520, 228)), Rect2(0, 0, 260, 114), Color(0.5, 0.56, 0.7))
	for i in 11:
		var a := 0.0
		if on.has(i): a = 0.62 + 0.12 * sin(clock * 3.0 + i)
		if wait > 0.0 and on.has(i): a = 0.5 if fmod(clock, 0.3) < 0.15 else 0.15
		var tint := Color(0.4, 1.0, 0.86, a) if wait <= 0.0 else Color(1.0, 0.5, 0.4, a)
		if i == here and not won: tint = tint.lerp(Color(1.0, 0.85, 0.45, 1.0), 0.0 if a > 0.0 else 0.3)
		if tint.a > 0.0: view.draw_texture_rect_region(Hillback.PLATES, Rect2(AT, Vector2(520, 240)), Rect2(0, i * 120, 260, 120), tint)
	if won: return
	var p: Vector2 = AT + SEEDS[here] * 2.0
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := (p + s * Vector2(30, 24)).round()
		box(Rect2(c, Vector2.ZERO).expand(c - s * Vector2(12, 4)).abs(), PixelUI.GOLD)
		box(Rect2(c, Vector2.ZERO).expand(c - s * Vector2(4, 12)).abs(), PixelUI.GOLD)
