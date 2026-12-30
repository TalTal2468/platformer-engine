class_name DroneSkins
## What the merchant sells for the drones. A skin fits every one of them and keeps its shape: the pictures are painted over
## once (body, belly, trimmings, lights, and a pattern for the better ones), and the eyes are new ones, always big ones.
## Looks only. Every drone has its own: which one is on it, Suits.coats.

## Each a row of colours from dark to light (line: one). eyes: how they look, see eye(). mark: the pattern on the body.
const LOOKS := {
	"northwind": {"line": ["1a2440"], "body": ["3f6ea8", "78b4e6", "c4ecff"], "belly": ["8fa8c8", "dceaf8", "ffffff"], "trim": ["5a78c8", "a8c4ff"], "light": ["7ee8ff", "ffffff"], "eyes": "snow"},
	"blossom": {"line": ["3a1c38"], "body": ["b84a82", "f08cb4", "ffd0e0"], "belly": ["d8a8b8", "fff0f0", "ffffff"], "trim": ["7a9c54", "b8dc80"], "light": ["ff6a9c", "ffe0ec"], "eyes": "heart"},
	"oldgrowth": {"line": ["1c2418"], "body": ["3e5a30", "6c8c44", "a8c46c"], "belly": ["6a5038", "a08058", "d0b88c"], "trim": ["8a4a2c", "d08850"], "light": ["ffb840", "fff0a8"], "eyes": "slit"},
	"koi": {"line": ["2c2030"], "body": ["c8b8b0", "f4ece4", "ffffff"], "belly": ["c8b8b0", "f4ece4", "ffffff"], "trim": ["c03a24", "ff7840"], "light": ["ffc040", "fff4c0"], "eyes": "ring", "mark": "koi"},
	"cloudlet": {"line": ["4a6a9c"], "body": ["9cbce4", "d4e6fa", "ffffff"], "belly": ["88a8d8", "b4cef0", "dcecfc"], "trim": ["6c90c8", "a4c4ee"], "light": ["ffb63c", "fff4c0"], "eyes": "ring", "mark": "puffs"},
	"snowcat": {"line": ["2a3044"], "body": ["8c98b0", "c0cbdc", "f0f5fb"], "belly": ["b8c2d2", "e8eef6", "ffffff"], "trim": ["545e76", "8a96ac"], "light": ["58d8b0", "e4fff4"], "eyes": "slit", "mark": "spots"},
	"builders": {"line": ["0c1a20"], "body": ["24404a", "3c6470", "64909a"], "belly": ["1c343c", "345a64", "54808a"], "trim": ["806838", "c8a860"], "light": ["2cc8b0", "b0fff0"], "eyes": "square", "mark": "lines"},
	"nightline": {"line": ["0c0a1c"], "body": ["1c1a3c", "34305c", "5a5488"], "belly": ["2c3050", "4c5478", "8890b8"], "trim": ["a01c60", "ff3c90"], "light": ["ff3c90", "ffc8e8"], "eyes": "scan", "mark": "stripes"},
	"emberwing": {"line": ["240c0c"], "body": ["6c1c14", "c84020", "ff9038"], "belly": ["802c18", "e87030", "ffd060"], "trim": ["ffb030", "fff0a0"], "light": ["ff7820", "ffffc0"], "eyes": "flame", "mark": "embers"},
	"starfall": {"line": ["080818"], "body": ["181840", "34307c", "6a54b8"], "belly": ["241c54", "5a3c94", "a070d0"], "trim": ["3c7ce0", "a0d8ff"], "light": ["a890ff", "ffffff"], "eyes": "star", "mark": "stars"},
	"sunforged": {"line": ["3c2008"], "body": ["a06018", "e8a830", "ffe07c"], "belly": ["b88840", "f8d888", "fffbe0"], "trim": ["1c8c88", "50e0d0"], "light": ["ffd040", "fffff0"], "eyes": "sun", "mark": "plates"},
}
## Where to look for a drone's eyes in its lights (a place in its cell), and how big the new ones are.
const EYES := {"ojos": [[Vector2(13, 13), 4.6], [Vector2(24, 13), 4.6]], "finch": [[Vector2(24, 11), 3.0]], "iris": [[Vector2(20, 14), 4.6]], "mason": [[Vector2(23, 14), 3.0]],
	"lumen": [[Vector2(18, 15), 6.6]], "patch": [[Vector2(23, 13), 2.0], [Vector2(28, 13), 2.0]], "magpie": [[Vector2(25, 10), 2.6]]}
