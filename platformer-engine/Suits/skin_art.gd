class_name SkinArt
@warning_ignore_start("integer_division")
## The merchant's skins, drawn over the cadet the way SuitArt draws the suits: colours, what is on the helmet (crown), what is
## on the body and behind it (parts), and what lies over the visor (mask). `open`: how far wings are spread, 0 to 1.

## shell in the light, shell in the shade, trim, metal, visor; and the light of the eyes
const PAL := {
	"spartan": ["d99a4e", "8a5028", "ffd45c", "7a5a3a", "a8691a"], "dragon": ["e04a3e", "8c1e34", "ffcb4a", "7a3e34", "2a0a12"],
	"leviathan": ["2a5e86", "12304e", "46f5cf", "35607c", "03121a"], "inti": ["ffd45a", "b87a26", "2fc9b8", "8e5c2c", "1e1020"],
	"ronin": ["454064", "24203a", "ff4a80", "625c8a", "0d0a16"], "frost": ["b4d2e8", "6486ac", "f2fbff", "5c7090", "0c1e34"],
	"corsair": ["c2404c", "72203a", "ffcf5c", "54404e", "160c14"], "astra": ["ece2c6", "a89a7c", "4a84d0", "706e66", "15181e"],
	"starbound": ["9aa6ba", "4c5668", "cdd8e8", "333b4b", "ffc01e"]}
const EYE := {"spartan": "fffbe0", "dragon": "ffe45a", "leviathan": "a6fff0", "inti": "fff3b0", "ronin": "5cf2ff", "frost": "8fe8ff", "corsair": "ffb05c", "astra": "9cffb0", "starbound": "ffc01e"}
const WINGED := ["spartan", "dragon", "inti", "starbound"]
## Skins whose visor shows no eyes.
const BLIND := ["starbound"]
static var boot := 1.0               # the starbound suit starting up: chest, wings, visor
static var flare := 0.0              # its visor, at a dash

static func has(id: String) -> bool: return PAL.has(id)

## The top of the helmet, x by x.
static func brow(x: int) -> float: return maxf(0.0, maxf(17.0 - x, x - 29.0)) if x > 13 else 4.0 + (13 - x) * 2.0

