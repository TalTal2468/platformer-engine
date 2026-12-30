class_name HarbourTraffic extends Node2D
## Who comes past Nordhavn: container ships of three sizes (a small feeder with cranes of its own, the ones that make fast here,
## and giants as long as two pictures, with a tug at either end), tugs on their own, and ferries. Once in a long while a cruise
## liner comes past, the biggest of all: whoever sees it was lucky. Most
## of the time the bay is empty. A horn far away is somebody out at sea (CitySound); a horn close by means: look up, one is
## here. The middling container ships all make fast under the cranes of the freight line (FreightLine), trade boxes with a train, and go on. NorthSky says where the water is; they lie between the town and the quay. Pictures are made once, in art pixels (two of the world's).

const FAR := 0.34                 # how much they move along when the cadet walks
const EMPTY := Vector2(90, 160)
const BERTH := {1.0: 1000.0, -1.0: 768.0}      # where a ship lies under the cranes (its left end), whichever way it came
const STAYS := 100.0              # and it does not wait longer than this
## name on the hull, hull, stripe, letters, containers
const LINES := [
	["NORDMAERK", Color8(112, 182, 214), Color8(232, 244, 250), Color8(24, 58, 92), [Color8(214, 220, 224), Color8(168, 176, 184), Color8(112, 182, 214), Color8(66, 110, 140)]],
	["EVERGLEN", Color8(38, 112, 78), Color8(236, 240, 230), Color8(240, 246, 236), [Color8(52, 142, 96), Color8(38, 112, 78), Color8(226, 230, 220), Color8(122, 96, 72)]],
	["MEDISEA", Color8(44, 42, 50), Color8(236, 200, 84), Color8(244, 212, 100), [Color8(230, 190, 86), Color8(196, 150, 66), Color8(126, 72, 58), Color8(226, 214, 186)]],
	["HAPPY LLOYD", Color8(222, 112, 48), Color8(38, 58, 110), Color8(28, 42, 88), [Color8(232, 128, 60), Color8(38, 66, 126), Color8(200, 92, 44), Color8(214, 220, 228)]],
	["KOSMO", Color8(34, 70, 138), Color8(214, 66, 58), Color8(236, 242, 250), [Color8(52, 98, 170), Color8(204, 62, 56), Color8(228, 232, 238), Color8(34, 70, 138)]]]
const FERRIES := [["STENNA LIDA", Color8(40, 96, 170), Color8(250, 204, 92)], ["SILVA LINE", Color8(40, 122, 110), Color8(236, 240, 230)], ["VIKINGA", Color8(178, 48, 52), Color8(226, 232, 240)]]
## name, hull, its colour, the band on its funnels, letters
const LINERS := [["SYMPHONY OF THE NORTH", Color8(222, 229, 239), Color8(40, 96, 170), Color8(250, 204, 92), Color8(30, 66, 122)], ["QUEEN OF THE FJORDS", Color8(44, 58, 92), Color8(206, 66, 54), Color8(240, 232, 214), Color8(250, 226, 160)]]
const WHEEL := Vector2(1022, 42)      # the middle of a liner's big wheel, in its picture
const LAMPS := [Vector2(20, 168), Vector2(180, 24), Vector2(392, 26), Vector2(630, 74), Vector2(924, 32), Vector2(1191, 22), Vector2(1530, 196)]      # and its strings of lamps
const TUGS := [["SVITSA", Color8(196, 48, 48), Color8(238, 226, 200)], ["SMITTY", Color8(36, 62, 118), Color8(240, 160, 60)], ["ARRO", Color8(224, 122, 60), Color8(232, 240, 250)]]
## speed; weight: how much water it moves; line: its waterline in the picture; bow: how far that is short of the picture there;
## crest: how high the water stands at its bow; name: size, how far along, above the water; funnel; lamp: above the water
const SHAPES := {
	"cargo": {"speed": 40.0, "weight": 1.0, "line": 336.0, "bow": 76.0, "crest": 1.0, "name": [50, 0.44, 16.0], "funnel": Vector2(84, 88), "lamp": 100.0},
	"giant": {"speed": 34.0, "weight": 1.5, "line": 448.0, "bow": 106.0, "crest": 1.6, "name": [70, 0.4, 10.0], "funnel": Vector2(580, 60), "lamp": 142.0},
	"feeder": {"speed": 54.0, "weight": 0.6, "line": 196.0, "bow": 42.0, "crest": 0.7, "name": [30, 0.56, 16.0], "funnel": Vector2(64, 34), "lamp": 70.0},
	"ferry": {"speed": 58.0, "weight": 0.6, "line": 240.0, "bow": 80.0, "crest": 0.8, "name": [30, 0.5, 8.0], "funnel": Vector2(220, 30), "lamp": 84.0},
	"liner": {"speed": 40.0, "weight": 1.7, "line": 576.0, "bow": 160.0, "crest": 1.7, "name": [60, 0.79, 112.0], "funnel": Vector2(410, 50), "lamp": 172.0},
	"tug": {"speed": 74.0, "weight": 0.4, "line": 112.0, "bow": 34.0, "crest": 0.6, "name": [10, 0.42, 4.0], "funnel": Vector2(48, 36), "lamp": 34.0}}
static var made := {}
static var told := false                          # the cadet has said so once
static var until := randi_range(5, 14)            # so many others, and then a liner

var ships := []                   # {kind, which, x (along the bay), way, heard, art}
var wait := randf_range(12.0, 26.0)
var clock := 0.0
var view := Rect2()
var water := 0.0                  # where they float (world y)

var foam := []                   # what they drag along: [x (along the bay), how far this side of the ship, speed, age, how long it lasts, big]
var owed := 0.0
static var turns := []            # who comes next: everyone has a turn before anyone has another (it goes on from visit to visit)
var calls := true                 # the next one makes fast here (the first one always does)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("harbour_traffic")

## How much a passing ship lifts the water at x (world), 0 .. 1: most by its bow, then a long train of waves behind it.
func swell(x: float) -> float:
	var most := 0.0
	for s: Dictionary in ships:
		var bow: float = s.x + s.long if s.way > 0.0 else s.x
		var behind: float = (bow - (x - view.position.x + view.position.x * FAR)) * s.way
		most = maxf(most, SHAPES[s.kind].weight * s.go * (exp(behind / 90.0) if behind < 0.0 else exp(-behind / 700.0)))
	return most

