class_name StyleArt
## What the style shop sells: hats, faces for the visor, and trims round it. All of it is drawn over the cadet's pictures,
## so it moves with every animation; where the eyes and the visor's rim are is read off each picture once.

const NAMES := {
	"hat": {"": "NO HAT", "cap": "ARRO CAP", "beanie": "BOBBLE HAT", "party": "PARTY HAT", "sun": "SUN HAT", "propeller": "PROPELLER CAP", "shrimp": "RATLIA SHRIMP",
		"chullo": "CUSCO CHULLO", "ushanka": "NORDHAVN USHANKA", "stars": "STARGAZER'S HAT", "captain": "CAPTAIN'S CAP", "crown": "CROWN"},
	"face": {"": "CALM", "happy": "HAPPY", "wink": "WINK", "focused": "FOCUSED", "sleepy": "SLEEPY", "surprised": "SURPRISED", "dizzy": "DIZZY",
		"smitten": "SMITTEN", "starstruck": "STARSTRUCK", "scanner": "SCANNER"},
	"trim": {"": "AS IT COMES", "chrome": "CHROME", "hazard": "HAZARD STRIPES", "gold": "GOLD RIM", "ember": "EMBER GLOW", "neon": "NEON RUNNER", "rainbow": "RAINBOW"}}
const SAYS := {
	"hat": {"": "Just the helmet.", "cap": "Standard issue. Nobody returns it.", "beanie": "Knitted by Mira. She denies it.", "party": "For planets with weather.",
		"sun": "Solhara wears nothing else.", "propeller": "Does not help you fly.", "shrimp": "It chose you.", "chullo": "Illari says the llama approved it.",
		"ushanka": "Astrid's spare one.", "stars": "Point at one. Go there.", "captain": "You have earned this one.", "crown": "Of a world with one person on it."},
	"face": {"": "The look you were born with.", "happy": "Somebody solved a puzzle.", "wink": "You know something.", "focused": "Nothing gets past you.", "sleepy": "Five more minutes.",
		"surprised": "What was that in the water?", "dizzy": "Too many dashes.", "smitten": "It's the ship, isn't it?", "starstruck": "Every sky, every time.", "scanner": "Beep."},
	"trim": {"": "The colour the suit was made with.", "chrome": "Polished every morning.", "hazard": "Please stand back.", "gold": "Real leaf. Don't scratch it.",
		"ember": "Warm from ARCADIA's caves.", "neon": "A light that runs in circles.", "rainbow": "ARCADIA has rain. You have this."}}

