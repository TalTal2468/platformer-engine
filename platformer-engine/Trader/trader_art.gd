class_name TraderArt
@warning_ignore_start("integer_division")
## The merchant and his ship. The ship is painted once, pixel by pixel; its door, its lights and its shop are drawn live by
## the TraderStop.

const MAN := ["......rrrrr.............", ".....rrwrrwr..hhhhh.....", ".....rrwrrwr.hHHHHHh....", "......ppppp.hHHHHHHHh...", "....ppppppphHHHHHHHHHh..", "...pPpppppphHHHkkkkkkh..", "...pPppppphHHHkkkkkkkkh.",
	"...pPppppphHHkkkkkkkkkh.", "...pPppppphHHkkkkkkkkkh.", "...pPppppphHHkkkkkkkkkh.", "...gggggggphHkkkkkkkkh..", "...pPpppppphHHkkkkkkh...", "...pPpppppsssssssssss...", "...pPppppssssssssssss...", "...pPppppcCCssCCCCCc....", "...pPpppcCCCssCCCCCCc...",
	"...gggggcCCCCsCCCCCCc...", "...pPpppcCCCCCCCCCCCCc..", "...pPpppcCCCCCCCCCCCCc..", "...ppppccCCCCCCCCCCCCc..", ".......cCCCCCCCCCCCCCcc.", ".......cCCCCCCCCCCCCCCc.", ".......cCCCCCCCCCCCCCCc.", ".......ccCCCcCCCCcCCCcc.", ".......gggggggggggggggg."]
const INK := {"r": "d8485a", "w": "fff0dc", "h": "4b3580", "H": "7656bc", "p": "8a5c40", "P": "5e3c2e", "k": "120e1e", "s": "38c8b8", "c": "2e2b52", "C": "49457c", "g": "ffcb5c", "b": "3a2a34"}
const EYE := Color("ffe07a")
const SIZE := Vector2i(116, 84)      # the ship, in art pixels
const FOOT := Vector2(58, 84)
static var man: Texture2D
static var hull: Texture2D