## The water sticks to the hull: it is torn along, comes off at the stern, and goes on after the ship, slower and slower.
func drag(delta: float) -> void:
	for q: Array in foam:
		q[0] += q[2] * delta
		q[2] *= 1.0 - 0.32 * delta
		q[1] += (3.2 if q[1] > 6.0 else 1.6) * delta * (1.0 + q[5] * 0.3)
		q[3] += delta
	foam = foam.filter(func(q: Array) -> bool: return q[3] < q[4])
	for s: Dictionary in ships:
		var pace: float = s.way * s.speed
		var big: float = SHAPES[s.kind].weight
		pace *= s.go
		owed += delta * (34.0 + 26.0 * big) * s.go
		while owed > 0.0 and foam.size() < 420:
			owed -= 1.0
			var luck := randf()
			var stern: float = s.x + 16.0 if s.way > 0.0 else s.x + s.long - 16.0
			if luck < 0.62: foam.append([stern - s.way * randf_range(0, 30), randf_range(0, 14) * big, pace * randf_range(0.35, 0.85), 0.0, randf_range(7, 15) * (0.5 + 0.5 * big), randi_range(2, 6)])      # the stern: churned up
			elif luck < 0.86: foam.append([s.x + randf() * s.long, randf_range(0, 5), pace * randf_range(0.5, 0.9), 0.0, randf_range(1.5, 3.5), randi_range(2, 5)])      # along its side
			else: foam.append([s.x + (s.long - 40.0 if s.way > 0.0 else 40.0), randf_range(2, 8), pace * randf_range(0.2, 0.5), 0.0, randf_range(3, 7), randi_range(3, 7)])      # off the bow

func _process(delta: float) -> void:
	clock += delta
	if view.size.x < 1.0 or Letterbox.cutscene(self): return
	var from := view.position.x * FAR
	for s: Dictionary in ships:
		sail(s, delta)
		s.x += s.way * s.speed * s.go * delta
		if not s.heard and s.x < from + view.size.x + 60.0 and s.x + s.long > from - 60.0:
			s.heard = true
			match s.kind:
				"giant": for i in 3: get_tree().create_timer(i * 4.4).timeout.connect(horn.bind("ship_horn", -11.0 - i * 3.0, 0.52))
				"feeder": horn("ship_horn", -20.0, 1.12)
				"cargo": for i in 2: get_tree().create_timer(i * 3.2).timeout.connect(horn.bind("ship_horn", -13.0 - i * 3.0, 0.72))
				"ferry": horn("ship_horn", -17.0, 1.05)
				"liner":
					for i in 3: get_tree().create_timer(i * 6.0).timeout.connect(horn.bind("ship_horn", -8.0 - i * 3.0, 0.4))
					if not told: get_tree().create_timer(9.0).timeout.connect(marvel)
				_: if not s.led: horn("diesel_horn", -20.0, 1.1)
	drag(delta)
	ships = ships.filter(func(s: Dictionary) -> bool: return s.x < from + view.size.x + 2600.0 and s.x + s.long > from - 2600.0 and not (s.heard and (not s.berth or s.leave) and (s.x > from + view.size.x + 1400.0 if s.way > 0.0 else s.x + s.long < from - 1400.0)))
	if not ships.is_empty(): return
	wait -= delta
	if wait > 0.0: return
	wait = randf_range(EMPTY.x, EMPTY.y)
	var kind := "cargo" if calls else next()
	calls = false
	if kind == "cargo": berth()
	else: send(kind)

func marvel() -> void:
	if told or Letterbox.cutscene(self): return
	told = true
	MiningState.say(self, "That's not a ship. That's a town. With a big wheel on it.")

## About one in fifteen is a liner. Of the others, a giant or a ferry is always the first of a round, the other one not long after it.
static func next() -> String:
	until -= 1
	if until < 0:
		until = randi_range(11, 17)
		return "liner"
	if turns.is_empty():
		var grand := ["giant", "ferry"]
		grand.shuffle()
		var rest := ["cargo", "feeder", "tug"]
		rest.shuffle()
		turns = [grand[0], rest[0], grand[1], rest[1], "cargo", rest[2]]
	return turns.pop_front()

## How fast it goes (0 .. 1): one that makes fast here slows down in good time, lies still, and gets going again.
func sail(s: Dictionary, delta: float) -> void:
	if not s.berth: return
	if s.leave: s.go = minf(s.go + delta * 0.09, 1.0)
	elif s.rest:
		s.stay += delta
		if s.stay > STAYS: cast_off(s)
	else:
		var to_go: float = (s.stop - s.x) * s.way
		s.go = clampf(sqrt(maxf(to_go, 0.0) / 320.0), 0.06, 1.0)
		if to_go < 0.8:
			s.rest = true
			s.go = 0.0

## A container ship that will lie under the cranes. Its boxes can be taken off, and put on.
func berth(which := -1, way := 0.0) -> Dictionary:
	var s := send("cargo", which, way)
	s.berth = true
	s.stop = BERTH[s.way]
	s.x = minf(s.x, s.stop - 700.0) if s.way > 0.0 else maxf(s.x, s.stop + 700.0)
	for t: Dictionary in ships: if t.led: t.x = s.x + s.long + 90.0 if s.way > 0.0 else s.x - t.long - 90.0
	s.stack = stacks(s.which)
	s.im = cargo(s.which)
	s.art = ImageTexture.create_from_image(s.im)
	return s

func moored() -> Dictionary:
	for s: Dictionary in ships: if s.berth: return s
	return {}

func cast_off(s: Dictionary) -> void:
	if s.leave: return
	s.rest = false
	s.leave = true
	if seen(s) and is_inside_tree(): get_tree().create_timer(2.2, false).timeout.connect(horn.bind("ship_horn", -15.0, 0.72))

func seen(s: Dictionary) -> bool:
	var from := view.position.x * FAR
	return s.x < from + view.size.x and s.x + s.long > from

## Left edge of a stack, along the bay.
func stack_x(s: Dictionary, i: int) -> float:
	var x: float = s.stack[i][0] * 2.0
	return s.x + x if s.way > 0.0 else s.x + s.long - x - 58.0

func take(s: Dictionary, i: int) -> Array:
	var on: Array = s.stack[i][1]
	f(s.im, s.stack[i][0], DECK - on.size() * 11 - 1, 29, 12, Color(0, 0, 0, 0))
	s.art.update(s.im)
	return on.pop_back()

func put(s: Dictionary, i: int, what: Array) -> void:
	var on: Array = s.stack[i][1]
	on.append([what[0], what[1]])
	crate(s.im, s.stack[i][0], DECK - on.size() * 11, what[0], what[1])
	s.art.update(s.im)

func horn(what: String, loud: float, pitch: float) -> void:
	if is_inside_tree() and not Letterbox.cutscene(self): Sfx.play_part(self, what, loud, 0.0, 0.0, pitch * randf_range(0.97, 1.03), Sfx.nature_bus())