## Hats: rows of letters, a colour for each letter, and where the picture's corner is, from the helmet's top edge.
const HATS := {
	"cap": {"at": Vector2(15, -6), "ink": {"o": "f08048", "O": "b8552e", "W": "fff4e0", "B": "c9622f", "d": "8f4024"}, "rows": [
		"....OOOOOOO..........", "..OOoooooooOO........", ".OooooWWoooooO.......", ".OoooWWWWooooOO......", "OoooooooooooooO......", "OoooooooooooooOBBBBBB", "dddddddddddddddddBBBB"]},
	"beanie": {"at": Vector2(16, -9), "ink": {"r": "d8485a", "W": "fff4ea", "D": "f0e2d4", "d": "c8b4a8"}, "rows": [
		"......WW......", ".....WWWW.....", ".....WWWW.....", "......WW......", "...rrrrrrrr...", "..rrrrrrrrrr..", ".WWWWWWWWWWWW.", ".rrrrrrrrrrrr.", "rrrrrrrrrrrrrr", "DDdDDdDDdDDdDD", "DDdDDdDDdDDdDD"]},
	"party": {"at": Vector2(17, -10), "ink": {"p": "9a62f0", "c": "63f2df", "y": "ffd662", "W": "ffffff"}, "rows": [
		"......W......", ".....WyW.....", "......W......", "......p......", ".....ppp.....", ".....pcp.....", "....ppppp....", "....yyppp....", "...ppppppp...", "...ppcpppp...", "..pppppppyp..", "..WWWWWWWWW.."]},
	"sun": {"at": Vector2(10, -6), "ink": {"y": "f2d27a", "Y": "cfa04c", "r": "d8485a", "d": "9c7438"}, "rows": [
		"........yyyyyyyyyy........", ".......yyYyyYyyYyyy.......", ".......yYyyYyyYyyYy.......", ".......rrrrrrrrrrrr.......", ".......rrrrrrrrrrrr.......", ".yyyyyyyyyyyyyyyyyyyyyyyy.", "YyyYyyYyyYyyYyyYyyYyyYyyYy", "..dddddddddddddddddddddd.."]},
	"propeller": {"at": Vector2(16, -4), "ink": {"r": "e0484a", "b": "4a8ae0", "y": "ffd662", "k": "2c3050"}, "rows": [
		"...rrrrbbyy...", "..rrrrbbbbyy..", ".rrrrrbbbbyyy.", ".rrrrrbbbbyyyy", "rrrrrrbbbbyyyy", "kkkkkkkkkkkkkk"]},
	"shrimp": {"at": Vector2(15, -7), "ink": {"p": "ff9c94", "P": "e0606a", "k": "1c1a26", "a": "ffd0c8", "l": "c2566a"}, "rows": [
		"...........a..a.", "............aa..", ".....ppppppppp..", "...ppPppPpppkpp.", "..pPppPppPppppp.", ".pPp..lppPpppp..", ".pp..l.l.l.l....", "ppp...l.l.l.....", "p.p............."]},
	"chullo": {"at": Vector2(14, -8), "ink": {"t": "63d2c6", "r": "d8485a", "y": "ffcf5c", "w": "fff0dc"}, "rows": [
		"........tt........", ".......tttt.......", "........tt........", "......rrrrrr......", "....rryrryrryr....", "...wwwwwwwwwwww...", "..trtrtrtrtrtrtr..", "..rtrtrtrtrtrtrt..", ".wwwwwwwwwwwwwwww.", ".yyrryyrryyrryyrr.", "rrrr..............", "rrrr..............", ".rr...............", ".tt...............", ".tt..............."]},
	"ushanka": {"at": Vector2(13, -5), "ink": {"f": "a87c5a", "F": "7e5840", "b": "3f4a78", "s": "ffd662"}, "rows": [
		"....ffffffffffff....", "...fFffFffFffFfff...", "..bbbbbbbbbbbbbbbb..", "..bbbbbbbsbbbbbbbb..", ".ffffffffffffffffff.", ".fFffFffFffFffFffff.", ".ffffffffffffffffff.", "ffff................", "fFff................", "ffFf................", ".ff................."]},
	"stars": {"at": Vector2(10, -11), "ink": {"v": "5a4ac8", "V": "3c3192", "y": "ffe08a", "g": "ffc24a"}, "rows": [
		"................vv........", "..............vvvvv.......", ".............vvvv.........", "............vvvvv.........", "...........vvyvvvv........", "...........vvvvvvv........", "..........vvvvvvvvv.......", "..........vvvvyvvvv.......", ".........vvyvvvvvvvv......", ".........gggggggggggg.....", "..vvvvvvvvvvvvvvvvvvvvvv..", "VVVVVVVVVVVVVVVVVVVVVVVVVV"]},
	"captain": {"at": Vector2(14, -6), "ink": {"w": "ffffff", "W": "d0d6ea", "n": "2c3868", "g": "ffc24a", "G": "e0484a", "y": "ffd662", "k": "1c1e34"}, "rows": [
		"....wwwwwwwwwwwww......", "..wwwwwwwwwwwwwwwww....", ".wwwwwwwwwwwwwwwwwww...", "..WWWWWWWWWWWWWWWWW....", "..nnnnnnngggnnnnnnn....", "..nnnnnnngGgnnnnnnn....", "..yyyyyyyyyyyyyyyyy....", "............kkkkkkkkkk."]},
	"crown": {"at": Vector2(16, -7), "ink": {"y": "ffd24a", "Y": "fff0a8", "d": "b87a28", "r": "e0484a", "b": "4a9af0"}, "rows": [
		"Y......Y......Y", "yy....yYy....yy", "yyy..yyYyy..yyy", "yYyyyyyYyyyyyYy", "yYyyyyyyyyyyyYy", "yyrryyybbyyrryy", "yyyyyyyyyyyyyyy", "ddddddddddddddd"]},
	"spartan": {"at": Vector2(14, -4), "ink": {"g": "ffd45c", "G": "e0a43c", "y": "fff2b8", "d": "a8691a"}, "rows": [
		"...g..g....g..g...", "..gyggyg..gyggyg..", ".gyGgyGgggGygGygg.", "gGgggGggyyggGgggGg", "ddGGddGGddGGddGGdd"]},
	"dragon": {"at": Vector2(13, -9), "ink": {"Y": "ffcb4a", "y": "fff0a8", "r": "e04a3e", "R": "a02238"}, "rows": [
		"yY............yY....", ".yYY..........yYY...", "..yYY.........yYYY..", "..yYYY........yYYY..", "...yYYY......yYYY...", "....yYYY....yYYY....",
		"..rrrrrrrrrrrrrrrr..", ".rrYrrYrrYrrYrrYrrr.", ".RRRRRRRRRRRRRRRRRR."]},
	"leviathan": {"at": Vector2(14, -10), "ink": {"s": "2a5e86", "d": "1b4668", "D": "46f5cf", "b": "12304e"}, "rows": [
		"...........sssss....", ".........sss...sss..", "........ss.......ss.", ".......ss.........s.", ".......ss...........", "......sss...........", "....dddddddddd......",
		"..dddDdddDdddDddd...", ".dddddddddddddddddd.", ".dDdddDdddDdddDdddd.", ".bbbbbbbbbbbbbbbbbb."]},
	"inti": {"at": Vector2(14, -11), "ink": {"r": "e8483e", "t": "2fc9b8", "y": "ffd45a", "w": "fff6d0", "d": "a86a20"}, "rows": [
		"........ww........", "....w...tt...w....", "....r.w.tt.w.r....", ".w..r.r.tt.r.r..w.", ".t..rrr.tt.rrr..t.", ".tt.rrrrttrrrr.tt.", "..tt.rrrttrrr.tt..", "..ttrrrrttrrrrtt..", "...ttrrryyrrrtt...",
		".yyyyyyyyyyyyyyyy.", ".ytyytyyrryytyyty.", ".dddddddddddddddd."]},
	"ronin": {"at": Vector2(10, -8), "ink": {"k": "2c2744", "r": "5a4a78", "R": "ff4a80", "d": "17132a", "g": "ffd45c"}, "rows": [
		"............gg............", "...........krrk...........", ".........krrrrrrk.........", ".......krrrrrrrrrrk.......", ".....krrrRrrrrrrRrrrk.....", "...krrrRrrrrrrrrrrRrrrk...", ".krrrRrrrrrrrrrrrrrrRrrrk.",
		"kRRRRRRRRRRRRRRRRRRRRRRRRk", "..dddddddddddddddddddddd.."]},
	"frost": {"at": Vector2(12, -9), "ink": {"w": "fff6e4", "W": "d8c4a0", "i": "8a9cb8", "I": "5c7090", "g": "ffd45c", "f": "f2fbff"}, "rows": [
		".w....................w.", "ww....................ww", "wwW..................Www", ".wWW................WWw.", ".wWWW..iiiiiiiiii..WWWw.", "..wWWiiiiIiiiiIiiiiWWw..", "...WWiiiiIiiiiIiiiiWW...", "....iiiiiIiiiiIiiiii....", "....gggggggggggggggg....",
		"...ffffffffffffffffff..."]},
	"corsair": {"at": Vector2(11, -8), "ink": {"k": "3a2c48", "K": "58446c", "y": "ffcf5c", "w": "fff4e0"}, "rows": [
		"..kk................kk..", ".kKKkk..kkkkkkkk..kkKKk.", "kKKKKKkkkKKKKKKkkkKKKKKk", "kyyKKKKKKKKKKKKKKKKKKyyk", ".kkyyKKKKKwwwKKKKKKyykk.", "..kkkyyKKKwkwKKKKyykkk..", "....kkkyyKKwKKKyykkk....", "......kkkyyyyyyykkk.....", ".......kkkkkkkkkkk......"]},
	"astra": {"at": Vector2(15, -9), "ink": {"o": "ff8a3c", "O": "ffd08a", "g": "706e66", "w": "ece2c6", "W": "c4b898", "b": "4a84d0"}, "rows": [
		"......oooo......", ".....oOOOOo.....", ".....oOOOOo.....", ".....oOOOOo.....", "....gggggggg....", "...wwwwwwwwww...", "..wwwwwwwwwwww..", ".wwwwwwwwwwwwww.", ".bbbbbbbbbbbbbb.", "WWWWWWWWWWWWWWWW"]},
	"starbound": {"at": Vector2(10, -9), "ink": {}, "rows": ["..........................", "..........................", "..........................", "..........................", "..........................", "..........................", ".........................."]},
	"ram": {"at": Vector2(6, -8), "ink": {}, "rows": ["..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", "..................................", ".................................."]},
	"cloudsea": {"at": Vector2(9, -14), "ink": {}, "rows": ["............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................"]},
	"sail": {"at": Vector2(9, -13), "ink": {}, "rows": ["............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................"]},
	"icicles": {"at": Vector2(11, -10), "ink": {}, "rows": [".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", ".........................", "........................."]},
	"hare": {"at": Vector2(13, -11), "ink": {"w": "ffffff", "W": "d4e0ee", "k": "2c3650", "p": "ff9ab0", "s": "a8bcd4"}, "rows": [
		"......................",
		"......................",
		"......................",
		"......................",
		"............kkkkkk....",
		"...........kwwwwwwk...",
		"...........kwwwwkwwk..",
		"...kkkkkk..kwwwwkwwpk.",
		"..kwwwwwwkkkwwwwwwwwk.",
		".kwwwwwwwwwwwwwwwwWk..",
		"kwwwwwwwwwwwwwwwwWk...",
		"kwwwwwwwwwwwWwwwWk....",
		"kwwwWWwwwwwWWWwwWk....",
		".kWWWWWWWWWWsWWWk.....",
		"..kkkkkkkkkkkkkk......"]},
	"snowdrift": {"at": Vector2(13, -6), "ink": {"w": "ffffff", "W": "dcecfa", "s": "b4d0ea"}, "rows": [
		"......www...........", "....wwwwwww.........", "...wwwwwwwwww..ww...", "..wwwwwWwwwwwwwwww..", ".wwwWwwwwwwWwwwwwww.", ".wWWWWwwWWWWWwwWWWw.", "wWsWWWWWsWWWWWWsWWWw", "Ws.sWWs..sWWs.s.sWWs", "s...ss....ss.....ss."]},
	"everflame": {"at": Vector2(15, -11), "ink": {"y": "ffd45c", "d": "8a4a1c"}, "rows": ["................", "................", "................", "................", "................", "................", "................", "................", "................", "................", ".yyyyyyyyyyyyyy.", "dddddddddddddddd"]},
	"smallworld": {"at": Vector2(12, -17), "ink": {"b": "3c7cd8", "B": "2a549c", "g": "6cc468", "w": "f4fbff"}, "rows": ["......................", ".......wwwwwww........", "......bbggwbbbb.......", ".....bbgggbbbbbb......", ".....bggggbbggbB......", ".....bbggbbbgggB......", ".....bbbgbbbbggB......", ".....bbbbbbbbbBB......", "......bbggbbbBB.......", ".......wwwwwBB........", "......................", "......................", "......................"]},
	"orbit": {"at": Vector2(9, -11), "ink": {}, "rows": ["............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................", "............................"]},
}
## Faces: the left eye's rows; the right eye is the same (a third entry: rows of its own; "mirror": turned round).
const FACES := {
	"happy": [[".XXX.", "XX.XX", "X...X"]], "wink": [["XXXXX"], [".XX..", ".XX..", ".XX..", ".XX..", ".XX.."]], "focused": [["XX...", "XXXX.", ".XXXX", "..XX."], "mirror"],
	"sleepy": [["XXXXX", ".XXX."]], "surprised": [[".XXX.", "X...X", "X...X", "X...X", ".XXX."]], "dizzy": [["X...X", ".X.X.", "..X..", ".X.X.", "X...X"]],
	"smitten": [[".X.X.", "XXXXX", "XXXXX", ".XXX.", "..X.."]], "starstruck": [["..X..", "..X..", "XXXXX", ".XXX.", ".X.X."]], "scanner": []}