static func crown(c: CanvasItem, id: String, o: Vector2, clock: float, tint: Color) -> void:
	var r := func(x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(o + Vector2(x, y), Vector2(w, h)), col * tint)
	match id:
		"starbound":                                            # plates over the brow, a ridge, and two blades that listen
			for x in range(13, 33): r.call(x, brow(x) - 1, 1, 3, Color("6d788c") if x < 24 else Color("55607a"))
			for x in range(15, 30): r.call(x, brow(x) - 2, 1, 1, Color("b9c5d8"))
			for q: Array in [[16, -4, 11, 2], [14, -3, 4, 2]]: r.call(q[0], q[1], q[2], q[3], Color("3d4658"))
			for i in 10: r.call(17 + i, -4, 1, 1, Color("1d6cff").lerp(Color("c8fbff"), pow(maxf(0.0, cos(clock * 3.0 - i * 0.5)), 4.0)))
			for q: Array in [[11, -3, 3, 4], [9, -6, 3, 4], [7, -9, 2, 4], [6, -11, 1, 3]]: r.call(q[0], q[1], q[2], q[3], Color("6d788c"))
			for q: Array in [[11, -3, 1, 4], [9, -6, 1, 4], [7, -9, 1, 4], [6, -11, 1, 3]]: r.call(q[0], q[1], q[2], q[3], Color("5ce6ff") if fmod(clock, 1.8) > 0.12 else Color.WHITE)
			r.call(28, 1, 4, 2, Color("3d4658"))
		"spartan":                                              # a crest from the brow to the neck, that sways
			for x in range(10, 31):
				var tall := roundf(8.0 * pow(sin(PI * (x - 8.0) / 24.0), 0.5)) + (1 if x % 4 == 0 else 0)
				var y := brow(x)
				var sway := roundf(sin(clock * 3.2 + x * 0.35) * 0.7)
				r.call(x, y - tall + sway, 1, tall - sway, [Color("e8403c"), Color("b8243a"), Color("ff6e58")][x % 3])
				r.call(x, y - tall + sway, 1, 1, Color("ff9a7c"))
				r.call(x, y, 1, 1, Color("ffe08a"))
				r.call(x, y + 1, 1, 1, Color("8a5028"))
		"dragon":
			for far: int in [1, 0]:
				var shade := 0.3 * far
				for q: Array in [[24, -2, 3, 3], [22, -4, 3, 3], [20, -6, 3, 2], [17, -8, 4, 2], [14, -9, 3, 1], [12, -10, 2, 1], [19, -10, 2, 3], [18, -12, 1, 2]]: r.call(q[0] + far * 4, q[1] - far, q[2], q[3], Color("ffcb4a").darkened(shade))
				for q: Array in [[22, -4, 2, 1], [20, -6, 2, 1], [17, -8, 3, 1]]: r.call(q[0] + far * 4, q[1] - far, q[2], q[3], Color("fff0a8").darkened(shade))
			for i in 4: r.call(28 + i, -1 + i, 2, 2, Color("ffcb4a") if i % 2 == 0 else Color("e08a2c"))
		"leviathan":                                            # spines; a light runs along them
			for i in 7:
				var x := 12 + i * 3
				var tall: int = [3, 5, 7, 8, 7, 5, 3][i]
				var lit := pow(0.5 + 0.5 * sin(clock * 3.0 - i * 0.8), 3.0)
				var y := brow(x)
				r.call(x, y - tall / 2, 2, tall / 2 + 1, Color("1b4668"))
				r.call(x, y - tall, 1, tall - tall / 2, Color("1b4668").lerp(Color("46f5cf"), 0.35 + 0.65 * lit))
				r.call(x, y - tall - 1, 1, 1, Color("46f5cf").lerp(Color.WHITE, lit))
		"inti":
			for i in 9:
				var x := 14 + i * 2
				var tall: int = [4, 6, 8, 9, 10, 9, 8, 6, 4][i] + int(roundf(sin(clock * 2.0 + i * 0.7) * 0.6))
				var col: Color = [Color("e8483e"), Color("2fc9b8"), Color("ffe08a")][i % 3]
				r.call(x, -tall, 2, tall, col)
				r.call(x, -tall, 1, tall, col.lightened(0.3))
				r.call(x, -tall, 2, 1, Color("fff6d0"))
			r.call(14, 0, 18, 2, Color("ffd45a"))
			r.call(14, 2, 18, 1, Color("a86a20"))
			for i in 5: r.call(15 + i * 4, 0, 1, 1, Color("2fc9b8"))
		"ronin":
			for q: Array in [[17, -3, 13, 1], [15, -2, 17, 2], [13, 0, 20, 2]]: r.call(q[0], q[1], q[2], q[3], Color("2c2744"))
			for i in 4: r.call(17 + i * 4, -3, 1, 4, Color("5a5480"))
			r.call(13, 1, 20, 1, Color("ff4a80"))
			for s: int in [-1, 1]:                               # the crescent over the brow
				for q: Array in [[1, -4, 2], [2, -6, 2], [3, -8, 2], [4, -10, 2]]: r.call(26 + s * q[0], q[1], 1.0 if q[1] == -10 else 2.0, q[2], Color("ffd45c") if s > 0 else Color("e0a83c"))
			r.call(25, -3, 4, 2, Color("ffe9a0"))
		"frost":
			for q: Array in [[11, 0, 4, 3], [9, -3, 3, 4], [8, -7, 2, 5], [9, -9, 1, 2], [31, 0, 4, 3], [34, -3, 3, 4], [36, -7, 2, 5], [36, -9, 1, 2]]: r.call(q[0], q[1], q[2], q[3], Color("9fdcff"))
			for q: Array in [[9, -3, 1, 4], [8, -7, 1, 5], [34, -3, 1, 4], [36, -7, 1, 5]]: r.call(q[0], q[1], q[2], q[3], Color.WHITE)
			for x in range(13, 34): r.call(x, brow(x) - 2 + (x * 7 % 3) / 2, 1, 3, Color("f2fbff") if x % 3 else Color("c4dcee"))
		"corsair":
			for x in range(13, 33): r.call(x, brow(x) - 1, 1, 4, Color("3c3450") if x % 5 != 2 else Color("574c74"))
			for x in range(14, 32, 4): r.call(x, brow(x), 1, 1, Color("ffe9c0"))
			var wag := roundf(sin(clock * 4.0) * 1.0)
			r.call(11, 3, 3, 3, Color("574c74"))
			r.call(7, 5 + wag, 5, 2, Color("3c3450"))
			r.call(8, 8 - wag, 4, 2, Color("3c3450"))
		"astra":
			for x in range(14, 32): r.call(x, brow(x) - 1, 1, 2, Color("5a5c66"))
			r.call(17, -10, 1, 10, Color("8a8c96"))
			r.call(16, -11, 3, 2, Color("ff5a50") if fmod(clock, 1.4) < 0.5 else Color("6a2a30"))
			for q: Array in [[24, -3, 3, 3], [22, -5, 7, 2], [21, -6, 9, 1], [25, -8, 1, 2]]: r.call(q[0], q[1], q[2], q[3], Color("d4d0c0"))