const HEART := [["X.X", "XXX", ".X."], [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]]
const TICKS := 12                     # pictures of an eye, 10 a second

static var pictures := {}             # "koi:ojos" -> [body, lights]
static var places := {}               # "ojos:cell" -> where its eyes are
static var looks := {}                # an eye's pictures
static var plates := {}               # what of a cell is body, by its diagonal
static var noise: FastNoiseLite

static func has(id: String) -> bool: return LOOKS.has(id)

## The one that is on ("" without), for a drone the cadet has.
static func worn(drone: String) -> String:
	return Suits.coats.get(drone, "") if Upgrades.get_level(drone) > 0 else ""

static func ramp(skin: String, tone: String, t: float) -> Color:
	var row: Array = LOOKS[skin][tone]
	var u := clampf(t, 0.0, 1.0) * (row.size() - 1)
	return Color(row[int(u)]).lerp(Color(row[mini(int(u) + 1, row.size() - 1)]), u - int(u))

## Paints one drone's column of both sheets over.
static func sheets(skin: String, drone: String) -> Array:
	var key := skin + ":" + drone
	if pictures.has(key): return pictures[key]
	if noise == null:
		noise = FastNoiseLite.new()
		noise.frequency = 0.13
		noise.seed = 4
	var column := maxi(Field.DRONES.find(drone), 0) * 36
	var from := Rect2i(column, 0, 36, 360)
	var im := DroneArt.SHEET.get_image()
	var lit := DroneArt.LIT.get_image()
	for i: Image in [im, lit]: if i.is_compressed(): i.decompress()
	im = im.get_region(from)
	lit = lit.get_region(from)
	im.convert(Image.FORMAT_RGBA8)
	lit.convert(Image.FORMAT_RGBA8)
	var pale := drone in ["iris", "patch"]                    # the white ones: white is their body
	for y in 360: for x in 36:
		var c := im.get_pixel(x, y)
		if c.a < 0.1: continue
		var l := lit.get_pixel(x, y)
		var bright := c.get_luminance()
		var out: Color
		if l.a > 0.1:
			out = ramp(skin, "light", l.get_luminance() * 1.1)
			lit.set_pixel(x, y, Color(out, l.a))
		elif c.v < 0.24: out = ramp(skin, "line", 0.0).lerp(c, 0.12)
		else:
			var red := c.s > 0.5 and (c.h < 0.03 or c.h > 0.93)
			var tone := "trim" if red or (drone == "ojos" and c.s > 0.28 and c.h < 0.17) else ("body" if (c.s > 0.28) != pale else ("trim" if pale else "belly"))
			out = ramp(skin, tone, (bright - 0.16) * 1.25)
			if tone != "trim":
				var add := mark(skin, x, y % 30, out, bright)
				out = Color(add, 1.0)
				if add.a > 1.0: lit.set_pixel(x, y, out)              # it shines
		im.set_pixel(x, y, Color(out, c.a))
	pictures[key] = [ImageTexture.create_from_image(im), ImageTexture.create_from_image(lit)]
	return pictures[key]