static var hats := {}
static var known := {}               # picture -> {eyes: middle, blink, rim: [places]}

static func hat_picture(id: String) -> Texture2D:
	if hats.has(id): return hats[id]
	var h: Dictionary = HATS[id]
	var im := Image.create((h.rows[0] as String).length(), h.rows.size(), false, Image.FORMAT_RGBA8)
	for y in h.rows.size(): for x in (h.rows[y] as String).length():
		var c: String = h.rows[y][x]
		if h.ink.has(c): im.set_pixel(x, y, Color(h.ink[c]))
	hats[id] = ImageTexture.create_from_image(im)
	return hats[id]

## o: the middle of the head's top edge is at (23, 0) from here, in art pixels.
static func hat(c: CanvasItem, id: String, o: Vector2, clock: float, tint := Color.WHITE) -> void:
	if not HATS.has(id): return
	var t := hat_picture(id)
	c.draw_texture_rect(t, Rect2(o + HATS[id].at, t.get_size()), false, tint)
	if id == "leviathan":                               # the lure, on its stalk
		var lit := 0.5 + 0.5 * sin(clock * 2.6)
		c.draw_rect(Rect2(o + Vector2(29, -8), Vector2(7, 7)), Color(0.27, 0.96, 0.81, 0.14 + 0.2 * lit) * tint)
		c.draw_rect(Rect2(o + Vector2(31, -6), Vector2(3, 3)), Color("46f5cf").lerp(Color.WHITE, lit) * tint)
	elif id == "astra":                                  # its light goes round
		var turn := sin(clock * 4.0)
		c.draw_rect(Rect2(o + Vector2(22 + roundf(turn * 1.5), -8), Vector2(2, 3)), Color.WHITE * tint)
		if cos(clock * 4.0) > 0.0: for k in 5: c.draw_rect(Rect2(o + Vector2(23 + signf(turn) * (4 + k * 2) - (2 if turn < 0.0 else 0), -8 - k * 0.5), Vector2(2, 3 + k)), Color(1.0, 0.75, 0.4, (0.4 - k * 0.07) * absf(turn)) * tint)
	elif id == "starbound":                              # a broken ring that turns, over the head and behind it
		for i in 44:
			var a := i / 44.0 * TAU
			if posmod(i + int(clock * 12.0), 11) > 7: continue
			var near := sin(a) > 0.0
			var p := (o + Vector2(23 + cos(a) * 12.5, -5.5 + sin(a) * 2.8 + sin(clock * 2.0) * 0.6)).round()
			c.draw_rect(Rect2(p, Vector2.ONE), (Color("5ce6ff") if near else Color("1d6cff")) * tint)
			if near: c.draw_rect(Rect2(p + Vector2(0, 1), Vector2.ONE), Color("1d6cff") * tint)
			if near and posmod(i + int(clock * 12.0), 11) == 7: c.draw_rect(Rect2(p, Vector2(1, 2)), Color("ffdc58") * tint)
	elif id == "ram":                                    # two horns, wound up
		for far: int in [1, 0]:
			var hub := o + (Vector2(12.5, 2.0) if far == 0 else Vector2(33.5, 0.0))
			var big := 6.4 if far == 0 else 4.6
			for k in 46:
				var u := k / 45.0
				var a := (-0.6 - u * 6.6) if far == 0 else (PI + 0.6 + u * 6.0)
				var p := (hub + Vector2(cos(a), sin(a)) * big * (1.0 - u * 0.72)).round()
				var fat := roundf(lerpf(4.0, 1.0, u)) - far * 0.0
				var ridge := int(u * 15.0) % 2 == 0
				var col := (Color("e2cfa6") if ridge else Color("b0936a")).darkened(0.22 * far + 0.18 * u)
				c.draw_rect(Rect2(p - Vector2(fat, fat) / 2.0, Vector2(fat, fat)).abs(), col * tint)
				if fat > 2.0 and ridge: c.draw_rect(Rect2((p - Vector2(fat, fat) / 2.0).round(), Vector2(1, 1)), Color("fff3d6") * tint)
	elif id == "icicles":                                # they stand up like a crown, and one at the brim keeps coming loose
		for i in 5:
			var high: int = [7, 10, 15, 10, 7][i]
			var x := 15.0 + i * 4.5
			for y in high:
				var wide := ceilf((1.0 - float(y) / high) * 5.0)
				var p := (o + Vector2(x - wide / 2.0, 2 - y)).floor()
				c.draw_rect(Rect2(p - Vector2(1, 1), Vector2(wide + 2.0, 2)), Color("28508c") * tint)
			for y in high:
				var wide := ceilf((1.0 - float(y) / high) * 5.0)
				var p := (o + Vector2(x - wide / 2.0, 2 - y)).floor()
				for q in int(wide): c.draw_rect(Rect2(p + Vector2(q, 0), Vector2.ONE), Color(["f4fdff", "c4ecff", "8cd0f6", "6cb4ea", "4c90d0"][q + (0 if wide > 3.0 else int(q > 0))]) * tint)
			var glint := fposmod(clock * 0.7 - i * 0.12, 1.8)
			if glint < 0.5: c.draw_rect(Rect2((o + Vector2(x - 1.0, 2.0 - glint * 2.0 * high)).floor(), Vector2(2, 1)), Color.WHITE * tint)
		c.draw_rect(Rect2(o + Vector2(12, 3), Vector2(24, 3)), Color("28508c") * tint)
		c.draw_rect(Rect2(o + Vector2(12, 3), Vector2(24, 2)), Color("dff4ff") * tint)
		for i in 4:
			var u := fposmod(clock * 0.16 + i * 0.37, 1.0)            # grows, waits, falls
			var p := (o + Vector2(13 + i * 3.4, 5)).floor()
			if u < 0.86: for y in int(minf(u * 12.0, [3.0, 5.0, 4.0, 3.0][i])) + 1: c.draw_rect(Rect2(p + Vector2(0, y), Vector2(2 if y < 2 else 1, 1)), (Color("eafaff") if y < 2 else Color("8accf4")) * tint)
			else: c.draw_rect(Rect2((p + Vector2(0, pow((u - 0.86) / 0.14, 2.0) * 34.0)).floor(), Vector2(1, 4)), Color(0.75, 0.92, 1.0, minf((1.0 - u) * 20.0, 1.0)) * tint)
	elif id == "cloudsea":                               # a white sea that rolls, two peaks in it, and a sun that rises and sets
		var day := fposmod(clock / 9.0, 1.0)
		var sun := o + Vector2(12.0 + day * 21.0, 0.0 - sin(day * PI) * 11.0)
		for y in range(-2, 3): c.draw_rect(Rect2((sun + Vector2(-1.0 if absi(y) == 2 else -2.0, y)).round(), Vector2(3 if absi(y) == 2 else 5, 1)), Color("ffb84a").lerp(Color("fff3b8"), sin(day * PI)) * tint)
		for q: Array in [[17, 8, "6f93bd", "4d6f9c"], [28, 6, "86a8cc", "5f83ae"]]:
			for y in int(q[1]):
				var w := 1.0 + floorf(y * 0.75)
				var at := o + Vector2(float(q[0]), -float(q[1]) + y)
				c.draw_rect(Rect2(at - Vector2(w, 0), Vector2(w, 1)), (Color.WHITE if y < 3 else Color(str(q[2]))) * tint)
				c.draw_rect(Rect2(at, Vector2(w, 1)), (Color("cfe0f2") if y < 2 else Color(str(q[3]))) * tint)
		for layer in 2: for x in 26:
			var top := roundf(sin(x * 0.55 + clock * (1.1 - layer * 1.9) + layer * 2.0) * 1.3) - 1.0 + layer * 2.0
			var edge := maxf(absf(x - 12.5) - 9.0, 0.0) * 0.7
			c.draw_rect(Rect2(o + Vector2(10 + x, top + edge), Vector2(1, maxf(4.0 - edge - top, 1.0))), [Color("dcebfa"), Color.WHITE][layer] * tint)
			if layer == 1 and x > 0 and x < 25: c.draw_rect(Rect2(o + Vector2(10 + x, 4), Vector2(1, 1)), Color("b4d0ea") * tint)
	elif id == "sail":                                   # striped cloth on a mast, and never a calm day
		c.draw_rect(Rect2(o + Vector2(17, -13), Vector2(3, 15)), Color("3a2c30") * tint)
		c.draw_rect(Rect2(o + Vector2(18, -12), Vector2(1, 14)), Color("c89060") * tint)
		c.draw_rect(Rect2(o + Vector2(14, 1), Vector2(9, 2)), Color("3a2c30") * tint)
		c.draw_rect(Rect2(o + Vector2(15, 1), Vector2(7, 1)), Color("8a5c40") * tint)
		for pass_ in 2: for x in 14:
			var y := roundf(sin(clock * 5.0 - x * 0.6) * (0.3 + x * 0.12)) - 11.0
			if pass_ == 0: c.draw_rect(Rect2(o + Vector2(19 + x, y - 1), Vector2(2 if x == 13 else 1, 10)), Color("3a2c30") * tint)
			else:
				var stripe := Color("e87a3a") if int(x / 3.0) % 2 == 0 else Color("fad6aa")
				c.draw_rect(Rect2(o + Vector2(19 + x, y), Vector2(1, 8)), stripe.darkened(0.12 + 0.12 * sin(clock * 5.0 - x * 0.6)) * tint)
				c.draw_rect(Rect2(o + Vector2(19 + x, y), Vector2(1, 1)), stripe.lightened(0.3) * tint)
	elif id == "hare":                                   # its ears never quite stand still, and sometimes it ducks
		var beat := fposmod(clock, 6.0)
		var low := beat > 4.6 and beat < 5.4
		for k in 2:
			var root := o + Vector2(26 + k * 3, -7)
			var tip := root + (Vector2(-8, -1 + k) if low else Vector2(-2.0 + k * 2.0 + (2.0 * sin(clock * 22.0) if k == 1 and beat > 1.5 and beat < 1.9 else 0.0), -7))
			for q in 9: c.draw_rect(Rect2(root.lerp(tip, q / 8.0).round() - Vector2(1, 1), Vector2(4, 3)), Color("2c3650") * tint)
			for q in 8: c.draw_rect(Rect2(root.lerp(tip, q / 8.0).round(), Vector2(2, 1)), (Color("d4e0ee") if k == 0 else Color.WHITE) * tint)
			for q in 4: c.draw_rect(Rect2(root.lerp(tip, 0.25 + q / 8.0).round() + Vector2(1, 0), Vector2.ONE), Color("ff9ab0") * tint)
		if low or beat < 0.15: c.draw_rect(Rect2(o + Vector2(29, -5), Vector2(1, 1)), Color.WHITE * tint)
	elif id == "snowdrift":
		for i in 3:
			var u := fposmod(clock * 0.5 + i * 0.33, 1.0)
			c.draw_rect(Rect2((o + Vector2(13 + i * 9 + sin(clock * 2.0 + i * 2.0) * 1.5, 1 + u * 12.0)).round(), Vector2.ONE), Color(1, 1, 1, 1.0 - u) * tint)
	elif id == "everflame":
		for x in 14:                                     # tongues of it, hotter inside
			var high := (1.0 - pow(absf(x - 6.5) / 7.5, 2.0)) * (7.5 + 2.5 * sin(clock * 9.0 + x * 1.3) + 1.8 * sin(clock * 15.0 - x * 2.1))
			for y in int(high) + 1:
				var u := y / maxf(high, 1.0)
				c.draw_rect(Rect2(o + Vector2(16 + x, -2 - y), Vector2(1, 1)), (Color("fff6c0") if u < 0.3 else (Color("ffc23c") if u < 0.6 else (Color("ff7a28") if u < 0.85 else Color("d83a24")))) * tint)
		for i in 3:
			var u := fposmod(clock * 0.8 + i * 0.35, 1.0)
			c.draw_rect(Rect2((o + Vector2(20 + i * 3 + sin(clock * 4.0 + i) * 2.0, -9.0 - u * 8.0)).round(), Vector2.ONE), Color(1.0, 0.6, 0.2, 1.0 - u) * tint)
	elif id == "smallworld":                             # its ring, and a moon that goes behind it
		for i in 40:
			var a := i / 40.0 * TAU
			var p := Vector2(cos(a) * 10.5, sin(a) * 2.6 - cos(a) * 1.6)
			if sin(a) > -0.12 or absf(p.x) > 6.0: c.draw_rect(Rect2((o + Vector2(22.5, -11.5) + p).round(), Vector2.ONE), (Color("ffe0a0") if i % 3 else Color("c89058")) * tint)
		var m := clock * 1.4
		var p := Vector2(cos(m) * 9.0, sin(m) * 5.0)
		if sin(m) > -0.2 or absf(p.x) > 6.5: c.draw_rect(Rect2((o + Vector2(22, -12) + p).round(), Vector2(2, 2)), Color("e8ecf8") * tint)
	elif id == "orbit":
		for i in 5:
			var a := clock * 1.5 + i * TAU / 5.0
			var near := sin(a) > 0.0
			var p := (o + Vector2(23 + cos(a) * 12.0, -5.0 + sin(a) * 3.0)).round()
			var col := (Color("fff2b0") if near else Color("a87c3c")) * tint
			c.draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), col)
			c.draw_rect(Rect2(p - Vector2(0, 1), Vector2(1, 3)), col)
			if near: c.draw_rect(Rect2(p, Vector2.ONE), Color.WHITE * tint)
			for k in 3:                                   # what it leaves behind
				var b := a - 0.16 * (k + 2)
				c.draw_rect(Rect2((o + Vector2(23 + cos(b) * 12.0, -5.0 + sin(b) * 3.0)).round(), Vector2.ONE), Color(1.0, 0.8, 0.4, (0.5 if near else 0.25) - k * 0.1) * tint)
	if id == "propeller":
		var w := roundf(absf(cos(clock * 11.0)) * 8.0) + 1.0
		c.draw_rect(Rect2(o + Vector2(22, -7), Vector2(2, 3)), Color("2c3050") * tint)
		c.draw_rect(Rect2(o + Vector2(23 - w, -8), Vector2(w, 2)), Color("ffd662") * tint)
		c.draw_rect(Rect2(o + Vector2(23, -8), Vector2(w, 2)), Color("e0484a") * tint)
	elif id == "stars" and fmod(clock, 2.4) < 0.3: c.draw_rect(Rect2(o + Vector2(23, -7), Vector2(1, 1)), Color.WHITE * tint)