## One feather after the other, from lying along the back to a fan. side: -1 behind the back, 1 beyond the visor.
static func wing(c: CanvasItem, root: Vector2, side: float, open: float, cols: Array, n: int, long: float, clock: float, tint: Color, skin := false) -> void:
	var beat := sin(clock * (7.0 if open > 0.8 else 1.8)) * 0.16 * open
	for i in n:
		var u := i / float(n - 1)
		var a := lerpf(0.12 + 0.35 * u, lerpf(0.75, 2.75, u) + beat * (0.4 + u), open)
		var way := Vector2(side * sin(a), cos(a))
		var far := lerpf(15.0 - 4.0 * u, long * (0.62 + 0.38 * sin(u * 2.6 + 0.25)), open)
		if skin: far *= 1.0 - 0.22 * absf(sin(u * PI * 3.0))
		var bone := skin and i % 4 == 0
		var col: Color = cols[2] if bone else cols[i % 2]
		if side > 0.0: col = col.darkened(0.25)
		var last := Vector2(999, 999)
		var k := 0.0
		while k < far:
			var p := (root + way * k).round()
			if p != last: c.draw_rect(Rect2(p, Vector2(1, 1) if k > far - 2.0 and not skin else (Vector2(2, 2) if k > far * 0.72 or open < 0.3 else Vector2(3, 3))), (cols[2] if k > far - 3.0 and not skin else col) * tint)
			last = p
			k += 1.4

## One blade of the starbound wings: from root, dark steel with a cutting edge of light that something runs along.
static func shard(c: CanvasItem, root: Vector2, way: Vector2, long: float, wide: float, side: float, clock: float, tint: Color) -> void:
	var over := Vector2(-way.y, way.x) * side
	var tip := root + way * long
	var a := root.min(tip) - Vector2(wide, wide)
	var b := root.max(tip) + Vector2(wide, wide)
	for y in range(int(a.y), int(b.y) + 1): for x in range(int(a.x), int(b.x) + 1):
		var p := Vector2(x, y) - root
		var u := p.dot(way) / long
		if u < 0.0 or u > 1.0: continue
		var v := p.dot(over) / wide                          # 1: the cutting edge, below 0: the back of the blade
		var full := minf(u * 6.0 + 0.35, 1.0) * (1.0 - u)
		if v > full or v < -0.45 * full: continue
		var col := Color("1d6cff").lerp(Color("5ce6ff"), minf(u * 1.6, 1.0)).lerp(Color.WHITE, clampf(u * 4.0 - 3.0, 0.0, 1.0))
		if v < full - 1.5 / wide:
			col = [Color("465166"), Color("5d6a82"), Color("7f8da6"), Color("b4c1d6")][mini(int(u * 4.6), 3)]
			if absf(u - 0.42) < 0.6 / long * 1.4: col = Color("232a38")
			elif v < -0.1: col = col.darkened(0.25)
		elif absf(u - fposmod(clock, 1.6)) < 0.09: col = Color.WHITE
		c.draw_rect(Rect2(x, y, 1, 1), (col if side < 0.0 else col.darkened(0.22)) * tint)

