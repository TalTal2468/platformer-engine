class_name DroneArt extends RefCounted
## The drones' pictures: drones.png has all of them side by side, three marks of four frames down; drones_lit.png is
## only what shines on them. Used by the drone itself, the bay on Terra, the shop and the drone screen.

const SHEET := preload("res://Assets/drones/drones.png")
const LIT := preload("res://Assets/drones/drones_lit.png")
const CELL := Vector2(36, 30)

static func cell(id: String, rank: int, time: float) -> Rect2:
	var frame := 0
	if id == "ojos":                                        # he looks about, and blinks now and then
		var t := fposmod(time, 4.2)
		frame = 3 if t > 4.05 else (2 if t > 2.2 and t < 3.1 else int(t * 6.0) % 2)
	else: frame = int(fposmod(time * (11.0 if id in ["finch", "magpie", "mason"] else 7.0), 4.0))
	return Rect2(Vector2(maxi(Field.DRONES.find(id), 0), (clampi(rank, 1, 3) - 1) * 4 + frame) * CELL, CELL)

static func paint(c: CanvasItem, at: Vector2, id: String, rank: int, time: float, size := 2.0, tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(SHEET, Rect2((at - CELL * size / 2.0).round(), CELL * size), cell(id, rank, time), tint)

## Just its lights, for drawing on something unshaded.
static func paint_lit(c: CanvasItem, at: Vector2, id: String, rank: int, time: float, size := 2.0) -> void:
	c.draw_texture_rect_region(LIT, Rect2((at - CELL * size / 2.0).round(), CELL * size), cell(id, rank, time))