## Read a picture of the cadet: where the eyes look from, whether they are shut, and the rim round the visor.
static func read(t: Texture2D, top: int) -> Dictionary:
	if known.has(t): return known[t]
	var im := t.get_image()
	if im.is_compressed(): im.decompress()
	var a := Vector2(99, 99)
	var b := Vector2(-99, -99)
	var rim: Array[Vector3] = []                      # x, y, and 1 for the inner (grey) edge
	for y in range(top + 1, mini(top + 22, im.get_height() - 1)): for x in range(20, 38):
		var c := im.get_pixel(x, y)
		if c.a < 0.5: continue
		if c.s > 0.35 and c.v > 0.5:
			if (SuitArt.ink(im, x - 1, y) and SuitArt.ink(im, x + 1, y)) or (SuitArt.ink(im, x, y - 1) and SuitArt.ink(im, x, y + 1)):
				a = a.min(Vector2(x, y))
				b = b.max(Vector2(x, y))
			elif x >= 21 and glass_near(im, x, y): rim.append(Vector3(x, y, 0))
		elif c.v > 0.1 and c.v < 0.5 and x >= 21 and y < top + 20 and glass_near(im, x, y): rim.append(Vector3(x, y, 1))
	var glass := []                                   # every bit of the visor, eyes and all
	var edge := [Vector2i(roundi((a.x + b.x) / 2.0), roundi((a.y + b.y) / 2.0))]
	while not edge.is_empty() and b.x >= a.x and glass.size() < 400:
		var p: Vector2i = edge.pop_back()
		if Vector2(p) in glass or p.x < 20 or p.x > 39 or p.y < top or p.y > top + 22: continue
		if not (SuitArt.ink(im, p.x, p.y) or (p.x >= a.x and p.x <= b.x and p.y >= a.y and p.y <= b.y) or (im.get_pixelv(p).v > 0.5 and ((SuitArt.ink(im, p.x - 1, p.y) and SuitArt.ink(im, p.x + 1, p.y)) or (SuitArt.ink(im, p.x, p.y - 1) and SuitArt.ink(im, p.x, p.y + 1))))): continue
		glass.append(Vector2(p))
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: edge.append(p + d)
	known[t] = {"glass": glass, "see": b.x >= a.x, "eyes": Vector2(maxf((a.x + b.x) / 2.0, 29.0), roundf((a.y + b.y) / 2.0)), "blink": b.y - a.y < 2.0, "rim": rim}
	return known[t]

