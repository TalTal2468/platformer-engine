class_name NumberLock extends QuestConsole
## WARM SAND: the engine asks three things, and takes a number for each. The answers are in what ASTRA-4 left behind.

@export var asks: PackedStringArray = []
@export var answers: PackedStringArray = []
var set_to := []
var at := 0
var told := -1

func begin() -> void:
	set_to.clear()
	for a in answers: for i in a.length(): set_to.append(0)
	at = 0
	told = -1

func number(i: int) -> String: return "%d%d" % [set_to[i * 2], set_to[i * 2 + 1]]

func key(code: Key) -> void:
	var w := way(code)
	if w.x != 0: at = posmod(at + w.x, set_to.size())
	elif w.y != 0: set_to[at] = posmod(set_to[at] - w.y, 10)
	elif code >= KEY_0 and code <= KEY_9:
		set_to[at] = code - KEY_0
		at = mini(at + 1, set_to.size() - 1)
	elif code in [KEY_F, KEY_ENTER]:
		told = 0
		for i in answers.size(): told += int(number(i) == answers[i])
		blip(300.0 + 200.0 * told)
		if told == answers.size(): win()
		return
	else: return
	told = -1
	blip(700.0)

func paint() -> void:
	for i in asks.size():
		var y := 78.0 + i * 88.0
		box(Rect2(28, y, 684, 74), Color(0.05, 0.1, 0.12))
		box(Rect2(28, y, 3, 74), PixelUI.GOOD if won else EDGE)
		view.draw_multiline_string(PixelUI.font(), Vector2(46, y + 30), asks[i], HORIZONTAL_ALIGNMENT_LEFT, 500, 20, 2, PixelUI.TEXT)
		for k in 2:
			var r := Rect2(580 + k * 60, y + 10, 50, 54)
			var me := i * 2 + k == at and not won
			box(r, Color(0.02, 0.05, 0.07))
			view.draw_rect(r, PixelUI.GOLD if me else PixelUI.BORDER_DIM, false, 2.0)
			write(r.position + Vector2(16, 38), str(set_to[i * 2 + k]), 30, PixelUI.GOOD if won else PixelUI.TEXT)
	if told >= 0 and not won: write(Vector2(28, 366), "%d OF THE THREE TURNS. THE REST DON'T MOVE." % told, 20, PixelUI.BAD)

func about() -> String: return "All three answers are in what ASTRA-4 left behind. One of them is closer than you think."
func advice() -> String: return "READ ASTRA-4'S LOGS AGAIN"