## One sets out, just outside the picture.
func send(kind: String, which := -1, way := 0.0) -> Dictionary:
	if way == 0.0: way = 1.0 if randf() < 0.5 else -1.0
	var all: Array = {"ferry": FERRIES, "liner": LINERS, "tug": TUGS}.get(kind, LINES)
	if which < 0: which = randi() % all.size()
	var art := picture(kind, which)
	var long := art.get_width() * 2.0
	var from := view.position.x * FAR
	var s := {"kind": kind, "which": which, "way": way, "heard": false, "led": false, "berth": false, "leave": false, "rest": false, "served": false, "stay": 0.0, "stop": 0.0, "go": 1.0, "speed": SHAPES[kind].speed, "art": art, "long": long, "x": from - long - 80.0 if way > 0.0 else from + view.size.x + 80.0}
	ships.append(s)
	var great := kind == "giant" or kind == "liner"
	if great or (kind == "cargo" and randf() < 0.6):              # a tug shows it the way; a great one has one behind it too
		for ahead: bool in [true, false] if great else [true]:
			var t := send("tug", -1, way)
			t.led = true
			t.speed = s.speed
			if ahead: s.x -= way * (t.long + 110.0)                        # (so that it is not there all at once)
			t.x = s.x + long + 90.0 if (way > 0.0) == ahead else s.x - t.long - 90.0
	return s

# ---------------------------------------------------------------- the pictures
static func f(im: Image, x: float, y: float, w: float, h: float, c: Color) -> void: im.fill_rect(Rect2i(int(x), int(y), int(w), int(h)), c)
static func dice(a: float, b := 0.0) -> float: return SideRoom.dice(a, b)

static func picture(kind: String, which: int) -> ImageTexture:
	var key := kind + str(which)
	if not made.has(key): made[key] = ImageTexture.create_from_image({"cargo": cargo, "giant": giant, "feeder": feeder, "ferry": ferry, "liner": liner, "tug": tug}[kind].call(which))
	return made[key]

## A hull, bow to the right: `deck` its height in the picture, `foot` the waterline.
static func hull(im: Image, from: int, to: int, deck: int, foot: int, c: Color, stripe: Color, rake := 0.6) -> void:
	for y in range(deck - 6, foot + 6):
		var u := (foot - y) * rake
		var x1 := to + int(u) - (8 if y > foot else 0)
		if y < deck: x1 = to + int(u); f(im, maxi(x1 - 26 - (deck - y) * -4, 0), y, 26 - (deck - y) * 4, 1, c); continue
		var x0 := from + maxi(0, (y - foot + 10)) / 2
		var tone := c if y < foot - 3 else Color8(150, 46, 52)
		f(im, x0, y, x1 - x0, 1, tone.darkened(0.16 * float(y - deck) / (foot - deck)))
	f(im, from, deck, to - from + (foot - deck) * rake, 1, c.lightened(0.45))
	f(im, from + 2, deck + 4, to - from + (foot - deck) * rake - 5, 1, stripe)
	f(im, from + 4, foot - 9, to - from - 4, 1, Color8(120, 240, 246))
	for i in int((to - from) / 34.0): f(im, from + 16 + i * 34, deck + 6, 1, foot - deck - 12, c.darkened(0.14))
	f(im, to + 2, deck + 9, 5, 5, c.darkened(0.4)); f(im, to + 3, deck + 10, 3, 6, Color8(150, 160, 172))

const DECK := 124
## One container.
static func crate(im: Image, x: int, y: int, c: Color, plate: bool) -> void:
	f(im, x, y, 29, 11, c.darkened(0.5)); f(im, x, y, 29, 10, c.darkened(0.12)); f(im, x, y, 29, 1, c.lightened(0.3))
	for r in 9: f(im, x + 2 + r * 3, y + 2, 1, 7, c.darkened(0.28))
	if plate: f(im, x + 6, y + 3, 16, 4, c.lightened(0.35)); f(im, x + 8, y + 4, 12, 1, c.darkened(0.3))

## What stands on her deck: [x, its boxes from below [colour, with a plate], can a crane get at it]
static func stacks(which: int) -> Array:
	var out := []
	var i := 0
	for x in range(76, 548, 31):
		if x > 410 and x < 460: continue
		var on := []
		for k in 4 + int(dice(i, which + 1.0) * 5.0) - (2 if x > 500 else 0): on.append([LINES[which][4][int(dice(i * 9 + k, which + 3.0) * 4.0) % 4], dice(i * 5 + k, 8.0) > 0.7])
		out.append([x, on, x < 370 or x > 470])
		i += 1
	return out

static func cargo(which: int) -> Image:
	var l: Array = LINES[which]
	var im := Image.create(620, 176, false, Image.FORMAT_RGBA8)
	var deck := 124
	var foot := 168
	hull(im, 4, 576, deck, foot, l[1], l[2])
	for q: Array in stacks(which):                                             # the boxes, a stack at a time
		var x: int = q[0]
		var high: int = q[1].size()
		f(im, x - 2, deck - high * 11 - 3, 1, high * 11 + 3, Color8(60, 70, 88))
		for k in high: crate(im, x, deck - (k + 1) * 11, q[1][k][0], q[1][k][1])
		f(im, x, deck - high * 11 - 1, 29, 1, Color8(226, 238, 250))
	f(im, 416, 30, 38, deck - 30, Color8(212, 222, 234)); f(im, 416, 30, 6, deck - 30, Color8(240, 246, 252)); f(im, 408, 22, 56, 10, Color8(32, 44, 66)); f(im, 408, 23, 56, 5, Color8(255, 226, 140)); f(im, 404, 18, 62, 4, Color8(240, 246, 252)); f(im, 404, 32, 62, 1, Color8(120, 240, 246))      # its bridge, wide as the ship
	for y in 7: for x in 4: f(im, 425 + x * 7, 42 + y * 11, 4, 5, Color8(255, 226, 140) if dice(x + y * 4, which + 5.0) > 0.35 else Color8(62, 84, 120))
	f(im, 432, 4, 2, 14, Color8(180, 192, 208)); f(im, 426, 8, 14, 1, Color8(180, 192, 208)); f(im, 446, 10, 8, 8, Color8(226, 236, 246))
	f(im, 22, 72, 38, deck - 72, Color8(212, 222, 234)); f(im, 22, 72, 5, deck - 72, Color8(240, 246, 252)); f(im, 30, 46, 24, 28, l[1]); f(im, 30, 46, 24, 4, Color8(38, 42, 56)); f(im, 30, 56, 24, 6, l[2]); f(im, 38, 50, 8, 18, l[2].darkened(0.1)); f(im, 40, 53, 4, 12, l[1])      # funnel, with the line's mark
	for y in 4: for x in 4: f(im, 31 + x * 7, 80 + y * 10, 4, 5, Color8(255, 226, 140) if dice(x + y * 4, which + 9.0) > 0.4 else Color8(62, 84, 120))
	for x: int in [66, 402]:                                                   # two stiff sails that turn with the wind
		f(im, x, 8, 8, deck - 8, Color8(150, 166, 188)); f(im, x, 8, 3, deck - 8, Color8(226, 236, 246)); f(im, x, 8, 8, 2, Color8(120, 240, 246)); for k in 9: f(im, x, 20 + k * 11, 8, 1, Color8(110, 126, 150))
	f(im, 556, 96, 2, 28, Color8(180, 192, 208)); f(im, 554, 94, 6, 3, Color8(255, 240, 190))
	return im

