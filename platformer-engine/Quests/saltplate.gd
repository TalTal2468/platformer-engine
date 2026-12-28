class_name Saltplate extends QuestConsole
## THE SALT IN ITS BONES: the great old fish in ARCADIA's lake. Without the quest it is only a shadow along the bottom. With
## it, it feeds in the mud, and moves on if the cadet comes too fast; let it get used to them, and its plates can be read:
## three worn pieces with growth rings, to be slid until the rings agree (as tree rings are dated). The first six years are
## of salt water: wide or narrow, the beat of the spring it hatched by (SaltSpring), which opens the gate (SaltGate). It
## stays wild. saltplate.png: 188 x 92, its nose to the right; the breast fin below.

const PICTURE := preload("res://Assets/Planet1/saltplate.png")
const PATTERN := [1, 0, 0, 1, 1, 0]                    # 1 wide, 0 narrow
const FEEDS_AT := [Vector2(26960, 352), Vector2(27420, 372), Vector2(27760, 368)]
const BED := [[26650.0, 368.0], [26800.0, 407.0], [26950.0, 429.0], [27250.0, 447.0], [27700.0, 443.0], [28150.0, 432.0]]
const MOUTH := 28290.0                                  # behind the gate: nothing of it is seen past here
const FEELS := 400.0
const CALM := 150.0                                     # any faster, and it is off
const ROUND := [Vector2(27800, 330), Vector2(28560, 330), Vector2(27750, 340), Vector2(27200, 360), Vector2(26980, 340), Vector2(27350, 330)]
const MUD := [Color8(150, 142, 112), Color8(120, 116, 96), Color8(174, 166, 134)]
enum {SHADOW, FEEDS, FLEES, TRUSTS, ROAMS, LISTENS, LEAVES}
var phase := SHADOW
var spot := 0
var trust := 0.0
var speed := Vector2.ZERO
var facing := 1.0
var tilt := 0.0
var shown := 0.0                                        # 0 a shadow .. 1 plain to see
var beat := 0.0
var mud := []                                           # [where, speed, age, how big, colour]
var goal := Vector2.ZERO
var leg := 0
var away := 0.0
var told := false

func _ready() -> void:
	super()
	z_index = 1
	material = null
	title = "ITS PLATES"
	how = "Three plates, each worn down in another place. Slide them until AT LEAST THREE RINGS of each meet the next. The oldest years are on the left."
	won_line = "The first six years are salt. Wide, narrow, narrow, wide, wide, narrow: the beat of the water it hatched in."
	wide = Vector2(880, 600)
	global_position = FEEDS_AT[1] + Vector2(-120, 20)
	goal = global_position

func about() -> String: return "Slide the pieces until their rings agree." if phase == TRUSTS else "Go slowly. It knows you are there."
func gone() -> bool: return Quests.flags.has("salt_read")
func awake() -> float: return 1900.0
func pointed() -> bool: return phase == TRUSTS
func near() -> bool:
	if phase != TRUSTS or player == null or player.is_dead: return false
	var d := player.global_position + Vector2(0, -25) - global_position
	return absf(d.x) < 200.0 and absf(d.y) < 150.0

static func bed(x: float) -> float:
	for i in BED.size() - 1: if x <= BED[i + 1][0]: return lerpf(BED[i][1], BED[i + 1][1], clampf(inverse_lerp(BED[i][0], BED[i + 1][0], x), 0.0, 1.0))
	return BED[-1][1]

## Its voice: more felt than heard.
static func hum() -> AudioStreamWAV:
	return ShipSfx.tone("saltplate", 2.6, func(s: float) -> float:
		var f := 74.0 + 22.0 * sin(s * 1.3)
		return (sin(TAU * f * s) + 0.5 * sin(TAU * f * 1.5 * s + sin(s * 4.0)) + 0.16 * sin(TAU * f * 3.0 * s)) * sin(clampf(s / 2.6, 0.0, 1.0) * PI) * 0.8)

