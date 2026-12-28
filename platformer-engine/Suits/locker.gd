extends Node2D
## The cadet's locker on the ship: glass doors, and behind them the suit that waits (the packed one, or the newest).
var clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var ink := Color("0c0e18")
	var body := Color("3a4166")
	var lit := Color("5a6490")
	var trim: Color = Crew.PALETTES[Crew.trim]
	draw_rect(Rect2(-54, -116, 108, 116), ink)
	draw_rect(Rect2(-52, -114, 104, 110), body)
	draw_rect(Rect2(-52, -114, 104, 4), lit)
	draw_rect(Rect2(-52, -108, 104, 4), trim)
	draw_rect(Rect2(-52, -104, 104, 2), trim.darkened(0.3))
	draw_rect(Rect2(-40, -100, 80, 90), ink)
	draw_rect(Rect2(-38, -98, 76, 86), Color("16283c"))
	for i in 3: draw_rect(Rect2(-26 + i * 4, -98 + i * 26, 52 - i * 8 + i * 8, 30), Color(0.45, 0.85, 1.0, 0.06))
	draw_rect(Rect2(-30, -98, 60, 2), Color("9cf0ff"))
	draw_rect(Rect2(-30, -18, 60, 6), Color("4a5378"))
	draw_rect(Rect2(-30, -18, 60, 2), Color("8a93b8"))
	var ids := Suits.ids().filter(func(id: String) -> bool: return Suits.open(id) and id != Suits.worn)
	var in_it: String = Suits.packed if Suits.packed != "" else (ids.back() if not ids.is_empty() else "")
	if in_it != "": SuitArt.paint(self, Vector2(-2, -18), Suits.shown(in_it), {"paint": Suits.look.paint, "eyes": Suits.look.eyes}, 0.0, 1.5)
	draw_rect(Rect2(-32, -94, 4, 70), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(-24, -94, 2, 70), Color(1, 1, 1, 0.1))
	draw_rect(Rect2(-1, -98, 2, 86), Color(0.05, 0.06, 0.1, 0.5))
	for i in 4: draw_rect(Rect2(44, -92 + i * 10, 4, 4), Color("72f0a0") if i <= Quests.rank() / 2 else Color("23283f"))
	draw_rect(Rect2(-54, -4, 108, 4), ink)