## Boxes on a deck, in one go: from x on, so many side by side, so high (least, most).
static func pile(im: Image, which: int, x: int, deck: int, least: int, most: int, seed_at: float) -> void:
	var high := least + int(dice(seed_at, which + 2.0) * (most - least + 1))
	f(im, x - 2, deck - high * 11 - 3, 1, high * 11 + 3, Color8(60, 70, 88))
	for k in high: crate(im, x, deck - (k + 1) * 11, LINES[which][4][int(dice(seed_at * 9 + k, which + 3.0) * 4.0) % 4], dice(seed_at * 5 + k, 8.0) > 0.7)
	f(im, x, deck - high * 11 - 1, 29, 1, Color8(226, 238, 250))

static func windows(im: Image, x: int, y: int, wide: int, high: int, many: float) -> void:
	for r in high: for k in wide: f(im, x + k * 7, y + r * 11, 4, 5, Color8(255, 226, 140) if dice(x + k + r * 5, many) > 0.35 else Color8(62, 84, 120))

static func stack_mark(im: Image, x: int, y: int, w: int, h: int, l: Array) -> void:      # a funnel, with the mark of its line
	f(im, x, y, w, h, l[1]); f(im, x, y, w, 4, Color8(38, 42, 56)); f(im, x, y, 3, h, l[1].lightened(0.25)); f(im, x, y + 10, w, 6, l[2]); f(im, x + w / 2 - 5, y + 6, 10, 16, l[2].darkened(0.1)); f(im, x + w / 2 - 2, y + 9, 4, 10, l[1])

## As long as two pictures: the bridge far forward, the engine aft, and boxes to the height of a church.
static func giant(which: int) -> Image:
	var l: Array = LINES[which]
	var im := Image.create(1240, 236, false, Image.FORMAT_RGBA8)
	var deck := 160
	hull(im, 4, 1180, deck, 224, l[1], l[2])
	f(im, 10, 208, 1172, 2, l[2]); for x in range(40, 1180, 92): f(im, x, 178, 6, 6, l[1].darkened(0.35)); f(im, x + 1, 179, 4, 2, Color8(255, 226, 140))
	var i := 0
	for x in range(18, 1160, 31):
		i += 1
		if (x > 256 and x < 338) or (x > 806 and x < 868): continue
		pile(im, which, x, deck, 7 if x < 1080 else 4, 10 if x < 1080 else 6, i + 40.0)
		if i % 2 == 0: f(im, x - 2, deck - 58, 2, 58, Color8(150, 162, 186)); f(im, x - 4, deck - 58, 6, 2, Color8(206, 216, 232)); f(im, x - 4, deck - 30, 6, 1, Color8(206, 216, 232))      # what they are lashed to
	# the engine, with two funnels
	f(im, 266, 66, 66, deck - 66, Color8(212, 222, 234)); f(im, 266, 66, 7, deck - 66, Color8(242, 248, 253)); f(im, 266, 64, 66, 3, Color8(242, 248, 253)); f(im, 266, 110, 66, 1, Color8(120, 240, 246))
	stack_mark(im, 274, 30, 24, 36, l); stack_mark(im, 304, 38, 20, 28, l); windows(im, 278, 78, 7, 7, which + 9.0)
	# the bridge, higher than all of it, with wings out to either side
	f(im, 820, 26, 44, deck - 26, Color8(212, 222, 234)); f(im, 820, 26, 7, deck - 26, Color8(242, 248, 253)); f(im, 856, 26, 8, deck - 26, Color8(178, 192, 212))
	f(im, 806, 18, 72, 12, Color8(32, 44, 66)); f(im, 806, 19, 72, 6, Color8(255, 226, 140)); for x in range(812, 878, 8): f(im, x, 19, 1, 6, Color8(32, 44, 66))
	f(im, 802, 14, 80, 4, Color8(242, 248, 253)); f(im, 802, 30, 80, 2, Color8(120, 240, 246)); windows(im, 830, 40, 4, 10, which + 5.0)
	f(im, 838, 0, 2, 14, Color8(180, 192, 208)); f(im, 830, 4, 18, 1, Color8(180, 192, 208)); f(im, 852, 6, 9, 8, Color8(226, 236, 246)); f(im, 826, 8, 4, 6, Color8(226, 236, 246))
	for x: int in [258, 866]:                                                  # its stiff sails
		f(im, x, 8, 9, deck - 8, Color8(150, 166, 188)); f(im, x, 8, 3, deck - 8, Color8(226, 236, 246)); f(im, x, 8, 9, 2, Color8(120, 240, 246)); for k in 13: f(im, x, 20 + k * 11, 9, 1, Color8(110, 126, 150))
	f(im, 1186, 118, 2, 42, Color8(180, 192, 208)); f(im, 1183, 116, 8, 3, Color8(255, 240, 190)); f(im, 1170, 150, 14, 6, Color8(150, 162, 186))
	return im