## The pattern on the body; alpha 2: it shines in the dark too.
static func mark(skin: String, x: int, y: int, c: Color, bright: float) -> Color:
	var n := noise.get_noise_2d(x * 1.0, y * 1.25)
	match LOOKS[skin].get("mark", ""):
		"koi": if n > 0.1: return ramp(skin, "trim", 0.35 + bright * 0.7) if n < 0.36 else Color("3a2c3c").lightened(bright * 0.2)
		"spots":                                       # rosettes: dark rings, a little darker inside than out
			var q := Vector2(fposmod(x + (y / 6) % 2 * 4, 8), posmod(y, 6)) - Vector2(3.5, 2.5)
			var h := fposmod(sin((x + (y / 6) % 2 * 4) / 8 * 12.99 + y / 6 * 78.23) * 43758.5, 1.0)
			if h > 0.22 and q.length() < 2.9: return Color("4c566e").lightened(bright * 0.15) if q.length() > 1.4 and fposmod(q.angle() + h * 9.0, 2.2) > 0.5 else (c.darkened(0.14) if q.length() < 1.5 else c)
		"puffs":                                       # heaped up, one bank on the other
			var q := Vector2(fposmod(x + (y / 5) % 2 * 4, 8) - 3.5, posmod(y, 5) - 3.4)
			if bright > 0.25: return Color.WHITE if q.length() < 2.3 and q.y < 0.0 else c.lerp(Color("a8c6ec"), 0.45 if q.length() > 3.3 else 0.0)
		"lines":
			var on := (posmod(x, 7) == 3 and posmod(y / 4 + x, 3) != 0) or (posmod(y, 6) == 2 and posmod(x / 5 + y, 3) != 1)
			if on: return Color(ramp(skin, "light", 0.15 + 0.5 * bright), 2.0)
		"stripes":
			if posmod(y - x / 3, 7) == 0: return Color(ramp(skin, "light", 0.1), 2.0)
			if posmod(y - x / 3, 7) == 3 and x % 3: return Color("5ce0ff").darkened(0.35)
		"embers":
			c = c.lerp(Color("ffd050"), clampf((y - 14) / 40.0, 0.0, 0.35))
			if absf(n) < 0.035: return Color(Color("ffb038"), 2.0)
		"stars":
			c = c.lerp(Color("c050b0"), clampf(n * 1.2, 0.0, 0.5))
			var h := fposmod(sin(x * 12.99 + y * 78.23) * 43758.5, 1.0)
			if h > 0.95: return Color(1.0, 1.0, 1.0, 2.0)
			if h > 0.9: return Color("b8a8ff")
		"plates": if posmod(x + y, 8) == 0 or posmod(x - y, 11) == 0: return c.darkened(0.24)
	return c

## The middles of a drone's eyes in one cell: they are where its lights are.
static func eyes_of(drone: String, cell: Rect2) -> Array:
	var key := "%s:%d" % [drone, int(cell.position.y)]
	if places.has(key): return places[key]
	var lit := DroneArt.LIT.get_image()
	if lit.is_compressed(): lit.decompress()
	var out := []
	for e: Array in EYES[drone]:
		var a := Vector2(99, 99)
		var b := Vector2(-99, -99)
		var r: float = maxf(e[1], 2.6)
		for y in range(int(e[0].y - r - 1), int(e[0].y + r + 2)): for x in range(int(e[0].x - r), int(e[0].x + r + 1)):
			if drone == "patch" and y > 14: continue             # (that is its mouth)
			if lit.get_pixel(int(cell.position.x) + x, int(cell.position.y) + y).a > 0.1:
				a = a.min(Vector2(x, y))
				b = b.max(Vector2(x, y))
		if b.x >= a.x: out.append([((a + b) / 2.0).round(), e[1]])
	places[key] = out
	return out

## One picture of an eye: a disc with something in it that moves. k: 0 to 1 through its little film.
static func eye(skin: String, r: float, tick: int) -> Texture2D:
	var key := "%s:%.1f:%d" % [skin, r, tick]
	if looks.has(key): return looks[key]
	var half := int(ceilf(r))
	var im := Image.create(half * 2 + 1, half * 2 + 1, false, Image.FORMAT_RGBA8)
	var k := float(tick) / TICKS
	for y in range(-half, half + 1): for x in range(-half, half + 1):
		var d := Vector2(x, y).length() / (r + 0.35)
		if d > 1.0: continue
		im.set_pixel(x + half, y + half, inside(skin, Vector2(x, y) / r, d, k, r))
	looks[key] = ImageTexture.create_from_image(im)
	return looks[key]

