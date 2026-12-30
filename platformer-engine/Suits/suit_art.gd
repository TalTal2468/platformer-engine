class_name SuitArt
@warning_ignore_start("integer_division")
## How the suits look. The cadet's own pictures stay as they are: their colours are swapped (by a shader on the cadet in
## the level, by hand for still pictures), and each suit has a few parts of its own, drawn over it.

const SHEET := preload("res://Assets/New Piskel (2).png")
const BACK := preload("res://Cutscenes/cadet_back.png")
const SHADER := preload("res://Suits/suit.gdshader")
const IDLE := 432                         # where the eight idle pictures begin in SHEET
## Every colour in the cadet's pictures.
const INKS := ["ffffff", "f9f9f9", "ecebeb", "d9c8c8", "d0d0d0", "c5c5c5", "b8b4b4", "a5a1a1", "a19f9f", "f79762", "e36f2f", "c57548", "a7633c",
	"6f6e6e", "525151", "424141", "383333", "292525", "151313", "000000"]
## shell in the light, shell in the shade, trim, metal, visor
const OWN := {
	"field": ["f9f9f9", "a19f9f", "f79762", "6f6e6e", "151313"], "sprint": ["ffd662", "c9822e", "3f49a8", "5a5c86", "1a1534"],
	"hook": ["7ad693", "3d8a68", "fff0b8", "5c6b62", "0f2320"], "deep": ["5b8be0", "2f4c9e", "62e8f0", "4a5688", "0e1c36"],
	"loader": ["f08048", "a8452e", "ffe28c", "66545a", "241014"], "glider": ["eef1ff", "98a4dc", "9a62f0", "62628e", "1c1238"],
	"echo": ["3d4470", "23264a", "63f2df", "565e92", "06141c"], "pioneer": ["fff4da", "c9a265", "e0484a", "a8803e", "26120e"]}
const PAINT := {
	"arro": ["f9f9f9", "a19f9f", "f79762", "6f6e6e", "151313"], "moss": ["a8c47c", "5d7a4c", "f3e6b4", "5f6650", "14200f"],
	"coral": ["ff9c94", "c2566a", "fff0dc", "7a5866", "2a1020"], "night": ["48507e", "272b50", "ffb45c", "555c86", "0a0c1c"],
	"ice": ["d8f6ff", "7fb2d6", "3f8fe0", "5d7690", "0e2034"], "candy": ["ff9ed8", "b85fb0", "7cf0ff", "6d5a90", "220e34"],
	"gold": ["ffdf7c", "bd8630", "fff8e0", "8a6430", "1e120a"], "starbound": ["9aa6ba", "4c5668", "5ce6ff", "333b4b", "0a1420"]}
const EYES := {"": "f79762", "cyan": "63f2ff", "green": "8cf59a", "pink": "ff8ed0", "white": "ffffff", "red": "ff5a50"}
const PAINT_NAMES := {"": "AS IT COMES", "arro": "ARRO WHITE", "moss": "MOSS", "coral": "CORAL", "night": "NIGHT SHIFT", "ice": "ICE", "candy": "CANDY", "gold": "GOLD LEAF"}
const EYE_NAMES := {"": "EMBER", "cyan": "CYAN", "green": "GREEN", "pink": "PINK", "white": "WHITE", "red": "RED"}

static var pictures := {}
static var tops := {}
static var stills := {}              # the idle pictures

## A suit is one of Suits.LIST, or one of the merchant's skins (SkinArt).
static func palette(suit: String, paint: String) -> Array:
	return (PAINT.get(paint, SkinArt.PAL.get(paint)) if paint != "" else OWN.get(suit, SkinArt.PAL.get(suit))).map(func(h: String) -> Color: return Color(h))

