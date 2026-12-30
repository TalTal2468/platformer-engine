class_name BirdArt
## ARCADIA's birds, drawn dot by dot: sitting, singing, two wing beats; and the old one, who looks like bark.

const SIT := ["......cc........", ".....cooo.......", "....oobbbo......", "....obbbebo.....", "...obbbbbbkk....", "...obbllbbko....", "..obbbllllo.....", "..obddblllo.....", ".obddddbllo.....", ".oddddbblo......", "odddddbbo.......", "oddoobbo........", "doo..oo.........", ".....f.f........"]
const SING := ["......cc...kk...", "....ccooo.kk....", "....oobbbokk....", "....obbeobbkkk..", "...obbbbbbb.....", "...obbllbbo.....", "..obbbllllo.....", "..obddblllo.....", ".obddddbllo.....", ".oddddbblo......", "odddddbbo.......", "oddoobbo........", "doo..oo.........", ".....f.f........"]
const UP := ["......oo........", ".....oddo.......", "....odddo.......", "....oddddo.cc...", "...odddddooooo..", "o..obdddbbbbbeo.", "ddobbbbbbbbbbbkk", ".ddbbbbllllbbo..", "..oobblllllbo...", "....ooooooo.....", "................", "................", "................", "................"]
const DOWN := ["................", "................", "...........cc...", ".........ooooo..", "o..ooooobbbbbeo.", "ddobbbbbbbbbbbkk", ".ddbbddddllbbo..", "..oobddddllbo...", "....oddddooo....", "....odddo.......", ".....odo........", "......o.........", "................", "................"]
const OLD := [
	"......o..........o......", ".....obo........obo.....", ".....obboooooooobbo.....", "....obbbbbbbbbbbbbbo....", "....obbllllbbllllbbo....", "...obbllyyllllyyllbbo...",
	"...obblyeeyllyeeylbbo...", "...obblyeeylkyeeylbbo...", "...obbllyylkkkyyllbbo...", "....obblllllkllllbbo....", "....obbbllllllllbbbo....", "...oddbblclclclclbddo...",
	"..oddbbblcllcllcllbbddo.", "..oddbbllclclclcllbbddo.", "..odddbblcllcllclbbdddo.", "..odddbbllclclclcllbdddo", "..odddbbblcllcllbbbdddo.", "...odddbbllclclllbbddo..",
	"...odddbbbllcllbbbdddo..", "....odddbbbllllbbbddo...", "....oddddbbbbbbbdddo....", ".....odddddbbbddddo.....", "......odddoffoddddo.....", ".......ooof..foooo......"]
## body, wing, belly, crest, beak
const COATS := [["e2763c", "a8462f", "ffd79a", "ffe06a", "ffd24a"], ["3aa6a0", "24686f", "d6f2d4", "8ff0d0", "ffb04a"], ["8f6ad0", "573d8c", "f0c8e6", "ff9ad0", "ffcf5a"], ["7d6a58", "50443f", "b9a588", "4f9a72", "e8b45a"]]
static var made := {}

static func sheet(which: int) -> ImageTexture:
	if made.has(which): return made[which]
	var frames := [SIT, SING, UP, DOWN] if which < 3 else [OLD, OLD]
	var w: int = frames[0][0].length()
	var h: int = frames[0].size()
	var im := Image.create(w * frames.size(), h, false, Image.FORMAT_RGBA8)
	var c: Array = COATS[which]
	var ink := Color(c[1]).darkened(0.62)
	var ink_of := {"o": ink, "b": Color(c[0]), "d": Color(c[1]), "l": Color(c[2]), "c": Color(c[3]), "k": Color(c[4]), "f": Color(c[4]).darkened(0.25), "e": Color("14121c"), "y": Color("ffcf4a")}
	for f in frames.size(): for y in h: for x in mini(w, (frames[f][y] as String).length()):
		var k: String = frames[f][y][x]
		if k == ".": continue
		if which == 3 and f == 0 and k in ["y", "e"]: k = "d" if k == "e" else "b"          # (its eyes are shut)
		var tone: Color = ink_of[k]
		if k in ["b", "d"] and (x * 3 + y * 5) % 7 == 0: tone = tone.lightened(0.12)
		im.set_pixel(f * w + x, y, tone)
	made[which] = ImageTexture.create_from_image(im)
	return made[which]

## frame: 0 sits, 1 sings, 2 and 3 fly (the old one: 0 asleep, 1 awake). `at`: its feet.
static func paint(c: CanvasItem, which: int, frame: int, at: Vector2, left := false, tint := Color.WHITE, k := 2.0) -> void:
	if which < 3:                          # the three with leaf wings have a sheet of their own
		HillsLife.cell(c, GroveLife.LEAFWING, Rect2([0, 1, 6, 9][frame] * 36, which * 32, 36, 32), at + Vector2(0, 1.5 * k), left, k * 0.75, tint)
		return
	var tex := sheet(which)
	var size := Vector2(16, 14) if which < 3 else Vector2(24, 24)
	var r := Rect2(at - Vector2(size.x * k / 2.0, size.y * k), size * k)
	if left:
		c.draw_set_transform(Vector2(at.x, 0), 0.0, Vector2(-1, 1))
		r.position.x = -size.x * k / 2.0
	c.draw_texture_rect_region(tex, r, Rect2(frame * size.x, 0, size.x, size.y), tint)
	if left: c.draw_set_transform(Vector2.ZERO)