## Five a side. They let go of the back one after the other, and hang there on light alone.
static func blades(c: CanvasItem, root: Vector2, side: float, open: float, clock: float, tint: Color, small := 1.0) -> void:
	for i: int in [4, 0, 3, 1, 2]:
		var go := clampf(open * 1.7 - (4 - i) * 0.16, 0.0, 1.0)
		go = 1.0 - pow(1.0 - go, 2.0)
		var a := lerpf(0.1 + 0.13 * i, 0.7 + 0.54 * i + sin(clock * 2.4 - i * 0.5) * 0.06, go)
		var way := Vector2(side * sin(a), cos(a))
		var from := root + way * (3.5 + sin(clock * 3.1 + i) * 0.6) * go + Vector2(-side * i * 0.4, i * 1.2) * (1.0 - go)
		var long: float = lerpf([15.0, 16.0, 15.0, 13.0, 11.0][i], [14.0, 20.0, 27.0, 25.0, 18.0][i], go) * small
		shard(c, from, way, long, lerpf(3.4, [6.0, 7.6, 8.4, 7.6, 6.0][i], go) * small, side, clock * 1.5 - i * 0.22, tint)
		if go > 0.5:                                         # what holds it, and what comes off its tip
			c.draw_rect(Rect2((root + way * 1.6).round(), Vector2(1, 1)), Color("c8fbff") * tint)
			var u := fposmod(clock * 1.3 + i * 0.37, 1.0)
			var bit := from + way * (long + u * 6.0) + Vector2(0, u * 3.0)
			c.draw_rect(Rect2(bit.round(), Vector2(1, 1)), Color(0.36, 0.9, 1.0, (1.0 - u) * go) * tint)

