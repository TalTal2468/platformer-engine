class_name Explorer
## The other people of ARRO: one behind the counter of every shop on Terra. They are built like the cadet, each with a suit,
## a blank visor and a hat of their own. Any node can paint them on itself.

const SHEET := preload("res://Assets/earth/explorers.png")
const WHO := ["suit", "jump", "wall", "tools", "drones", "utility", "move", "dash", "guide", "rack1", "rack2", "rack3", "rack4"]     # (the last four: suits nobody is in, in the Suit Works' windows)
const POSE := {"idle": [0, 8, 9.0], "walk": [8, 8, 14.0], "jump": [16, 1, 1.0], "fall": [17, 1, 1.0], "cling": [18, 1, 1.0]}      # first picture, how many, how many a second
const FOOT := Vector2(23, 42)             # where they stand, in a picture of 48 x 48

## at: under their feet; k: how big an art pixel is; left: facing that way
static func paint(c: CanvasItem, at: Vector2, who: String, pose := "idle", clock := 0.0, k := 2.0, left := false, tint := Color.WHITE) -> void:
	var p: Array = POSE[pose]
	var frame := int(p[0]) + int(clock * float(p[2])) % int(p[1])
	c.draw_set_transform(at.snapped(Vector2(2, 2)), 0.0, Vector2(-k if left else k, k))
	c.draw_texture_rect_region(SHEET, Rect2(-FOOT, Vector2(48, 48)), Rect2(frame * 48, WHO.find(who) * 48, 48, 48), tint)
	c.draw_set_transform(Vector2.ZERO)