static func glass_near(im: Image, x: int, y: int) -> bool:
	for dy in range(-3, 4): for dx in range(0, 4): if SuitArt.ink(im, x + dx, y + dy): return true
	return false

## The colour of a trim at a place on the rim.
static func rim_colour(id: String, p: Vector2, clock: float) -> Color:
	var turn := fposmod((p - Vector2(29, 24)).angle() / TAU, 1.0)
	match id:
		"chrome": return Color("ffffff") if posmod(int(p.x + p.y * 2.0), 9) < 3 else Color("a8b4cc").lerp(Color("5c6884"), clampf((p.y - 16.0) / 18.0, 0.0, 1.0))
		"hazard": return Color("ffcf3e") if posmod(int(p.x + p.y), 6) < 3 else Color("22202c")
		"gold": return Color("fff6c0") if posmod(int(p.x + p.y * 2.0), 11) < 2 else Color("ffcc48").lerp(Color("b87a28"), clampf((p.y - 16.0) / 18.0, 0.0, 1.0))
		"ember": return Color("c23a2a").lerp(Color("ffc860"), 0.5 + 0.5 * sin(clock * 3.0 + turn * TAU * 3.0 + sin(clock * 1.7) * 2.0))
		"neon": return Color("2a7fb8").lerp(Color("d8ffff"), pow(1.0 - fposmod(turn - clock * 0.7, 1.0), 3.0))
		"rainbow": return Color.from_hsv(fposmod(turn + clock * 0.12, 1.0), 0.62, 1.0)
		"spartan": return Color("e0a43c").lerp(Color("fffbe0"), pow(maxf(0.0, cos((turn - clock * 0.35) * TAU)), 12.0)).lerp(Color("8a5028"), clampf((p.y - 26.0) / 14.0, 0.0, 0.5))
		"dragon": return Color("ffcb4a") if posmod(int(p.x + p.y + floorf(clock * 4.0)), 4) == 0 else (Color("e04a3e") if posmod(int(p.x - p.y), 3) else Color("a02238"))
		"leviathan": return Color("12304e").lerp(Color("46f5cf"), pow(0.5 + 0.5 * sin(clock * 1.6 + sin(turn * TAU * 2.0) * 1.5), 2.0))
		"inti": return Color("fff6c0") if fposmod(turn * 12.0 + clock * 0.8, 1.0) < 0.3 else (Color("ffb43c") if fposmod(turn * 12.0 + clock * 0.8, 2.0) < 1.0 else Color("2fc9b8"))
		"ronin": return Color.WHITE if fposmod(turn + clock * 0.9, 1.0) < 0.07 else (Color("ff4a80") if p.y > 20.0 else Color("5a2a58"))
		"frost": return Color.WHITE if posmod(int(p.x * 3.0 + p.y * 5.0 + floorf(clock * 1.5)), 7) == 0 else Color("cdeeff").lerp(Color("5fa8e0"), clampf((p.y - 15.0) / 18.0, 0.0, 1.0))
		"corsair": return Color("fff0b8") if posmod(int(p.x + p.y), 6) == 0 else Color("d09a44").lerp(Color("8a5a2a"), clampf((p.y - 15.0) / 18.0, 0.0, 1.0))
		"storm":                                          # lightning, somewhere else every time
			var beat := floorf(clock * 7.0)
			var where := fposmod(sin(beat * 12.98) * 43758.5, 1.0)
			var off := absf(fposmod(turn - where + 0.5, 1.0) - 0.5)
			if off < 0.13 and fposmod(sin(beat * 4.1) * 917.3, 1.0) > 0.35: return Color.WHITE if posmod(int(p.x * 2.0 + p.y), 3) else Color("b8a0ff")
			return Color("2c2858").lerp(Color("6a58c8"), 0.5 + 0.5 * sin(turn * TAU * 3.0 + clock * 2.0))
		"comet":
			var behind := fposmod(clock * 0.5 - turn, 1.0)
			if behind < 0.05: return Color.WHITE
			if behind < 0.55: return Color("ffe08a").lerp(Color("ff5a3c"), behind * 2.4).lerp(Color("241c4c"), clampf(behind * 2.2 - 0.3, 0.0, 1.0))
			return Color("a8b8ff") if posmod(int(p.x * 5.0 + p.y * 3.0), 13) == 0 else Color("1c1840")
		"aurora": return Color("1c7c78").lerp(Color("3cffa8"), 0.5 + 0.5 * sin(turn * TAU * 2.0 + clock * 1.6)).lerp(Color("c060ff"), pow(0.5 + 0.5 * sin(turn * TAU * 3.0 - clock * 1.1), 2.0) * 0.85)
		"starbound":                                     # two charges chase each other round it
			var run := fposmod(turn * 2.0 - clock * 0.8, 1.0)
			return Color.WHITE if run > 0.94 else Color("3a4254").lerp(Color("5ce6ff") if fposmod(turn - clock * 0.4, 1.0) < 0.5 else Color("ffc01e"), pow(run, 3.0))
		"echo":                                          # a call goes down both sides; a fainter one comes back
			var down := absf(fposmod(turn - 0.25, 1.0) - 0.5) * 2.0
			var u := fposmod(clock * 0.45, 1.0) * 2.0
			var near := 1.0 - minf(absf((1.0 - down) - (u if u < 1.0 else 2.0 - u)) * 5.0, 1.0)
			return Color("24406e").lerp(Color("e8fbff") if u < 1.0 else Color("7fb8e8"), near)
		"daylight":                                      # noon on one side, midnight on the other, and round it goes
			var far := absf(fposmod(turn - clock * 0.16 + 0.5, 1.0) - 0.5) * 2.0
			if far < 0.1: return Color.WHITE
			if far > 0.62 and posmod(int(p.x * 5.0 + p.y * 3.0), 6) == 0: return Color("e8ecff")
			return Color("ffe27a").lerp(Color("ff8a4a"), far / 0.45) if far < 0.45 else Color("a04a78").lerp(Color("1c2456"), clampf((far - 0.45) / 0.2, 0.0, 1.0))
		"paws":                                          # one print after the other, and the snow fills them in again
			var slot := int(turn * 10.0)
			var age := posmod(int(clock * 2.5) - slot, 10)
			if absf(fposmod(turn * 10.0, 1.0) - 0.5) < 0.32 and age < 7: return Color("1c3460").lerp(Color("e6f0fa"), age / 8.0)
			return Color("ffffff") if posmod(int(p.x * 3.0 + p.y * 5.0), 7) == 0 else Color("e4eefa").lerp(Color("c4d6ea"), clampf((p.y - 16.0) / 18.0, 0.0, 1.0))
		"rope": return [Color("e2503e"), Color("e2503e"), Color("fff0dc"), Color("ffd06a"), Color("8c2c34")][posmod(int(p.x + p.y), 5)]
		"astra": return Color("9cffb0") if fposmod(sin(p.x * 12.9 + p.y * 78.2 + floorf(clock * 9.0) * 3.7) * 43758.5, 1.0) > 0.6 else Color("2c5a44")
	return Color.WHITE

