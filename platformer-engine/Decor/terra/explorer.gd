class_name Explorer
## The other people of ARRO: one behind the counter of every shop on Terra. They are built like the cadet, each with a suit,
## a blank visor and a hat of their own. Any node can paint them on itself.

const SHEET := preload("res://Assets/earth/explorers.png")
const WHO := ["suit", "jump", "wall", "tools", "drones", "utility", "move", "dash", "guide", "rack1", "rack2", "rack3", "rack4", "mira", "ivo", "wen", "illari", "marisol", "astrid", "samir", "nila"]     # (rack: suits nobody is in, in the Suit Works' windows)
const POSE := {"idle": [0, 8, 9.0], "walk": [8, 8, 14.0], "jump": [16, 1, 1.0], "fall": [17, 1, 1.0], "cling": [18, 1, 1.0]}      # first picture, how many, how many a second
const FOOT := Vector2(23, 42)             # where they stand, in a picture of 48 x 48

## at: under their feet; k: how big an art pixel is; left: facing that way
static func paint(c: CanvasItem, at: Vector2, who: String, pose := "idle", clock := 0.0, k := 1.5, left := false, tint := Color.WHITE) -> void:
	var p: Array = POSE[pose]
	var frame := int(p[0]) + int(clock * float(p[2])) % int(p[1])
	c.draw_set_transform(at.snapped(Vector2(2, 2)), 0.0, Vector2(-k if left else k, k))
	c.draw_texture_rect_region(SHEET, Rect2(-FOOT, Vector2(48, 48)), Rect2(frame * 48, WHO.find(who) * 48, 48, 48), tint)
	c.draw_set_transform(Vector2.ZERO)

## Those who have eyes behind the visor, like the cadet's: their colour, where the two are across the visor, and how wide.
const EYES := {"mira": [Color8(255, 196, 96), [3, 8], [2, 2]], "ivo": [Color8(122, 232, 250), [1, 7], [2, 3]],
	"wen": [Color8(255, 120, 112), [2, 7], [2, 2]], "illari": [Color8(255, 226, 130), [2, 7], [3, 3]], "marisol": [Color8(130, 255, 226), [3, 8], [2, 2]],
	"astrid": [Color8(190, 226, 255), [2, 8], [2, 2]], "samir": [Color8(255, 178, 90), [3, 8], [2, 2]], "nila": [Color8(150, 216, 255), [2, 7], [3, 3]],
	"drones": [Color8(255, 158, 214), [2, 7], [3, 3]], "utility": [Color8(255, 190, 110), [3, 8], [2, 2]], "suit": [Color8(38, 52, 104), [2, 7], [2, 2]], "jump": [Color8(255, 236, 130), [3, 8], [2, 2]],
	"wall": [Color8(255, 206, 120), [2, 7], [3, 2]], "tools": [Color8(196, 236, 255), [2, 8], [2, 2]], "move": [Color8(214, 255, 150), [3, 8], [2, 2]], "dash": [Color8(120, 255, 240), [2, 7], [3, 3]]}
const VISOR := {"idle": [17, 17, 17, 18, 18, 18, 19, 19], "walk": [18, 18, 17, 17, 18, 18, 18, 17]}       # its top edge, picture by picture

## Their eyes, over paint() with the same numbers. look: which way they glance, in art pixels; mood: "", "happy", "wide", "busy" or "up".
static func eyes(c: CanvasItem, at: Vector2, who: String, pose := "idle", clock := 0.0, k := 1.5, left := false, look := 0, mood := "", blink := 0.0) -> void:
	if not EYES.has(who) or not VISOR.has(pose): return      # (climbing or in the air, they look where they go)
	var p: Array = POSE[pose]
	var top := float(VISOR[pose][int(clock * float(p[2])) % int(p[1])]) - FOOT.y + 5.0
	var col: Color = EYES[who][0]
	c.draw_set_transform(at.snapped(Vector2(2, 2)), 0.0, Vector2(-k if left else k, k))
	for i in 2:
		var x := 24.0 - FOOT.x + float(EYES[who][1][i]) + clampi(look, -1, 1)
		var w := float(EYES[who][2][i])
		if fposmod(blink, 3.7) < 0.13 or (fposmod(blink, 11.1) > 0.3 and fposmod(blink, 11.1) < 0.42): c.draw_rect(Rect2(x, top + 3, w, 1), col.darkened(0.15))
		elif mood == "happy":                              # two little arches
			c.draw_rect(Rect2(x, top + 1, w, 2), col)
			c.draw_rect(Rect2(x - 1, top + 2, 1, 2), col)
			c.draw_rect(Rect2(x + w, top + 2, 1, 2), col)
		else:
			var h := 3.0 if mood == "busy" else (7.0 if mood == "wide" else 6.0)
			var y := top + (2.0 if mood == "busy" else (-1.0 if mood in ["wide", "up"] else 0.0))
			c.draw_rect(Rect2(x, y, w, h), col)
			c.draw_rect(Rect2(x, y, 1, 2), Color.WHITE)
	c.draw_set_transform(Vector2.ZERO)