static func parts(c: CanvasItem, id: String, pal: Array, o: Vector2, clock: float, open: float, behind: bool, tint: Color) -> void:
	var trim: Color = pal[2]
	var r := func(x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(o + Vector2(x, y), Vector2(w, h)), col * tint)
	match id:
		"starbound":
			var on := clampf(boot * 4.0, 0.0, 1.0)
			if behind:
				var out := open * clampf(boot * 4.0 - 1.0, 0.0, 1.0)
				if out > 0.1: blades(c, o + Vector2(31, 10), 1.0, out, clock + 0.4, tint, 0.86)
				blades(c, o + Vector2(13, 9), -1.0, out, clock, tint)
			else:
				for q: Array in [[11, 10, 9, 1], [10, 11, 11, 3], [11, 14, 9, 1], [13, 15, 5, 1]]: r.call(q[0], q[1], q[2], q[3], Color("5b667c"))                # a heavy shoulder
				for q: Array in [[11, 10, 9, 1], [10, 11, 2, 1]]: r.call(q[0], q[1], q[2], q[3], Color("c4d0e2"))
				r.call(11, 13, 9, 1, Color("353e50"))
				r.call(17, 11, 2, 2, Color("ffc01e").lerp(Color("5a4a20"), 1.0 - on))
				for q: Array in [[20, 15, 1, 6], [14, 17, 1, 5], [15, 21, 6, 1]]: r.call(q[0], q[1], q[2], q[3], Color("353e50"))                        # where its plates meet
				var beat := on * (0.55 + 0.45 * pow(0.5 + 0.5 * sin(clock * 2.6), 2.0))
				for q: Array in [[16, 17, 3, 1], [15, 18, 5, 1], [16, 19, 3, 1], [17, 20, 1, 1]]: r.call(q[0], q[1], q[2], q[3], Color("1b3358").lerp(Color("5ce6ff"), beat))
				r.call(17, 18, 1, 1, Color("5ce6ff").lerp(Color.WHITE, beat))
		"spartan":
			if behind:
				var gold := [Color("ffc94a"), Color("e09a34"), Color("fff2b8")]
				if open > 0.15: wing(c, o + Vector2(31, 9), 1.0, open, gold, 10, 21.0, clock, tint)
				wing(c, o + Vector2(13, 8), -1.0, open, gold, 11, 25.0, clock, tint)
			else:
				for q: Array in [[12, 11, 7, 1], [11, 12, 9, 3], [12, 15, 7, 1]]: r.call(q[0], q[1], q[2], q[3], trim)              # a shoulder plate
				r.call(12, 12, 5, 1, Color("fff6d0"))
				for q: Array in [[17, 18, 2, 1], [16, 19, 1, 2], [19, 19, 1, 2], [15, 21, 1, 1], [20, 21, 1, 1]]: r.call(q[0], q[1], q[2], q[3], Color("c4283a"))
		"dragon":
			if behind:
				var red := [Color("c23040"), Color("a02238"), Color("ffcb4a")]
				if open > 0.15: wing(c, o + Vector2(31, 8), 1.0, open, red, 13, 21.0, clock, tint, true)
				wing(c, o + Vector2(13, 8), -1.0, open, red, 13, 25.0, clock, tint, true)
				for k in 13:                                     # the tail
					var y := 21.0 + sin(clock * 2.6 - k * 0.45) * k * 0.28
					r.call(12 - k, roundf(y), 2, 3 if k < 8 else 2, Color("e04a3e") if k % 3 else Color("ffcb4a"))
				r.call(-3, roundf(21.0 + sin(clock * 2.6 - 5.85) * 3.6) - 1, 3, 4, Color("ffcb4a"))
			else:
				for i in 5: r.call(11 - (i + 1) % 2, 3 + i * 3, 3, 2, Color("ffcb4a") if i % 2 else Color("ff8a3c"))           # a mane
				for i in 3: for j in 2: r.call(14 + i * 3 + j, 17 + j * 2, 2, 1, trim)
		"leviathan":
			if behind:
				for i in 5:                                      # what trails behind it, with a light at each end
					var p := Vector2(12, 3 + i * 4)
					for k in 9 + int(open * 4.0):
						p += Vector2(-1.3, sin(clock * 2.4 + k * 0.55 + i * 1.3) * 0.75 + (i - 2) * 0.12)
						r.call(roundf(p.x), roundf(p.y), 2, 2 if k < 5 else 1, Color("1b4668").lerp(Color("2fae9e"), k / 11.0))
					var lit := 0.5 + 0.5 * sin(clock * 3.0 + i * 1.7)
					r.call(roundf(p.x) - 1, roundf(p.y) - 1, 3, 3, Color(0.27, 0.96, 0.81, 0.25 + 0.3 * lit))
					r.call(roundf(p.x), roundf(p.y), 1, 1, Color("46f5cf").lerp(Color.WHITE, lit))
			else:
				for i in 3: r.call(13 + i * 3, 12 + i, 1, 5, trim)                                                              # gills
				for i in 5: r.call(12 + i * 2, 21, 1, 1, trim.lerp(Color.WHITE, pow(0.5 + 0.5 * sin(clock * 3.0 - i), 3.0)))
		"inti":
			if behind:
				for i in 16:                                     # a sun behind the head, turning
					var way := Vector2.from_angle(TAU * i / 16.0 + clock * 0.35)
					for k in 5 + (i % 2) * 3: if way.y < 0.72: r.call(roundf(23.0 + way.x * (15 + k)), roundf(9.0 + way.y * (15 + k)), 2, 2, Color("fff0a0") if i % 2 else Color("ffb43c"))
				for i in 44:
					var way := Vector2.from_angle(TAU * i / 44.0)
					r.call(roundf(23.0 + way.x * 14.0), roundf(9.0 + way.y * 14.0), 2, 2, Color("ffd45a") if i % 4 else Color("2fc9b8"))
				var plume := [Color("e8483e"), Color("2fc9b8"), Color("ffe08a")]
				if open > 0.15: wing(c, o + Vector2(31, 10), 1.0, open, plume, 10, 21.0, clock, tint)
				wing(c, o + Vector2(13, 9), -1.0, open, plume, 11, 25.0, clock, tint)
			else:
				for q: Array in [[14, 14, 7, 1], [13, 15, 9, 1], [14, 17, 7, 1], [16, 19, 4, 1]]: r.call(q[0], q[1], q[2], q[3], trim)
				r.call(16, 21, 3, 2, Color("e8483e"))
		"ronin":
			if behind:                                          # a banner on the back
				r.call(9, -14, 1, 24, Color("8a86ac"))
				for k in 9:
					var y := roundf(sin(clock * 5.0 - k * 0.7) * k * 0.14)
					r.call(8 - k, -13 + y, 1, 11, Color("ff4a80") if k % 8 else Color("ff9ab8"))
				var y2 := roundf(sin(clock * 5.0 - 2.8) * 0.6)
				r.call(2, -10 + y2, 4, 1, Color.WHITE)
				r.call(3, -8 + y2, 2, 4, Color.WHITE)
			else:
				for i in 3: r.call(12, 13 + i * 3, 8, 2, Color("2c2744"))
				for i in 3: r.call(12, 14 + i * 3, 8, 1, trim)
		"frost":
			if behind: for i in 4: r.call(8 - i, 8 + i * 4, 6 + i, 5, Color("7a94b4").darkened(0.1 * (i % 2)))                    # a hide down the back
			else:
				for x in range(11, 23): r.call(x, 13 + (x * 5 % 3) / 2, 1, 4, Color("f2fbff") if x % 3 else Color("c0d6ea"))
				for i in 3: r.call(13 + i * 3, 21, 1, 2 + i % 2, Color("9fdcff"))
		"corsair":
			if behind:                                          # a cutlass
				for k in 10: r.call(3 + k, 21 - k * 2, 2, 2, Color("dfe6ee") if k < 7 else Color("ffcf5c"))
				r.call(9, 5, 5, 2, Color("ffcf5c"))
			else:
				r.call(12, 19, 11, 2, Color("3a2030"))
				r.call(17, 18, 4, 4, trim)
				r.call(18, 19, 2, 2, Color("3a2030"))
				for i in 2: r.call(19, 12 + i * 3, 1, 1, trim)
				for i in 2: r.call(13, 12 + i * 3, 4, 1, trim)
		"astra":
			if behind:
				r.call(4, 3, 10, 17, Color("55564e"))
				r.call(5, 4, 8, 15, Color("b4ab90"))
				r.call(5, 9, 8, 1, Color("55564e"))
				r.call(6, 5, 3, 2, Color("4a84d0"))
				r.call(6, 12, 2, 2, Color("9cffb0") if fmod(clock, 2.0) < 1.0 else Color("3a5a44"))
			else:
				r.call(13, 14, 7, 1, Color("c8443c"))
				r.call(13, 16, 7, 1, trim)
				r.call(14, 18, 4, 4, Color("22305c"))
				r.call(15, 19, 2, 2, Color("ffd86a"))