func live(delta: float) -> void:
	super(delta)
	var me := player.global_position + Vector2(0, -25) - global_position
	var on := Quests.active(quest) or Quests.done(quest)
	if phase == SHADOW and on:
		phase = ROAMS if gone() else FEEDS
		if phase == FEEDS and me.length() > 800.0:           # at it already, when the cadet gets here
			global_position = FEEDS_AT[spot]
			for i in 40:
				puff(nose() + Vector2(randf_range(-60, 60), 10.0), 1.6)
				mud[-1][2] = randf_range(0.0, 4.0)
	shown = move_toward(shown, 1.0 if on else 0.0, delta * 0.5)
	if Quests.active(quest) and me.length() < 330.0 and player.can_move:
		Wildlife.meet("saltplate")
		if not Quests.flags.has("salt_met"): Quests.flag("salt_met")
	var pace := 60.0
	var want := 0.0
	match phase:
		SHADOW:
			if global_position.distance_to(goal) < 30.0: goal = Vector2(27020 if goal.x > 27400 else 27800, 388)
			pace = 34.0
		FEEDS:
			goal = FEEDS_AT[spot]
			pace = 110.0
			if global_position.distance_to(goal) < 16.0:
				want = 0.3
				if randf() < delta * 26.0: puff(nose() + Vector2(randf_range(-26, 26), 12.0), 1.0)
				if fmod(clock, 3.4) < delta: for i in 14: puff(nose() + Vector2(randf_range(-40, 40), 10.0), 1.6)
			var fast := player.velocity.length() if player.in_water else 0.0
			if me.length() < FEELS and player.can_move:
				if fast > CALM: trust -= delta * 2.4
				else: trust += delta / 3.2
				trust = clampf(trust, -0.5, 1.0)
				if trust <= -0.5: flee()
				elif trust >= 1.0:
					phase = TRUSTS
					goal = Vector2(global_position.x, 330.0)
					Sfx.play(self, hum(), -12.0)
			else: trust = move_toward(trust, 0.0, delta * 0.3)
		FLEES:
			pace = 330.0
			if randf() < delta * 30.0: puff(tail(), 1.2)
			if global_position.distance_to(goal) < 40.0:
				phase = FEEDS
				trust = 0.0
		TRUSTS:
			pace = 40.0
			if me.length() > 720.0:
				phase = FEEDS
				trust = 0.0
			elif global_position.distance_to(goal) < 8.0 and absf(me.x) > 150.0 and not busy: goal.x = clampf(global_position.x + signf(me.x) * 40.0, 26960.0, 27800.0)
		ROAMS:
			pace = 62.0
			if Quests.flags.has("salt_gate"): roam(delta)
			elif global_position.distance_to(goal) < 30.0: goal = Vector2(27060 if goal.x > 27400 else 27760, 350)
		LISTENS: pace = 90.0
		LEAVES: pace = 150.0
	swim(delta, pace, want)
	for m: Array in mud:
		m[0] += m[1] * delta
		m[1] = m[1] * (1.0 - 0.9 * delta) + Vector2(0, -7.0) * delta
		m[2] += delta
	mud = mud.filter(func(m: Array) -> bool: return m[2] < 5.0)

func flee() -> void:
	phase = FLEES
	spot = (spot + (1 if player.global_position.x < global_position.x or spot == 0 else 2)) % 3
	goal = FEEDS_AT[spot]
	trust = 0.0
	for i in 26: puff(global_position + Vector2(randf_range(-150, 150), 60), 1.8)
	Sfx.play_part(self, "wind", -24.0, 1.0, 1.0, 0.6)
	if not told:
		told = true
		MiningState.say(self, "Too fast. It felt me coming. Slowly, then... and follow the mud.")

## With the gate open it comes and goes as it likes.
func roam(delta: float) -> void:
	goal = ROUND[leg]
	if global_position.distance_to(goal) > 30.0: return
	if goal.x > MOUTH and away < 24.0: away += delta
	else:
		away = 0.0
		leg = (leg + 1) % ROUND.size()

func swim(delta: float, pace: float, want: float) -> void:
	var to := goal - global_position
	var v := to.limit_length(1.0) * minf(pace, to.length() * 1.4) if to.length() > 2.0 else Vector2.ZERO
	speed = speed.move_toward(v, delta * (420.0 if phase == FLEES else 90.0))
	global_position += speed * delta
	if absf(speed.x) > 6.0: facing = move_toward(facing, signf(speed.x), delta * (4.0 if phase == FLEES else 1.6))
	elif absf(facing) < 1.0: facing = move_toward(facing, 1.0 if facing >= 0.0 else -1.0, delta * 1.6)
	tilt = lerpf(tilt, want + clampf(speed.y / 260.0, -0.2, 0.2), minf(delta * 1.6, 1.0))
	beat += delta * (1.5 + speed.length() * 0.022)