## One of the cadet's colours in the colours of a suit.
static func swap(c: Color, pal: Array) -> Color:
	if c.b > c.r + 0.05: return c                                                   # (drops of water)
	if c.s > 0.35: return (pal[2] as Color).darkened(1.0 - c.v / 0.969)
	if c.v < 0.1: return (pal[4] as Color).darkened(0.0 if c.v > 0.02 else 0.55)
	if c.v < 0.5: return (pal[3] as Color).darkened(1.0 - c.v / 0.5)
	return (pal[1] as Color).lerp(pal[0], clampf(inverse_lerp(0.62, 0.976, c.v), 0.0, 1.05)).clamp()

static func plain(suit: String, look: Dictionary) -> bool: return look.get("eyes", "") == "" and look.get("face", "") == "" and (look.get("paint", "") == "arro" or (look.get("paint", "") == "" and suit == "field"))

## The colour of the eyes: a skin has its own, until another is picked.
static func light(suit: String, look: Dictionary) -> Color: return Color(EYES[look.get("eyes", "")]) if look.get("eyes", "") != "" or not SkinArt.has(suit) else Color(SkinArt.EYE[suit])

## The eyes painted on the pictures: their colour, or the visor's where another face is drawn over them.
static func eye(suit: String, look: Dictionary) -> Color: return palette(suit, look.get("paint", ""))[4] if suit in SkinArt.BLIND else light(suit, look) if look.get("face", "") == "" else palette(suit, look.get("paint", ""))[4]

## For the cadet in the level. Nothing at all in the first suit: the pictures as they were painted.
static func dress(anim: CanvasItem, suit: String, look: Dictionary) -> void:
	if plain(suit, look):
		anim.material = null
		return
	var pal := palette(suit, look.get("paint", ""))
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	for h: String in INKS:
		var a := Color(h)
		var b := swap(a, pal)
		from.append(Vector3(a.r, a.g, a.b))
		to.append(Vector3(b.r, b.g, b.b))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("inks", from)
	m.set_shader_parameter("paints", to)
	var e := eye(suit, look)
	m.set_shader_parameter("eye", Vector3(e.r, e.g, e.b))
	anim.material = m

## A picture of the cadet in a suit, kept once it is made.
static func picture(sheet: Texture2D, part: Rect2i, suit: String, look: Dictionary) -> Texture2D:
	var bright := eye(suit, look)
	var key := "%s %s %s %s %s" % [sheet.resource_path, part, suit, look.get("paint", ""), bright.to_html(false)]
	if pictures.has(key): return pictures[key]
	var im := sheet.get_image()
	if im.is_compressed(): im.decompress()
	im = im.get_region(part)
	im.convert(Image.FORMAT_RGBA8)
	var out := im.duplicate() as Image
	var pal := palette(suit, look.get("paint", ""))
	if not plain(suit, look):
		for y in im.get_height(): for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a < 0.1: continue
			var glass := (ink(im, x - 1, y) and ink(im, x + 1, y)) or (ink(im, x, y - 1) and ink(im, x, y + 1))      # in the visor: an eye, or the glint
			var b := swap(c, pal)
			if glass and c.v > 0.5: b = bright if c.s > 0.35 else c
			b.a = c.a
			out.set_pixel(x, y, b)
	pictures[key] = ImageTexture.create_from_image(out)
	return pictures[key]