## Over the visor. mid: between the eyes, from the picture's corner o (read by StyleArt).
static func mask(c: CanvasItem, id: String, mid: Vector2, clock: float, tint: Color) -> void:
	var r := func(x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2((mid + Vector2(x, y)).floor(), Vector2(w, h)), col * tint)
	match id:
		"spartan":                                              # plates that leave a T of golden glass
			for y in 6: r.call(-6, 3 + y, 4 - y / 4, 1, Color("d99a4e") if y else Color("ffe08a"))
			for y in 6: r.call(2, 3 + y, 4 - y / 3, 1, Color("c0803c") if y else Color("ffe08a"))
			var x := fmod(clock * 16.0, 46.0) - 8.0
			for y in range(-6, 3): if x - y * 0.6 > -6.0 and x - y * 0.6 < 4.0: r.call(x - y * 0.6, y, 2, 1, Color(1.0, 0.97, 0.8, 0.75))
		"leviathan":
			for i in 4:
				r.call(-5 + i * 3, -7, 2, 1, Color("e8fff8"))
				r.call(-5 + i * 3, -6, 1, 1, Color("e8fff8"))
				r.call(-5 + i * 3, 7, 2, 1, Color("e8fff8"))
				r.call(-4 + i * 3, 6, 1, 1, Color("e8fff8"))
		"dragon":
			for k in 11:
				r.call(4 - k * 0.7, 8 + sin(clock * 3.0 - k * 0.5) * k * 0.16 + k * 0.45, 1, 1, Color("ffcb4a"))
				r.call(5 + k * 0.6, 7 + sin(clock * 3.0 - k * 0.5 + 1.0) * k * 0.16 + k * 0.35, 1, 1, Color("ffcb4a"))
		"ronin":
			for y in 5: r.call(-6, 4 + y, 11 - y / 2, 1, Color("2c2744") if y else Color("ff4a80"))
			for i in 4: r.call(-4 + i * 2, 6, 1, 2, Color("d8d4f0"))
		"astra":
			for q: Array in [[2, -7, 1, 2], [3, -5, 1, 2], [2, -3, 1, 1], [4, -4, 1, 1]]: r.call(q[0], q[1], q[2], q[3], Color(0.8, 0.9, 1.0, 0.6))

