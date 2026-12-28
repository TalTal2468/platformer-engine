class_name QuestLook
## Small things the quest log, the talks and the tracker all draw: planets, coins, keys.

const PLANETS := {"arcadia": [Color("5cc46a"), Color("2f7f62"), Color("a8e8c0")], "tritus": [Color("3fa2dc"), Color("23609c"), Color("a6e6fa")], "earth": [Color("6f86e8"), Color("4452a8"), Color("f0b0d8")], "": [Color("c0a6e6"), Color("7a62a6"), Color("f0e2ff")]}
static func tint(planet: String) -> Color: return PLANETS.get(planet, PLANETS[""])[0]

## A little planet: a disc lit from the upper left, with something of its own on it.
static func planet(c: CanvasItem, at: Vector2, id: String, r := 12.0) -> void:
	var p: Array = PLANETS.get(id, PLANETS[""])
	at = at.snapped(Vector2(2, 2))
	var n := int(r / 2.0)
	for j in range(-n, n + 1):
		var half := floorf(sqrt(maxf(float(n * n - j * j), 0.0)) + 0.35)
		c.draw_rect(Rect2(at + Vector2(-half * 2.0, j * 2.0), Vector2(half * 4.0 + 2.0, 2)), p[1])
		var lit := half * 2.0 - maxf(float(j + 1), 0.0)
		if lit > 0.0: c.draw_rect(Rect2(at + Vector2(-half * 2.0, j * 2.0), Vector2(half * 2.0 + lit, 2)), p[0])
	match id:
		"tritus": for q: Array in [[-0.6, -0.3, 0.7], [-0.2, 0.2, 0.8]]: c.draw_rect(Rect2((at + Vector2(q[0], q[1]) * r).snapped(Vector2(2, 2)), Vector2(roundf(q[2] * r / 2.0) * 2.0, 2)), p[2])
		"arcadia": for q: Array in [[-0.5, -0.5, 0.5, 0.35], [0.0, 0.1, 0.45, 0.3]]: c.draw_rect(Rect2((at + Vector2(q[0], q[1]) * r).snapped(Vector2(2, 2)), (Vector2(q[2], q[3]) * r / 2.0).round() * 2.0), p[2])
		"earth": for q: Array in [[-0.6, 0.1], [-0.1, -0.4], [0.2, 0.3], [-0.3, 0.5]]: c.draw_rect(Rect2((at + Vector2(q[0], q[1]) * r).snapped(Vector2(2, 2)), Vector2(2, 2)), Color("ffe08a"))
		_: c.draw_rect(Rect2((at - Vector2(r * 1.5, 0)).snapped(Vector2(2, 2)), Vector2(roundf(r * 1.5) * 2.0 + 2.0, 2)), p[2])

static func place_of(id: String) -> String:
	var p: String = Quests.LIST[id].planet
	return "TWO WORLDS" if p == "" else StarSystem.find(p).name

static func star(c: CanvasItem, at: Vector2, t: Color) -> void:
	for q: Array in [[4, 0, 2, 10], [0, 4, 10, 2], [2, 2, 6, 6]]: c.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), t)
	c.draw_rect(Rect2(at + Vector2(4, 4), Vector2(2, 2)), t.lightened(0.6))
static func coin(c: CanvasItem, at: Vector2) -> void:
	for q: Array in [[2, 0, 6, 10], [0, 2, 10, 6]]: c.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color("e8a94a"))
	c.draw_rect(Rect2(at + Vector2(2, 2), Vector2(4, 4)), Color("ffe08a"))
	c.draw_rect(Rect2(at + Vector2(4, 3), Vector2(2, 5)), Color("a86a2c"))
static func gem(c: CanvasItem, at: Vector2) -> void:
	for q: Array in [[2, 0, 6, 2], [0, 2, 10, 2], [2, 4, 6, 2], [4, 6, 2, 4]]: c.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color("8f7df0"))
	c.draw_rect(Rect2(at + Vector2(2, 0), Vector2(2, 4)), Color("dcd2ff"))

## What a quest pays, as three chips in a row.
static func pay(c: CanvasItem, at: Vector2, id: String) -> void:
	var q: Dictionary = Quests.LIST[id]
	var x := at.x
	for i in 3:
		var text := ["%d XP", "%d COINS", "%d STYLE"][i] % [q.xp, q.coins, q.style][i] as String
		var w := TalkBox.wide_of(text, 10) + 34.0
		c.draw_rect(Rect2(x, at.y, w, 22), Color(1, 1, 1, 0.06))
		var p := Vector2(x + 8, at.y + 6)
		if i == 0: star(c, p, PixelUI.GOOD)
		elif i == 1: coin(c, p)
		else: gem(c, p)
		c.draw_string(PixelUI.font(), Vector2(x + 24, at.y + 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PixelUI.TEXT)
		x += w + 6.0

## A key of the keyboard. Gives back how wide it is.
static func key(c: CanvasItem, at: Vector2, text: String) -> float:
	var w := maxf(TalkBox.wide_of(text, 20) + 10.0, 22.0)
	c.draw_rect(Rect2(at, Vector2(w, 24)), Color("8fa3c4"))
	c.draw_rect(Rect2(at, Vector2(w, 20)), Color("e6edfa"))
	c.draw_string(PixelUI.font(), at + Vector2(roundf((w - TalkBox.wide_of(text, 20)) / 2.0), 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("18223a"))
	return w

## How far along: one block for each thing to do (a bar when there are many).
static func pips(c: CanvasItem, right: Vector2, done: int, of: int, t: Color) -> void:
	for i in of: c.draw_rect(Rect2(right.x - (of - i) * 10.0, right.y, 8, 6), t if i < done else PixelUI.BORDER_DIM)