## o: the picture's corner; t: which picture it is.
static func visor(c: CanvasItem, t: Texture2D, top: int, look: Dictionary, o: Vector2, clock: float, tint := Color.WHITE, suit := "field") -> void:
	if look.get("trim", "") == "" and look.get("face", "") == "" and not SkinArt.has(suit): return
	var at := read(t, top)
	if look.get("trim", "") != "":
		for p: Vector3 in at.rim:
			var col := rim_colour(look.trim, Vector2(p.x, p.y), clock)
			c.draw_rect(Rect2(o + Vector2(p.x, p.y), Vector2.ONE), (col.darkened(0.45) if p.z > 0.0 else col) * tint)
	if suit in SkinArt.BLIND:
		if at.see: SkinArt.band(c, at.glass, at.eyes, o, clock, tint)
		return
	if look.get("face", "") != "" and at.see: face(c, look.face, o + at.eyes, SuitArt.light(suit, look) * tint, clock, at.blink)
	if at.see: SkinArt.mask(c, suit, o + at.eyes, clock, tint)

## The two eyes, round their middle.
static func face(c: CanvasItem, id: String, mid: Vector2, col: Color, clock: float, shut := false) -> void:
	if id == "scanner":
		var x := roundf(sin(clock * 3.2) * 4.0)
		c.draw_rect(Rect2(mid + Vector2(-5, -1), Vector2(11, 2)), Color(col, col.a * 0.35))
		c.draw_rect(Rect2(mid + Vector2(x - 1, -1), Vector2(3, 2)), col)
		return
	if id == "whiteout":                                 # snow drifts by, and when it blows the eyes squeeze shut
		var gust := fposmod(clock, 5.0) > 3.6
		for k in 9:
			var u := fposmod(clock * (1.9 if gust else 0.35 + 0.05 * (k % 3)) + k * 0.37, 1.0)
			var q := Vector2(4.9 - u * 10.0, fposmod(k * 2.3 + (0.0 if gust else u * 4.0), 9.0) - 4.5).floor()
			c.draw_rect(Rect2((mid + q).floor(), Vector2(3 if gust and q.x < 2.0 else 1, 1)), Color(0.86, 0.94, 1.0, col.a * (0.75 if k % 2 else 0.45)))
		for side in 2: c.draw_rect(Rect2((mid + Vector2(-4 + side * 6, 0 if gust or shut else -1)).floor(), Vector2(3, 1 if gust or shut else 3)), col)
		return
	if not FACES.has(id):
		for side in 2: rare_eye(c, id, side, (mid + Vector2(-3 + side * 6, 0)).floor(), col, clock, shut)
		return
	for side in 2:
		var f: Array = FACES[id]
		var rows: Array = ["XXXXX"] if shut else (f[1] if side == 1 and f.size() > 1 and f[1] is Array else f[0])
		var turned: bool = side == 1 and f.size() > 1 and f[1] is String and not shut
		for y in rows.size(): for x in 5:
			if rows[y][4 - x if turned else x] == "X": c.draw_rect(Rect2((mid + Vector2(-5 + side * 6 + x, y - rows.size() / 2.0)).floor(), Vector2.ONE), col)