static func inside(skin: String, p: Vector2, d: float, k: float, r: float) -> Color:
	var glow := ramp(skin, "light", 0.0)
	var hot := ramp(skin, "light", 1.0)
	var dark := ramp(skin, "line", 0.0)
	var small := r < 3.5
	var turn := fposmod(p.angle() / TAU + 1.0, 1.0)
	var shine := p.x < -0.2 and p.y < -0.2 and d < 0.75 and d > 0.4
	match LOOKS[skin].eyes:
		"snow":                                        # a snowflake, on ice
			var on := absf(p.x) < 0.16 or absf(p.y) < 0.16 or (absf(absf(p.x) - absf(p.y)) < 0.17 and d < 0.8)
			return Color.WHITE if on else glow.lerp(Color("3c78c8"), clampf(d, 0.0, 1.0))
		"heart":
			if r < 6.0:
				var rows: Array = HEART[int(not small)]
				var q := Vector2i((p * r).round()) + Vector2i((rows[0] as String).length() / 2, rows.size() / 2)
				if q.y < 0 or q.y >= rows.size() or q.x < 0 or q.x >= (rows[0] as String).length() or rows[q.y][q.x] != "X": return Color("fff4f6")
				return Color("ffd8e6") if q == Vector2i(1, 1) else glow
			var q := Vector2(p.x * 1.25, p.y * 1.25 + 0.12)
			return glow if q.y < 1.0 - absf(q.x) * 1.15 and q.y > -0.62 and not (absf(q.x) < 0.16 and q.y < -0.4) and absf(q.x) < 0.95 else Color("fff4f6")
		"slit":                                        # a cat's, wider and narrower
			var w := 0.14 + 0.16 * (0.5 + 0.5 * sin(k * TAU))
			return dark if absf(p.x) < w * (1.1 - absf(p.y)) + (0.05 if small else 0.0) else hot.lerp(glow, d).lerp(Color("c05c18"), maxf(d - 0.7, 0.0) * 2.0)
		"ring":
			return dark if d < 0.3 or (d > 0.56 and d < 0.74 and not small) else (Color.WHITE if shine else glow.lerp(hot, 1.0 - d))
		"square":                                      # rings of the builders, running inwards
			var box := maxf(absf(p.x), absf(p.y)) + k
			return hot if d < 0.2 else (glow if fposmod(box * 2.0, 1.0) < 0.45 else dark.lightened(0.05))
		"scan":                                        # a line that goes up and down
			var at := sin(k * TAU) * 0.6
			return hot if absf(p.y - at) < (0.3 if small else 0.2) else (glow.darkened(0.35) if absf(p.y - at) < 0.5 else dark.lerp(glow, 0.18))
		"flame":
			var lick := 0.75 - absf(p.x + 0.16 * sin(k * TAU + p.y * 4.0)) * 1.3
			var up := (0.9 - p.y) / 1.8                       # 0 below, 1 at the tip
			return (hot if up < lick * 0.55 else (Color("ffd048") if up < lick * 0.95 else (glow if up < lick * 1.35 else dark.lightened(0.04))))
		"star":
			var long := 0.32 + 0.68 * pow(absf(cos((turn * 5.0 + 1.25) * PI)), 1.6)
			var beat := 0.88 + 0.12 * sin(k * TAU)
			return (hot if d < long * beat * 0.95 else dark.lerp(glow, 0.25 + 0.2 * (1.0 - d)))
		"sun":                                         # rays that go round
			if d < 0.42: return hot if not shine else Color.WHITE
			return Color("fff2a0") if fposmod(turn * (5.0 if small else 8.0) + k, 1.0) < 0.5 else Color("c06010")
	return glow