func nose() -> Vector2: return global_position + Vector2(signf(facing) * 166.0, tilt * 166.0)
func tail() -> Vector2: return global_position - Vector2(signf(facing) * 160.0, 0)
func puff(at: Vector2, big: float) -> void:
	at.y = minf(at.y, bed(at.x) - 2.0)
	mud.append([at, Vector2(randf_range(-26, 26), randf_range(-46, -10)) * big, 0.0, randf_range(12, 26) * big, MUD.pick_random()])

# ---------------------------------------------------------------- how it looks
## The fish, its middle at `at`, k px to an art pixel. past: world x beyond which it is out of sight (from its middle).
static func whole(c: CanvasItem, at: Vector2, k: float, way: float, beating: float, lean: float, clock_now: float, tint: Color, strength := 1.0, past := INF) -> void:
	var w := way if absf(way) > 0.14 else 0.14 * (1.0 if way >= 0.0 else -1.0)
	c.draw_set_transform(at, 0.0, Vector2(w, 1.0))
	for i in 47:
		var x := i * 4.0
		if (x - 92.0) * k * w > past: continue
		var dy := roundf(sin(beating + x * 0.026) * 6.0 * strength * pow(1.0 - x / 200.0, 1.5) + (x - 94.0) * lean)
		c.draw_texture_rect_region(PICTURE, Rect2((x - 94.0) * k, (dy - 48.0) * k, 4.0 * k, 92.0 * k), Rect2(x, 0, 4, 92), tint)
		if i == 39 and fmod(clock_now, 5.3) < 0.16: c.draw_rect(Rect2((x - 94.0 - 1.0) * k, (dy - 48.0 + 39.0) * k, 7.0 * k, 7.0 * k), Color8(84, 100, 104) * tint)
	if 40.0 * k * w <= past:
		var root := roundf((132.0 - 94.0) * lean + sin(beating + 132.0 * 0.026) * 1.2 * strength)
		var open := 0.75 + 0.35 * sin(clock_now * 1.5)
		c.draw_texture_rect_region(PICTURE, Rect2((132.0 - 94.0 - 38.0) * k, (root + 11.0) * k, 42.0 * k, roundf(28.0 * open) * k), Rect2(0, 94, 42, 28), tint)
	c.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for m: Array in mud:
		var u: float = m[2] / 5.0
		var s := roundf(m[3] * (0.6 + 1.5 * u) / 4.0) * 4.0
		draw_rect(Rect2(((m[0] as Vector2 - global_position - Vector2(s, s) / 2.0) / 2.0).floor() * 2.0, Vector2(s, s * 0.75)), Color(m[4], 0.6 * minf(m[2] * 4.0, 1.0) * (1.0 - u)))
	var deep := clampf((global_position.y - 200.0) / 260.0, 0.0, 1.0)
	var tint := Color(0.05, 0.16, 0.3, 0.42).lerp(Color(0.86, 0.97, 1.0).lerp(Color(0.52, 0.76, 0.92), deep), shown)
	whole(self, Vector2.ZERO, 2.0, facing, beat, tilt, clock, tint, clampf(0.5 + speed.length() / 130.0, 0.5, 1.5), MOUTH - global_position.x)
	if phase == FEEDS and trust > 0.02 and player and player.global_position.distance_to(global_position) < FEELS + 60.0:      # how used to the cadet it is
		for i in 6: draw_rect(Rect2(-34 + i * 12, -118, 8, 4), Color(0.72, 1.0, 0.94) if trust > i / 6.0 else Color(0.1, 0.2, 0.3, 0.6))

# ---------------------------------------------------------------- the plates
## The rings, from the first year on: how wide each is.
const RINGS := [5, 2, 2, 5, 5, 2, 1, 3, 1, 3, 4, 1, 2, 4, 2, 1, 3, 4, 2]
const PIECES := [[0, 8], [5, 9], [11, 8]]              # the first ring of each piece, and how many
const NAMES := ["SHOULDER", "BACK", "TAIL"]
const START := [0, 27, 9]
const U := 14.0
var offs := [0, 0, 0]
var pick := 1
var fits := [false, false]
var bad := []                                           # rings that don't meet: [between which, where]
var bad_for := 0.0
var washed := 0.0

static func where(ring: int) -> int:
	var sum := 0
	for i in ring: sum += RINGS[i]
	return sum
## Where the lines of a piece are, from its own left end.
static func lines(p: int) -> Array:
	var out := [0]
	for i in PIECES[p][1]: out.append(out[-1] + RINGS[PIECES[p][0] + i])
	return out