static func ink(im: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height(): return false
	var c := im.get_pixel(x, y)
	return c.a > 0.5 and c.v < 0.1

## The cadet from behind, in what they wear. at: the picture's corner; k: how big an art pixel is.
static func back(c: CanvasItem, at: Vector2, k: float, clock := 0.0, tint := Color.WHITE) -> void:
	var t := picture(BACK, Rect2i(Vector2i.ZERO, BACK.get_size()), Suits.shown(Suits.worn), Suits.look)
	c.draw_texture_rect(t, Rect2(at, t.get_size() * k), false, tint)
	c.draw_set_transform(at, 0.0, Vector2(k, k))
	SkinArt.from_behind(c, Suits.shown(Suits.worn), clock, tint, true)
	if Suits.look.hat == "": SkinArt.crown(c, Suits.shown(Suits.worn), Vector2(-11.5, 1), clock, tint)
	StyleArt.hat(c, Suits.look.hat, Vector2(-11.5, 1), clock, tint)
	c.draw_set_transform(Vector2.ZERO)

## The helmet's top edge in a picture of an animation (they bob).
static func top_of(t: Texture2D) -> int:
	if t == null: return 13
	if tops.has(t): return tops[t]
	var im := t.get_image()
	if im.is_compressed(): im.decompress()
	var y := 0
	while y < im.get_height() - 1:
		var n := 0
		for x in im.get_width(): if im.get_pixel(x, y).a > 0.5: n += 1
		if n >= 8: break
		y += 1
	tops[t] = y
	return y

## The cadet standing, in a suit. at: under the feet; k: how big an art pixel is.
static func paint(c: CanvasItem, at: Vector2, suit: String, look := {}, clock := 0.0, k := 1.5, left := false, tint := Color.WHITE, open := 0.0) -> void:
	var started := SkinArt.boot                          # (a still picture never starts up)
	SkinArt.boot = 1.0
	var f := int(clock * 9.0) % 8
	var part := Rect2i(IDLE + f * 48, 0, 48, 48)
	var foot := Vector2(23, 42)
	c.draw_set_transform(at.snapped(Vector2(2, 2)), 0.0, Vector2(-k if left else k, k))
	if not stills.has(f):
		var a := AtlasTexture.new()
		a.atlas = SHEET
		a.region = part
		stills[f] = a
	var top := top_of(stills[f])
	var pal := palette(suit, look.get("paint", ""))
	var o := -foot + Vector2(0, top)
	var bare: bool = look.get("hat", "") == ""
	parts(c, suit, pal, o, clock, open, true, tint)
	c.draw_texture_rect(picture(SHEET, part, suit, look), Rect2(-foot, Vector2(48, 48)), false, tint)
	StyleArt.visor(c, stills[f], top, look, -foot, clock, tint, suit)
	parts(c, suit, pal, o, clock, open, false, tint, bare)
	StyleArt.hat(c, look.get("hat", ""), o, clock, tint)
	SkinArt.boot = started
	c.draw_set_transform(Vector2.ZERO)

## What a suit has that the others don't, in art pixels from the helmet's top edge. behind: what the body hides; bare: no hat,
## so there is room on the helmet. open: how far wings are spread, 0 to 1.
static func parts(c: CanvasItem, suit: String, pal: Array, o: Vector2, clock: float, open: float, behind: bool, tint := Color.WHITE, bare := true) -> void:
	if SkinArt.has(suit):
		SkinArt.parts(c, suit, pal, o, clock, open, behind, tint)
		if bare and not behind: SkinArt.crown(c, suit, o, clock, tint)
		return
	var wings := open >= 1.0
	var trim: Color = pal[2] * tint
	var metal: Color = pal[3] * tint
	var light := metal.lightened(0.45)
	var dark := (Color("1c1a26") as Color) * tint
	var shell: Color = pal[0] * tint
	var r := func(x: float, y: float, w: float, h: float, col: Color) -> void: c.draw_rect(Rect2(o + Vector2(x, y), Vector2(w, h)), col)
	match suit:
		"sprint":
			if not behind:                                      # a fin, swept back, and stripes along the side
				if bare: for q: Array in [[13, 2, 5, 2], [13, 0, 13, 2], [12, -1, 12, 1], [11, -2, 10, 1], [10, -3, 7, 1], [9, -4, 4, 1]]: r.call(q[0], q[1], q[2], q[3], trim)
				if bare: r.call(12, -1, 8, 1, trim.lightened(0.35))
				r.call(15, 17, 7, 1, trim)
				r.call(17, 19, 6, 1, trim)
		"hook":
			if behind:                                          # the drum the line runs from
				r.call(7, -2, 8, 7, dark)
				r.call(8, -1, 6, 5, metal)
				r.call(10, 0, 2, 3, trim)
			elif bare:                                               # and the launcher over the shoulder, claw out in front
				r.call(12, -4, 12, 5, dark)
				r.call(13, -3, 10, 2, light)
				r.call(16, -3, 2, 2, trim)
				for q: Array in [[24, -3, 2, 2], [26, -5, 2, 2], [26, -1, 2, 2], [28, -5, 1, 1], [28, 0, 1, 1]]: r.call(q[0], q[1], q[2], q[3], Color("dfe6ee") * tint)
		"deep":
			if behind:                                          # two long bottles
				for q: Array in [[4, 2, 5, 17], [5, 0, 3, 2]]: r.call(q[0], q[1], q[2], q[3], dark)
				r.call(5, 3, 3, 15, trim)
				r.call(5, 3, 1, 15, Color(1, 1, 1, 0.7) * tint)
				r.call(5, 9, 3, 2, metal)
			elif bare:                                               # a lamp on the brow
				r.call(23, -3, 8, 6, dark)
				r.call(24, -2, 4, 4, metal)
				r.call(24, -2, 4, 1, light)
				r.call(28, -2, 3, 4, Color("fff3b0") * tint)
				r.call(31, -3, 1, 6, Color(1.0, 0.95, 0.7, 0.55) * tint)
		"loader":
			if not behind:                                      # a cage over the helmet, in warning stripes
				if bare:
					r.call(12, -3, 24, 3, dark)
					for i in 6: r.call(13 + i * 4, -2, 2, 1, Color("ffcf3e") * tint)
					r.call(12, 0, 2, 6, dark)
					r.call(34, 0, 2, 5, dark)
				r.call(14, 18, 8, 4, dark)
				for i in 2: r.call(15 + i * 4, 19, 2, 2, Color("ffcf3e") * tint)
		"glider", "pioneer":
			var cloth := trim if suit == "glider" else shell
			if behind and wings:                                # open: a wing either side of the pack
				for i in 7:
					var deep: int = [11, 10, 9, 7, 5, 4, 2][i]
					for x: int in [13 - i * 3, 32 + i * 3]:
						r.call(x, -2 - i / 2, 3, deep, cloth.darkened(0.2 * (i % 2)))
						r.call(x, -3 - i / 2, 3, 1, light)
			elif behind:                                        # folded down the back
				for q: Array in [[5, 0, 5, 4], [3, 4, 6, 6], [2, 10, 5, 6], [1, 16, 4, 4]]: r.call(q[0], q[1], q[2], q[3], cloth.darkened(0.25))
				for q: Array in [[5, 0, 1, 4], [3, 4, 1, 6], [2, 10, 1, 6], [1, 16, 1, 4]]: r.call(q[0], q[1], q[2], q[3], light)
			elif suit == "pioneer":                             # a captain's crest
				if bare: for q: Array in [[13, -1, 13, 3], [12, -3, 12, 2], [11, -4, 8, 1]]: r.call(q[0], q[1], q[2], q[3], trim)
				if bare: r.call(12, -3, 6, 1, trim.lightened(0.4))
				if bare: r.call(26, -1, 4, 1, Color("ffd86a") * tint)
				r.call(16, 18, 4, 1, Color("ffd86a") * tint)
				r.call(17, 17, 2, 3, Color("ffd86a") * tint)
		"echo":
			if not behind:                                      # a ring of the builders' light that floats over it, and their mark
				var up := -6.0 + roundf(sin(clock * 2.2))
				if bare: for q: Array in [[17, 0, 11, 1], [14, 1, 3, 1], [28, 1, 3, 1], [17, 2, 11, 1]]: r.call(q[0], up + q[1], q[2], q[3], trim)
				if bare: r.call(17 + int(clock * 9.0) % 11, up + (0 if int(clock * 0.8) % 2 else 2), 2, 1, Color.WHITE * tint)
				for q: Array in [[16, 17, 5, 1], [16, 18, 1, 3], [20, 18, 1, 3], [18, 19, 1, 1]]: r.call(q[0], q[1], q[2], q[3], trim)