## A small one, that goes round the little harbours and brings two cranes along.
static func feeder(which: int) -> Image:
	var l: Array = LINES[which]
	var im := Image.create(330, 104, false, Image.FORMAT_RGBA8)
	var deck := 70
	hull(im, 4, 306, deck, 98, l[1], l[2])
	for i in 7: if i != 3: pile(im, which, 78 + i * 31, deck, 2, 4 if i < 6 else 2, i + 70.0)
	f(im, 14, 26, 46, deck - 26, Color8(212, 222, 234)); f(im, 14, 26, 5, deck - 26, Color8(242, 248, 253)); f(im, 10, 18, 56, 9, Color8(32, 44, 66)); f(im, 12, 19, 53, 5, Color8(255, 226, 140)); for x in range(18, 64, 8): f(im, x, 19, 1, 5, Color8(32, 44, 66))
	f(im, 8, 15, 60, 3, Color8(242, 248, 253)); f(im, 14, 44, 46, 1, Color8(120, 240, 246)); windows(im, 24, 32, 5, 3, which + 6.0); stack_mark(im, 22, 2, 18, 14, [l[0], l[1], l[2]]); f(im, 50, 4, 1, 11, Color8(180, 192, 208)); f(im, 46, 7, 9, 1, Color8(180, 192, 208))
	for x: int in [70, 180]:                                                   # its cranes, laid down
		f(im, x, 14, 6, deck - 14, Color8(232, 176, 66)); f(im, x, 14, 2, deck - 14, Color8(250, 214, 130)); f(im, x - 2, 12, 10, 8, Color8(196, 140, 52)); f(im, x + 4, 14, 3, 3, Color8(62, 84, 120))
		for k in 84: f(im, x + 6 + k, 15 + k * 0.07, 1, 2, Color8(232, 176, 66) if k % 7 else Color8(170, 118, 46))
		f(im, x + 88, 21, 1, 5, Color8(60, 70, 88))
	f(im, 296, 52, 2, 18, Color8(180, 192, 208)); f(im, 294, 50, 6, 3, Color8(255, 240, 190))
	return im

## The one to and fro over the bay: lorries on the car deck, a few rows of windows, one funnel.
static func ferry(which: int) -> Image:
	var l: Array = FERRIES[which]
	var im := Image.create(400, 128, false, Image.FORMAT_RGBA8)
	var white := Color8(214, 222, 234)
	var foot := 120
	hull(im, 6, 352, 82, foot, white, l[1])
	f(im, 8, 104, 352, 14, l[1]); f(im, 8, 104, 352, 1, l[1].lightened(0.3)); f(im, 9, 114, 348, 1, l[2])
	f(im, 2, 76, 8, 26, Color8(120, 132, 152)); f(im, 3, 77, 6, 2, Color8(232, 176, 66)); f(im, 3, 84, 6, 2, Color8(232, 176, 66))      # the ramp, up
	for i in 11:                                                               # open to the side: who comes along
		var x := 22 + i * 27
		f(im, x, 88, 23, 12, Color8(38, 48, 70)); f(im, x, 88, 23, 1, Color8(255, 214, 120))
		var who := dice(i, which + 3.0)
		var tone: Color = [Color8(222, 112, 48), Color8(52, 98, 170), Color8(232, 236, 242), Color8(52, 142, 96)][int(dice(i, 7.0 + which) * 3.99)]
		if who > 0.55: f(im, x + 2, 91, 13, 8, tone); f(im, x + 16, 93, 5, 6, tone.darkened(0.2)); f(im, x + 18, 94, 3, 2, Color8(160, 220, 240)); f(im, x + 4, 99, 3, 1, Color8(16, 20, 30)); f(im, x + 16, 99, 3, 1, Color8(16, 20, 30))
		elif who > 0.2: f(im, x + 4, 96, 12, 3, tone); f(im, x + 7, 94, 6, 2, Color8(160, 220, 240)); f(im, x + 5, 99, 2, 1, Color8(16, 20, 30)); f(im, x + 13, 99, 2, 1, Color8(16, 20, 30))
	for d in 4:
		var y := 73 - d * 10
		var x0 := 34 + d * 12
		var x1 := 336 - d * 14
		f(im, x0, y, x1 - x0, 9, white.darkened(0.04 * (d % 2))); f(im, x0, y, x1 - x0, 1, Color8(242, 247, 253)); f(im, x0, y + 9, x1 - x0, 1, Color8(150, 164, 188)); f(im, x1, y + 2, 4, 7, white.darkened(0.14))
		for i in int((x1 - x0 - 10) / 9.0): f(im, x0 + 5 + i * 9, y + 3, 6, 4, Color8(255, 220, 130) if dice(i, d * 3.0 + which) > 0.4 else Color8(74, 98, 138))
	f(im, 262, 32, 44, 11, white); f(im, 264, 34, 44, 5, Color8(40, 56, 84)); for i in 5: f(im, 266 + i * 9, 35, 6, 3, Color8(150, 220, 236)); f(im, 260, 30, 50, 2, Color8(242, 247, 253))      # the bridge
	for i in 4: f(im, 96 + i * 34, 45, 20, 4, Color8(238, 142, 64)); f(im, 98 + i * 34, 44, 16, 1, Color8(255, 190, 120))
	for k in 22: f(im, 102 - k / 5, 40 - k, 30, 1, l[1])                         # the funnel
	f(im, 97, 17, 32, 3, Color8(36, 42, 58)); f(im, 99, 27, 30, 4, l[2]); f(im, 98, 20, 3, 18, l[1].lightened(0.25))
	f(im, 284, 12, 2, 18, Color8(180, 192, 208)); f(im, 278, 17, 14, 1, Color8(180, 192, 208)); f(im, 281, 14, 8, 2, Color8(232, 236, 242))
	for i in 13: f(im, 12 + i * 3, 72, 1, 10, Color8(180, 192, 208)); f(im, 12, 72, 22, 1, Color8(200, 210, 224))      # rails at the stern
	return im