const REELS := [[".X.X.", "XXXXX", "XXXXX", ".XXX.", "..X.."], ["..X..", ".XXX.", "XXXXX", ".XXX.", "..X.."], ["XXXXX", "...X.", "..X..", ".X...", ".X..."], [".XXX.", "X...X", "X...X", "X...X", ".XXX."], ["X.X.X", "XXXXX", "XXXXX", "XXXXX", "....."]]
const REEL_INK := [Color("ff5a7c"), Color("63f2ff"), Color("ff5040"), Color("8aff90"), Color("ffd040")]

## One eye of the merchant's faces, round its middle; these have colours of their own.
static func rare_eye(c: CanvasItem, id: String, side: int, at: Vector2, col: Color, clock: float, shut: bool) -> void:
	if shut:
		c.draw_rect(Rect2(at - Vector2(2, 0), Vector2(5, 1)), col)
		return
	if col.v < 0.4:                                  # not theirs yet: only its shape
		for y in range(-2, 3): c.draw_rect(Rect2(at + Vector2(-1 if absi(y) == 2 else -2, y), Vector2(3 if absi(y) == 2 else 5, 1)), col)
		return
	match id:
		"sunmoon":                                       # a sun in one, a moon in the other, and then the other way round
			var beat := clock / 4.0
			var day := (int(beat) + side) % 2 == 0
			var small := fposmod(beat, 1.0) < 0.05 or fposmod(beat, 1.0) > 0.95
			for y in range(-3, 4): for x in range(-2, 3):
				if small and absi(y) > 0: continue
				var d := Vector2(x, y * 0.8).length()
				if day:
					var ray := (x == 0 and absi(y) == 3) or (absi(x) == 2 and absi(y) == 2 and int(clock * 3.0) % 2 == 0) or (absi(x) == 2 and y == 0 and int(clock * 3.0) % 2)
					if d < 1.9 or ray: c.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(Color("fff6c8") if d < 1.0 else (Color("ffd24a") if d < 1.9 else Color("ff9a3a")), col.a))
				elif d < 2.6 and Vector2(x - 1.4, (y + 0.7) * 0.8).length() > 1.7: c.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(Color("f0f4ff") if x < 0 else Color("a8b8ec"), col.a))
		"galaxy":
			for y in range(-3, 4): for x in range(-2, 3):
				var d := Vector2(x, y * 0.8).length()
				if d > 2.7: continue
				var arm := fposmod(Vector2(x, y).angle() / TAU * 2.0 + d * 0.3 - clock * 0.8, 1.0)
				c.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(Color.WHITE if d < 0.8 else (Color("ffb0f0") if arm < 0.35 else (Color("9a6cff") if arm < 0.65 else Color("3c2c9c"))), col.a))
		"goat":                                          # a bar for a pupil, that looks to and fro
			for y in range(-3, 4): for x in range(-2, 3):
				if absi(x) == 2 and absi(y) > 2: continue
				var bar := y in [0, 1] and absi(x - int(roundf(sin(clock * 0.9)))) < 2
				c.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(Color("2a1608") if bar else (Color("ffe07a") if y < 0 else Color("f0a030")), col.a))
		"blaze":
			for x in range(-2, 3):
				var high := 6.5 - absf(x) * 1.5 + 1.4 * sin(clock * 11.0 + x * 1.9 + side) + 0.8 * sin(clock * 17.0 - x)
				for y in int(high): c.draw_rect(Rect2(at + Vector2(x, 2 - y), Vector2.ONE), Color(Color("fffbd0") if y < high * 0.35 else (Color("ffc838") if y < high * 0.65 else Color("ff5a24")), col.a))
		"jackpot":                                     # round and round, one stops, then the other
			var go := fposmod(clock, 3.4)
			var result := posmod(int(clock / 3.4) * 7 + 2, REELS.size())
			var rolling := go < 0.9 + side * 0.5
			var i := posmod(int(clock * 14.0) + side * 2, REELS.size()) if rolling else result
			var won := go > 1.4 and fmod(go, 0.3) < 0.15
			for y in 5: for x in 5: if REELS[i][y][x] == "X": c.draw_rect(Rect2(at + Vector2(x - 2, y - 2), Vector2.ONE), Color(Color.WHITE if won else REEL_INK[i], col.a))
