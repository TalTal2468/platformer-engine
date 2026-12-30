class_name TrackPrints extends QuestConsole
## THE ELEVENTH: a patch of soft ground where a herd went over it. F kneels down: prints from above, several trails across each
## other, and only one of them limps: three deep prints, then one that hardly touches and drags. The cadet goes from print to
## print along that one; a wrong trail only shows itself when the drag doesn't come. At the end it tells where to look next.

const FIELD := Rect2(20, 58, 700, 314)
const STEP := 45.0
const NEAR := 66.0
const SPARE := 3                       ## so many mistakes, then from the start again
## The trails of each patch: the way they go (across the field, 0 to 1), how they walk ("limp", "sound", "other": also lame, but every third), how old.
const PATCHES := {
	"Prints1": [
		["limp", [[0.97, 0.76], [0.74, 0.62], [0.52, 0.30], [0.30, 0.40], [0.03, 0.64]], 0],
		["sound", [[0.02, 0.22], [0.34, 0.26], [0.62, 0.50], [0.98, 0.42]], 0],
		["sound", [[0.80, 0.98], [0.62, 0.66], [0.36, 0.72], [0.20, 0.02]], 0]],
	"Prints2": [
		["limp", [[0.98, 0.20], [0.80, 0.50], [0.60, 0.72], [0.42, 0.44], [0.26, 0.22], [0.02, 0.34]], 0],
		["sound", [[0.98, 0.62], [0.70, 0.52], [0.44, 0.62], [0.20, 0.86], [0.02, 0.80]], 0],
		["sound", [[0.10, 0.02], [0.32, 0.36], [0.56, 0.32], [0.88, 0.04]], 0],
		["sound", [[0.55, 0.98], [0.52, 0.64], [0.68, 0.28], [0.64, 0.02]], 0]],
	"Prints3": [
		["limp", [[0.97, 0.88], [0.78, 0.60], [0.60, 0.66], [0.44, 0.36], [0.24, 0.56], [0.10, 0.03]], 0],
		["other", [[0.98, 0.40], [0.72, 0.68], [0.50, 0.44], [0.30, 0.42], [0.02, 0.72]], 0],
		["sound", [[0.86, 0.02], [0.66, 0.44], [0.52, 0.78], [0.30, 0.98]], 0],
		["sound", [[0.02, 0.20], [0.26, 0.34], [0.52, 0.18], [0.98, 0.14]], 0],
		["sound", [[0.02, 0.92], [0.22, 0.70], [0.44, 0.86], [0.74, 0.94]], 0]],
}
const ENDS := {
	"Prints1": "It left the herd here, and went back towards the light. LEFT, past the clearing with the stone.",
	"Prints2": "Still alone, still limping. It drank, and went on LEFT. UP THE SLOPE, to where the falls come in.",
	"Prints3": "Up. It went UP, onto the old bough. With that leg! What's up there that's worth it?",
}
const BEFORE := {"Prints2": "Prints1", "Prints3": "Prints2"}
var prints := []                       # {at, to, kind: 0 deep 1 drags, t: which trail, i: its place in it}
var trail := []                        # what the cadet has followed, print by print
var sure := 3                          # up to here it is certain
var pick := 0
var slips := 0
var note := ""
var note_t := 0.0

func _ready() -> void:
	super()
	look = Look.NONE
	material = null
	title = "PRINTS"
	won_line = ENDS.get(String(name), "")

func ready_for() -> bool: return not BEFORE.has(String(name)) or Quests.has(quest, BEFORE[String(name)])
func wanted() -> bool: return super() and ready_for()
func about() -> String: return "Three deep prints, then one that hardly touches and drags. Then three deep ones again."

static func lay(id: String) -> Array:
	var out := []
	var t := 0
	for d: Array in PATCHES[id]:
		var c := Curve2D.new()
		var pts: Array = d[1].map(func(p: Array) -> Vector2: return FIELD.position + Vector2(p[0], p[1]) * FIELD.size)
		for i in pts.size():
			var dir: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 5.0
			c.add_point(pts[i], -dir, dir)
		var n := int(c.get_baked_length() / STEP)
		for i in n + 1:
			var at := c.sample_baked(i * STEP)
			var to := (c.sample_baked(minf(i * STEP + 6.0, c.get_baked_length())) - c.sample_baked(maxf(i * STEP - 6.0, 0.0))).normalized()
			out.append({"at": (at + to.orthogonal() * (7.0 if i % 2 else -7.0)).snapped(Vector2(2, 2)), "to": to, "kind": 1 if d[0] == "limp" and i % 4 == 3 or d[0] == "other" and i % 3 == 2 else 0, "t": t, "i": i})
		t += 1
	return out.filter(func(p: Dictionary) -> bool: return p.t == 0 or FIELD.grow(-16.0).has_point(p.at))