## A drone in a skin. lights: only what shines.
static func paint(c: CanvasItem, at: Vector2, skin: String, drone: String, rank: int, time: float, size: float, tint: Color, lights: bool) -> void:
	var cell := DroneArt.cell(drone, rank, time)
	var corner := (at - DroneArt.CELL * size / 2.0).round()
	var sheet: Texture2D = sheets(skin, drone)[int(lights)]
	c.draw_texture_rect_region(sheet, Rect2(corner, DroneArt.CELL * size), Rect2(Vector2(0, cell.position.y), DroneArt.CELL), tint)
	var tick := int(fposmod(time, 60.0) * 10.0) % TICKS
	for e: Array in eyes_of(drone, cell):
		var t := eye(skin, e[1], tick)
		c.draw_texture_rect(t, Rect2(corner + (e[0] - (t.get_size() - Vector2.ONE) / 2.0) * size, t.get_size() * size), false, tint)
	match LOOKS[skin].get("mark", ""):
		"embers":                                      # sparks off its back
			for i in 6:
				var u := fposmod(time * 0.7 + i * 0.37, 1.0)
				var p := Vector2(10 + (i * 11) % 17 + sin(time * 3.0 + i * 2.0) * 1.5, 13.0 - u * 15.0).round()
				c.draw_rect(Rect2(corner + p * size, Vector2(size, size) * (1.0 if u > 0.4 else 1.5)), Color(Color("ffe890").lerp(Color("ff5a20"), u), 1.0 - u) * tint)
		"puffs":                                       # a little rain, and a rainbow when it thinks nobody looks
			for i in 5:
				var u := fposmod(time * 0.9 + i * 0.43, 1.0)
				c.draw_rect(Rect2(corner + Vector2(10 + (i * 7) % 18, 22.0 + u * 11.0).round() * size, Vector2(size, size * 2.0)), Color(0.45, 0.72, 1.0, (1.0 - u) * 0.9) * tint)
			var show := clampf(sin(time * 0.7) * 3.0 - 1.6, 0.0, 1.0)
			if show > 0.0: for k in 4: for i in 48:
				var a := PI + PI * i / 47.0
				c.draw_rect(Rect2(corner + (Vector2(18, 15) + Vector2(cos(a), sin(a)) * (17.0 - k)).round() * size, Vector2(size, size)), Color([Color("ff7a7a"), Color("ffd45c"), Color("7ce08c"), Color("6cb0ff")][k], 0.7 * show) * tint)
		"stars":                                       # one falls round it, now and then two twinkle
			var u := fposmod(time * 0.45, 1.0)
			for i in 6:
				var a := (u - i * 0.022) * TAU
				var p := Vector2(18 + cos(a) * 18.0, 14 + sin(a) * 7.0).round()
				if sin(a) > -0.35: c.draw_rect(Rect2(corner + p * size, Vector2(size, size)), Color(Color.WHITE.lerp(Color("a890ff"), i / 6.0), 1.0 - i * 0.16) * tint)
		"plates":                                      # light running over the metal
			var way := int(fposmod(time * 0.55, 1.0) * 110.0) - 6
			var body := diagonals(drone, cell)
			for k in 3: for p: Vector2 in body.get(way + k, []): c.draw_rect(Rect2(corner + p * size, Vector2(size, size)), Color(1.0, 1.0, 0.86, 0.75 if k == 1 else 0.4) * tint)

## The solid places of a cell by x + y.
static func diagonals(drone: String, cell: Rect2) -> Dictionary:
	var key := "%s:%d" % [drone, int(cell.position.y)]
	if plates.has(key): return plates[key]
	var im := DroneArt.SHEET.get_image()
	if im.is_compressed(): im.decompress()
	var out := {}
	for y in 30: for x in 36:
		var c := im.get_pixel(int(cell.position.x) + x, int(cell.position.y) + y)
		if c.a < 0.5 or c.v < 0.24: continue
		if not out.has(x + y): out[x + y] = []
		out[x + y].append(Vector2(x, y))
	plates[key] = out
	return out