## Which lines of piece p and the next one don't meet; [-1] if they hardly touch.
static func trouble(p: int, a: int, b: int) -> Array:
	var one := lines(p).map(func(x: int) -> int: return x + a)
	var two := lines(p + 1).map(func(x: int) -> int: return x + b)
	var lo := maxi(one[0], two[0])
	var hi := mini(one[-1], two[-1])
	var in_one := one.filter(func(x: int) -> bool: return x >= lo and x <= hi)
	var in_two := two.filter(func(x: int) -> bool: return x >= lo and x <= hi)
	if hi <= lo or maxi(in_one.size(), in_two.size()) < 4: return [-1]
	return in_one.filter(func(x: int) -> bool: return x not in in_two) + in_two.filter(func(x: int) -> bool: return x not in in_one)

func begin() -> void:
	offs.assign(START)
	pick = 1
	fits = [false, false]
	bad = []
	washed = 0.0

func advice() -> String:
	if phase != TRUSTS or not busy: return "SWIM SLOWLY, AND STAY CLOSE"
	for i in [1, 2]: if offs[i] != where(PIECES[i][0]): return "MOVE THE %s PLATE %s" % [NAMES[i], "RIGHT" if offs[i] < where(PIECES[i][0]) else "LEFT"]
	return "F: PRESS THEM TOGETHER"

func key(code: Key) -> void:
	var w := way(code)
	if w.y != 0: pick = 1 + (pick + w.y + 1) % 2
	elif w.x != 0:
		offs[pick] = clampi(offs[pick] + w.x, 0, 52 - lines(pick)[-1])
		fits = [false, false]
		bad = []
	elif code == KEY_F:
		bad = []
		for p in 2:
			var t := trouble(p, offs[p], offs[p + 1])
			fits[p] = t.is_empty()
			for x: int in t: bad.append([p, x])
		bad_for = 2.6
		if fits[0] and fits[1]: win()
		else: Sfx.play_part(self, "stones_falling", -20.0, 0.3, 0.3, 1.4)
		return
	else: return
	blip(420.0 + 40.0 * pick)

func click(at: Vector2) -> void: for p in [1, 2]: if absf(at.y - (276.0 + p * 86.0)) < 40.0: pick = p
func run(delta: float) -> void: bad_for -= delta
func live_wash(delta: float) -> void: washed = move_toward(washed, 1.0, delta * 0.8)
func close() -> void:
	var read := won
	won = false                                         # (nothing to collect)
	super()
	if not read: return
	Quests.flag("salt_read")
	phase = ROAMS
	Sfx.play(self, hum(), -10.0)
	MiningState.say(self, "Six years of salt, and then sweet water, ever since. You weren't born here either, were you?")

## A row of beats: wide or narrow, long or short.
static func row(c: CanvasItem, at: Vector2, beats: Array, tint: Color, h := 22.0, faint_from := 99) -> float:
	var x := at.x
	for i in beats.size():
		var w := 52.0 if beats[i] == 1 else 18.0
		c.draw_rect(Rect2(x, at.y, w, h), Color(tint, 1.0 if i < faint_from else 0.25))
		c.draw_rect(Rect2(x, at.y, w, 4), Color(tint.lightened(0.45), 1.0 if i < faint_from else 0.25))
		x += w + 12.0
	return x - at.x - 12.0

func paint() -> void:
	if won: live_wash(get_process_delta_time())
	for i in 13: box(Rect2(3, 56 + i * 12, wide.x - 6, 12), Color8(24, 92, 128).lerp(Color8(10, 38, 66), i / 12.0))
	for i in 18: box(Rect2(20 + fposmod(i * 211.0, 840.0), 60 + fposmod(i * 47.0 - clock * 9.0, 140.0), 2 + 2 * (i % 2), 2), Color(0.8, 0.95, 1.0, 0.35))
	var at := Vector2(440, 142)
	whole(view, at, 2.0, 1.0, clock * 1.4, 0.0, clock, Color(0.92, 1.0, 1.0), 0.45)
	for p in 3:
		var q: Vector2 = at + [Vector2(72, -52), Vector2(8, -58), Vector2(-56, -42)][p]
		var on := p == pick and not won
		view.draw_rect(Rect2(q - Vector2(13, 13), Vector2(26, 24)), PixelUI.GOLD if on else Color(0.72, 1.0, 0.94, 0.8), false, 2.0)
		write(q + Vector2(-5, -18), str(p + 1), 20, PixelUI.GOLD if on else PixelUI.TEXT)
	for p in 3: piece(p)
	if won:
		var x := 76.0
		for i in 6:                                      # each salt year, and its beat under it
			var w: float = RINGS[i] * U
			view.draw_rect(Rect2(x + 2, 500, w - 4, 12), Color(0.5, 0.92, 1.0, washed))
			x += w
		if washed > 0.6: write(Vector2(x + 16, 513), "SALT WATER          THEN SWEET", 20, Color(0.6, 0.95, 1.0))
	else: write(Vector2(300, wide.y - 16), "W S  WHICH ONE      A D  SLIDE      F  PRESS TOGETHER", 20, PixelUI.TEAL)