func begin() -> void:
	prints = lay(String(name))
	trail = [0, 1, 2, 3]
	sure = 3
	slips = 0
	pick = 0
	how = "THREE DEEP PRINTS, THEN ONE THAT DRAGS. A / D  CHOOSE THE NEXT ONE    F  FOLLOW IT"
	aim()

func here() -> Dictionary: return prints[trail[-1]]
## The prints one could go to next, from left to right as one looks along the trail.
func open() -> Array:
	var h := here()
	var out := []
	for k in prints.size():
		if k in trail: continue
		var d: Vector2 = prints[k].at - h.at
		if d.length() < NEAR and d.length() > 14.0 and d.normalized().dot(h.to) > 0.35: out.append(k)
	out.sort_custom(func(a: int, b: int) -> bool: return h.to.angle_to(prints[a].at - h.at) < h.to.angle_to(prints[b].at - h.at))
	return out

func aim() -> void: pick = clampi(open().size() / 2, 0, maxi(open().size() - 1, 0))
func right_one() -> int: return prints.find_custom(func(p: Dictionary) -> bool: return p.t == 0 and p.i == trail.size()) if not off() else -1
func off() -> bool: return trail.any(func(k: int) -> bool: return prints[k].t != 0)
func advice() -> String: return "FOLLOW THE ONE THAT LIMPS"

func key(code: Key) -> void:
	var o := open()
	if way(code).x != 0 and not o.is_empty():
		pick = posmod(pick + way(code).x, o.size())
		blip(520.0)
	elif code in [KEY_F, KEY_SPACE, KEY_ENTER] and not o.is_empty(): step(o[pick])

func step(k: int) -> void:
	trail.append(k)
	Sfx.play_part(self, "walk_grass", -20.0, 0.0, 0.2, 1.2)
	var due: bool = (trail.size() - 1) % 4 == 3
	if due and (prints[k].kind == 0 or off()): slip("It should've dragged that foot. This isn't the same animal.")
	elif not due and prints[k].kind == 1: slip("Too soon. That's another one with a bad leg.")
	elif due and not off(): sure = trail.size() - 1
	if not off() and prints[trail[-1]].t == 0 and not prints.any(func(p: Dictionary) -> bool: return p.t == 0 and p.i == trail.size()):
		win()
		return
	if open().is_empty(): slip("They just stop here. This can't be it.")
	aim()

func slip(why: String) -> void:
	slips += 1
	note = why
	note_t = 3.4
	if slips >= SPARE:
		slips = 0
		sure = 3
		note += " I've lost it. From the start."
	trail = trail.slice(0, sure + 1)
	blip(220.0)

func run(delta: float) -> void: note_t -= delta

# ---------------------------------------------------------------- how it looks
static func rnd(k: float) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

static func hoof(c: CanvasItem, at: Vector2, to: Vector2, light := false) -> void:       # two toes, pointing the way it went, and the mud they pushed up
	var deep := Color8(36, 21, 19) if not light else Color8(58, 34, 28)
	var side := to.orthogonal()
	for s: float in [-1.0, 1.0]:
		var n := 5 if light else 7
		for q in n: c.draw_rect(Rect2((at + to * (q * 3.0 - 9.0) + side * s * (7.4 - q * 0.5)).snapped(Vector2(2, 2)) - Vector2(2, 2), Vector2(4, 4)), Color8(142, 94, 72) if not light else Color8(112, 72, 56))
	for s: float in [-1.0, 1.0]:
		for q in (5 if light else 7):
			var w := 6.0 if q > 0 and q < 5 and not light else 4.0
			c.draw_rect(Rect2((at + to * (q * 3.0 - 9.0) + side * s * (4.6 - q * 0.5)).snapped(Vector2(2, 2)) - Vector2(w, w) / 2.0, Vector2(w, w)), deep)