## The great one, longer than the longest box ship. Two towers of balconies with a park between them, and a fair on the roof.
static func liner(which: int) -> Image:
	var l: Array = LINERS[which]
	var im := Image.create(1560, 304, false, Image.FORMAT_RGBA8)
	var white := Color8(214, 222, 234)
	var bright := Color8(242, 247, 253)
	var edge := Color8(150, 164, 188)
	var grey := Color8(180, 192, 208)
	var gold := Color8(255, 220, 130)
	var glass := Color8(74, 98, 138)
	hull(im, 8, 1470, 206, 288, l[1], l[2], 0.8)
	f(im, 10, 270, 1474, 3, l[2])
	for r in 3: for i in 98:                                                   # portholes, up to where its name begins
		if r == 1 and i % 14 == 6: f(im, 26 + i * 9, 216 + r * 14, 14, 10, l[1].darkened(0.28)); f(im, 27 + i * 9, 217 + r * 14, 12, 1, l[1].lightened(0.3))
		elif not (r == 1 and i % 14 == 7): f(im, 28 + i * 9, 218 + r * 14, 4, 4, gold if dice(i, r + which * 5.0) > 0.35 else glass)
	f(im, 40, 187, 1330, 19, Color8(44, 56, 82)); f(im, 40, 187, 1330, 1, gold); f(im, 40, 204, 1330, 2, bright)      # the promenade, and the boats over it
	for i in 111: f(im, 44 + i * 12, 199, 2, 5, Color8(255, 226, 150) if i % 2 else Color8(120, 140, 176))
	for i in 28:
		var x := 50 + i * 47
		f(im, x, 190, 34, 8, Color8(238, 126, 52)); f(im, x + 2, 189, 30, 3, Color8(250, 246, 238)); f(im, x + 3, 198, 28, 1, Color8(170, 80, 40)); f(im, x + 5, 193, 24, 2, Color8(60, 72, 98)); f(im, x - 3, 187, 2, 12, grey); f(im, x + 35, 187, 2, 12, grey)
	for d in 12:
		var y := 178 - d * 9
		var from := 24 + maxi(d - 1, 0) * 9
		var to := 1404 - int(d * d * 1.1) - d * 6
		for part: Array in ([[from, 560], [704, to]] if d > 6 else [[from, to]]):
			var x0: int = part[0]
			var x1: int = part[1]
			f(im, x0, y, x1 - x0, 9, white.darkened(0.045 * (d % 2))); f(im, x0, y, x1 - x0, 1, bright); f(im, x0, y + 8, x1 - x0, 1, edge)
			if d == 3:                                                         # the halls: glass from end to end
				f(im, x0 + 6, y + 1, x1 - x0 - 12, 7, Color8(52, 78, 116))
				for i in int((x1 - x0 - 16) / 6.0): f(im, x0 + 8 + i * 6, y + 2, 5, 5, Color8(255, 206, 110) if dice(int(i / 9.0), 40.0 + which) > 0.3 else Color8(130, 214, 232))
				continue
			for i in int((x1 - x0 - 12) / 8.0):
				var on := dice(i + x0, d * 3.0 + which)
				f(im, x0 + 6 + i * 8, y + 2, 6, 5, gold if on > 0.45 else (Color8(140, 214, 232) if on > 0.36 else glass))
				f(im, x0 + 6 + i * 8, y + 6, 6, 1, Color8(188, 204, 222))
				if i % 16 == 15: f(im, x0 + 5 + i * 8, y + 1, 8, 7, white.lightened(0.2))
		if d > 0 and d < 10: f(im, from - 7, y + 7, 8, 2, bright); f(im, from - 6, y + 4, 1, 3, grey); f(im, from - 3, y + 4, 3, 3, [Color8(84, 206, 224), gold][d % 2])      # terraces at the stern
		f(im, to, y + 2, 5, 7, white.darkened(0.12)); f(im, to + 5, y + 5, 3, 4, white.darkened(0.2))
	for x: int in [420, 940]:                                                  # lifts behind glass
		f(im, x, 80, 18, 106, Color8(48, 96, 124)); f(im, x, 80, 2, 106, bright); f(im, x + 16, 80, 2, 106, edge)
		for k in 11: f(im, x + 3, 84 + k * 9, 12, 1, Color8(120, 200, 220))
		f(im, x + 4, 100 + int(dice(x, which) * 60.0), 10, 8, gold)
	f(im, 1236, 103, 68, 11, white); f(im, 1238, 105, 68, 6, Color8(30, 42, 66)); for i in 8: f(im, 1240 + i * 8, 106, 6, 3, Color8(150, 224, 240)); f(im, 1232, 101, 76, 2, bright)      # the bridge
	# the park between the towers
	f(im, 560, 121, 144, 3, Color8(74, 128, 74)); f(im, 560, 80, 2, 42, edge); f(im, 702, 80, 2, 42, edge)
	for i in 11:
		var tall := 10 + int(dice(i, 21.0) * 12.0)
		f(im, 571 + i * 12, 122 - tall / 2, 2, tall / 2, Color8(112, 82, 62)); f(im, 567 + i * 12, 118 - tall, 10, tall - 3, Color8(48, 128, 84)); f(im, 569 + i * 12, 116 - tall, 6, 3, Color8(48, 128, 84)); f(im, 569 + i * 12, 119 - tall, 3, 3, Color8(118, 192, 108))
	f(im, 560, 88, 144, 3, white); f(im, 560, 84, 144, 1, grey); for i in 18: f(im, 562 + i * 8, 84, 1, 5, grey)
	# the roof: funnels, slides, pools, a screen, a wheel, a dome
	var top := 79
	f(im, 124, top - 4, 436, 4, white); f(im, 704, top - 4, 494, 4, white); f(im, 124, top - 4, 436, 1, bright); f(im, 704, top - 4, 494, 1, bright)
	top -= 4
	for x: int in [196, 270]:
		for k in 44: f(im, x - k / 3, top - 1 - k, 42, 1, l[2])
		for k in 44: f(im, x - k / 3, top - 1 - k, 4, 1, l[2].lightened(0.25)); f(im, x + 36 - k / 3, top - 1 - k, 6, 1, l[2].darkened(0.2))
		for k in 7: f(im, x - (k + 20) / 3, top - 21 - k, 42, 1, l[3])
		f(im, x - 17, top - 48, 48, 5, Color8(36, 42, 58))
	for x: int in [146, 344, 1166]: f(im, x, top - 13, 13, 11, bright); f(im, x + 2, top - 15, 9, 15, bright); f(im, x + 8, top - 10, 4, 8, white.darkened(0.15))      # domes for the radio
	for k in 3: f(im, 388 + k * 60, top - 44 + k * 4, 3, 44 - k * 4, grey); f(im, 380 + k * 60, top - 44 + k * 4, 18, 2, white)
	for q: Array in [[384, Color8(240, 110, 130), 0.0, 17.0], [396, Color8(80, 190, 224), 2.0, 14.0], [410, Color8(250, 204, 92), 4.2, 19.0]]:      # slides, round and round
		for k in 88: f(im, q[0] + k * 1.35 + 8.0 * sin(k * 0.34 + q[2]), top - 40 + k * 0.4 + q[3] * 0.35 * cos(k * 0.34 + q[2]), 5, 3, q[1] if sin(k * 0.34 + q[2]) > -0.3 else (q[1] as Color).darkened(0.3))
	for x: int in [520, 722, 800]: f(im, x, top - 3, 34 if x < 600 else 62, 3, Color8(84, 214, 232)); f(im, x, top - 3, 34 if x < 600 else 62, 1, Color8(206, 250, 250))      # pools
	for i in 15: f(im, 716 + i * 11, top - 11, 9, 2, [l[2], bright, Color8(240, 150, 70)][i % 3]); f(im, 718 + i * 11, top - 12, 5, 1, [l[2], bright, Color8(240, 150, 70)][i % 3]); f(im, 720 + i * 11, top - 9, 1, 9, grey)
	f(im, 888, top - 40, 72, 34, Color8(36, 42, 58)); f(im, 891, top - 37, 66, 28, Color8(70, 160, 200)); f(im, 891, top - 21, 66, 12, Color8(34, 78, 118)); f(im, 934, top - 34, 9, 9, Color8(255, 236, 170)); f(im, 900, top - 24, 20, 6, bright); f(im, 904, top - 28, 10, 4, bright); f(im, 896, top - 6, 4, 6, grey); f(im, 948, top - 6, 4, 6, grey)
	for k in 90:                                                               # the wheel (its cars go round: _draw)
		var a := k * TAU / 90.0
		f(im, WHEEL.x + cos(a) * 30.0 - 1.0, WHEEL.y + sin(a) * 30.0 - 1.0, 2, 2, bright if k % 6 else gold); f(im, WHEEL.x + cos(a) * 25.0, WHEEL.y + sin(a) * 25.0, 1, 1, grey)
	for k in 30: f(im, WHEEL.x - k * 0.55 - 1.0, WHEEL.y + k * 1.12, 3, 2, grey); f(im, WHEEL.x + k * 0.55 - 1.0, WHEEL.y + k * 1.12, 3, 2, grey)
	for y in 26:                                                               # a glass dome over the bow
		var w := int(42.0 * sqrt(maxf(1.0 - pow((25 - y) / 26.0, 2.0), 0.0)))
		f(im, 1118 - w, top - 26 + y, w * 2, 1, Color8(110, 200, 214).lerp(Color8(52, 116, 138), y / 26.0)); f(im, 1118 - w, top - 26 + y, 2, 1, Color8(230, 252, 252))
	for i in 5: f(im, 1082 + i * 18, top - 20 + absi(i - 2) * 6, 1, 20 - absi(i - 2) * 6, Color8(214, 246, 250))
	f(im, 1086, top - 3, 64, 2, gold)
	f(im, 1190, top - 50, 3, 50, grey); f(im, 1180, top - 38, 23, 2, grey); f(im, 1184, top - 46, 15, 2, bright); f(im, 1182, top - 28, 19, 5, white)      # the mast
	f(im, 1424, 199, 74, 2, grey); for i in 10: f(im, 1424 + i * 8, 199, 1, 8, grey); f(im, 1440, 202, 20, 5, Color8(74, 128, 104)); f(im, 1446, 201, 8, 1, bright)      # where the helicopter lands
	return im