func piece(p: int) -> void:
	var y := 240.0 + p * 86.0
	var x0: float = 76.0 + offs[p] * U
	var mine := lines(p)
	var long: float = mine[-1] * U
	var on := p == pick and not won
	write(Vector2(28, y + 40), str(p + 1), 20, PixelUI.GOLD if on else PixelUI.TEXT_DIM)
	box(Rect2(70, y + 66, 740, 2), Color(1, 1, 1, 0.07))
	box(Rect2(x0 + 4, y + 6, long, 62), Color(0, 0, 0, 0.4))
	for i in PIECES[p][1]:
		var ring: int = PIECES[p][0] + i
		var a: float = x0 + mine[i] * U
		var w: float = (mine[i + 1] - mine[i]) * U
		var bone := Color8(218, 206, 174) if ring % 2 == 0 else Color8(184, 170, 140)
		if ring < 6: bone = bone.lerp(Color8(120, 206, 226) if ring % 2 == 0 else Color8(82, 164, 196), washed)
		for k in 16:                                     # each line a little bowed, as rings are
			var bow := roundf(pow((k - 7.5) / 7.5, 2.0) * 3.0) * -2.0
			var worn := (Saltplate.rough(k, p) if i == 0 else 0.0)
			var torn := (Saltplate.rough(k, p + 5) if i == PIECES[p][1] - 1 else 0.0)
			box(Rect2(a + bow + worn, y + k * 4, w - worn - torn, 4), bone.darkened(0.012 * absf(k - 5.0) + (0.05 if (k + int(a / 4.0)) % 3 == 0 else 0.0)))
			box(Rect2(a + bow + w - 2.0 - torn, y + k * 4, 2, 4), Color8(94, 78, 62))
			if w > 30.0: box(Rect2(a + bow + w * 0.5, y + k * 4, 2, 4), bone.darkened(0.08))
		if ring < 6 and washed > 0.0: for k in 5: box(Rect2(a + 4 + fposmod(k * 17.0, maxf(w - 10.0, 2.0)), y + 6 + k * 11, 4, 4), Color(1, 1, 1, washed * (0.5 + 0.4 * sin(clock * 3.0 + k + ring))))
	box(Rect2(x0 + 4, y, long - 8, 2), Color8(246, 238, 214))
	if on:
		view.draw_rect(Rect2(x0 - 8, y - 6, long + 14, 76), PixelUI.GOLD, false, 2.0)
		var s := 2.0 if fmod(clock, 0.8) < 0.4 else 0.0
		for k in 6:
			box(Rect2(x0 - 16 - k * 2 - s, y + 22 + k * 2, 2, 24 - k * 4), PixelUI.GOLD)
			box(Rect2(x0 + long + 14 + k * 2 + s, y + 22 + k * 2, 2, 24 - k * 4), PixelUI.GOLD)
	if p < 2 and fits[p]:
		for x in lines(p + 1): if x + offs[p + 1] <= mine[-1] + offs[p]: box(Rect2(75 + (x + offs[p + 1]) * U, y + 60, 4, 30), PixelUI.GOOD)
	if bad_for > 0.0 and not won:
		for b: Array in bad: if b[0] == p and b[1] >= 0: box(Rect2(75 + b[1] * U, y + 60, 4, 30), PixelUI.BAD)
		for b: Array in bad: if b[0] == p and b[1] < 0: write(Vector2(600, y + 84), "NOT THREE RINGS", 20, PixelUI.BAD)

static func rough(k: int, seed_of: int) -> float: return roundf(fposmod(sin(k * 12.9 + seed_of * 7.7) * 437.5, 1.0) * 4.0) * 2.0
