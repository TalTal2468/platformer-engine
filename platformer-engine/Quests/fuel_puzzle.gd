class_name FuelPuzzle extends QuestConsole
## FILL HER UP: three tanks of 8, 5 and 3 without a gauge between them; the rocket wants exactly 4. Pouring stops when one is
## empty or the other full.

const HOLDS := [8, 5, 3]
const WANT := 4
const TINTS := [Color8(240, 138, 60), Color8(70, 200, 212), Color8(240, 192, 80)]
var has_now := [8, 0, 0]
var shown := [8.0, 0.0, 0.0]
var from := -1
var pours := 0

func begin() -> void:
	has_now = [8, 0, 0]
	from = -1
	pours = 0

func pour(a: int, c: int) -> void:
	var n := mini(has_now[a], HOLDS[c] - has_now[c])
	if a == c or n <= 0: return
	has_now[a] -= n
	has_now[c] += n
	pours += 1
	blip(440.0 + 60.0 * has_now[c])
	if WANT in has_now: win()

func choose(i: int) -> void:
	if from < 0: from = i
	else:
		pour(from, i)
		from = -1

func key(code: Key) -> void:
	if code in [KEY_1, KEY_2, KEY_3]: choose(code - KEY_1)
	elif code == KEY_T: begin()

func tank(i: int) -> Rect2: return Rect2(130 + i * 170, 340.0 - HOLDS[i] * 30.0, 110, HOLDS[i] * 30.0)
func click(at: Vector2) -> void: for i in 3: if tank(i).grow(24.0).has_point(at): choose(i); return

func paint() -> void:
	write(Vector2(396, 40), "THE ROCKET WANTS EXACTLY 4", 20, PixelUI.GOLD)
	for i in 3:
		shown[i] = move_toward(shown[i], has_now[i], get_process_delta_time() * 9.0)
		var r := tank(i)
		box(r, Color(0.05, 0.1, 0.14))
		var h: float = roundf(shown[i] * 15.0) * 2.0
		box(Rect2(r.position.x, r.end.y - h, r.size.x, h), TINTS[i].darkened(0.15))
		if h > 0.0: box(Rect2(r.position.x, r.end.y - h, r.size.x, 4), TINTS[i].lightened(0.4))
		for k in range(1, HOLDS[i]): box(Rect2(r.position.x, r.end.y - k * 30.0, 14, 2), Color(1, 1, 1, 0.35))
		view.draw_rect(r.grow(3.0), PixelUI.TEXT if from == i else PixelUI.BORDER_DIM, false, 3.0)
		write(Vector2(r.position.x + 4, 366), "%d    %d / %d" % [i + 1, has_now[i], HOLDS[i]], 20, PixelUI.TEXT if from != i else PixelUI.GOLD)
	write(Vector2(580, 440), "T  START AGAIN", 20, PixelUI.TEXT_DIM)

## And up she goes.
func close() -> void:
	super()
	if not won: return
	var rocket := get_tree().get_first_node_in_group("rocket_launch")
	if rocket and rocket.ignite(): Field.notice.emit("TANKS FULL   /   IGNITION")

func about() -> String: return "What is left over when a tank is full is the trick. Empty the small ones often."
## The shortest way from here, first pour first.
func advice() -> String:
	var todo := [[has_now, []]]
	var seen := {}
	while not todo.is_empty():
		var s: Array = todo.pop_front()
		if WANT in s[0]: return "NOW %s" % s[1][0] if not s[1].is_empty() else ""
		if seen.has(s[0]): continue
		seen[s[0]] = true
		for a in 3: for c in 3:
			var n := mini(s[0][a], HOLDS[c] - s[0][c])
			if a == c or n <= 0: continue
			var next: Array = s[0].duplicate()
			next[a] -= n
			next[c] += n
			todo.append([next, s[1] + ["%d INTO %d" % [a + 1, c + 1]]])
	return ""

## The stand on the pier: three glass tanks in a frame, a hose, and a gauge that has given up.
func _draw() -> void:
	var on := gone()
	var white := Color8(226, 230, 246)
	var dark := Color8(44, 46, 82)
	var b := func(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)
	b.call(-66, -8, 132, 8, dark); b.call(-64, -8, 128, 3, Color8(130, 140, 190))
	for x in [-62, 54]: b.call(x, -104, 8, 98, dark); b.call(x + 2, -102, 4, 94, Color8(240, 146, 70)); b.call(x + 2, -102, 2, 94, Color8(255, 196, 120))
	b.call(-62, -106, 124, 22, dark); b.call(-60, -104, 120, 18, Color8(240, 146, 70)); b.call(-60, -104, 120, 3, Color8(255, 196, 120))
	for i in 4: b.call(-58 + i * 9, -101, 5, 12, dark)
	draw_string(PixelUI.font(), Vector2(-18, -88), "FUEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, dark)
	b.call(38, -102, 18, 14, dark); b.call(40, -100, 14, 10, Color8(120, 250, 180) if on else Color8(90, 50, 70)); b.call(46, -98, 2, 6, Color.WHITE if on else Color8(220, 90, 90))
	for q: Array in [[-48.0, 66.0, 0.85, Color8(250, 150, 70)], [-14.0, 52.0, 0.45, Color8(70, 220, 230)], [20.0, 40.0, 0.3, Color8(250, 214, 100)]]:
		var x: float = q[0]
		var tall: float = q[1]
		var c: Color = q[3]
		var full := roundf((tall - 12.0) * float(q[2]) / 2.0) * 2.0
		b.call(x, -8 - tall, 28, tall, dark); b.call(x + 2, -6 - tall, 24, 4, white); b.call(x + 2, -14, 24, 4, white)
		b.call(x + 4, -2 - tall, 20, tall - 12, Color8(66, 74, 122)); b.call(x + 4, -14 - full, 20, full, c); b.call(x + 4, -14 - full + (2 if fmod(clock + x, 1.6) < 0.8 else 0), 10, 2, c.lightened(0.5)); b.call(x + 6, -2 - tall, 3, tall - 12, Color(1, 1, 1, 0.35))
		var up := fposmod(clock * 12.0 + x, maxf(full - 4.0, 4.0))
		b.call(x + 16, -16 - floorf(up / 2.0) * 2.0, 2, 2, c.lightened(0.6))
	for i in 9: b.call(56 + int(sin(i * 0.35) * 14.0), -84 + i * 9, 5, 10, Color8(60, 62, 92))                # the hose
	b.call(52, -88, 12, 8, Color8(210, 60, 70)); b.call(50, -12, 14, 5, Color8(170, 176, 204))
	if not on and wanted() and fmod(clock, 1.2) < 0.6: b.call(-4, -118, 8, 4, PixelUI.GOLD)
	if on: b.call(-4, -118, 8, 4, PixelUI.GOOD)