static func tug(which: int) -> Image:
	var l: Array = TUGS[which]
	var im := Image.create(96, 62, false, Image.FORMAT_RGBA8)
	hull(im, 4, 74, 42, 56, l[1], l[2], 0.7)
	f(im, 2, 43, 80, 3, Color8(36, 38, 50)); for i in 9: f(im, 6 + i * 9, 45, 6, 5, Color8(36, 38, 50)); f(im, 8 + i * 9, 46, 2, 3, Color8(84, 88, 102))      # tyres along it
	f(im, 32, 24, 34, 18, l[2]); f(im, 32, 24, 34, 1, Color.WHITE); f(im, 38, 12, 24, 13, l[2]); f(im, 36, 10, 29, 3, l[1]); f(im, 40, 15, 21, 5, Color8(255, 226, 140)); for x: int in [46, 53]: f(im, x, 15, 1, 5, Color8(60, 72, 92))
	for i in 3: f(im, 37 + i * 9, 30, 4, 5, Color8(255, 226, 140))
	f(im, 20, 20, 9, 22, l[1]); f(im, 20, 20, 9, 3, Color8(36, 38, 50)); f(im, 20, 27, 9, 3, l[2]); f(im, 49, 0, 2, 11, Color8(180, 192, 208)); f(im, 45, 3, 10, 1, Color8(180, 192, 208)); f(im, 10, 36, 6, 6, Color8(84, 88, 102)); f(im, 38, 21, 25, 1, Color8(120, 240, 246))
	return im

# ---------------------------------------------------------------- on the water
## What moves on a liner: the cars of its big wheel, and lamps on strings from end to end.
func fair(at: Vector2, right: bool, long: float) -> void:
	for k in 10:
		var p := WHEEL + Vector2.from_angle(clock * 0.16 + k * TAU / 10.0) * 30.0
		if k < 5: for j in 13: spot(at, right, long, WHEEL.lerp(p, (j + 1) / 14.0) + (p - WHEEL) * -(j % 2) * 1.0, Vector2(1, 1), Color8(180, 192, 208))
		spot(at, right, long, p + Vector2(-3, 0), Vector2(6, 5), [Color8(240, 110, 130), Color8(80, 190, 224), Color8(250, 204, 92)][k % 3])
		spot(at, right, long, p + Vector2(-2, 2), Vector2(4, 1), Color8(255, 240, 190))
	for i in LAMPS.size() - 1:
		var many := int(LAMPS[i].distance_to(LAMPS[i + 1]) / 9.0)
		for k in many:
			var u := float(k) / many
			var on := sin(clock * 1.7 + k * 1.9 + i) > -0.55
			spot(at, right, long, (LAMPS[i].lerp(LAMPS[i + 1], u) + Vector2(0, 14.0 * sin(u * PI))).round(), Vector2(2, 2), [Color8(255, 226, 140), Color8(255, 246, 214), Color8(255, 190, 110)][k % 3] if on else Color8(150, 120, 90))

func spot(at: Vector2, right: bool, long: float, p: Vector2, big: Vector2, c: Color) -> void:
	p = p.round()
	draw_rect(Rect2(at.x + (p.x * 2.0 if right else long - (p.x + big.x) * 2.0), at.y + p.y * 2.0, big.x * 2.0, big.y * 2.0), c)

## NorthSky tells it, every picture, what is seen and how high the water is.
func lay(now: Rect2, at: float) -> void:
	view = now
	water = at
	queue_redraw()