func paint() -> void:
	view.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	view.draw_texture_rect_region(GroveGround.FILLS[0], FIELD, Rect2(Vector2(17, 9) * float(name.length() + PATCHES[String(name)].size()), FIELD.size / 2.0), Color(1.08, 1.05, 1.02))
	for k in 60: box(Rect2((FIELD.position + Vector2(rnd(k) * 690.0, rnd(k + 0.5) * 306.0)).snapped(Vector2(2, 2)), Vector2(4 + 2 * (k % 3), 4)), Color8(74, 44, 36) if k % 3 else Color8(120, 78, 60))
	for x in range(0, int(FIELD.size.x), 4):                          # moss along two edges, in blades
		for low in 2:
			var h := 12.0 + 2.0 * roundf(5.0 * sin(x * 0.021 + low * 2.0 + PATCHES[String(name)].size()) + 3.0 * sin(x * 0.067)) + 2.0 * floorf(4.0 * rnd(x + low * 0.5))
			h = clampf(h, 4.0, 34.0)
			var y := FIELD.position.y if low == 0 else FIELD.end.y - h
			box(Rect2(FIELD.position.x + x, y, 4, h), Color8(18, 101, 72) if rnd(x * 1.3 + low) < 0.2 else Color8(25, 152, 124))
			box(Rect2(FIELD.position.x + x, y + h - 4.0 if low == 0 else y, 4, 4), Color8(0, 92, 59) if low == 0 else Color8(58, 176, 130))
	for k in prints.size():
		var p: Dictionary = prints[k]
		var mine: bool = k in trail
		if p.kind == 1:
			for q in 9:                                             # the foot dragged up to it
				var d: Vector2 = (p.at - p.to * (12.0 + q * 3.0)).snapped(Vector2(2, 2))
				box(Rect2(d - Vector2(2, 2), Vector2(4, 4)), Color8(142, 94, 72))
				box(Rect2(d - Vector2(2, 0), Vector2(4, 2)), Color8(40, 24, 20))
			hoof(view, p.at, p.to, true)
		else: hoof(view, p.at, p.to)
		if mine: view.draw_rect(Rect2(p.at - Vector2(15, 15), Vector2(30, 30)), Color(0.45, 0.95, 0.85, 0.75 if trail.find(k) <= sure else 0.4), false, 2.0)
	if won: return
	for i in range(1, trail.size()):
		var a: Vector2 = prints[trail[i - 1]].at
		var b: Vector2 = prints[trail[i]].at
		for q in range(3, 6): box(Rect2(a.lerp(b, q / 8.0).snapped(Vector2(2, 2)), Vector2(2, 2)), Color(0.45, 0.95, 0.85, 0.8))
	var o := open()
	for i in o.size():
		var at: Vector2 = prints[o[i]].at
		var on := i == pick
		if on: view.draw_rect(Rect2(at - Vector2(18, 18), Vector2(36, 36)), PixelUI.GOLD, false, 3.0)
		else: view.draw_rect(Rect2(at - Vector2(16, 16), Vector2(32, 32)), Color(1.0, 0.86, 0.5, 0.35), false, 2.0)
	if note_t > 0.0:
		box(Rect2(FIELD.position.x, FIELD.end.y - 34, FIELD.size.x, 34), Color(0.02, 0.06, 0.08, 0.9))
		write(Vector2(FIELD.position.x + 12, FIELD.end.y - 11), note, 20, PixelUI.GOLD)
	for i in SPARE: box(Rect2(FIELD.end.x - 14 - i * 14, 28, 10, 10), PixelUI.TEAL if i < SPARE - slips else Color(1, 1, 1, 0.15))

func _draw() -> void:                                                # on the ground: soft earth, and prints seen from the side
	var lit := wanted()
	for k in 11: draw_rect(Rect2(-88 + k * 16, 0 + 2 * (k % 2), 16, 8), Color8(86, 52, 42) if k % 3 else Color8(74, 44, 36))
	for k in 8:
		var x := -78 + k * 20 + 4 * (k % 2)
		draw_rect(Rect2(x, 1, 10, 4), Color8(40, 24, 20))
		draw_rect(Rect2(x + 4, 1, 2, 2), Color8(104, 66, 52))
	if lit and fmod(clock, 1.6) < 0.8: for x: float in [-92.0, 88.0]: draw_rect(Rect2(x, -8, 4, 8), PixelUI.GOLD)