static func bitmap(rows: Array, ink: Dictionary) -> Texture2D:
	var im := Image.create((rows[0] as String).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size(): for x in (rows[y] as String).length(): if ink.has(rows[y][x]): im.set_pixel(x, y, Color(ink[rows[y][x]]))
	return ImageTexture.create_from_image(im)

## at: under his feet. walk: his feet move; wave: an arm goes up; happy: his eyes.
static func merchant(c: CanvasItem, at: Vector2, clock: float, k := 1.5, left := false, walk := false, wave := false, happy := false, glance := 0, tint := Color.WHITE) -> void:
	if man == null: man = bitmap(MAN, INK)
	var step := int(clock * 8.0) % 4
	var bob := float(step % 2) if walk else roundf(0.5 + 0.5 * sin(clock * 2.4))
	c.draw_set_transform(at.snapped(Vector2(2, 2)), 0.0, Vector2(-k if left else k, k))
	var r := func(x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(x, y, w, h), col * tint)
	for i in 2:                                                     # boots
		var up := 1.0 if walk and step == i * 2 else 0.0
		r.call(-3 + i * 7 + (1.0 if walk and step == i * 2 else 0.0), -2 - up, 5, 2, Color("3a2a34"))
	c.draw_texture_rect(man, Rect2(-12, -27 + bob, 24, 25), false, tint)
	var o := Vector2(-12, -27 + bob)
	for i in 2:
		var x := o.x + 15 + i * 4 + glance
		if fposmod(clock, 3.9) < 0.12: r.call(x, o.y + 8, 2, 1, EYE.darkened(0.2))
		elif happy:
			r.call(x, o.y + 7, 2, 1, EYE)
			r.call(x - 1, o.y + 8, 1, 1, EYE)
			r.call(x + 2, o.y + 8, 1, 1, EYE)
		else:
			r.call(x, o.y + 7, 2, 3, EYE)
			r.call(x, o.y + 7, 1, 1, Color.WHITE)
	var swing := roundf(sin(clock * 2.4 + 1.0))                     # the lantern on his pack
	r.call(-11, o.y + 17, 1, 3, Color("5e3c2e"))
	r.call(-13 + swing, o.y + 19, 5, 6, Color(1.0, 0.8, 0.36, 0.25))
	r.call(-12 + swing, o.y + 20, 3, 4, Color("ffd86a"))
	r.call(-12 + swing, o.y + 20, 1, 4, Color("fff6c8"))
	if wave:
		var w := roundf(sin(clock * 11.0) * 1.5)
		r.call(8, o.y + 12, 3, 5, Color("49457c"))
		r.call(9 + w * 0.5, o.y + 7, 3, 6, Color("49457c"))
		r.call(9 + w, o.y + 4, 3, 3, Color("ffcb5c"))
	c.draw_set_transform(Vector2.ZERO)

## How far the hull reaches either side of its middle, by height above the ground.
static func girth(y: int) -> float:
	if y < 12 or y > 60: return -1.0
	var u := (y - 34.0) / (22.5 if y < 34 else 27.0)
	return 50.0 * sqrt(maxf(1.0 - pow(absf(u), 2.6), 0.0)) if absf(u) < 1.0 else -1.0

static func ship() -> Texture2D:
	if hull: return hull
	var im := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var r := func(x: int, y: int, w: int, h: int, col: Color) -> void: im.fill_rect(Rect2i(x, SIZE.y - y - h, w, h).intersection(Rect2i(Vector2i.ZERO, SIZE)), col)
	var dark := Color("1c1730")
	var plum := [Color("8a5a9c"), Color("6a4384"), Color("4c3068"), Color("34224c")]
	for s: int in [-1, 1]:                                          # legs, and the engines out on their arms
		var x := 58 + s * 34 - 3
		r.call(x, 2, 6, 16, dark)
		r.call(x + 1, 3, 2, 14, Color("9a90b8"))
		r.call(x - 4, 0, 14, 3, dark)
		r.call(x - 3, 2, 12, 1, Color("9a90b8"))
	for y in range(12, 61):                                         # the belly
		var g := girth(y)
		if g < 0.0: continue
		for x in range(int(58 - g), int(58 + g) + 1):
			var edge := absf(x - 58.0) > g - 1.0 or girth(y + 1) < absf(x - 58.0) or girth(y - 1) < absf(x - 58.0)
			var shade := 0 if y > 52 else (1 if y > 36 else (2 if y > 20 else 3))
			var col: Color = plum[shade]
			var u := x - 58
			# plates from other people's ships
			if u < -20 and u > -44 and y > 34 and y < 50: col = [Color("f2ede2"), Color("d4ccc4")][int(y < 40)] if y != 44 and y != 43 else Color("f08048")
			elif u > 26 and u < 46 and y > 24 and y < 40: col = [Color("3f9c8c"), Color("2e7a74")][int(y < 31)]
			elif u > 4 and u < 24 and y > 50: col = [Color("d09a44"), Color("a8742e")][int(y < 54)]
			elif u < -26 and y < 28: col = [Color("3f6cb0"), Color("2d4f8c")][int((x / 2) % 2 == 0)]
			var seam: bool = (u in [-44, -20, 26, 46] and y > 16) or y == 34 and absi(u) > 26
			if seam: col = col.darkened(0.3)
			if (x + 2) % 6 == 0 and y in [33, 51]: col = col.lightened(0.25)
			im.set_pixel(x, SIZE.y - 1 - y, dark if edge else col)
	for q: Array in [[40, 60, 36, 2, dark], [42, 62, 32, 9, Color("4c3068")], [42, 70, 32, 1, Color("8a5a9c")], [44, 63, 28, 6, dark], [45, 64, 26, 4, Color("ffcf7a")], [45, 67, 26, 1, Color("fff0c0")]]: r.call(q[0], q[1], q[2], q[3], q[4])
	for x in [52, 62]: r.call(x, 63, 2, 6, dark)                    # the cabin on top, under a roof that turns up at its ends
	for q: Array in [[36, 71, 44, 2], [39, 73, 38, 2], [44, 75, 28, 2], [50, 77, 16, 1]]:
		r.call(q[0], q[1], q[2], q[3], Color("b83a4c"))
		r.call(q[0], q[1] + q[3] - 1, q[2], 1, Color("ec6a62"))
	for x in [33, 80]: r.call(x, 72, 3, 3, Color("b83a4c"))
	for x in [31, 82]: r.call(x, 74, 3, 2, Color("ffcb5c"))
	r.call(57, 78, 2, 5, dark)
	for s: int in [-1, 1]:
		var x := 58 + s * 48
		r.call(x - 9, 25, 18, 19, dark)
		r.call(x - 8, 26, 16, 17, Color("7a7498"))
		r.call(x - 8, 26, 4, 17, Color("a8a2c8"))
		r.call(x + 4, 26, 4, 17, Color("565074"))
		r.call(x - 8, 36, 16, 3, Color("f08048") if s < 0 else Color("3f9c8c"))
		r.call(x - 6, 22, 12, 3, dark)
	for q: Array in [[82, 41, 13, dark], [83, 42, 11, Color("ffcb5c")], [84, 43, 9, dark]]:          # a round window
		for y in int(q[2]): for x in int(q[2]):
			var m := (float(q[2]) - 1.0) / 2.0
			if Vector2(x - m, y - m).length() < m + 0.4: im.set_pixel(int(q[0]) + x, SIZE.y - 1 - int(q[1]) - y, q[3])
	r.call(37, 12, 42, 34, dark)                                    # the bay (its door is drawn live)
	r.call(35, 45, 46, 2, Color("ffcb5c"))
	hull = ImageTexture.create_from_image(im)
	return hull