func px2(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(floorf(x / 2.0) * 2.0, floorf(y / 2.0) * 2.0, maxf(roundf(w / 2.0) * 2.0, 2.0), maxf(roundf(h / 2.0) * 2.0, 2.0))

func _draw() -> void:
	var c := self
	var now := view
	for q: Array in foam:                                                      # what is still on its way, and rocks with the waves
		var u: float = q[3] / q[4]
		var wide: float = q[5] * (2.0 + 3.0 * u)
		c.draw_rect(px2(now.position.x + q[0] - now.position.x * FAR - wide / 2.0, water + 2.0 + q[1] + sin(clock * 2.2 + q[0] * 0.03) * 2.0, wide, 2 if u > 0.4 or q[5] < 4 else 4), Color(0.9, 0.98, 1.0, 0.8 * (1.0 - u) * minf(q[3] * 3.0, 1.0)))
	for s: Dictionary in ships:
		var foot := floorf((water + (6.0 if s.kind == "tug" else 0.0) + roundf(sin(clock * 0.9 + s.which) * (0.8 if s.kind != "tug" else 1.4)) * 2.0) / 2.0) * 2.0
		var x := floorf((now.position.x + s.x - now.position.x * FAR) / 2.0) * 2.0
		if x > now.end.x + 200.0 or x + s.long < now.position.x - 200.0: continue
		var art: ImageTexture = s.art
		var tall := art.get_height() * 2.0
		var shape: Dictionary = SHAPES[s.kind]
		var line: float = shape.line
		var at := Vector2(x, foot - line)
		var right: bool = s.way > 0.0
		var hull_tone: Color = Color8(214, 224, 236) if s.kind == "ferry" else {"tug": TUGS, "liner": LINERS}.get(s.kind, LINES)[s.which][1]
		var deep := 1.0 if s.kind != "tug" else 0.45
		var stern: float = x + 14.0 if right else x + s.long - 14.0
		for k in 7:                                                            # its colours, broken up in the water
			c.draw_rect(Rect2(x + 14.0 + roundf(sin(clock * 1.9 + k * 1.3) * 5.0) * 2.0, foot + k * 6.0 * deep, s.long - 40.0 - k * 8.0, 4), Color(hull_tone.darkened(0.45), 0.5 - k * 0.065))
		if s.rest:                                                             # made fast: lines to the quay
			for q: Array in [[x + 40.0, x - 60.0], [x + s.long - 90.0, x + s.long + 20.0]]:
				for k in 14: c.draw_rect(px2(lerpf(q[0], q[1], k / 13.0), foot - 84.0 + 60.0 * k / 13.0 + 14.0 * sin(k / 13.0 * PI), 9, 2), Color8(196, 206, 222))
		for k in 34 if s.go > 0.04 else 0:                                                           # the two arms of the wake, and the smooth lane between them
			var back: float = k * (26.0 if s.kind != "tug" else 11.0)
			var fade: float = (1.0 - k / 34.0) * minf(s.go * 1.3, 1.0)
			var wx: float = stern - s.way * back
			var bob := sin(k * 0.9 - clock * 3.2) * 2.0
			var arm := back * 0.045 + 3.0
			c.draw_rect(px2(wx - 13.0, foot - 2.0 + arm * 0.2, 26, arm), Color8(34, 78, 118, int(120 * fade)))
			c.draw_rect(px2(wx - 12.0, foot + arm + bob, 24.0 * deep + 4.0, 4 if k < 16 else 2), Color(0.9, 0.98, 1.0, 0.75 * fade))
			c.draw_rect(px2(wx - 12.0, foot + arm + bob + 4.0, 24.0 * deep + 4.0, 2), Color8(26, 58, 96, int(150 * fade)))
			if k % 2 == 0: c.draw_rect(px2(wx - 8.0, foot - 4.0 + bob * 0.5, 16.0 * deep + 4.0, 2), Color(0.86, 0.96, 1.0, 0.5 * fade))
		if right: c.draw_texture_rect(art, Rect2(at, Vector2(s.long, tall)), false)
		else: c.draw_texture_rect(art, Rect2(at, Vector2(-s.long, tall)), false)
		if s.kind == "liner": fair(at, right, s.long)
		var bow: float = x + s.long - shape.bow if right else x + shape.bow
		var reach: float = s.long - shape.bow      # along the hull, from the stern to the bow
		var step := 12.0 if s.kind != "tug" else 6.0
		for i in int(reach / step) + 3:                                         # the water against it: up at the bow, drawn down along the side, up again behind
			var u: float = i * step / reach
			var up: float = (15.0 * exp(-absf(u - 1.0) * 16.0) - 3.0 * sin(clampf(u, 0.0, 1.0) * PI) + 6.0 * exp(-u * 18.0)) * s.go * shape.crest + sin(i * 0.8 + clock * 4.0) * 1.8 + sin(i * 0.31 + clock * 2.3) * 1.6
			var wx: float = stern + s.way * i * step
			var q := px2(wx - step / 2.0, foot - 1.0 - up, step + 2.0, up + 9.0)
			c.draw_rect(q, Color8(50, 100, 142, 235))
			c.draw_rect(Rect2(q.position, Vector2(q.size.x, 4 if up > 6.0 or (i + int(clock * 5.0)) % 5 == 0 else 2)), Color(0.92, 0.99, 1.0, 0.95 if up > 5.0 else 0.65))
		for i in 18 if s.go > 0.2 else 0:                                                           # it curls over at the bow, and falls
			var u := fposmod(clock * 1.1 + i / 18.0, 1.0)
			var big: float = shape.crest if s.kind != "tug" else 0.5
			c.draw_rect(px2(bow + s.way * (14.0 - u * 74.0) * big, foot - (10.0 + 20.0 * sin(u * PI) * (0.5 + 0.5 * dice(i))) * big + u * 14.0 * big, (12.0 - u * 8.0) * big + 2.0, 4), Color(0.95, 0.99, 1.0, 0.95 - u * 0.75))
		var funnel := at + (shape.funnel as Vector2)
		if not right: funnel.x = at.x + s.long - (funnel.x - at.x)
		for i in 9:                                                            # warm air from the funnel
			var u := fposmod(clock * 0.14 + i / 9.0, 1.0)
			var big := roundf(4.0 + 11.0 * u) * 2.0 * (1.0 if s.kind != "tug" else 0.6)
			c.draw_rect(Rect2(((funnel + Vector2(-s.way * u * 130.0 + sin(u * 8.0 + i) * 8.0, -u * 90.0 - big)) / 2.0).floor() * 2.0, Vector2(big, big)), Color(0.7, 0.78, 0.9, 0.2 * (1.0 - u)))
		var called: String = {"ferry": FERRIES, "liner": LINERS, "tug": TUGS}.get(s.kind, LINES)[s.which][0]
		var ink: Color = Color8(236, 242, 250) if s.kind == "ferry" else (TUGS[s.which][2] if s.kind == "tug" else (LINERS[s.which][4] if s.kind == "liner" else LINES[s.which][3]))
		var size: int = shape.name[0]
		var where := Vector2(s.long * shape.name[1], line - shape.name[2])
		if not right: where.x = s.long - where.x
		c.draw_string(PixelUI.font(), (at + where - Vector2(TalkBox.wide_of(called, size) / 2.0, 0)).round(), called, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
		if fposmod(clock, 1.6) < 0.8:                                          # lights: red at one end, green at the other
			for q: Array in [[0.02, Color8(255, 90, 80)], [0.93, Color8(110, 255, 160)]]:
				var p: Vector2 = at + Vector2(s.long * (q[0] if right else 1.0 - q[0]), line - shape.lamp)
				c.draw_rect(Rect2(p.round(), Vector2(4, 4)), q[1]); c.draw_rect(Rect2(p.round() - Vector2(4, 4), Vector2(12, 12)), Color(q[1], 0.3))