## A visor that is one band of light, over every bit of the glass: plates above and below it, and a line that goes to and fro.
static func band(c: CanvasItem, glass: Array, mid: Vector2, o: Vector2, clock: float, tint: Color) -> void:
	var lit := clampf(boot * 3.0 - 2.0, 0.0, 1.0)
	var line := sin(clock * 2.1) * 8.0
	for p: Vector2 in glass:
		var d := p - mid
		var high := d.y + absf(d.x) * 0.28                   # the band is a shallow V
		var col := Color("ffc01e")
		if high < -4.0: col = Color("55607a") if high < -5.0 else Color("2b3240")
		elif high > 4.4: col = Color("465166") if high > 5.4 else Color("2b3240")
		else:
			col = [Color("fff2a0"), Color("ffdc58"), Color("ffc01e"), Color("f79a14"), Color("d8720e")][clampi(int((high + 4.0) / 1.7), 0, 4)]
			var off := absf(d.x - line)
			if off < 2.6: col = col.lerp(Color.WHITE, 0.95 if off < 0.8 else 0.4)
			if posmod(int(d.y), 3) == 0: col = col.darkened(0.08)
			col = col.lerp(Color("fffbe0"), flare)
			if absf(d.x) > lit * 9.0: col = Color("241c10")
		c.draw_rect(Rect2(o + p, Vector2.ONE), col * tint)

## From behind (the bridge, the deck, the title), in the back picture's pixels: over: in front of it.
static func from_behind(c: CanvasItem, id: String, clock: float, tint: Color, over: bool) -> void:
	if not over or not id in WINGED: return
	if id == "starbound":
		for s: float in [-1.0, 1.0]: blades(c, Vector2(11.5 + s * 3.5, 10), s, 0.0, clock, tint)
		return
	var cols: Array = {"spartan": [Color("ffc94a"), Color("e09a34"), Color("fff2b8")], "dragon": [Color("c23040"), Color("a02238"), Color("ffcb4a")], "inti": [Color("e8483e"), Color("2fc9b8"), Color("ffe08a")]}[id]
	for s: float in [-1.0, 1.0]: wing(c, Vector2(11.5 + s * 3.5, 10), s, 0.12, cols, 8, 20.0, clock, tint, id == "dragon")
